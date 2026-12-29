# =============================================================================
# R/Bifactor/030-Fit-mplus.R
# Fits the final model again in Mplus.
#
# Mplus reads its data from a text file (.dat) with one row per person. That
# file is participant data, so the run folder is in the MPLUS location, outside
# the project. mplus_return_out() then copies only the .out file into the
# project and replaces each data location in it with its key.
#
# Requirements: the Mplus program and the MplusAutomation package. The full
# example needs both, although AgentKit itself does not. Without Mplus, or with
# the environment variable SKIP_MPLUS=1, this script writes nothing and sets
# has_mplus to FALSE, and the report leaves out the Mplus results.
# Item names have 8 characters or fewer, the most Mplus shows, so they are not
# renamed to u1, u2, ... as Mplus_Rules.md section 2 does for longer names.
# Prereq: 010-Prepare-data.R
# =============================================================================

run_id   <- analysis
run_stub <- "verbagg_bifactor"

has_mplus <- Sys.getenv("SKIP_MPLUS") != "1" &&
  (nzchar(Sys.which("mplus")) || dir.exists("/Applications/Mplus"))

if (has_mplus) {
  if (!requireNamespace("MplusAutomation", quietly = TRUE)) {
    stop("Mplus is installed, but the MplusAutomation package is not. Run ",
         "install.packages(\"MplusAutomation\"), or set SKIP_MPLUS=1.", call. = FALSE)
  }
  stopifnot(nchar(items) <= 8)

  run_dir  <- data_path("MPLUS", run_id)
  dir.create(run_dir, showWarnings = FALSE, recursive = TRUE)
  inp_file <- file.path(run_dir, paste0(run_stub, ".inp"))
  dat_file <- file.path(run_dir, paste0(run_stub, ".dat"))
  out_file <- file.path(run_dir, paste0(run_stub, ".out"))
  if (file.exists(out_file)) file.remove(out_file)   # so an old run cannot pass as new

  # The asterisk frees the first loading. Factor variances are fixed at 1.
  mplus_by <- function(factor, vars) {
    body <- strwrap(paste0(vars[1], "* ", paste(vars[-1], collapse = " "), ";"), 70)
    paste0(factor, " BY ", paste(body, collapse = "\n    "))
  }
  name_list <- function(label, vars) {
    paste0(label, " =\n    ",
           paste(strwrap(paste0(paste(vars, collapse = " "), ";"), 70), collapse = "\n    "))
  }

  mplus_model <- MplusAutomation::mplusObject(
    TITLE    = "VerbAgg: general factor plus curse and shout factors;",
    VARIABLE = name_list("CATEGORICAL", items),
    ANALYSIS = "ESTIMATOR = WLSMV;",
    MODEL    = paste(
      mplus_by("general", items),
      mplus_by("curse", items_by_behavior$curse),
      mplus_by("shout", items_by_behavior$shout),
      "general@1 curse@1 shout@1;",
      "general WITH curse@0 shout@0;",
      "curse WITH shout@0;",
      sep = "\n"
    ),
    OUTPUT    = "STDYX;",
    usevariables = items,       # id, anger, and gender are not written
    rdata        = verbagg
  )

  MplusAutomation::mplusModeler(
    mplus_model, dataout = dat_file, modelout = inp_file,
    run = 0L, writeData = "always", hashfilename = FALSE
  )
  MplusAutomation::runModels(target = inp_file, logFile = NULL)   # no log file in the project
  if (!file.exists(out_file)) stop("Mplus wrote no output file.", call. = FALSE)
  mplus_return_out(run_id)

  # Read the numbers from the copy in the project, which holds no data.
  out <- MplusAutomation::readModels(
    here::here("R", "MPLUS_OUTPUT", run_id, basename(out_file)), quiet = TRUE
  )
  if (length(out$errors)) {
    stop("Mplus reported an error. Read the .out file in R/MPLUS_OUTPUT/", run_id, ".",
         call. = FALSE)
  }
  s <- out$summaries
  save_result(
    data.frame(program = paste("Mplus", s$Mplus.version),
               chisq = s$ChiSqM_Value, df = s$ChiSqM_DF, cfi = s$CFI, tli = s$TLI,
               rmsea = s$RMSEA_Estimate, srmr = s$SRMR),
    paste0(analysis, "_fit_mplus")
  )
  p <- out$parameters$stdyx.standardized
  p <- p[grepl("\\.BY$", p$paramHeader), ]
  save_result(
    data.frame(item = tolower(p$param), factor = tolower(sub("\\.BY$", "", p$paramHeader)),
               loading = p$est, se = p$se),
    paste0(analysis, "_loadings_mplus")
  )

  # Where each kind of file ended up. The names are safe to list. No location is.
  in_mplus <- list.files(run_dir)
  save_result(
    data.frame(
      file     = c(in_mplus, basename(out_file)),
      location = c(rep("MPLUS, outside the project", length(in_mplus)),
                   paste0("R/MPLUS_OUTPUT/", run_id, ", in the project"))
    ),
    paste0(analysis, "_mplus_files")
  )
}
