# =============================================================================
# R/<Analysis>/006-Source-extract.R
# Builds the analysis extract: one file in DERIVED that holds the variables this
# analysis needs and nothing else. Every later script reads the extract and
# never reads a source location.
#
#   extract_source(...)  called once, in 007-Extract-data.R, to build the extract
#   read_extract()       called by analysis code, to read it
#
# The extract is <Analysis>_extract.rds, or .dta when a Stata analysis reads it.
# There is one per analysis folder.
#
# What extract_source() does:
#   1. Reads only the variables named in `read`.
#   2. Runs `build`, if given, to merge files, choose rows, or derive variables.
#   3. Replaces each participant ID with a random study ID, unless
#      `keep_source_id` names it.
#   4. Keeps the ID and the variables named in `keep`, and drops the rest.
#   5. Saves the extract and writes RULES_AND_LOGS/EXTRACT__<Analysis>.md, which
#      lists each variable with the reason it is needed. That file holds no data
#      and no path, and agents may read it.
#
# It is cheap to call on every render. It rebuilds only when the extract is
# missing, a source file has changed, or the instructions in
# 007-Extract-data.R have changed, and it says so. It cannot see a change in
# code that `build` calls from elsewhere; use rebuild = TRUE for that.
#
# Study IDs. By default no link to the original IDs is kept, and every rebuild
# assigns new study IDs. With keep_link = TRUE the link is saved in the LINK
# location, which must be apart from the others, and a rebuild reuses it.
#
# Original IDs. An analysis that needs them in the extract, for example to merge
# with a file that arrives later, names them in `keep_source_id` with the reason.
# They then take the place of study IDs. This is never the default.
#
# What this does not do. The extract is still participant data. A few variables
# together, such as age, site, and a rare diagnosis, can identify a person. Agents
# never open it, and it falls under the data use agreement like the source.
#
# Prereq: source 003, 004, and 005 first. `analysis` must be set. Needs haven for
# .dta, .sav, .por, .sas7bdat, and .xpt files.
# =============================================================================

.ex_version <- 1

.ex_stop <- function(...) stop("extract_source(): ", ..., call. = FALSE)

.ex_list <- function(x) paste(x, collapse = ", ")

# Reads the named variables from one source file. The error text of a reader can
# hold the full path, so it is replaced.
.ex_read <- function(label, key, file = NULL, vars, object = NULL) {
  path <- .agentkit_unlock(if (is.null(file)) data_path(key) else data_path(key, file))
  shown <- if (is.null(file)) key else paste0(key, "/", file)
  if (!file.exists(path) || dir.exists(path)) .ex_stop("no such file: ", shown)
  ext <- tolower(tools::file_ext(path))
  if (!ext %in% .dd_formats) .ex_stop("cannot read a .", ext, " file: ", shown)

  by_column <- list(dta = haven::read_dta, sav = haven::read_sav, por = haven::read_por,
                    sas7bdat = haven::read_sas, xpt = haven::read_xpt)
  have <- NULL
  d <- tryCatch({
    if (ext %in% names(by_column)) {
      # Read the names alone, then only the columns wanted.
      have <- names(by_column[[ext]](path, n_max = 0))
      if (all(vars %in% have)) by_column[[ext]](path, col_select = tidyselect::all_of(vars))
    } else {
      # These formats are read whole; the other columns are dropped below.
      o <- .dd_read(path, ext)
      if (is.null(object) && length(o) == 1) o[[1]] else if (!is.null(object)) o[[object]]
    }
  }, error = function(e) .ex_stop("could not read ", shown))
  if (is.null(have)) {
    if (is.null(d) && is.null(object)) {
      .ex_stop(shown, " holds several objects or sheets. Name one with `object`.")
    }
    if (!is.data.frame(d)) .ex_stop(shown, " has no data frame named ", object)
    have <- names(d)
  }
  if (!all(vars %in% have)) {
    .ex_stop(shown, " has no variable named ", .ex_list(setdiff(vars, have)),
             ". Names must match exactly, including case.")
  }
  # A new data frame, so notes and other attributes of the file are left behind.
  as.data.frame(lapply(as.list(d)[vars], identity), optional = TRUE,
                stringsAsFactors = FALSE)
}

