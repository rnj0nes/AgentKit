# =============================================================================
# R/<Analysis>/004-Save-result.R
# save_result() and save_estimates() are the only way code writes to RESULTS/.
# RESULTS/ sits inside the project, where agents read it, so it must hold
# aggregate results only.
#
#   save_estimates(fit, name)  takes a fitted model and saves its estimates
#   save_result(x, name)       takes any other table of results
#
# save_result() writes these kinds of object:
#   - a data frame or matrix, written as <name>.csv
#   - a named vector of values, written as <name>.csv
#   - a list of the above, written as <name>.txt (printed) and <name>.rds
# Pass rds = TRUE to also keep an .rds copy of a data frame, matrix, or vector.
#
# It refuses two things:
#   - Fitted model objects, and anything else that is not a data frame,
#     matrix, vector, or list of those. Many model objects (lm, glm, lavaan,
#     MplusAutomation output) carry a copy of the data. Use
#     save_estimates(fit, name) instead.
#   - Any table with a column named in DATA_DICTIONARY/ID_VARIABLES.txt.
#     Results never identify participants.
#
# When ID_VARIABLES.txt lists nothing, the ID check has nothing to match.
# save_result() then warns and still saves the table. Write the single word
# NONE in that file when the data hold no ID variable, and the warning stops.
#
# The checks catch mistakes. They do not prove a table holds no participant
# data, so a table of one row per participant is still wrong here even
# without an ID column. There is no check on the number of rows.
#
# save_estimates() pulls three tables out of a fitted model and never saves the
# model itself:
#   <name>_estimates.csv  estimates, standard errors, confidence limits
#   <name>_fit.csv        one row of fit statistics
#   <name>_vcov.csv       covariance matrix of the estimates
# It accepts only the model types in .agentkit_fit_types and stops on any
# other, because some tidiers return a row per participant (prcomp is one).
# Before adding a type, check what tidy(), glance(), and vcov() return for it.
# For mixed models it saves fixed effects and variance components, never the
# random effect of a person or cluster. For Cox models it saves coefficients
# and fit statistics, never a baseline hazard or a survival curve, which have a
# row per event time. It never calls augment(), predict(), or residuals().
#
# Its limits: a coefficient is named after its variable and factor level, so a
# factor whose levels identify people puts them in the table. save_estimates()
# stops when a predictor is listed in ID_VARIABLES.txt, and cannot tell
# otherwise.
#
# Fits of any other kind, such as Bayesian fits and posterior draws, are saved
# outside the project with saveRDS(fit, data_path("WORK", "<file>.rds")).
#
# Prereq: source 000-Libraries.R first. save_estimates() needs broom, and
# broom.mixed for mixed models.
# =============================================================================

.agentkit_id_vars <- function() {
  f <- here::here("DATA_DICTIONARY", "ID_VARIABLES.txt")
  if (!file.exists(f)) {
    stop("DATA_DICTIONARY/ID_VARIABLES.txt is missing. Create it with one ",
         "participant ID variable name per line, so save_result() can check ",
         "results for them.", call. = FALSE)
  }
  ids <- trimws(readLines(f, warn = FALSE))
  ids <- ids[nzchar(ids) & !startsWith(ids, "#")]
  # NONE is a declaration that the data hold no ID variable, not a name.
  # study_id, which extract_source() creates, always counts as an ID variable.
  out <- union(ids[toupper(ids) != "NONE"], "study_id")
  attr(out, "declared") <- length(ids) > 0
  out
}

.agentkit_allowed <- function(x) {
  if (is.data.frame(x)) return(TRUE)
  if (is.matrix(x) && is.atomic(x)) return(TRUE)
  if (is.atomic(x) && is.null(dim(x))) {
    # Plain atomic vectors and factors. Classed vectors such as Date pass too.
    return(TRUE)
  }
  if (is.list(x) && identical(class(x), "list")) {
    return(all(vapply(x, .agentkit_allowed, logical(1))))
  }
  FALSE
}

.agentkit_id_hits <- function(x, ids) {
  ids_l <- tolower(ids)
  hits  <- character(0)
  if (is.data.frame(x) || is.matrix(x)) {
    hits <- colnames(x)[tolower(colnames(x)) %in% ids_l]
  } else if (is.list(x)) {
    for (el in x) hits <- c(hits, .agentkit_id_hits(el, ids))
  } else if (!is.null(names(x))) {
    hits <- names(x)[tolower(names(x)) %in% ids_l]
  }
  unique(hits)
}

.agentkit_bad_class <- function(x) {
  if (is.list(x) && identical(class(x), "list")) {
    for (el in x) if (!.agentkit_allowed(el)) return(.agentkit_bad_class(el))
  }
  paste(class(x), collapse = "/")
}

.agentkit_check_name <- function(name, caller) {
  if (!is.character(name) || length(name) != 1 ||
      !grepl("^[A-Za-z0-9][A-Za-z0-9._-]*$", name) || grepl("\\.(csv|rds|txt)$", name)) {
    stop(caller, "(): name must be a plain file stub such as ",
         "'Analysis1_or_table', with no folder and no extension.", call. = FALSE)
  }
}

# Returns the declared ID variables, and warns when none are declared.
.agentkit_ids_or_warn <- function(name, caller) {
  ids <- .agentkit_id_vars()
  if (!isTRUE(attr(ids, "declared"))) {
    warning(caller, "(): DATA_DICTIONARY/ID_VARIABLES.txt lists nothing, so '",
            name, "' was not checked for participant IDs. List each ID variable ",
            "on its own line, or write NONE if the data hold no ID variable.",
            call. = FALSE, immediate. = TRUE)
  }
  ids
}

