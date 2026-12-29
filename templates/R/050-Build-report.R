# =============================================================================
# R/<Analysis>/050-Build-report.R
# Turns the report that Stata wrote in Markdown into a Word file, with the
# project's Word styles and reference list. The manuscript driver in
# Stata/<Analysis>/ runs this script.
# Input:   RENDER/<Analysis>_manuscript.md
# Creates: RENDER/<Analysis>_manuscript.docx
#          REPORTS/<Analysis>_manuscript_<date>.docx
# Requirements: Quarto, which includes pandoc, the program that does the work.
# Only an analysis in Stata uses it. For another kind of document, change the
# reference document below.
# =============================================================================

args     <- commandArgs(trailingOnly = TRUE)
analysis <- args[[1]]   # Stata passes the analysis name
stem     <- paste0(analysis, "_manuscript")
setwd(here::here())   # figure paths in the report start at the project root

quarto <- Sys.which("quarto")
if (!nzchar(quarto)) {
  places <- c("/usr/local/bin/quarto", "/Applications/quarto/bin/quarto")
  quarto <- places[file.exists(places)][1]
}
if (is.na(quarto)) stop("Quarto was not found. Install it from quarto.org.", call. = FALSE)

# The reference list uses APA style when TEMPLATES/ holds apa.csl, and pandoc's
# own author-date style when it does not.
csl <- if (file.exists("TEMPLATES/apa.csl")) c("--csl", "TEMPLATES/apa.csl")

built  <- file.path("RENDER", paste0(stem, ".docx"))
status <- system2(quarto, c(
  "pandoc", file.path("RENDER", paste0(stem, ".md")),
  "--from", "markdown", "--citeproc",
  "--bibliography", "bibliography.bib",
  csl,
  "--metadata", "link-citations=true",
  "--reference-doc", "TEMPLATES/reference_manuscript.docx",
  "--output", built
))
if (status != 0) stop("The Word file was not built.", call. = FALSE)

# A second run on the same day replaces that day's report.
dated <- file.path("REPORTS", sprintf("%s_%s.docx", stem, format(Sys.Date())))
if (!file.copy(built, dated, overwrite = TRUE)) {
  stop("Could not write ", dated, ". Is it open in Word?", call. = FALSE)
}
cat("Built", basename(built), "in RENDER/ and", basename(dated), "in REPORTS/\n")

# Stata cannot see whether R failed, so it looks for this file.
if (length(args) > 1) writeLines("done", args[[2]])
