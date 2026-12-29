* =============================================================================
* Stata/<Analysis>/manuscript_Driver.do
* Runs the whole analysis and builds the Word report. This is the only file you
* need to run:
*
*   do "Stata/Analysis1/manuscript_Driver.do"      from the project folder
*   do manuscript_Driver.do                        from Stata/Analysis1
*
* What it needs
*   Stata 16 or later, R with the packages here and haven, and Quarto.
*   The project's data paths file (see 003-Data-paths.do).
*
* What it makes
*   <Analysis>_extract.dta in DERIVED, outside the project, once step 1 is on
*   REPORTS/<Analysis>_manuscript_<date>.docx, the finished report
*
* A new project builds an empty report before any data exist, because steps 1 to 3
* start with a star. Remove the stars once the data paths file and
* R/<Analysis>/007-Extract-data.R are filled in, and write the do-files that
* steps 2 and 3 name. examples/VerbAgg/Stata/ItemModel in AgentKit is a finished
* example.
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

global analysis "Analysis1"   // rename to this folder's name
local code "Stata/$analysis"

* 1. Find the data, and build the extract if it is missing or out of date.
* run "`code'/003-Data-paths.do"
* do  "`code'/006-Source-extract.do" $analysis

* 2. Analyze the extract, which is $DERIVED/${analysis}_extract.dta.
* do "`code'/010-Prepare-data.do"
* do "`code'/020-Fit-models.do"

* 3. Save summary tables in RESULTS, then draw everything in the report from them.
* do "`code'/030-Save-results.do"
* clear all
* do "`code'/040-Figure.do"
* do "`code'/045-Tables.do"

* 4. Fill in the numbers in the report, then turn it into a Word file.
capture mkdir RENDER
capture mkdir REPORTS
dyntext "`code'/manuscript_Control.domd", saving("RENDER/${analysis}_manuscript.md") replace
do "`code'/001-Run-R.do" "R/$analysis/050-Build-report.R"

display as text "Finished. The report is in REPORTS."
