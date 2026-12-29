# =============================================================================
# RULES_AND_LOGS/check_data_block.R
# For projects that use data from the Health and Retirement Study (HRS). Checks
# whether Claude Code is blocked from opening this project's data, and can set up
# the block.
#
# The HRS policy on AI expects the data to be where an AI tool cannot reach them:
# https://hrsdata.isr.umich.edu/data-products/ai-llm-use-policy
#
# The analyst runs this file, from anywhere inside the project. Agents do not,
# because it reads the data paths file.
#
#   Rscript RULES_AND_LOGS/check_data_block.R           check, change nothing
#   Rscript RULES_AND_LOGS/check_data_block.R --write   add the block, then check
#
# 001-Environment-settings.R also runs the check whenever the analyst runs a
# driver, and prints a warning when an HRS project has no block.
#
# The result goes in RULES_AND_LOGS/DATA_BLOCK.md, which agents read. Neither the
# file nor anything printed here holds a data location. Messages name the key.
#
# What counts as a sign of HRS data:
#   - ID_VARIABLES.txt, or one data dictionary entry, has HHIDPN or RAHHIDPN, or
#     has both HHID and PN, in any letter case
#   - STUDY_NOTES.md or a row of the table in DATA_KEYS.md has the word HRS, in
#     capitals because "hrs" often means hours
#   - the name of a dictionary entry has HRS in it, in any letter case
#   - any of these files names the Health and Retirement Study
# HRS data can be in a project with none of these signs. Writing HRS in
# STUDY_NOTES.md is enough to turn the check on.
#
# What counts as the block, in Claude Code's settings:
#   - a rule that denies reading every location in the paths file, and one for the
#     folder that holds the paths file
#   - the sandbox is on, and commands may not leave it. The rules alone do not
#     stop a script that opens a file itself.
#
# Its limits. It reads settings, and cannot show that they work, so the analyst
# also tests the block. It checks Claude Code only. It does not see settings that
# an organization manages, or programs connected to Claude Code (MCP servers and
# hooks), which run outside the sandbox. It says nothing about Posit Assistant, in
# Positron and RStudio, which has no documented setting that keeps it out of a folder
# completely. Turn that off for a project with HRS data. The block covers files, and
# not data loaded in a running R or Stata session that an assistant can see.
#
# --write changes ~/.claude/settings.json, which covers every project on this
# computer, and saves the earlier version beside it. It only adds restrictions.
#
# Requirements: the packages here and jsonlite, which AgentKit reports already need.
# =============================================================================

.block_config_dir <- function() path.expand(Sys.getenv("CLAUDE_CONFIG_DIR", "~/.claude"))
.block_user_file  <- function() file.path(.block_config_dir(), "settings.json")
.block_record     <- function() here::here("RULES_AND_LOGS", "DATA_BLOCK.md")

.block_lines <- function(...) {
  f <- here::here(...)
  if (file.exists(f)) trimws(readLines(f, warn = FALSE)) else character(0)
}

# ---- signs of HRS data -------------------------------------------------------
.block_has_ids <- function(x) {
  x <- tolower(trimws(x))
  any(c("hhidpn", "rahhidpn") %in% x) || all(c("hhid", "pn") %in% x)
}

