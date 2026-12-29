* =============================================================================
* Stata/ItemModel/045-Tables.do
* Writes the report's tables in Markdown. The report includes these files.
* Input:   RESULTS/ItemModel_responses.csv, _fit.csv, and _comparisons.csv
* Creates: MD/ItemModel_responses.md and MD/ItemModel_fit.md
* =============================================================================

version 16
tempname f
tempfile tests

* ---- responses by behavior and mode ----
import delimited "RESULTS/${analysis}_responses.csv", clear varnames(1)
file open `f' using "MD/${analysis}_responses.md", write replace
file write `f' "| Behavior | Mode | No | Perhaps | Yes |" _n "|:---|:---|---:|---:|---:|" _n
forvalues i = 1/`= _N' {
    file write `f' "| " (behavior[`i']) " | " (would_do[`i'])
    foreach v in no perhaps yes {
        file write `f' " | " (string(100 * `v'[`i'], "%2.0f")) "%"
    }
    file write `f' " |" _n
}
file close `f'

* ---- model fit, with the test of each model against the one before ----
import delimited "RESULTS/${analysis}_comparisons.csv", clear varnames(1)
rename larger model
save "`tests'"
import delimited "RESULTS/${analysis}_fit.csv", clear varnames(1)
merge 1:1 model using "`tests'", nogenerate
sort model

generate str60 label = "1. Item and person features"   if model == "m1"
replace label = "2. Want/do gap varies by person"      if model == "m2"
replace label = "3. Want/do gap differs by gender"     if model == "m3"
replace label = "4. A separate term for each item"     if model == "m4"
generate str8 ptext = cond(p < .001, "< .001", subinstr(string(p, "%5.3f"), "0.", ".", 1))

file open `f' using "MD/${analysis}_fit.md", write replace
file write `f' "| Model | Parameters | AIC | BIC | Chi-square (df) | *p* |" _n
file write `f' "|:------------------------------|-------------:|---------:|---------:|--------------:|-------:|" _n
forvalues i = 1/`= _N' {
    file write `f' "| " (label[`i']) " | " (parameters[`i']) ///
        " | " (string(aic[`i'], "%9.1fc")) " | " (string(bic[`i'], "%9.1fc"))
    if `i' == 1 file write `f' " | | |" _n
    else file write `f' " | " (string(chi2[`i'], "%5.1f")) " (" (df[`i']) ") | " (ptext[`i']) " |" _n
}
file close `f'