# The instructions and the state of each source file, as one short code.
.ex_fingerprint <- function(spec, paths) {
  fi <- file.info(paths, extra_cols = FALSE)
  txt <- c(paste("version", .ex_version),
           unlist(lapply(spec, function(s) deparse(s, control = c("keepNA", "keepInteger", "niceNames")))),
           sprintf("%.0f %s", fi$size, format(fi$mtime, "%Y-%m-%dT%H:%M:%S")))
  f <- tempfile(); on.exit(unlink(f))
  writeLines(txt, f)
  unname(tools::md5sum(f))
}

# Random whole numbers from `from` up. The analysis's own random seed is neither
# used nor changed, so study IDs cannot be worked out from a seed in the code,
# and a rebuild does not alter later random draws.
.ex_random_ids <- function(n, from) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  if (had) old <- get(".Random.seed", envir = globalenv())
  on.exit(if (had) assign(".Random.seed", old, envir = globalenv())
          else suppressWarnings(rm(".Random.seed", envir = globalenv())))
  if (had) rm(".Random.seed", envir = globalenv())
  from - 1L + sample.int(n)
}

.ex_plain <- function(x) {
  if (is.factor(x)) return(as.character(x))
  as.vector(haven::zap_labels(x))
}

# Replaces the values in `x` with study IDs. `link` is an earlier link or NULL.
.ex_recode <- function(x, var, link) {
  x <- .ex_plain(x)
  if (anyNA(x) || (is.character(x) && any(!nzchar(trimws(x))))) {
    .ex_stop("ID variable ", var, " has missing values. Drop or fix those rows in `build`.")
  }
  if (is.null(link)) link <- data.frame(source = x[0], study = integer(0))
  if (nrow(link) && is.character(link$source) != is.character(x)) {
    .ex_stop("ID variable ", var, " has changed between text and number since the ",
             "link was saved, so the link cannot be used.")
  }
  new <- setdiff(unique(x), link$source)
  if (length(new)) {
    link <- rbind(link, data.frame(
      source = new, study = .ex_random_ids(length(new), max(0L, link$study) + 1L)))
  }
  list(values = link$study[match(x, link$source)], link = link)
}

.ex_file <- function(name, ext) paste0(name, "_extract.", ext)

