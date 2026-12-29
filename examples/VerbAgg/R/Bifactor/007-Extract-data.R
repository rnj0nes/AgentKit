# =============================================================================
# R/Bifactor/007-Extract-data.R
# Names the variables the bifactor analysis needs. This is the only script that
# reads the VerbAgg source file.
#
# The names were typed in by hand from DATA_DICTIONARY/SOURCE__verbagg_wide.md.
# The list keeps the 24 items and leaves out the anger score and gender, which
# this analysis does not use.
# =============================================================================

extract_source(
  read = list(main = list(key = "SOURCE", file = "verbagg_wide.dta")),
  id   = "id",
  keep = list(
    "Items in the bifactor model: want to" = c(
      "s1wcurse", "s1wscold", "s1wshout", "s2wcurse", "s2wscold", "s2wshout",
      "s3wcurse", "s3wscold", "s3wshout", "s4wcurse", "s4wscold", "s4wshout"),
    "Items in the bifactor model: would do" = c(
      "s1dcurse", "s1dscold", "s1dshout", "s2dcurse", "s2dscold", "s2dshout",
      "s3dcurse", "s3dscold", "s3dshout", "s4dcurse", "s4dscold", "s4dshout")
  )
)
