# =============================================================================
# R/<Analysis>/006-Run-from-Stata.R
# Builds this analysis's extract when Stata asks for it. The do-file
# Stata/<Analysis>/006-Source-extract.do runs this script through Rscript. An
# analysis done in R never uses it.
#
#   Rscript R/<Analysis>/006-Run-from-Stata.R <Analysis> [done-file]
#
# Run it from the project root. It loads the data helpers, brings
# DATA_DICTIONARY/ up to date, and runs 007-Extract-data.R, which holds the
# variable list and must say format = "dta". It writes the done-file only after
# everything has worked, because Stata cannot see whether R failed.
# =============================================================================

args <- commandArgs(trailingOnly = TRUE)
if (!length(args)) stop("Give the name of the analysis folder.", call. = FALSE)
analysis <- args[[1]]

for (pkg in c("here", "haven")) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    stop("The R package ", pkg, " is needed. In R, run install.packages(\"", pkg,
         "\").", call. = FALSE)
  }
}

for (f in c("003-Data-paths.R", "004-Save-result.R", "005-Data-dictionary.R",
            "006-Source-extract.R")) {
  source(here::here("R", analysis, f))
}
update_data_dictionary()
source(here::here("R", analysis, "007-Extract-data.R"))

if (length(args) > 1) writeLines("done", args[[2]])
