# =============================================================================
# R/<Analysis>/003-Data-paths.R
# Reads this project's data locations from a paths file kept outside the
# project, and provides data_path() for building file paths inside them.
#
# Two files describe the data locations:
#
#   RULES_AND_LOGS/DATA_KEYS.md, in the project, names each key, its role,
#   whether it points to a folder or a single file, and what it holds. It
#   never holds a path. Agents read it.
#
#   ~/.agentkit/data_paths/<Project>.txt, outside the project, holds the paths
#   themselves, one KEY=path line each. <Project> is the name of the project
#   root folder. Set the environment variable AGENTKIT_DATA_PATHS to use a
#   different folder. Lines starting with # are comments. Agents never read
#   this file.
#
#   SOURCE=/path/to/data/as/received
#   SOURCE_HRS=/path/to/one/provider/file.dta
#   DERIVED=/path/to/kept/datasets
#   WORK=/path/to/interim/files
#   SHARE_DATA=/path/to/data/approved/for/sharing
#   MPLUS=/path/to/mplus/runs
#   LINK=/path/to/id/links
#
# LINK is optional. It holds the link between original participant IDs and study
# IDs, for an analysis that keeps one. It must not sit inside another location, or
# hold one.
#
# The lock. Source keys and LINK are locked: data_path() stops when analysis code
# asks for one. Only extract_source(), called in 007-Extract-data.R, and the data
# dictionary open them, for the moment they need. The lock prevents mistakes. It
# does not stop someone who sets out to get around it.
#
# The session check. An assistant built into Positron or RStudio can run code in the
# open R session, so data loaded there are within its reach. In the console of
# either editor, and in code that Posit Assistant starts, data_path() stops and the
# paths file is not read. A render, or Rscript, runs as a separate process and works
# as usual. The analyst can allow the console for public data, in DATA_KEYS.md. The
# check covers only code that uses this file. It cannot stop code that opens a data
# file by its location.
#
# Source keys. SOURCE and any key named SOURCE_<NAME> hold data as received,
# and code never writes to them. A project with several providers can give
# each one its own key. At least one source key must be filled in; SOURCE
# itself may then be left empty or left out. A SOURCE_<NAME> key may name a
# single file rather than a folder, when DATA_KEYS.md says so.
#
# DERIVED, WORK, and MPLUS must be filled in. SHARE_DATA must be present and
# may be left empty when the project shares no data.
#
# If the paths file does not exist yet, or holds only comments, this file
# still loads, and data_path() stops with a template on first use. If the
# file exists, it is checked when this file loads: required keys present, no
# unknown keys, every source key reachable, and every key declared in
# DATA_KEYS.md with the kind (folder or file) it declares there.
#
# No project file ever holds a data location. Messages from this file name the
# key that failed, never the location itself.
#
# Prereq: source 000-Libraries.R first.
# =============================================================================

.agentkit_core_keys <- c("SOURCE", "DERIVED", "WORK", "SHARE_DATA", "MPLUS")
.agentkit_optional_keys <- "LINK"

.agentkit_is_source_key <- function(k) grepl("^SOURCE(_[A-Z0-9_]+)?$", k)

# ---- the lock on source data ----
.agentkit_lock <- new.env()
.agentkit_lock$open <- FALSE

.agentkit_is_locked_key <- function(k) .agentkit_is_source_key(k) || k == "LINK"

# Opens the lock while `expr` is evaluated, then closes it, also after an error.
# Kit code only. Analysis code never calls this.
.agentkit_unlock <- function(expr) {
  was <- .agentkit_lock$open
  on.exit(.agentkit_lock$open <- was)
  .agentkit_lock$open <- TRUE
  force(expr)
}

.agentkit_paths_file <- function() {
  dir <- Sys.getenv("AGENTKIT_DATA_PATHS", file.path("~", ".agentkit", "data_paths"))
  file.path(path.expand(dir), paste0(basename(here::here()), ".txt"))
}

.agentkit_keys_file <- function() here::here("RULES_AND_LOGS", "DATA_KEYS.md")

.agentkit_template <- function() {
  paste0(
    "Create it with these lines, filled in for this machine:\n\n",
    paste0("  ", .agentkit_core_keys, "=", collapse = "\n"),
    "\n\nAdd a SOURCE_<NAME>= line for each further source. SHARE_DATA may be ",
    "left empty. Declare every key in RULES_AND_LOGS/DATA_KEYS.md. See ",
    "AGENTS.md, Project invariants."
  )
}

