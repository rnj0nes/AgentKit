# =============================================================================
# R/Bifactor/010-Prepare-data.R
# Reads the VerbAgg extract and defines the item sets used by every model.
# Input:   DERIVED/Bifactor_extract.rds (built by 007-Extract-data.R)
# Creates: verbagg (items as 0/1/2), items, items_by_behavior
# =============================================================================

verbagg <- read_extract() |>
  haven::zap_labels() |>
  as.data.frame()

# Item names join situation (s1-s4), mode (w = want, d = do), and behavior.
behaviors <- c("curse", "scold", "shout")
items <- names(verbagg)[grepl("^s[1-4][wd](curse|scold|shout)$", names(verbagg))]
stopifnot(length(items) == 24, all(as.matrix(verbagg[items]) %in% 0:2))

items_by_behavior <- lapply(
  setNames(behaviors, behaviors),
  function(b) items[endsWith(items, b)]
)

n_persons <- nrow(verbagg)
save_result(
  data.frame(persons = n_persons, items = length(items),
             missing = sum(is.na(verbagg[items]))),
  paste0(analysis, "_sample")
)

# Responses in each category, by behavior.
save_result(
  do.call(rbind, lapply(behaviors, function(b) {
    x <- unlist(verbagg[items_by_behavior[[b]]])
    data.frame(behavior = b, No = mean(x == 0), Perhaps = mean(x == 1),
               Yes = mean(x == 2))
  })),
  paste0(analysis, "_responses")
)