save_result <- function(x, name, rds = FALSE) {
  .agentkit_check_name(name, "save_result")
  if (!.agentkit_allowed(x)) {
    stop("save_result(): refused an object of class '",
         .agentkit_bad_class(x), "'. Model objects can carry a copy ",
         "of the data. For a fitted model, use save_estimates(fit, name).",
         call. = FALSE)
  }
  ids  <- .agentkit_ids_or_warn(name, "save_result")
  hits <- .agentkit_id_hits(x, ids)
  if (length(hits)) {
    stop("save_result(): refused '", name, "' because it holds the ",
         "participant ID variable(s) ", paste(hits, collapse = ", "),
         ". Results must not identify participants.", call. = FALSE)
  }
  .agentkit_write(x, name, rds)
}

# Writes to RESULTS/ without checks. Call save_result() or save_estimates().
.agentkit_write <- function(x, name, rds = FALSE) {
  dir <- here::here("RESULTS")
  dir.create(dir, showWarnings = FALSE)
  written <- character(0)

  if (is.data.frame(x) || is.matrix(x) || is.atomic(x)) {
    tab <- if (is.atomic(x) && is.null(dim(x))) {
      data.frame(name = if (is.null(names(x))) seq_along(x) else names(x),
                 value = unname(x), stringsAsFactors = FALSE)
    } else {
      as.data.frame(x, stringsAsFactors = FALSE)
    }
    f <- file.path(dir, paste0(name, ".csv"))
    utils::write.csv(tab, f, row.names = is.matrix(x) && !is.null(rownames(x)))
    written <- f
    if (rds) {
      f2 <- file.path(dir, paste0(name, ".rds"))
      saveRDS(x, f2)
      written <- c(written, f2)
    }
  } else {
    f  <- file.path(dir, paste0(name, ".txt"))
    f2 <- file.path(dir, paste0(name, ".rds"))
    writeLines(utils::capture.output(print(x)), f)
    saveRDS(x, f2)
    written <- c(f, f2)
  }
  cat("Saved", paste(basename(written), collapse = ", "), "to RESULTS/\n")
  invisible(written)
}

# ---- save_estimates() --------------------------------------------------------
# Supported model types, matched on the first class only. A type built on one of
# these, such as gam on glm, has its own tidier and is refused until checked.
.agentkit_fit_types <- c(
  lm              = "broom",        # lm()
  glm             = "broom",        # glm()
  negbin          = "broom",        # MASS::glm.nb()
  coxph           = "broom",        # survival::coxph(), without frailty terms
  lavaan          = "broom",        # cfa(), sem(), growth(), lavaan()
  lmerMod         = "broom.mixed",  # lme4::lmer()
  lmerModLmerTest = "broom.mixed",  # lmerTest::lmer()
  glmerMod        = "broom.mixed"   # lme4::glmer(), lme4::glmer.nb()
)

# Names of the variables whose coefficients would appear in the tables.
# Grouping variables of random effects, clusters, and strata have none.
.agentkit_model_vars <- function(fit, type) {
  if (type == "lavaan") return(unique(unlist(lavaan::lavNames(fit, "ov"))))
  labs <- attr(stats::terms(fit), "term.labels")
  labs <- labs[!grepl("^(survival::)?(cluster|strata)\\(", labs)]
  unique(unlist(lapply(labs, function(l) all.vars(str2lang(l)))))
}

save_estimates <- function(fit, name, conf.int = TRUE) {
  .agentkit_check_name(name, "save_estimates")
  type <- class(fit)[1]
  if (!type %in% names(.agentkit_fit_types)) {
    stop("save_estimates(): model type '", type, "' is not supported. ",
         "Supported types: ", paste(names(.agentkit_fit_types), collapse = ", "),
         ". Keep the fit outside the project with ",
         "saveRDS(fit, data_path(\"WORK\", \"<file>.rds\")), and save a summary ",
         "table that holds no participant-level values with save_result().",
         call. = FALSE)
  }
  pkg <- .agentkit_fit_types[[type]]
  for (p in unique(c("broom", pkg))) {
    if (!requireNamespace(p, quietly = TRUE)) {
      stop("save_estimates(): package ", p, " is needed for a model of type '",
           type, "'. Run install.packages(\"", p, "\").", call. = FALSE)
    }
  }

  ids  <- .agentkit_ids_or_warn(name, "save_estimates")
  vars <- .agentkit_model_vars(fit, type)
  hits <- vars[tolower(vars) %in% tolower(ids)]
  if (length(hits)) {
    stop("save_estimates(): refused '", name, "' because the participant ID ",
         "variable(s) ", paste(hits, collapse = ", "), " would appear in the ",
         "estimates. Results must not identify participants.", call. = FALSE)
  }

  # Build all three tables before writing any, so an error leaves no partial set.
  est <- if (pkg == "broom.mixed") {
    # Never "ran_vals" or "ran_coefs", which hold a row per person or cluster.
    broom.mixed::tidy(fit, effects = c("fixed", "ran_pars"), conf.int = conf.int)
  } else {
    broom::tidy(fit, conf.int = conf.int)
  }
  gof <- if (pkg == "broom.mixed") broom.mixed::glance(fit) else broom::glance(fit)
  # stats::vcov() does not find the lavaan method.
  v   <- if (type == "lavaan") lavaan::lavInspect(fit, "vcov") else stats::vcov(fit)
  v   <- as.matrix(v)
  v   <- matrix(as.numeric(v), nrow(v), dimnames = dimnames(v))

  written <- c(
    .agentkit_write(as.data.frame(est), paste0(name, "_estimates")),
    .agentkit_write(as.data.frame(gof), paste0(name, "_fit")),
    .agentkit_write(v, paste0(name, "_vcov"))
  )
  invisible(written)
}
