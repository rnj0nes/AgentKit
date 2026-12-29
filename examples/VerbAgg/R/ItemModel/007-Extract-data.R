# =============================================================================
# R/ItemModel/007-Extract-data.R
# Names the variables the ItemModel analysis needs, and why. This is the only
# script that reads the VerbAgg source file. Stata runs it through
# Stata/ItemModel/006-Source-extract.do.
#
# The names were typed in by hand from DATA_DICTIONARY/SOURCE__verbagg_wide.md.
# format = "dta" saves the extract as a Stata file.
# =============================================================================

extract_source(
  read = list(main = list(key = "SOURCE", file = "verbagg_wide.dta")),
  id   = "id",
  keep = list(
    "Person characteristics in the model" = c("anger", "gender"),
    "Items in the model: want to" = c(
      "s1wcurse", "s1wscold", "s1wshout", "s2wcurse", "s2wscold", "s2wshout",
      "s3wcurse", "s3wscold", "s3wshout", "s4wcurse", "s4wscold", "s4wshout"),
    "Items in the model: would do" = c(
      "s1dcurse", "s1dscold", "s1dshout", "s2dcurse", "s2dscold", "s2dshout",
      "s3dcurse", "s3dscold", "s3dshout", "s4dcurse", "s4dscold", "s4dshout")
  ),
  format = "dta"
)