# read       A named list, one element per source file. Each is a list with
#            key    a source key, such as "SOURCE" or "SOURCE_HRS"
#            file   the file name; leave out when the key names a single file
#            vars   the variables to read; may be left out when there is one file
#                   and no `build`, and is then the ID and everything in `keep`
#            object the object or sheet, for a file that holds several
# keep       The variables the analysis needs, grouped by reason. Each name is a
#            reason, as in list("Scale items" = items, "Covariate" = "age").
# id         The participant ID variable. It becomes study_id. To replace more
#            than one, name each: c(study_id = "id", site_sid = "site").
#            NULL when the data hold no ID.
# keep_source_id  The variables in `id` to carry into the extract unchanged, each
#            with a reason: list("Merge with claims data" = "id"). They keep
#            their own names and values and get no study ID. NULL, the default,
#            replaces every ID.
# build      A function that takes the list of data frames in `read` and returns
#            one data frame. Needed when `read` has more than one file.
# keep_link  TRUE saves the link between original and study IDs in LINK.
# format     "rds", or "dta" when a Stata analysis reads the extract.
extract_source <- function(read, keep, id, build = NULL, keep_source_id = NULL,
                           keep_link = FALSE,
                           format = c("rds", "dta"), rebuild = FALSE) {
  format <- match.arg(format)
  name   <- get("analysis", envir = globalenv())

  # ---- check the instructions ----
  if (!is.list(keep) || is.null(names(keep)) || any(!nzchar(trimws(names(keep))))) {
    .ex_stop("`keep` must be a list whose names say why the variables are needed, ",
             "such as list(\"Covariate\" = \"age\").")
  }
  kept <- unlist(keep, use.names = FALSE)
  if (anyDuplicated(kept)) .ex_stop("`keep` repeats ", .ex_list(unique(kept[duplicated(kept)])))
  if (!is.list(read) || is.null(names(read)) || any(!nzchar(names(read))) ||
      !all(vapply(read, is.list, logical(1)))) {
    .ex_stop("`read` must be a named list with one list per source file.")
  }
  if (length(read) > 1 && is.null(build)) {
    .ex_stop("`read` names several files, so `build` must say how to combine them.")
  }
  # IDs carried forward unchanged, and IDs to replace.
  if (length(keep_source_id) && (!is.list(keep_source_id) || is.null(names(keep_source_id)) ||
                                 any(!nzchar(trimws(names(keep_source_id)))))) {
    .ex_stop("`keep_source_id` must be a list whose names say why the original IDs are ",
             "needed, such as list(\"Merge with claims data\" = \"id\").")
  }
  own <- unlist(keep_source_id, use.names = FALSE)
  if (anyDuplicated(own)) .ex_stop("`keep_source_id` repeats ", .ex_list(unique(own[duplicated(own)])))
  if (!all(own %in% id)) {
    .ex_stop("`keep_source_id` names ", .ex_list(setdiff(own, id)), ", which `id` does not name.")
  }
  recode <- id[!id %in% own]
  if (length(recode) && is.null(names(recode))) {
    if (length(recode) > 1) .ex_stop("name each ID variable, as in c(study_id = \"id\", site_sid = \"site\").")
    names(recode) <- "study_id"
  }
  if (keep_link && !length(recode)) {
    .ex_stop("`keep_link` has nothing to link, because no ID is replaced.")
  }
  clash <- intersect(names(recode), own)
  if (length(clash)) .ex_stop("two ID variables would be named ", .ex_list(clash))
  listed <- tolower(.agentkit_id_vars())
  bad <- c(id, names(recode))[!tolower(c(id, names(recode))) %in% listed]
  if (length(bad)) {
    .ex_stop("add ", .ex_list(unique(bad)), " to DATA_DICTIONARY/ID_VARIABLES.txt, so ",
             "save_result() can refuse a table that holds it.")
  }
  bad <- kept[tolower(kept) %in% listed]
  if (length(bad)) {
    .ex_stop("`keep` names the ID variable(s) ", .ex_list(bad), ". Name them in `id`, ",
             "which replaces them with study IDs. To carry the original IDs forward, ",
             "also name them in `keep_source_id`.")
  }
  for (i in seq_along(read)) {
    if (!.agentkit_is_source_key(toupper(read[[i]]$key))) {
      .ex_stop("`", names(read)[i], "` must be read from a source key.")
    }
    if (is.null(read[[i]]$vars)) {
      if (!is.null(build)) .ex_stop("`", names(read)[i], "` needs `vars`, because `build` is used.")
      read[[i]]$vars <- unname(c(id, kept))
    }
  }

  # ---- is the extract up to date? ----
  out_file <- data_path("DERIVED", .ex_file(name, format))
  fp_file  <- data_path("WORK", paste0(name, "_extract.fingerprint"))
  record   <- here::here("RULES_AND_LOGS", paste0("EXTRACT__", name, ".md"))
  paths <- vapply(read, function(r) .agentkit_unlock(
    if (is.null(r$file)) data_path(r$key) else data_path(r$key, r$file)), "")
  fp <- .ex_fingerprint(list(read, keep, id, build, keep_source_id, keep_link, format), paths)
  if (!rebuild && file.exists(out_file) && file.exists(record) && file.exists(fp_file) &&
      identical(readLines(fp_file, warn = FALSE), fp)) {
    cat("Extract: up to date\n")
    return(invisible(FALSE))
  }

  # ---- build it ----
  parts <- Map(function(label, r) .ex_read(label, r$key, r$file, r$vars, r$object),
               names(read), read)
  d <- if (is.null(build)) parts[[1]] else build(parts)
  if (!is.data.frame(d)) .ex_stop("`build` must return one data frame.")
  if (!nrow(d)) .ex_stop("the extract would have no rows.")
  gone <- setdiff(c(id, kept), names(d))
  if (length(gone)) .ex_stop("`build` returned no variable named ", .ex_list(gone))

  link_file <- NULL
  links <- list()
  if (keep_link) {
    link_file <- .agentkit_unlock(data_path("LINK", paste0(name, "_link.rds")))
    if (file.exists(link_file)) links <- readRDS(link_file)
  }
  out <- list()
  for (new in names(recode)) {
    r <- .ex_recode(d[[recode[[new]]]], recode[[new]], links[[new]])
    out[[new]]   <- r$values
    links[[new]] <- r$link
  }
  out <- as.data.frame(c(out, as.list(d)[c(own, kept)]), optional = TRUE, stringsAsFactors = FALSE)
  # Sorted by study ID, so row order does not match the source file.
  if (length(recode)) out <- out[order(out[[names(recode)[1]]]), , drop = FALSE]
  rownames(out) <- NULL

  # Write beside the final name, then swap, so a failed write leaves the old file.
  # The link is saved first: an extract must not exist without its link.
  put <- function(x, f, writer) {
    tmp <- paste0(f, ".tmp")
    on.exit(unlink(tmp))
    ok <- tryCatch({ writer(x, tmp); file.rename(tmp, f) }, error = function(e) FALSE)
    if (!isTRUE(ok)) .ex_stop("could not write ", basename(f))
  }
  if (!is.null(link_file)) put(links, link_file, saveRDS)
  put(out, out_file, if (format == "rds") saveRDS else haven::write_dta)
  other <- data_path("DERIVED", .ex_file(name, setdiff(c("rds", "dta"), format)))
  if (file.exists(other)) {
    cat("Extract: an older", basename(other), "is still in DERIVED. Delete it by hand.\n")
  }

  # ---- point out variables that often identify people ----
  type  <- vapply(out[kept], .dd_type, "")
  text  <- kept[type == "text" | vapply(out[kept], .dd_is_level_text, logical(1))]
  dates <- kept[type == "date"]
  if (length(text))  cat("Extract: check that no text identifies a person in", .ex_list(text), "\n")
  if (length(dates)) cat("Extract: exact dates are kept in", paste0(.ex_list(dates), "."),
                         "Would an age or a time interval do?\n")

  # ---- record what was kept and why ----
  n <- function(x) .dd_suppress(x)
  used <- unique(unlist(lapply(read, `[[`, "vars")))
  writeLines(c(
    sprintf("# Extract for the %s analysis", name), "",
    "Generated by 006-Source-extract.R from 007-Extract-data.R. Do not edit; it is",
    "rewritten when the extract is rebuilt. It holds no data and no data location.", "",
    sprintf("- File: `%s`, in `DERIVED`", basename(out_file)),
    sprintf("- Built: %s", format(Sys.Date())),
    sprintf("- Rows: %s", n(nrow(out))),
    if (length(recode)) sprintf("- `%s` replaces `%s`: %s distinct values", names(recode), recode,
                                vapply(names(recode), function(v) n(length(unique(out[[v]]))), "")),
    if (length(own)) sprintf("- **Original ID kept:** `%s`: %s distinct values. Reason: %s", own,
                             vapply(own, function(v) n(length(unique(out[[v]]))), ""),
                             rep(names(keep_source_id), lengths(keep_source_id))),
    if (!length(id)) "- No ID variable",
    if (length(recode)) sprintf("- Link to the original IDs: %s",
                            if (keep_link) "kept, in `LINK`" else "not kept"),
    "", "## Variables kept", "", "| Variable | Why it is needed |", "|---|---|",
    sprintf("| `%s` | %s |", kept, rep(names(keep), lengths(keep))),
    "", "## Source files read", "", "| File | Variables read |", "|---|---|",
    vapply(read, function(r) sprintf("| `%s` | %s |",
      if (is.null(r$file)) r$key else paste0(r$key, "/", r$file),
      paste0("`", r$vars, "`", collapse = ", ")), ""),
    "", sprintf("Read but not kept: %s.", {
      z <- setdiff(used, c(own, kept))
      if (length(z)) paste0("`", z, "`", collapse = ", ") else "none"
    })), record)
  writeLines(fp, fp_file)
  cat("Extract: wrote", basename(out_file), "to DERIVED and", basename(record),
      "to RULES_AND_LOGS\n")
  if (length(own)) cat("Extract: original IDs are kept in", .ex_list(own), "\n")
  if (length(recode) && !keep_link) cat("Extract: study IDs are new and differ from any earlier build\n")

  # Describe the new extract now, so agents do not wait for the next render.
  update_data_dictionary()
  invisible(TRUE)
}

# Returns this analysis's extract as a data frame.
read_extract <- function() {
  name <- get("analysis", envir = globalenv())
  f <- data_path("DERIVED", .ex_file(name, c("rds", "dta")))
  f <- f[file.exists(f)]
  if (!length(f)) {
    stop("No extract for this analysis yet. Fill in and run 007-Extract-data.R.", call. = FALSE)
  }
  if (length(f) > 1) {
    stop("DERIVED holds both an .rds and a .dta extract for this analysis. ",
         "Delete the older one by hand.", call. = FALSE)
  }
  if (endsWith(f, ".rds")) readRDS(f) else as.data.frame(haven::read_dta(f))
}
