# =============================================================================
# R/<Analysis>/030-Save-results.R
# Copies the summary tables that Stata made into RESULTS/, through
# save_result(), which refuses any table that holds a participant ID.
# Only an analysis in Stata uses it. Run it from a do-file, after exporting each
# table with, for example:
#   export delimited using "$WORK/${analysis}_estimates.csv", replace
#   do "Stata/$analysis/001-Run-R.do" "R/$analysis/030-Save-results.R"
# Never export a table with a row for each participant.
# Input:   WORK/<Analysis>_<table>.csv, for each table named below
# Creates: RESULTS/<Analysis>_<table>.csv
# =============================================================================

args     <- commandArgs(trailingOnly = TRUE)
analysis <- args[[1]]   # Stata passes the analysis name
source(here::here("R", analysis, "003-Data-paths.R"))
source(here::here("R", analysis, "004-Save-result.R"))

# List your tables here, for example c("sample", "estimates", "fit").
tables <- c()

for (table in tables) {
  name <- paste0(analysis, "_", table)
  save_result(read.csv(data_path("WORK", paste0(name, ".csv"))), name)
}

# Stata cannot see whether R failed, so it looks for this file.
if (length(args) > 1) writeLines("done", args[[2]])
