# =============================================================================
# R/Bifactor/040-Figure.R
# Draws the standardized loadings of the final model from RESULTS/.
# Writes FIGURES/Bifactor-01-loadings.png
# =============================================================================

fig_data <- read.csv(here::here("RESULTS", paste0(analysis, "_loadings_lavaan.csv"))) |>
  dplyr::mutate(
    behavior  = substr(item, 4, 8),
    mode      = ifelse(substr(item, 3, 3) == "w", "Want", "Do"),
    situation = c("Bus", "Train", "Store", "Operator")[as.integer(substr(item, 2, 2))],
    row       = factor(paste(situation, tolower(mode)),
                       levels = rev(c(paste(c("Bus", "Train", "Store", "Operator"), "want"),
                                      paste(c("Bus", "Train", "Store", "Operator"), "do")))),
    Factor    = ifelse(factor == "general", "General", "Specific (curse or shout)"),
    panel     = factor(tools::toTitleCase(behavior), c("Curse", "Scold", "Shout"))
  )

loading_plot <- ggplot(fig_data, aes(loading, row, colour = Factor, shape = Factor)) +
  geom_vline(xintercept = 0, colour = "grey60") +
  geom_errorbar(aes(xmin = loading - 1.96 * se, xmax = loading + 1.96 * se),
                width = 0, orientation = "y", linewidth = 0.4) +
  geom_point(size = 2.4) +
  facet_wrap(~panel) +
  scale_colour_manual(values = c(color_navy, color_red)) +
  labs(x = "Standardized loading (95% confidence interval)", y = NULL,
       colour = NULL, shape = NULL) +
  theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank())

ggsave(here::here("FIGURES", paste0(analysis, "-01-loadings.png")), loading_plot,
       width = 7, height = 4, dpi = 300, device = ragg::agg_png, bg = "white")