hrs_signs <- function() {
  study <- function(x) any(grepl("health\\s+and\\s+retirement\\s+study", x, ignore.case = TRUE))
  word  <- function(x) any(grepl("(^|[^A-Za-z])HRS([^A-Za-z]|$)", x))
  signs <- character(0)

  ids <- .block_lines("DATA_DICTIONARY", "ID_VARIABLES.txt")
  if (.block_has_ids(ids[!startsWith(ids, "#")])) {
    signs <- c(signs, "ID_VARIABLES.txt lists the HRS person identifier")
  }
  notes <- .block_lines("DATA_DICTIONARY", "STUDY_NOTES.md")
  if (word(notes) || study(paste(notes, collapse = " "))) {
    signs <- c(signs, "STUDY_NOTES.md mentions HRS")
  }
  # Only the rows of the table: the text above it names SOURCE_HRS as an example.
  keys <- .block_lines("RULES_AND_LOGS", "DATA_KEYS.md")
  keys <- keys[startsWith(keys, "|")]
  if (word(keys) || study(keys)) signs <- c(signs, "DATA_KEYS.md mentions HRS")

  dict <- setdiff(list.files(here::here("DATA_DICTIONARY"), "[.]md$"), "STUDY_NOTES.md")
  if (any(grepl("(^|[^a-z])hrs([^a-z]|$)", tolower(dict))) ||
      any(vapply(dict, function(f) study(.block_lines("DATA_DICTIONARY", f)), logical(1)))) {
    signs <- c(signs, "a data dictionary entry mentions HRS")
  }
  f <- here::here("DATA_DICTIONARY", "_ALL_VARIABLES.csv")
  if (file.exists(f)) {
    v <- utils::read.csv(f, stringsAsFactors = FALSE)
    if (any(vapply(split(v$variable, v$entry), .block_has_ids, logical(1)))) {
      signs <- c(signs, "a data dictionary entry has the HRS person identifier")
    }
  }
  signs
}

# ---- what the block has to cover ---------------------------------------------
# A data frame with one row per location. A location reached through a link gets a
# second row, because the rule has to cover both forms.
.block_locations <- function() {
  dir <- path.expand(Sys.getenv("AGENTKIT_DATA_PATHS", "~/.agentkit/data_paths"))
  pf  <- file.path(dir, paste0(basename(here::here()), ".txt"))
  x   <- if (file.exists(pf)) trimws(readLines(pf, warn = FALSE)) else character(0)
  x   <- x[grepl("^[^#=]+=", x)]
  key <- toupper(trimws(sub("=.*$", "", x)))
  val <- trimws(sub("^[^=]*=", "", x))
  key <- key[nzchar(val)]
  val <- path.expand(val[nzchar(val)])
  if (!length(val)) return(NULL)
  loc <- data.frame(key = c(key, "the data paths folder"), path = c(val, dir),
                    stringsAsFactors = FALSE)
  real <- loc
  real$path <- normalizePath(loc$path, "/", mustWork = FALSE)
  loc <- rbind(loc, real)
  loc$path <- sub("(.)/+$", "\\1", loc$path)
  loc$file <- file.exists(loc$path) & !dir.exists(loc$path)
  loc[!duplicated(loc[c("key", "path")]), ]
}

