* =============================================================================
* Stata/<Analysis>/001-Run-R.do
* Runs one R script from Stata, and stops if the script fails. It passes the
* script the analysis name, which the driver keeps in $analysis.
*
*   do "Stata/Analysis1/001-Run-R.do" "R/Analysis1/030-Save-results.R"
*
* Stata does not notice when a program run by -shell- fails. The R script
* therefore writes a small file as its last step, and this do-file stops if that
* file is missing. If R is not in one of the usual places, set its location in
* your profile.do: global AGENTKIT_RSCRIPT "/full/path/to/Rscript"
* =============================================================================

version 16
args script
confirm file "`script'"
if "$analysis" == "" {
    display as error "Set the analysis name first: global analysis Analysis1"
    exit 198
}

local rscript `"$AGENTKIT_RSCRIPT"'
if `"`rscript'"' == "" {
    foreach p in "/opt/homebrew/bin/Rscript" "/usr/local/bin/Rscript" "/Library/Frameworks/R.framework/Resources/bin/Rscript" "/usr/bin/Rscript" {
        capture confirm file "`p'"
        if !_rc & `"`rscript'"' == "" local rscript "`p'"
    }
}
if `"`rscript'"' == "" local rscript "Rscript"

* What R prints goes to a temporary file, then into the Results window.
tempfile done log
shell "`rscript'" "`script'" "$analysis" "`done'" > "`log'" 2>&1
capture noisily type "`log'"

capture confirm file "`done'"
if _rc {
    display as error "`script' did not finish. Any message from R is above."
    exit 459
}
