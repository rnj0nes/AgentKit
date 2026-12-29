# =============================================================================
# R/ItemModel/030-Save-results.R
# Copies the summary tables that Stata made into RESULTS/, through
# save_result(), which refuses any table that holds a participant ID.
# Stata/ItemModel/030-Save-results.do runs this script.
# Input:   WORK/ItemModel_<table>.csv, for each table named below
# Creates: RESULTS/ItemModel_<table>.csv
# =============================================================================

args     <- commandArgs(trailingOnly = TRUE)
analysis <- args[[1]]   # Stata passes the analysis name
source(here::here("R", analysis, "003-Data-paths.R"))
source(here::here("R", analysis, "004-Save-result.R"))

for (table in c("sample", "responses", "estimates", "contrasts", "fit",
                "comparisons", "items")) {
  name <- paste0(analysis, "_", table)
  save_result(read.csv(data_path("WORK", paste0(name, ".csv"))), name)
}

# Stata cannot see whether R failed, so it looks for this file.
if (length(args) > 1) writeLines("done", args[[2]])