# Reads the key table in DATA_KEYS.md: a markdown table whose first three
# columns are Key, Role, and Kind. Returns a data frame with columns key and
# kind, or NULL when the file does not exist.
.agentkit_read_keys <- function() {
  kf <- .agentkit_keys_file()
  if (!file.exists(kf)) return(NULL)
  lines <- trimws(readLines(kf, warn = FALSE))
  rows  <- lines[startsWith(lines, "|")]
  cells <- lapply(strsplit(rows, "|", fixed = TRUE), function(x) trimws(x[-1]))
  cells <- Filter(function(x) length(x) >= 3, cells)
  # Drop the header row and the |---| separator row.
  cells <- Filter(function(x) !grepl("^:?-+:?$", x[1]) && tolower(x[1]) != "key", cells)
  if (!length(cells)) return(data.frame(key = character(0), kind = character(0)))
  data.frame(
    key  = toupper(gsub("`", "", vapply(cells, `[`, "", 1))),
    kind = tolower(vapply(cells, `[`, "", 3)),
    stringsAsFactors = FALSE
  )
}

.agentkit_read_paths <- function() {
  pf <- .agentkit_paths_file()
  if (!file.exists(pf)) {
    stop("Data paths file not found: ", pf, "\n", .agentkit_template(), call. = FALSE)
  }
  lines <- trimws(readLines(pf, warn = FALSE))
  lines <- lines[nzchar(lines) & !startsWith(lines, "#")]
  # The scaffold writes this file with every line commented out. Until a line
  # is filled in, the project counts as having no data locations yet.
  if (!length(lines)) return(NULL)
  eq    <- regexpr("=", lines, fixed = TRUE)
  bad   <- eq < 2
  if (any(bad)) {
    stop("Data paths file has a line without KEY=path: line(s) ",
         paste(which(bad), collapse = ", "), " of ", pf, call. = FALSE)
  }
  keys <- toupper(trimws(substr(lines, 1, eq - 1)))
  vals <- trimws(substr(lines, eq + 1, nchar(lines)))
  vals <- path.expand(vals)
  out  <- setNames(as.list(vals), keys)

  unknown <- keys[!(keys %in% c(.agentkit_core_keys, .agentkit_optional_keys) |
                      .agentkit_is_source_key(keys))]
  if (length(unknown)) {
    stop("Data paths file has unknown key(s): ", paste(unknown, collapse = ", "),
         ". Use the five core keys, SOURCE_<NAME>, or LINK.", call. = FALSE)
  }
  missing <- setdiff(c("DERIVED", "WORK", "SHARE_DATA", "MPLUS"), keys)
  if (length(missing)) {
    stop("Data paths file lacks: ", paste(missing, collapse = ", "), "\n",
         .agentkit_template(), call. = FALSE)
  }
  empty <- c("DERIVED", "WORK", "MPLUS")[!nzchar(unlist(out[c("DERIVED", "WORK", "MPLUS")]))]
  if (length(empty)) {
    stop("Data paths file leaves these locations empty: ",
         paste(empty, collapse = ", "), call. = FALSE)
  }
  if (is.null(out[["SOURCE"]])) out[["SOURCE"]] <- ""
  src <- names(out)[.agentkit_is_source_key(names(out))]
  src <- src[nzchar(unlist(out[src]))]
  if (!length(src)) {
    stop("Data paths file fills in no source key. Fill in SOURCE or at least ",
         "one SOURCE_<NAME> line.", call. = FALSE)
  }

  # Check against DATA_KEYS.md: every key filled in must be declared there,
  # with the kind declared there.
  decl  <- .agentkit_read_keys()
  kinds <- setNames(rep("folder", length(out)), names(out))
  if (is.null(decl)) {
    message("No RULES_AND_LOGS/DATA_KEYS.md in this project. Add one that ",
            "declares each data key, so agents know what each holds.")
  } else {
    filled <- names(out)[nzchar(unlist(out))]
    undeclared <- setdiff(filled, decl$key)
    if (length(undeclared)) {
      stop("These keys are filled in the paths file but not declared in ",
           "RULES_AND_LOGS/DATA_KEYS.md: ", paste(undeclared, collapse = ", "),
           call. = FALSE)
    }
    hit <- decl$key %in% names(kinds)
    kinds[decl$key[hit]] <- ifelse(decl$kind[hit] == "file", "file", "folder")
    if (kinds[["SOURCE"]] == "file") {
      stop("SOURCE must be a folder. Give a single source file its own ",
           "SOURCE_<NAME> key.", call. = FALSE)
    }
    bad_file <- setdiff(names(kinds)[kinds == "file"], names(out)[.agentkit_is_source_key(names(out))])
    if (length(bad_file)) {
      stop("Only SOURCE_<NAME> keys may name a single file. DATA_KEYS.md ",
           "declares these as files: ", paste(bad_file, collapse = ", "), call. = FALSE)
    }
  }

  # Source locations must already exist, because code never creates them.
  # The others are created on first use.
  for (k in src) {
    ok <- if (kinds[[k]] == "file") file.exists(out[[k]]) && !dir.exists(out[[k]]) else dir.exists(out[[k]])
    if (!ok) {
      stop("The ", k, " location in ", basename(pf), " does not exist on this ",
           "machine as a ", kinds[[k]], ". Check that line, check its kind in ",
           "DATA_KEYS.md, and check that any drive or disk image holding the ",
           "data is mounted.", call. = FALSE)
    }
  }
  for (k in c("DERIVED", "WORK", "MPLUS")) {
    if (!dir.exists(out[[k]])) dir.create(out[[k]], recursive = TRUE)
  }
  if (nzchar(out[["SHARE_DATA"]]) && !dir.exists(out[["SHARE_DATA"]])) {
    stop("The SHARE_DATA location in ", basename(pf), " does not exist. ",
         "Create it by hand, or leave the line empty.", call. = FALSE)
  }
  if (!is.null(out[["LINK"]]) && nzchar(out[["LINK"]])) {
    if (!dir.exists(out[["LINK"]])) {
      stop("The LINK location in ", basename(pf), " does not exist. Create it by ",
           "hand, or leave the line out.", call. = FALSE)
    }
    slash <- function(p) paste0(sub("/+$", "", normalizePath(p, "/", mustWork = FALSE)), "/")
    link  <- slash(out[["LINK"]])
    rest  <- names(out)[names(out) != "LINK" & nzchar(unlist(out))]
    near  <- rest[vapply(rest, function(k) {
      startsWith(slash(out[[k]]), link) || startsWith(link, slash(out[[k]]))
    }, logical(1))]
    if (length(near)) {
      stop("LINK must be apart from the other data locations. It overlaps ",
           paste(near, collapse = ", "), ".", call. = FALSE)
    }
  }
  attr(out, "kinds") <- kinds
  out
}

