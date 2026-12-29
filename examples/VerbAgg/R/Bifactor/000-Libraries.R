# =============================================================================
# R/000-Libraries.R
# Install (if needed) and load packages used across the project.
# =============================================================================

options(repos = c(CRAN = "https://cran.r-project.org"))

install_if_missing <- function(pkg) {
  if (!requireNamespace(pkg, quietly = TRUE)) install.packages(pkg)
}

install_github_if_missing <- function(pkg, repo) {
  if (!requireNamespace(pkg, quietly = TRUE)) {
    install_if_missing("devtools")
    devtools::install_github(repo, quiet = TRUE)
  }
}

# Core packages for a QMD/R workflow. Add project-specific packages as needed.
for (pkg in c("here", "haven", "tidyverse", "knitr", "kableExtra", "quarto")) {
  install_if_missing(pkg)
}

library(here)        # project-relative paths
library(haven)       # Stata, SPSS, and SAS files; also read by 005-Data-dictionary.R
library(tidyverse)   # data wrangling and visualization
library(knitr)       # dynamic report generation
library(kableExtra)  # tables

# ---- Analysis packages for the bifactor report ----
for (pkg in c("broom", "lavaan", "flextable", "ragg")) install_if_missing(pkg)
library(lavaan)      # factor models for ordered categorical items
library(flextable)   # tables in the DOCX

# The full example needs the Mplus program and the MplusAutomation package.
# Without Mplus, 030-Fit-mplus.R is skipped, MplusAutomation is not needed, and
# the report has the lavaan results only.

# ---- Analysis packages (uncomment when the analysis phase begins) ----
# broom.mixed is needed by save_estimates() for lme4 models.
# for (pkg in c("haven", "lavaan", "mirt", "MplusAutomation", "skimr",
#               "lme4", "broom.mixed", "MASS", "survival",
#               "ragg", "ggplot2", "geomtextpath", "latex2exp")) {
#   install_if_missing(pkg)
# }
# install_github_if_missing("RNJmisc", "rnj0nes/RNJmisc")
# install_github_if_missing("mplush5", "dougtommet/mplush5")
# install_github_if_missing("DIFMagnitude", "rnj0nes/DIFMagnitude")
