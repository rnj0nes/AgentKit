* =============================================================================
* Stata/ItemModel/manuscript_Driver.do
* Runs the whole analysis and builds the Word report. This is the only file you
* need to run:
*
*   do "Stata/ItemModel/manuscript_Driver.do"      from the project folder
*   do manuscript_Driver.do                        from Stata/ItemModel
*
* What it needs
*   Stata 16 or later, R with the packages here and haven, and Quarto.
*   The project's data paths file (see 003-Data-paths.do).
*
* What it makes
*   ItemModel_extract.dta in DERIVED, outside the project
*   RESULTS/ItemModel_*.csv, MD/ItemModel_*.md, FIGURES/ItemModel-01-odds-ratios.png
*   REPORTS/ItemModel_manuscript_<date>.docx, the finished report
* =============================================================================

version 16
clear all
set more off

* Move up to the project's main folder, which holds a file named .here.
local start "`c(pwd)'"
forvalues i = 1/4 {
    capture confirm file ".here"
    if _rc quietly cd ..
}
capture confirm file ".here"
if _rc {
    quietly cd "`start'"
    display as error "Project folder not found. Use cd to go to it, then run this file again."
    exit 601
}

global analysis "ItemModel"
local code "Stata/$analysis"

* 1. Find the data, and build the extract if it is missing or out of date.
run "`code'/003-Data-paths.do"
do  "`code'/006-Source-extract.do" $analysis

* 2. Analyze the extract. Only these two files use participant data.
do "`code'/010-Prepare-data.do"
do "`code'/020-Fit-models.do"

* 3. Save summary tables in RESULTS, then draw everything in the report from them.
do "`code'/030-Save-results.do"
clear all
do "`code'/040-Figure.do"
do "`code'/045-Tables.do"

* 4. Fill in the numbers in the report, then turn it into a Word file.
dyntext "`code'/manuscript_Control.domd", saving("RENDER/${analysis}_manuscript.md") replace
do "`code'/001-Run-R.do" "R/$analysis/050-Build-report.R"

display as text "Finished. The report is in REPORTS."