# ---- the check on open R sessions ----
# The analyst allows data in the console, for public data only, with this line in
# RULES_AND_LOGS/DATA_KEYS.md:
#
#   Allow data in the Positron or RStudio console: yes
#
# "no", or no such line, keeps the check on.
.agentkit_console_allowed <- function() {
  kf <- .agentkit_keys_file()
  if (!file.exists(kf)) return(FALSE)
  lines <- trimws(gsub("[*`_]", "", readLines(kf, warn = FALSE)))
  hit   <- lines[grepl("^([-+] *)?allow data\\b", lines, ignore.case = TRUE)]
  if (!length(hit)) return(FALSE)
  pat <- "^([-+] *)?allow data in the positron or rstudio console *: *(yes|no) *\\.?$"
  if (length(hit) > 1 || !grepl(pat, hit, ignore.case = TRUE)) {
    stop("DATA_KEYS.md must say, on one line, \"Allow data in the Positron or ",
         "RStudio console: yes\" or \"... no\". It says: ",
         paste(hit, collapse = " / "), call. = FALSE)
  }
  grepl("yes *\\.?$", hit, ignore.case = TRUE)
}

# Returns "" when data may be loaded here, or says where this code is running.
# RStudio sets RSTUDIO and Positron sets POSITRON. Programs started from the editor
# inherit both, so interactive() tells the console from a render. Posit Assistant
# sets the option posit_assistant for code it runs in the session, and the variable
# POSIT_ASSISTANT for commands it runs in a shell.
.agentkit_open_session <- function() {
  if (.agentkit_console_allowed()) return("")
  if (nzchar(Sys.getenv("POSIT_ASSISTANT")) || !is.null(getOption("posit_assistant"))) {
    return("code started by Posit Assistant")
  }
  if (!interactive()) return("")
  if (Sys.getenv("POSITRON") == "1") return("the Positron console")
  if (Sys.getenv("RSTUDIO") == "1") return("the RStudio console")
  ""
}

.agentkit_stop_if_open <- function() {
  where <- .agentkit_open_session()
  if (!nzchar(where)) return(invisible())
  stop("Data are not loaded in ", where, ", because an AI assistant can read ",
       "what is loaded there. To run the analysis, render the report with its ",
       "driver. To look at the data yourself, use R outside the editor. See ",
       "RULES_AND_LOGS/DATA_KEYS.md, Data in the console.", call. = FALSE)
}

# A project with no paths file yet, or one with every line still commented
# out, still loads, so a new project renders. The first call to data_path()
# then stops with the template.
# In an open editor session the file is not read, so no location is in memory.
.agentkit_paths <- if (!nzchar(.agentkit_open_session()) &&
                       file.exists(.agentkit_paths_file())) .agentkit_read_paths() else NULL

# The source keys filled in for this project: SOURCE and any SOURCE_<NAME>.
.agentkit_source_keys <- function() {
  if (is.null(.agentkit_paths)) return(character(0))
  k <- names(.agentkit_paths)[.agentkit_is_source_key(names(.agentkit_paths))]
  k[nzchar(unlist(.agentkit_paths[k]))]
}

