* =============================================================================
* Stata/ItemModel/040-Figure.do
* Draws the odds ratios from the final model.
* Input:   RESULTS/ItemModel_contrasts.csv
* Creates: FIGURES/ItemModel-01-odds-ratios.png
* =============================================================================

version 16
import delimited "RESULTS/${analysis}_contrasts.csv", clear varnames(1)
drop if name == "gap"

* Position of each row, from the top down
generate row = .
local r = 8
foreach n in scold shout self women men anger male {
    local --r
    replace row = `r' if name == "`n'"
}
generate str20 value = string(or_estimate, "%4.2f") + " (" ///
    + string(or_lower, "%4.2f") + ", " + string(or_upper, "%4.2f") + ")"
generate value_x = 2.6

twoway (rspike or_lower or_upper row, horizontal lcolor(navy) lwidth(medthick))      ///
       (scatter row or_estimate, msymbol(O) mcolor(navy) msize(medlarge))             ///
       (scatter row value_x, msymbol(none) mlabel(value) mlabposition(3)              ///
           mlabcolor(black) mlabsize(small)),                                         ///
    xline(1, lcolor(gs8) lpattern(dash))                                              ///
    xscale(log range(0.1 6.5)) xlabel(0.125 "0.125" 0.25 "0.25" 0.5 "0.5" 1 2, nogrid) ///
    ylabel(7 "Scold (vs. curse)" 6 "Shout (vs. curse)" 5 "Self to blame (vs. other)"  ///
        4 "Would do (vs. want to), women" 3 "Would do (vs. want to), men"             ///
        2 "Trait anger, 5 points higher" 1 "Men (vs. women), want items",             ///
        angle(horizontal) noticks nogrid labsize(small))                              ///
    yscale(range(0.5 7.5)) ytitle("") legend(off)                                     ///
    xtitle("Odds ratio (95% confidence interval), log scale", size(small))            ///
    scheme(s1color) plotregion(lstyle(none)) xsize(7) ysize(3.6)

graph export "FIGURES/${analysis}-01-odds-ratios.png", width(2100) replace