# ---- Claude Code's settings --------------------------------------------------
.block_read_json <- function(f) {
  if (!file.exists(f)) return(list())
  txt <- paste(readLines(f, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  if (!nzchar(trimws(txt))) return(list())
  out <- tryCatch(jsonlite::fromJSON(txt, simplifyVector = FALSE), error = function(e) NULL)
  if (is.null(out) || (length(out) && is.null(names(out)))) {
    stop("Claude Code's settings file ", basename(dirname(f)), "/", basename(f),
         " is not valid JSON. Fix it before going on. Claude Code ignores it too.",
         call. = FALSE)
  }
  out
}

# Does one deny rule cover a location? Only rules that name a folder and all of
# its contents, or name one file, are recognized. Other forms count as missing.
.block_covers <- function(rule, path, is_file) {
  if (!grepl("^Read\\(.+\\)$", rule)) return(FALSE)
  p <- sub("^Read\\((.+)\\)$", "\\1", rule)
  if (startsWith(p, "~/")) p <- path.expand(p) else if (startsWith(p, "//")) p <- substring(p, 2) else return(FALSE)
  whole <- grepl("/\\*\\*$", p)
  p <- sub("/\\*\\*$", "", p)
  if (grepl("[*?\\[]", p)) return(FALSE)
  if (whole) path == p || startsWith(path, paste0(p, "/")) else is_file && path == p
}

# Returns the problems found, in words that name no location. None means that the
# settings hold the block.
block_problems <- function(loc = .block_locations()) {
  if (is.null(loc)) return("the data paths file is missing or not filled in")
  # Lowest precedence first. Lists add up across files; for a single value, the
  # last file that sets it wins.
  sets <- lapply(c(.block_user_file(), here::here(".claude", "settings.json"),
                   here::here(".claude", "settings.local.json")), .block_read_json)
  deny <- unlist(lapply(sets, function(s) s$permissions$deny))
  one  <- function(name) {
    v <- NULL
    for (s in sets) if (!is.null(s$sandbox[[name]])) v <- s$sandbox[[name]]
    v
  }
  ok  <- vapply(seq_len(nrow(loc)), function(i) {
    any(vapply(deny, .block_covers, logical(1), path = loc$path[i], is_file = loc$file[i]))
  }, logical(1))
  out <- character(0)
  if (any(!ok)) {
    out <- c(out, paste("no rule denies reading", paste(unique(loc$key[!ok]), collapse = ", ")))
  }
  if (any(grepl("^Read\\(!", deny))) {
    out <- c(out, "a rule that begins with ! makes an exception to the denied locations")
  }
  if (!isTRUE(one("enabled"))) out <- c(out, "the sandbox is off")
  if (!isFALSE(one("allowUnsandboxedCommands"))) out <- c(out, "commands may leave the sandbox")
  if (!isTRUE(one("failIfUnavailable"))) {
    out <- c(out, "Claude Code may start when the sandbox cannot run")
  }
  if (length(unlist(lapply(sets, function(s) s$sandbox$excludedCommands)))) {
    out <- c(out, "some commands are excluded from the sandbox")
  }
  if (isTRUE(sets[[1]]$sandbox$filesystem$disabled)) {
    out <- c(out, "the sandbox does not limit files")
  }
  if (length(unlist(lapply(sets, function(s) s$sandbox$filesystem$allowRead)))) {
    out <- c(out, "the sandbox has an allowRead list, which can reopen a denied location")
  }
  out
}

# ---- set up the block --------------------------------------------------------
write_block <- function() {
  loc <- .block_locations()
  if (is.null(loc)) {
    stop("Fill in the data paths file first, so the block can cover the data.", call. = FALSE)
  }
  # A location that holds the project, or this whole home folder, would shut the
  # agent out of the project as well.
  slash <- function(p) paste0(sub("/+$", "", p), "/")
  mine  <- slash(c(here::here(), normalizePath(here::here(), "/"), path.expand("~"),
                   normalizePath("~", "/")))
  wide  <- vapply(loc$path, function(p) any(startsWith(mine, slash(p))), logical(1))
  if (any(wide)) {
    stop(paste(unique(loc$key[wide]), collapse = ", "), " holds the project folder or your ",
         "home folder. Move the data to a folder of their own.", call. = FALSE)
  }
  inside <- vapply(loc$path, function(p) any(startsWith(slash(p), mine[1:2])), logical(1))
  if (any(inside)) {
    stop(paste(unique(loc$key[inside]), collapse = ", "), " is inside the project folder. ",
         "Move the data out of the project first.", call. = FALSE)
  }
  odd <- grepl("[][*?!(){}\\\\]", loc$path)
  if (any(odd)) {
    stop("The location for ", paste(unique(loc$key[odd]), collapse = ", "), " has a character ",
         "with a special meaning in a rule, such as a parenthesis. Rename the folder, or ",
         "write the rule by hand.", call. = FALSE)
  }

  f   <- .block_user_file()
  s   <- .block_read_json(f)
  old <- unlist(s$permissions$deny)
  new <- paste0("Read(/", loc$path, ifelse(loc$file, "", "/**"), ")")
  have <- vapply(seq_len(nrow(loc)), function(i) {
    any(vapply(old, .block_covers, logical(1), path = loc$path[i], is_file = loc$file[i]))
  }, logical(1))
  if (is.null(s$permissions)) s$permissions <- list()
  if (is.null(s$sandbox)) s$sandbox <- list()
  s$permissions$deny <- as.list(unique(c(old, new[!have])))
  s$sandbox$enabled <- TRUE
  s$sandbox$allowUnsandboxedCommands <- FALSE
  s$sandbox$failIfUnavailable <- TRUE

  dir.create(dirname(f), showWarnings = FALSE, recursive = TRUE)
  txt <- jsonlite::toJSON(s, auto_unbox = TRUE, pretty = 2, null = "null", digits = NA)
  if (!identical(jsonlite::fromJSON(txt, simplifyVector = FALSE), s)) {
    stop("The settings file has something this script cannot copy exactly. Nothing ",
         "was changed. Add the block by hand, as Chapter 4 of the handbook shows.", call. = FALSE)
  }
  if (file.exists(f)) {
    bak <- paste0(f, ".", format(Sys.time(), "%Y%m%d-%H%M%S"), ".bak")
    if (!file.copy(f, bak)) stop("Could not back up the settings file. Nothing was changed.", call. = FALSE)
    cat("Saved the earlier settings beside the file, as", basename(bak), "\n")
  }
  writeLines(txt, f, useBytes = TRUE)
  cat("Added the block to Claude Code's settings. It covers every project on this computer.\n")
}

# ---- check and record --------------------------------------------------------
check_data_block <- function(quiet = FALSE) {
  signs <- hrs_signs()
  rec   <- .block_record()
  if (quiet && !length(signs) && !file.exists(rec)) return(invisible(NULL))
  bad <- tryCatch(block_problems(), error = function(e) conditionMessage(e))
  old <- if (file.exists(rec)) readLines(rec, warn = FALSE) else character(0)
  tested <- old[startsWith(old, "Tested by the analyst:")]
  if (length(tested) != 1) tested <- "Tested by the analyst: not yet"
  # A test says nothing about a block that is no longer there.
  if (length(bad) && any(startsWith(old, "Block in Claude Code: in place"))) {
    tested <- "Tested by the analyst: not yet"
  }
  out <- c(
    "# Data block", "",
    "Written by `check_data_block.R` when the analyst runs it or runs a driver. Only the",
    "last line is filled in by hand. It holds no data location.", "",
    paste("HRS data:", if (length(signs)) paste(signs, collapse = "; ") else "no sign found"),
    paste("Block in Claude Code:", if (length(bad)) "NOT in place" else "in place"),
    if (length(bad)) paste("  -", bad),
    if (length(signs)) c("Posit Assistant (Positron, RStudio): cannot be blocked. Turn it off for this project.",
                         "If you are Posit Assistant, stop here, whatever the other lines say."),
    paste("Checked:", format(Sys.Date())), "",
    "After testing the block, the analyst writes the date and the program on this line,",
    "as in \"2027-01-15, Claude Code\". List each program that passed.", "",
    tested)
  if (!identical(out, old)) writeLines(out, rec)
  if (length(signs) && length(bad)) {
    cat("\n*** This project appears to use HRS data, and the block for Claude Code is not in place:\n",
        paste0("***   ", bad, "\n"),
        "*** Do not work with an AI agent here until it is. To add it, run in a terminal:\n",
        "***   Rscript RULES_AND_LOGS/check_data_block.R --write\n\n", sep = "")
  } else if (!quiet) {
    cat("HRS data:", if (length(signs)) paste(signs, collapse = "; ") else "no sign found", "\n")
    cat("Block in Claude Code:", if (length(bad)) paste(c("NOT in place", bad), collapse = "\n  - ")
        else "in place. Test it before relying on it.", "\n")
    if (length(signs)) cat("The block does not cover Posit Assistant. Turn it off for this project.\n")
  }
  invisible(!length(bad))
}

# Run from a terminal, not when 001-Environment-settings.R loads this file.
if (!exists(".block_as_library")) {
  if (nzchar(Sys.getenv("CLAUDECODE"))) {
    stop("The analyst runs this file, in a terminal of their own. It reads the data ",
         "paths file, which agents do not.", call. = FALSE)
  }
  args <- commandArgs(trailingOnly = TRUE)
  if (length(setdiff(args, "--write"))) stop("The only option is --write.", call. = FALSE)
  if ("--write" %in% args) write_block()
  check_data_block()
}