# "file" or "folder" for a key.
.agentkit_kind <- function(key) {
  kinds <- attr(.agentkit_paths, "kinds")
  if (is.null(kinds) || !key %in% names(kinds)) "folder" else kinds[[key]]
}

# data_path("DERIVED", "scores.rds") returns the full path to that file.
# data_path("WORK") returns the location itself.
# data_path("SOURCE") stops, because source data are locked. Name source files in
# 007-Extract-data.R, and read the result with read_extract().
data_path <- function(key, ...) {
  .agentkit_stop_if_open()
  if (is.null(.agentkit_paths)) {
    stop("No data locations set. Fill in the paths file: ",
         .agentkit_paths_file(), "\n", .agentkit_template(), call. = FALSE)
  }
  key <- toupper(key)
  if (!key %in% names(.agentkit_paths)) {
    stop("Unknown data location '", key, "'. This project has: ",
         paste(names(.agentkit_paths), collapse = ", "), call. = FALSE)
  }
  if (.agentkit_is_locked_key(key) && !.agentkit_lock$open) {
    stop(key, " is locked. ", if (key == "LINK") {
      "Only extract_source() uses the link to the original IDs."
    } else {
      paste0("Only 007-Extract-data.R reads source data. Add the variables you ",
             "need there, and read them with read_extract().")
    }, call. = FALSE)
  }
  loc <- .agentkit_paths[[key]]
  if (!nzchar(loc)) {
    stop("This project has no ", key, " location. Its line in the paths file ",
         "is empty.", call. = FALSE)
  }
  if (length(list(...)) == 0) return(loc)
  if (.agentkit_kind(key) == "file") {
    stop(key, " names a single file, so data_path() takes no further path ",
         "parts. Use data_path(\"", key, "\").", call. = FALSE)
  }
  file.path(loc, ...)
}

# Replaces every data location in the text of an Mplus .out file with its key,
# such as <MPLUS>. Mplus prints the path of the data file twice. It echoes the
# input, where a long path is wrapped over several lines, and it lists the path
# under "Input data file(s)", where a long path is cut short.
.agentkit_hide_paths <- function(txt) {
  locs <- unlist(.agentkit_paths[nzchar(unlist(.agentkit_paths))])
  locs <- sub("[/\\\\]+$", "", locs)
  # A location reached through a link may be printed in its resolved form.
  real <- normalizePath(locs, winslash = "/", mustWork = FALSE)
  locs <- c(locs, setNames(real, names(locs)))
  locs <- locs[nchar(locs) > 2 & !duplicated(paste(names(locs), locs))]
  # Longest first, so a location inside another gets its own key.
  locs <- locs[order(-nchar(locs))]

  # Whole paths. A line break may fall between any two characters.
  gap <- "(?:[ \\t]*\\r?\\n[ \\t]*)?"
  for (i in seq_along(locs)) {
    ch  <- strsplit(locs[[i]], "")[[1]]
    pat <- ifelse(ch %in% c("/", "\\"), "[/\\\\]",
                  ifelse(ch == " ", "\\s+",
                         gsub("([][{}()+*^$|?.#-])", "\\\\\\1", ch)))
    txt <- gsub(paste(pat, collapse = gap), paste0("<", names(locs)[i], ">"), txt,
                perl = TRUE, ignore.case = TRUE, useBytes = TRUE)
  }

  # Paths cut short: a line that holds only the first part of a location.
  lines <- strsplit(txt, "\n", fixed = TRUE, useBytes = TRUE)[[1]]
  # iconv() drops a character that Mplus cut in half, which would stop tolower().
  bare  <- trimws(iconv(lines, "UTF-8", "UTF-8", sub = ""), whitespace = "[ \t\r]")
  bare  <- gsub("\\", "/", bare, fixed = TRUE)
  look  <- which(grepl("^(/|[A-Za-z]:/)[^/]", bare))
  for (k in look) {
    hit <- startsWith(tolower(gsub("\\", "/", locs, fixed = TRUE)), tolower(bare[k]))
    if (any(hit)) lines[k] <- paste0("  <", names(locs)[hit][1], "> (path cut short by Mplus)")
  }
  paste0(paste(lines, collapse = "\n"), "\n")
}

