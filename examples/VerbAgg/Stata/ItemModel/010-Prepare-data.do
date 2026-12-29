* =============================================================================
* Stata/ItemModel/010-Prepare-data.do
* Reads the extract and reshapes it, from one row per person to one row per
* response (316 people x 24 items = 7,584 rows).
* Input:   DERIVED/ItemModel_extract.dta
* Creates: the data in memory, used by 020-Fit-models.do
* =============================================================================

version 16
use "$DERIVED/${analysis}_extract.dta", clear

* An item name joins situation (s1 to s4), mode (w = want, d = do), and
* behavior, so s1wcurse is situation 1, want to, curse.
foreach v of varlist s?wcurse s?wscold s?wshout s?dcurse s?dscold s?dshout {
    rename `v' response_`v'
}
reshape long response_, i(study_id) j(item) string
rename response_ response
assert inlist(response, 0, 1, 2)
assert _N == 24 * 316

* Features of the item
generate byte would_do = substr(item, 3, 1) == "d"
generate byte behavior = 1 if substr(item, 4, 5) == "curse"
replace behavior = 2 if substr(item, 4, 5) == "scold"
replace behavior = 3 if substr(item, 4, 5) == "shout"
generate byte self_blame = inlist(substr(item, 2, 1), "3", "4")
encode item, generate(item_number)

* Features of the person. Anger is centered at 20, its mean, and divided by 5,
* so 1 unit is 5 points on the scale, or about 1 standard deviation.
generate byte male = gender == 2 if !missing(gender)
generate double anger5 = (anger - 20) / 5
assert !missing(would_do, behavior, self_blame, male, anger5)

label define would_do 0 "Want to" 1 "Would do"
label define behavior 1 "Curse" 2 "Scold" 3 "Shout"
label define self_blame 0 "Other to blame" 1 "Self to blame"
label define male 0 "Female" 1 "Male"
foreach v in would_do behavior self_blame male {
    label values `v' `v'
}
