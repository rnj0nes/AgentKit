* =============================================================================
* Stata/<Analysis>/006-Source-extract.do
* Builds this analysis's extract from Stata, by running R through Rscript.
*
* The variable list is in R/<Analysis>/007-Extract-data.R, not here. Fill it in
* there, with format = "dta". The R folder must have the same name as this
* analysis's Stata folder. R rebuilds the extract only when the list or a source
* file has changed.
*
* Run it from the project root, after 003-Data-paths.do:
*   do "Stata/Analysis1/003-Data-paths.do"
*   do "Stata/Analysis1/006-Source-extract.do" Analysis1
*   use "$DERIVED/Analysis1_extract.dta", clear
*
* Needs R with the packages here and haven. Stata opened from the Dock may not
* know where R is, so this file looks in the usual places. If R is somewhere else,
* set the location first: global AGENTKIT_RSCRIPT "/full/path/to/Rscript". Put
* that line in your profile.do, not in the project. On Windows, add R to the PATH.
*
* Stata does not notice when a program run by -shell- fails. R therefore writes a
* small file as its last step, and this do-file stops if that file is missing, so
* an analysis never carries on with an old extract after a failed build.
* =============================================================================

version 16
args analysis

if "`analysis'" == "" {
    display as error "Name the analysis folder: do 006-Source-extract.do Analysis1"
    exit 198
}
if `"$DERIVED"' == "" {
    display as error "Run 003-Data-paths.do first."
    exit 198
}
local script "R/`analysis'/006-Run-from-Stata.R"
capture confirm file "`script'"
if _rc {
    display as error "Not found: `script'"
    display as error "Run this from the project root, and give the R folder the same name as the Stata folder."
    exit 601
}

local rscript `"$AGENTKIT_RSCRIPT"'
if `"`rscript'"' == "" {
    foreach p in "/opt/homebrew/bin/Rscript" "/usr/local/bin/Rscript" "/Library/Frameworks/R.framework/Resources/bin/Rscript" "/usr/bin/Rscript" {
        capture confirm file "`p'"
        if !_rc & `"`rscript'"' == "" local rscript "`p'"
    }
}

* What R prints goes to a temporary file, then into the Results window.
tempfile done log
if `"`rscript'"' == "" {
    shell Rscript "`script'" "`analysis'" "`done'" > "`log'" 2>&1
}
else {
    shell "`rscript'" "`script'" "`analysis'" "`done'" > "`log'" 2>&1
}

capture confirm file "`log'"
if !_rc type "`log'"

capture confirm file "`done'"
if _rc {
    display as error "The extract was not built. Any message from R is above."
    display as error "If there is none, Stata may not have found R. See the notes at the top of 006-Source-extract.do."
    exit 459
}
capture confirm file "$DERIVED/`analysis'_extract.dta"
if _rc {
    display as error "R finished, but DERIVED holds no `analysis'_extract.dta."
    display as error "Check that R/`analysis'/007-Extract-data.R calls extract_source() with format = " _char(34) "dta" _char(34) "."
    exit 601
}
display as text "Extract ready: `analysis'_extract.dta, in DERIVED"