# ---- small counts in copied Mplus output (off unless the analyst turns it on) ----
# Some data use agreements do not allow counts under 11 to be shown. The analyst
# turns this on for the whole project with this line in RULES_AND_LOGS/DATA_KEYS.md:
#
#   Hide counts under 11 in copied Mplus output: yes
#
# "no", or no such line, leaves it off. mplus_return_out() then hides, in the copy:
#   - univariate counts and proportions: each count from 1 to 10 as "<11", and
#     one or more other categories as "suppressed" where the hidden count could
#     be worked out from the total. Values missing on the variable count as a
#     category, because the total gives them away.
#   - group sizes, and the number of cases left out for missing data.
#   - missing data pattern frequencies, covariance coverage, crosstabs, and
#     latent class counts: the whole table, in every place it appears, when one
#     entry gives a small count. Comparing such tables gives hidden counts back.
#   - TECH10: always, because it lists how many people gave each set of answers.
#   - the share of cases at the minimum and maximum, and at zero, when it stands
#     for a small count.
# A table that this code cannot read is left out as a whole.
#
# It does not hide estimates, and a count can often be worked out from one. In a
# model without covariates, a threshold and the sample size give the number of
# people in a category. So do the mean of a 0/1 variable and probabilities in a
# latent class model. Cluster sizes, cluster IDs, minimum and maximum values, and
# sections not named above also stay as Mplus printed them.
.agentkit_min_cell <- 11   # the same threshold as .dd_min_cell in 005-Data-dictionary.R

.agentkit_hide_small <- function() {
  kf <- .agentkit_keys_file()
  if (!file.exists(kf)) return(FALSE)
  lines <- trimws(gsub("[*`_]", "", readLines(kf, warn = FALSE)))
  hit   <- lines[grepl("^([-+] *)?hide\\b", lines, ignore.case = TRUE)]
  if (!length(hit)) return(FALSE)
  pat <- "^([-+] *)?hide counts under 11 in copied mplus output *: *(yes|no) *\\.?$"
  if (length(hit) > 1 || !grepl(pat, hit, ignore.case = TRUE)) {
    stop("DATA_KEYS.md must say, on one line, \"Hide counts under 11 in copied ",
         "Mplus output: yes\" or \"... no\". It says: ",
         paste(hit, collapse = " / "), call. = FALSE)
  }
  grepl("yes *\\.?$", hit, ignore.case = TRUE)
}

.agentkit_is_small <- function(n) n > 0 & n < .agentkit_min_cell

# What to print for each count in n, or NA to leave it alone. `unseen` is a count
# that is not printed but follows from the total, such as the number missing.
.agentkit_hide_set <- function(n, unseen = 0) {
  cells <- c(n, unseen)
  small <- .agentkit_is_small(cells)
  hid   <- small
  out   <- rep(NA_character_, length(cells))
  if (!any(hid)) return(out[seq_along(n)])
  repeat {
    s   <- round(sum(cells[hid]))
    k   <- sum(hid & small)
    b   <- sum(hid & !small)
    # Enough is hidden when the total of the hidden counts is itself not small
    # and leaves more than one possible value for each.
    enough <- s >= .agentkit_min_cell && s > k + b * .agentkit_min_cell &&
      (b > 0 || s < k * (.agentkit_min_cell - 1))
    # An unseen count of 11 or more may be shown in another table, so it hides
    # nothing.
    rest <- which(!hid & cells > 0 & seq_along(cells) <= length(n))
    if (enough || !length(rest)) break
    hid[rest[which.min(cells[rest])]] <- TRUE
  }
  out[hid] <- if (enough) ifelse(small[hid], "<11", "suppressed") else "suppressed"
  out[seq_along(n)]
}

# Writes `new` over the characters from `from` to `to` in a line, keeping the
# right edge in place when there is room.
.agentkit_overwrite <- function(line, from, to, new) {
  left  <- sub(" +$", "", substr(line, 1, from - 1))
  width <- max(to - nchar(left), nchar(new) + 1)
  paste0(left, formatC(new, width = width), substr(line, to + 1, nchar(line)))
}

