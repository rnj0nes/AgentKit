# =============================================================================
# R/Bifactor/020-Fit-lavaan.R
# Fits three factor models to the 24 ordered items with lavaan (WLSMV).
#   m1_one_factor     a general factor only
#   m2_all_behaviors  general factor plus curse, scold, and shout factors
#   m3_curse_shout    general factor plus curse and shout factors. Scold is the
#                     reference, so scold items load on the general factor only.
# Factors are uncorrelated and have variance 1.
# Writes estimates and fit to RESULTS/. The fitted objects carry a copy of the
# data, so they go to WORK, outside the project.
# Requirements: lavaan 0.7-3 or later. That version changed the default standard
# errors for WLSMV. See the last block below.
# Prereq: 010-Prepare-data.R
# =============================================================================

if (packageVersion("lavaan") < "0.7.3") {
  stop("This analysis needs lavaan 0.7-3 or later. Run install.packages(\"lavaan\").",
       call. = FALSE)
}

by_line <- function(factor, vars) paste(factor, "=~", paste(vars, collapse = " + "))
general <- by_line("general", items)
specific <- vapply(behaviors, function(b) by_line(b, items_by_behavior[[b]]), "")

models <- list(
  m1_one_factor    = general,
  m2_all_behaviors = c(general, specific),
  m3_curse_shout   = c(general, specific[c("curse", "shout")])
)

fits <- lapply(models, function(m) {
  lavaan::cfa(m, data = verbagg, ordered = items, estimator = "WLSMV",
              std.lv = TRUE, orthogonal = TRUE)
})
stopifnot(vapply(fits, lavaan::lavInspect, logical(1), what = "converged"))

for (m in names(fits)) save_estimates(fits[[m]], paste(analysis, m, sep = "_"))
saveRDS(fits, data_path("WORK", paste0(analysis, "_lavaan_fits.rds")))

fit_names <- c(chisq = "chisq.scaled", df = "df.scaled", cfi = "cfi.scaled",
               tli = "tli.scaled", rmsea = "rmsea.scaled",
               rmsea_lower = "rmsea.ci.lower.scaled",
               rmsea_upper = "rmsea.ci.upper.scaled", srmr = "srmr")

# Lowest residual variance on the standardized scale. A value below 0 cannot
# occur in a population, so it marks an improper solution.
residual_variances <- function(fit) diag(lavaan::lavInspect(fit, "std")$theta)
save_result(
  do.call(rbind, lapply(names(fits), function(m) {
    f <- lavaan::fitMeasures(fits[[m]], fit_names)
    r <- residual_variances(fits[[m]])
    data.frame(model = m, setNames(as.list(as.numeric(f)), names(fit_names)),
               lowest_residual = min(r), lowest_item = names(r)[which.min(r)])
  })),
  paste0(analysis, "_model_fit")
)

# Standardized loadings of the final model, one row per item.
std <- lavaan::standardizedSolution(fits$m3_curse_shout)
std <- std[std$op == "=~", ]
save_result(
  data.frame(item = std$rhs, factor = std$lhs, loading = std$est.std, se = std$se),
  paste0(analysis, "_loadings_lavaan")
)

# Standard errors of the final model under both settings of information_bread.
#   observed  lavaan's default for WLSMV since 0.7-3. It uses the second
#             derivatives of the fit function and stays valid when the model
#             does not fit perfectly.
#   expected  the older formula, which assumes the model fits. Mplus agrees with
#             this one.
# Loadings and fit statistics are the same under both.
fit_expected <- lavaan::cfa(
  models$m3_curse_shout, data = verbagg, ordered = items, estimator = "WLSMV",
  std.lv = TRUE, orthogonal = TRUE, information_bread = "expected"
)
std_expected <- lavaan::standardizedSolution(fit_expected)
std_expected <- std_expected[std_expected$op == "=~", ]
stopifnot(identical(std_expected$rhs, std$rhs), identical(std_expected$lhs, std$lhs),
          max(abs(std_expected$est.std - std$est.std)) < 1e-6)
save_result(
  data.frame(item = std$rhs, factor = std$lhs,
             se_observed = std$se, se_expected = std_expected$se),
  paste0(analysis, "_standard_errors")
)
