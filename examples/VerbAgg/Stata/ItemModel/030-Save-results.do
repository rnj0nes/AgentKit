* =============================================================================
* Stata/ItemModel/030-Save-results.do
* Puts the results in summary tables, then has R copy them to RESULTS/.
* Only save_result(), an R function, may write to RESULTS/, because it checks
* that no table holds a participant ID. The tables wait in WORK until then.
* None of them has a row for a person.
* Input:   the data in memory and the stored estimates from
*          020-Fit-models.do
* Creates: WORK/ItemModel_<table>.csv, then RESULTS/ItemModel_<table>.csv
* =============================================================================

version 16
local out "$WORK/$analysis"
tempname p
tempfile t items

* ---- sample: numbers of people, items, and responses ----
preserve
egen byte one_person = tag(study_id)
egen byte one_item = tag(item)
generate byte men = one_person * male
collapse (sum) persons = one_person men items = one_item (count) responses = response
export delimited using "`out'_sample.csv", replace
restore

* ---- responses: share of No, Perhaps, and Yes by behavior and mode ----
preserve
generate no = response == 0
generate perhaps = response == 1
replace yes = response == 2
collapse (mean) no perhaps yes, by(behavior would_do)
export delimited using "`out'_responses.csv", replace
restore

* ---- estimates: every parameter of every model, on the log odds scale ----
postfile `p' str2 model str60 term double(estimate se lower upper) using "`t'", replace
foreach m in m1 m2 m3 m4 s1 s2 {
    quietly estimates restore `m'
    quietly estimates replay `m'
    matrix R = r(table)
    local terms : colfullnames R
    forvalues j = 1/`= colsof(R)' {
        * A reference category has no standard error, so it is left out.
        if !missing(R[2, `j']) {
            post `p' ("`m'") ("`: word `j' of `terms''") ///
                (R[1, `j']) (R[2, `j']) (R[5, `j']) (R[6, `j'])
        }
    }
}
postclose `p'
preserve
use "`t'", clear
export delimited using "`out'_estimates.csv", replace
restore

* ---- contrasts: the odds ratios in the figure, from the final model ----
quietly estimates restore m3
postfile `p' str12 name double(estimate se lower upper p) using "`t'", replace
local women   "1.would_do"
local men     "1.would_do + 1.would_do#1.male"
local scold   "2.behavior"
local shout   "3.behavior"
local self    "1.self_blame"
local anger   "anger5"
local male    "1.male"
local gap     "1.would_do#1.male"
foreach c in women men scold shout self anger male gap {
    quietly lincom ``c''
    post `p' ("`c'") (r(estimate)) (r(se)) ///
        (r(estimate) - invnormal(.975) * r(se)) (r(estimate) + invnormal(.975) * r(se)) ///
        (2 * normal(-abs(r(estimate) / r(se))))
}
postclose `p'
preserve
use "`t'", clear
foreach v in estimate lower upper {
    generate double or_`v' = exp(`v')
}
export delimited using "`out'_contrasts.csv", replace
restore

* ---- fit: log likelihood, number of parameters, AIC, and BIC ----
postfile `p' str2 model double(loglik parameters aic bic) using "`t'", replace
foreach m in m1 m2 m3 m4 {
    quietly estimates restore `m'
    quietly estat ic
    matrix S = r(S)
    post `p' ("`m'") (S[1, 3]) (S[1, 4]) (S[1, 5]) (S[1, 6])
}
postclose `p'
preserve
use "`t'", clear
export delimited using "`out'_fit.csv", replace
restore

* ---- comparisons: likelihood ratio test of each model against the next ----
postfile `p' str2(smaller larger) double(chi2 df p) using "`t'", replace
forvalues i = 1/3 {
    local j = `i' + 1
    quietly lrtest m`i' m`j', force
    post `p' ("m`i'") ("m`j'") (r(chi2)) (r(df)) (r(p))
}
postclose `p'
preserve
use "`t'", clear
export delimited using "`out'_comparisons.csv", replace
restore

* ---- items: the location of each item with and without the item features ----
* A lower location means that people endorse the item less often.
preserve
collapse (mean) mean_response = response, by(item item_number would_do behavior self_blame)
quietly estimates restore m4
generate double from_items = .
forvalues i = 1/24 {
    quietly replace from_items = _b[`i'.item_number] if item_number == `i'
}
quietly estimates restore m3
generate double from_features = _b[1.would_do] * would_do + _b[2.behavior] * (behavior == 2) ///
    + _b[3.behavior] * (behavior == 3) + _b[1.self_blame] * self_blame
* Only distances between items have meaning, so both sets are centered at 0.
foreach v in from_items from_features {
    quietly summarize `v'
    quietly replace `v' = `v' - r(mean)
}
correlate from_items from_features
drop item_number
export delimited using "`out'_items.csv", replace nolabel
restore

do "Stata/$analysis/001-Run-R.do" "R/$analysis/030-Save-results.R"