.agentkit_hide_counts <- function(txt) {
  # Treat each byte as one character, so that a character Mplus cut in half cannot
  # stop the search. The last lines of this function turn them back into bytes.
  txt   <- iconv(txt, "ISO-8859-1", "UTF-8")
  lines <- strsplit(txt, "\n", fixed = TRUE)[[1]]
  cr    <- grepl("\r$", lines)
  x     <- sub("\r$", "", lines)
  nl    <- length(x)
  drop  <- rep(FALSE, nl)
  note  <- rep("", nl)
  done  <- character(0)
  num   <- function(z) suppressWarnings(as.numeric(z))
  last  <- function(z) sub(".*\\s(\\S+)\\s*$", "\\1", z)
  mask_last <- function(line, new) {
    m <- regexpr("\\S+\\s*$", line)
    .agentkit_overwrite(line, m, nchar(sub("\\s+$", "", line)), new)
  }

  # The echoed input can hold any text, so the search starts after it.
  top <- grep("^(INPUT READING TERMINATED|SUMMARY OF ANALYSIS)", x)
  top <- if (length(top)) top[1] else 1L

  # The body of a section: from the line after its heading to the line before the
  # next line that starts at the left margin, or the next heading in `also`.
  body_of <- function(h, keep = "^$", also = NULL) {
    i <- h + 1L
    while (i <= nl && (!grepl("^\\S", x[i]) || grepl(keep, x[i])) &&
           !grepl("^ +Beginning Time:", x[i]) &&
           (is.null(also) || !grepl(also, x[i]))) i <- i + 1L
    if (i > h + 1L) (h + 1L):(i - 1L) else integer(0)
  }
  withhold <- function(h, body, what) {
    drop[body] <<- TRUE
    note[h] <<- "\n     [Left out by AgentKit: this table can give a count under 11.]\n\n"
    done <<- c(done, what)
  }
  heads <- function(pat) {
    h <- grep(pat, x)
    h[h > top]
  }

  # ---- sample and group sizes ----
  total <- NA_real_
  sizes <- numeric(0)
  h <- heads("^Number of observations")
  small_group <- FALSE
  if (length(h)) {
    h <- h[1]
    if (grepl("^Number of observations +[0-9]+ *$", x[h])) {
      total <- num(last(x[h]))
      if (.agentkit_is_small(total)) {
        x[h] <- mask_last(x[h], "<11"); small_group <- TRUE
        done <- c(done, "sample size")
      }
    } else {
      b <- body_of(h)
      g <- b[grepl("^ +Group .*[0-9] *$", x[b])]
      t <- b[grepl("^ +Total sample size +[0-9]+ *$", x[b])]
      if (length(t)) total <- num(last(x[t[1]]))
      sizes <- setNames(num(last(x[g])), sub("^ +Group +(.*\\S)\\s+[0-9]+ *$", "\\1", x[g]))
      new <- .agentkit_hide_set(sizes)
      for (j in which(!is.na(new))) x[g[j]] <- mask_last(x[g[j]], new[j])
      if (any(!is.na(new))) { small_group <- TRUE; done <- c(done, "group sizes") }
    }
  }
  # The size that goes with a table headed "... FOR <name>". NA when unknown.
  size_of <- function(name) {
    if (!length(sizes)) return(total)
    if (nzchar(name) && name %in% names(sizes)) sizes[[name]] else NA_real_
  }
  for (i in heads("^ *Number of cases with .*: +[0-9]+ *$")) {
    if (.agentkit_is_small(num(last(x[i])))) {
      x[i] <- mask_last(x[i], "<11"); done <- c(done, "cases with missing data")
    }
  }

  # ---- univariate proportions and counts ----
  cat_pat <- "^( +Category +[0-9]+) +([0-9.]+)( +[0-9.]+)? *$"
  for (h in heads("^ *UNIVARIATE PROPORTIONS( AND COUNTS)? FOR CATEGORICAL VARIABLES")) {
    b    <- body_of(h, keep = "^NOTE:")
    rows <- b[grepl(cat_pat, x[b])]
    odd  <- b[grepl("[0-9]\\.[0-9]|Category", x[b]) & !b %in% rows & !grepl("^NOTE:", x[b])]
    grp  <- ""
    size <- size_of("")
    sets <- list(); cur <- integer(0); cur_n <- NA_real_
    for (i in b) {
      if (i %in% rows) { cur <- c(cur, i); cur_n <- size; next }
      if (length(cur)) { sets <- c(sets, list(list(i = cur, n = cur_n))); cur <- integer(0) }
      if (grepl("^ +Group +\\S", x[i])) {
        size <- size_of(trimws(sub("^ +Group +", "", x[i])))
      }
    }
    if (length(cur)) sets <- c(sets, list(list(i = cur, n = cur_n)))
    if (small_group || length(odd) || !length(sets) ||
        any(is.na(vapply(sets, `[[`, 0, "n")))) {
      withhold(h, b, "univariate counts"); next
    }
    for (s in sets) {
      p <- num(sub(cat_pat, "\\2", x[s$i]))
      n <- num(sub(cat_pat, "\\3", x[s$i]))
      printed <- !anyNA(n)
      # Without printed counts, use the smallest count the rounded share allows.
      if (!printed) n <- ifelse(p > 0, pmax((p - 0.0005) * s$n, 0.5), 0)
      unseen <- if (printed) max(round(s$n - sum(n)), 0) else 0
      new <- .agentkit_hide_set(n, unseen)
      for (j in which(!is.na(new))) {
        lab <- sub(cat_pat, "\\1", x[s$i[j]])
        x[s$i[j]] <- if (printed) {
          paste0(lab, formatC("suppressed", width = 13), formatC(new[j], width = 14))
        } else paste0(lab, formatC(new[j], width = 13))
      }
      if (any(!is.na(new))) done <- c(done, "univariate counts")
    }
  }

  # ---- missing data pattern frequencies: all or none ----
  hp <- heads("^ *MISSING DATA PATTERN FREQUENCIES")
  if (length(hp)) {
    bodies <- lapply(hp, body_of, also = "^ +(MISSING DATA PATTERN|PROPORTION OF DATA)")
    bad <- vapply(bodies, function(b) {
      r <- b[grepl("[0-9]", x[b])]
      v <- lapply(strsplit(trimws(x[r]), " +"), num)
      if (!length(v) || anyNA(unlist(v)) || any(lengths(v) %% 2 != 0)) return(TRUE)
      any(.agentkit_is_small(unlist(lapply(v, function(z) z[c(FALSE, TRUE)]))))
    }, logical(1))
    if (small_group || any(bad)) {
      for (j in seq_along(hp)) withhold(hp[j], bodies[[j]], "missing data pattern frequencies")
    }
  }

  # ---- covariance coverage: all or none ----
  hc <- heads("^ *PROPORTION OF DATA PRESENT")
  if (length(hc)) {
    bodies <- lapply(hc, body_of, also = "^ +PROPORTION OF DATA PRESENT")
    bad <- vapply(seq_along(hc), function(j) {
      b    <- bodies[[j]]
      name <- trimws(sub("^ *PROPORTION OF DATA PRESENT( FOR)?", "", x[hc[j]]))
      size <- size_of(name)
      if (is.na(size)) size <- max(total, 0, na.rm = TRUE)   # e.g. "FOR U"
      if (length(sizes) && !name %in% names(sizes)) size <- min(sizes)
      v <- num(unlist(regmatches(x[b], gregexpr("[0-9]*\\.[0-9]+", x[b]))))
      # The most and fewest cases the rounded share allows.
      any(v < 1 & (1 - v - 0.0005) * size < .agentkit_min_cell) ||
        any(v > 0 & (v - 0.0005) * size < .agentkit_min_cell)
    }, logical(1))
    if (small_group || any(bad)) {
      for (j in seq_along(hc)) withhold(hc[j], bodies[[j]], "covariance coverage")
    }
  }

  # ---- crosstabs: all or none ----
  for (h in heads("^ *CROSSTABS FOR CATEGORICAL VARIABLES")) {
    # The section ends at the next heading, not at a table title such as "U1 AND U2".
    i <- h + 1L
    while (i <= nl && !(grepl("^[A-Z]+ [^0-9]*$", x[i]) &&
                        !grepl("^(\\S+ AND \\S+|Total .*)\\s*$", x[i]))) i <- i + 1L
    b <- if (i > h + 1L) (h + 1L):(i - 1L) else integer(0)
    r <- b[grepl(" Count +[0-9]", x[b])]
    if (!length(r) && !any(grepl("[0-9]", x[b]))) next
    v <- lapply(strsplit(trimws(sub("^.* Count +", "", x[r])), " +"), num)
    n <- unlist(v)
    all_n <- vapply(v[grepl("^Total ", x[r])], function(z) z[length(z)], 0)
    if (small_group || !length(n) || anyNA(n) || is.na(total) || any(.agentkit_is_small(n)) ||
        any(.agentkit_is_small(total - all_n))) withhold(h, b, "crosstabs")
  }

  # ---- latent class counts: all or none ----
  hl <- heads("^ *FINAL CLASS COUNTS AND PROPORTIONS")
  if (length(hl)) {
    bodies <- lapply(hl, body_of, keep = "^(BASED ON|Class Counts and Proportions)")
    bad <- vapply(bodies, function(b) {
      r <- b[grepl("[0-9]", x[b])]
      if (!length(r)) return(FALSE)
      v <- lapply(strsplit(trimws(x[r]), " +"), num)
      n <- vapply(v, function(z) if (length(z) > 2) z[length(z) - 1] else NA_real_, 0)
      anyNA(n) || any(.agentkit_is_small(n))
    }, logical(1))
    if (any(bad)) {
      for (j in seq_along(hl)) {
        # Keep the line under the heading, which says how the classes were counted.
        b     <- bodies[[j]]
        based <- b[grepl("^BASED ON", x[b])]
        withhold(max(hl[j], based), setdiff(b, based), "latent class counts")
      }
    }
  }

  # ---- TECH10 ----
  for (h in heads("^ *TECHNICAL 10 OUTPUT")) withhold(h, body_of(h), "TECH10")

  # ---- share at zero, for count variables ----
  for (h in heads("^ *COUNT PROPORTION OF ZERO")) {
    for (i in body_of(h)) {
      m <- regexpr("[0-9]*\\.[0-9]+", x[i])
      if (m < 0) next
      p <- num(regmatches(x[i], m))
      n <- if (length(sizes)) min(sizes) else total
      if (is.na(n) || (p > 0 && (p - 0.0005) * n < .agentkit_min_cell) ||
          (p < 1 && (1 - p - 0.0005) * n < .agentkit_min_cell)) {
        x[i] <- .agentkit_overwrite(x[i], m, m + attr(m, "match.length") - 1, "suppressed")
        done <- c(done, "share at zero")
      }
    }
  }

  # ---- share at the minimum and maximum, and the number with a value ----
  pct <- "[0-9]+\\.[0-9]+%"
  for (h in heads("^ *UNIVARIATE HIGHER-ORDER MOMENT DESCRIPTIVE STATISTICS")) {
    b <- body_of(h)
    b <- b[grepl(pct, x[b])]
    for (i in b[!(b - 1L) %in% b | seq_along(b) %% 2 == 1]) {
      j  <- i + 1L
      ok <- j %in% b && grepl("^ +[0-9]+\\.[0-9]+ ", x[j])
      mi <- regexpr(pct, x[i]); mj <- if (ok) regexpr(pct, x[j]) else -1L
      n  <- if (ok) num(sub("^ +([0-9.]+) .*$", "\\1", x[j])) else NA_real_
      new <- c("suppressed", "suppressed")
      if (ok && !is.na(n)) {
        p <- num(sub("%", "", c(regmatches(x[i], mi), regmatches(x[j], mj))))
        k <- round(p * n / 100)
        new <- .agentkit_hide_set(k, max(round(n - sum(k)), 0))
      }
      if (!is.na(new[1])) {
        x[i] <- .agentkit_overwrite(x[i], mi, mi + attr(mi, "match.length") - 1, new[1])
      }
      if (ok && !is.na(new[2])) {
        x[j] <- .agentkit_overwrite(x[j], mj, mj + attr(mj, "match.length") - 1, new[2])
      }
      if (any(!is.na(new))) done <- c(done, "share at the minimum and maximum")
      if (ok && !is.na(n) && (small_group || any(.agentkit_is_small(c(total, sizes) - n), na.rm = TRUE))) {
        m <- regexpr("[0-9]+\\.[0-9]+", x[j])
        x[j] <- .agentkit_overwrite(x[j], m, m + attr(m, "match.length") - 1, "suppressed")
        done <- c(done, "number with a value")
      }
    }
  }

  out <- paste0(x, ifelse(cr, "\r", ""), note)[!drop]
  done <- unique(done)
  tail_note <- c("", "AGENTKIT NOTE",
    "  This copy was made with counts under 11 hidden. The original is in <MPLUS>.",
    paste0("  Changed: ", if (length(done)) paste(done, collapse = "; ") else "nothing", "."),
    "  Estimates were not changed. A small count can often be worked out from a",
    "  threshold, a mean, or a probability and the sample size.")
  out <- paste0(paste(c(out, tail_note), collapse = "\n"), "\n")
  out  <- iconv(out, "UTF-8", "ISO-8859-1")
  list(txt = out, done = done)
}

