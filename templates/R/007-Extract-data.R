# =============================================================================
# R/<Analysis>/007-Extract-data.R
# Names the variables this analysis needs, and why. This is the only script that
# reads source data.
#
# Where the list comes from. Someone writes it here by hand; nothing in the kit
# chooses variables.
#   1. You, or an agent working from the analysis plan, look up names in
#      DATA_DICTIONARY/, which lists every variable in the source files.
#   2. Type each name under `keep` below, beside the reason it is needed.
#   3. The analyst reviews the list, then renders the report, which runs this
#      script. Agents write the list but never run it.
#   4. extract_source() reads those variables and saves them as this analysis's
#      extract in DERIVED. Every later script starts from read_extract().
#
# To add a variable later, add it here with its reason and render again. An agent
# asks the analyst before adding one the analysis plan does not call for.
#
# For an analysis in Stata, add format = "dta" to the call. The do-file
# Stata/<Analysis>/006-Source-extract.do then runs this script from Stata.
#
# Runs after 001-Environment-settings.R. The call below is commented out so that
# a new project renders before any data exist.
# =============================================================================

# One source file:
#
# extract_source(
#   read = list(main = list(key = "SOURCE", file = "baseline.dta")),
#   id   = "id",
#   keep = list(
#     "Outcome: memory score" = "memory",
#     "Covariates in Aim 1"   = c("age", "female", "educ")
#   )
# )

# Two files, with an age worked out from dates that are then dropped, and only
# the rows the analysis uses:
#
# extract_source(
#   read = list(
#     person = list(key = "SOURCE", file = "tracker.dta", vars = c("id", "birthdate", "female")),
#     visit  = list(key = "SOURCE", file = "visits.dta",  vars = c("id", "visitdate", "memory"))
#   ),
#   id    = "id",
#   build = function(d) {
#     x <- merge(d$visit, d$person, by = "id")
#     x$age <- floor(as.numeric(x$visitdate - x$birthdate) / 365.25)
#     x[x$age >= 65, ]
#   },
#   keep = list("Outcome" = "memory", "Covariates" = c("age", "female"))
# )

# Participant IDs are replaced with new study IDs. To carry the original IDs into
# the extract instead, add this line to the call, with your own reason. Leave
# the variable in DATA_DICTIONARY/ID_VARIABLES.txt.
#
#   keep_source_id = list("Merge with claims data in Aim 2" = "id"),