# Copies the .out files from an Mplus run folder in MPLUS back into the project
# at R/MPLUS_OUTPUT/<run_id>/, where agents may read them. Each data location
# in the copy is replaced with its key, such as <MPLUS>; the original in MPLUS
# is not changed. The .inp, .dat, and .h5 files stay outside. Extracted tables
# go to RESULTS/ through save_result(), not here.
#
# Nothing else is taken out unless the project hides counts under 11, as described
# above. In a clustered model Mplus can list cluster IDs, which are participant IDs
# when the cluster is the participant. The setting applies when a copy is made, so
# after changing it, call this again for each earlier run.
mplus_return_out <- function(run_id) {
  run_dir <- data_path("MPLUS", run_id)
  dest    <- here::here("R", "MPLUS_OUTPUT", run_id)
  dir.create(dest, showWarnings = FALSE, recursive = TRUE)
  outs <- list.files(run_dir, pattern = "\\.out$", full.names = TRUE)
  hide <- .agentkit_hide_small()
  for (f in outs) {
    txt <- .agentkit_hide_paths(rawToChar(readBin(f, "raw", file.size(f))))
    if (hide) {
      res <- .agentkit_hide_counts(txt)
      txt <- res$txt
      cat("Counts under 11 hidden in ", basename(f), ": ",
          if (length(res$done)) paste(res$done, collapse = "; ") else "none found",
          ". Estimates are unchanged and can still give a count.\n", sep = "")
    }
    writeBin(charToRaw(txt), file.path(dest, basename(f)))
  }
  invisible(file.path(dest, basename(outs)))
}

if (nzchar(.agentkit_open_session())) {
  cat("Data are not available in ", .agentkit_open_session(), ". Render the report ",
      "with its driver to run code that loads data.\n", sep = "")
} else if (is.null(.agentkit_paths)) {
  cat("No data locations set for project", basename(here::here()),
      "yet; data_path() will stop until the paths file is filled in\n")
} else {
  cat("Data locations loaded for project", basename(here::here()), "\n")
}
