# Mplus Rules and Gotchas

Practical conventions for running Mplus from R with MplusAutomation.
Audience: LLM coding agents and future maintainers.

## 1. Canonical run structure (R -> Mplus -> H5 -> outputs)

Use this sequence for every model script:

1. Define `mplus_outdir` as `data_path("MPLUS", "<analysis-id>")`. The run folder sits outside the project because its `.dat` file holds participant data.
2. Build an `MplusAutomation::mplusObject(...)`.
3. Write `.inp` and `.dat` with `mplusModeler(..., run = FALSE)` on every run.
4. Execute with `MplusAutomation::runModels(target = inp_file)`.
5. Read model results from `H5RESULTS` via `mplush5`.
6. Save extracted tables to `RESULTS/` with `save_result()`.
7. Copy the `.out` files into the project with `mplus_return_out("<analysis-id>")`, which writes them to `R/MPLUS_OUTPUT/<analysis-id>/` and replaces each data location in the copy with its key, such as `<MPLUS>`. Do not copy a `.out` file any other way. The `.inp`, `.dat`, and `.h5` files stay in `MPLUS`.

`MplusAutomation` objects and anything read from `SAVEDATA` (factor scores, plausible values, class probabilities) are participant data. `mplusObject()` holds the data frame it was given. Save them only to `data_path("MPLUS", ...)` or `data_path("WORK", ...)`, never in the project. `save_estimates()` does not take Mplus output; save extracted parameter tables with `save_result()`.

Check that `SAVEDATA` and output options do not print individual records into the `.out` file. Agents read `.out` files, so a record listed there counts as data. One exception is accepted: in a clustered model, Mplus may list cluster IDs in its warnings, even when the cluster is the participant.

Small category counts are also accepted. The copy keeps every count Mplus prints, and the thresholds that convey the same information, because the analyst needs them to judge the model. They are rarely crossed with anything but a grouping variable, so the disclosure risk is very low.

Minimal pattern:

```r
mplus_outdir <- data_path("MPLUS", "021-IRT-01")
dir.create(mplus_outdir, showWarnings = FALSE, recursive = TRUE)

inp_file <- file.path(mplus_outdir, "spelling_irt.inp")
dat_file <- file.path(mplus_outdir, "spelling_irt.dat")

MplusAutomation::mplusModeler(
  object = mplus_model,
  dataout = dat_file,
  modelout = inp_file,
  run = FALSE
)

MplusAutomation::runModels(target = inp_file)
mplus_return_out("021-IRT-01")
```

## 2. Variable naming and mapping

Mplus truncates variable names to 8 characters in output tables.
Always rename modeled items to `u1`, `u2`, ... before passing to Mplus.

```r
mplus_vars <- paste0("u", seq_along(item_vars))
var_map <- setNames(item_vars, mplus_vars)
title_vars <- paste(paste0(mplus_vars, "=", item_vars), collapse = "; ")
```

Encode the mapping in `TITLE` so the `.inp` remains self-documenting.
After extraction, map back using `var_map[mplus_var]`.

## 3. Identification rule for single-factor models

If identifying with `f@1` (factor variance fixed), free all loadings.
Because Mplus defaults to fixing the first loading to 1, explicitly place `*`
after the first indicator.

```r
MODEL = paste0(
  "f BY ", mplus_vars[1], "* ", paste(mplus_vars[-1], collapse = " "), " ;\n",
  "f@1;"
)
```

Do not use `f BY u1 u2 u3 u4 * ;` because this only frees the last loading.

## 4. H5 output conventions

Use `SAVEDATA: H5RESULTS = ...;` for model results.
Do not use `RESULTS = ...;` when you need HDF5 model tables.

```r
SAVEDATA = "H5RESULTS = spelling_irt_h5results.h5;"
```

Important:
- Keep the `SAVEDATA` filename short and path-free (Mplus has a 90-character line limit).
- Use filename only, not absolute/relative path, inside `SAVEDATA`.
- Resolve full path from `mplus_outdir` in R after the run.

## 5. **CRITICAL: Always use IDVARIABLE with SAVEDATA**

**Mplus sorts FSCORES and other saved data by grouping variables, NOT by input row order.**

When using `SAVEDATA: SAVE = FSCORES;` (or other save options), you **must** include an `IDVARIABLE` in the VARIABLE section to preserve row alignment with your input data.

```r
VARIABLE = paste0(
  "USEVARIABLES = ", paste(mplus_vars, collapse = " "), " ;\n",
  "CATEGORICAL  = ", paste(mplus_vars, collapse = " "), " ;\n",
  "GROUPING = women(1=women 0=men) ;\n",
  "IDVARIABLE = rownum ;"  # <-- REQUIRED with SAVEDATA
)
```

**Why this matters:**
- Mplus automatically sorts output files by group (e.g., men=0 first, then women=1)
- Your input data maintains its original row order
- Without IDVARIABLE, row 1 in the .dat file does NOT match row 1 in the output .dat file
- This causes catastrophic misalignment when merging back to R (e.g., 586/659 rows misaligned)

**Implementation pattern:**

```r
# In data preparation (before passing to Mplus)
spelling_df$rownum <- seq_len(nrow(spelling_df))

# In Mplus VARIABLE section
IDVARIABLE = rownum ;

# When reading Mplus output
fscores <- read.table(fscores_path, header = FALSE)
# IDVARIABLE appears second-to-last in output, before grouping variable
names(fscores) <- c(mplus_vars, "F", "F_SE", "rownum", "women")

# Merge back to R data by rownum
spelling_df <- merge(spelling_df, fscores[, c("rownum", "F")], 
                     by = "rownum", all.x = TRUE, sort = FALSE)
```

**IDVARIABLE column position in output:**
- MLR FSCORES: `U1 U2 U3 U4 F F_SE ROWNUM` (no grouping) or `... ROWNUM WOMEN` (with grouping, ROWNUM second-to-last)
- WLSMV FSCORES: same pattern as MLR
- BAYES FSCORES (`SAVE = FSCORES(m)`): `U1 U2 U3 U4 +F F_mean F_median F_standard_deviation F_25_value F_975_value ROWNUM`
  - The `+F` column is repeated `m` times (one plausible value draw per imputation)
  - `runmplus_load_savedata` requires `m` argument: `RNJmisc:::runmplus_load_savedata(out_path, m = 1)`
  - After reading with `m=1`, the draw column is named `fm1`; summary columns are `f_mean`, `f_standard_deviation`, etc.
  - Use `fm1` directly as the plausible value — do NOT re-simulate with `rnorm()`

**Bayes FSCORES correct ANALYSIS + SAVEDATA syntax:**
```
ANALYSIS:
  ESTIMATOR = BAYES;
  BSEED = 3481;        ! seed for the posterior sampler — ensures the same draw
                       ! per record given the same data and model (reproducibility)
  CHAINS = 2;
  BITERATIONS = 5000;

SAVEDATA:
  SAVE = FSCORES(1);   ! number of draws in parentheses — NOT NIMPUTATIONS
  FACTORS = f;         ! name the factor(s) to save scores for
  FILE = outfile.dat;
```
`NIMPUTATIONS` is **not** a valid Mplus keyword — it will cause "Unknown option" error.
Always set `BSEED` so the plausible value draw is reproducible.

**Reading Bayes FSCORES in R:**
```r
bayes_savedata <- RNJmisc:::runmplus_load_savedata(bayes_out, m = 1)$data |>
  tibble::as_tibble() |>
  dplyr::rename_with(tolower)
# fm1 = one plausible value draw; f_mean = posterior mean; f_standard_deviation = posterior SD
bayes_scores <- spelling_df |>
  dplyr::left_join(dplyr::select(bayes_savedata, rownum, fs_draw = fm1), by = "rownum")
```

Never assume input row order matches output row order. Always use IDVARIABLE and merge by ID.

## 6. `H5RESULTS` versus `.gh5`

`PLOT: TYPE = PLOT3` writes a `.gh5` graphics file.
`SAVEDATA: H5RESULTS = ...;` writes model results HDF5.

Use them for different tasks:
- `H5RESULTS` + `mplush5::mplus.print.model.results()` for parameter/result tables.
- `.gh5` + `rhdf5` for low-level graphics arrays (`irt_data`, `individual_data`).

Do not assume `.gh5` can replace `H5RESULTS` for all parameter extraction.

## 7. Reading H5 results with `mplush5`

Canonical extraction:

```r
E <- mplush5::mplus.print.model.results(h5results_path)
```

Expected columns include:
- `Section`
- `Statement`
- `Estimate`
- `S.E.`
- `Estimate/S.E.`
- `Two-Tailed P-Value`
- `Group` (multi-group models)

For categorical outcomes, thresholds are in `Section == "Thresholds"`.
Do not assume an `Intercepts` section exists.

## 8. Multi-group extraction safeguards

When filtering by group, avoid substring matching (for example, `MEN` matches `WOMEN`).
Use exact normalized labels:

```r
grp_match <- function(E, group_label) {
  toupper(trimws(E$Group)) == paste("GROUP", toupper(group_label))
}
```

For group-specific parameters, use strict checks and fail fast if no row matches.

## 9. Save sidecar outputs for reproducibility

After model runs, save any derived tables (for example item parameters, DIF area summaries)
to `RESULTS/` with `save_result()`, named with the analysis id as a prefix.

Examples:
- `spelling_irt_params.csv`
- `girder_area_stats.csv`

This keeps downstream QMD slides and diagnostics stable.

## 10. Download-slide compatibility for `.inp` files

If embedding `.inp` content in HTML downloads, sanitize `FILE = "...dat";`
lines to keep only the data filename basename.
This prevents exposing machine-specific paths in rendered slides.

## 11. Factor score determinacy with categorical variables

**Factor score determinacy is not available when there is at least one categorical dependent variable.**

Mplus does not report R-SQUARE for the latent factor when using categorical indicators with WLSMV estimation. The R-SQUARE section in the output only shows reliability estimates for the observed categorical indicators (proportion of variance explained), not for the latent factor itself.

To compute determinacy for IRT models with categorical items:
1. Extract standardized factor loadings from the STDYX section
2. Manually compute: ρ = √(Σλ²/(Σλ² + Σ(1-λ²)))
3. Square the result (ρ²) to put it on the same scale as coefficient alpha

This computation assumes the factor variance is scaled to 1.

## 12. Package reference

Running Mplus from R:
- `MplusAutomation` from CRAN.

Reading HDF5 output:
- `mplush5` from GitHub (`dougtommet/mplush5`).
- `rhdf5` from Bioconductor for low-level HDF5 access.

DIF-specific post-processing, when an analysis needs it:
- `DIFMagnitude` from GitHub (`rnj0nes/DIFMagnitude`).

## 13. Modification indices output convention

When requesting modification indices for reporting or triage slides, prefer
`MODINDICES(-0)` over `MODINDICES(ALL)` in the Mplus `OUTPUT` statement.

Example:

```r
OUTPUT = "STDYX MODINDICES(-0);"
```

Rationale:
- Keeps the syntax explicit for scripts that extract modification indices.

## 14. One option for releasing constraints: the "DIFFTEST Shuffle"

The DIFFTEST Shuffle is one way to release measurement constraints in a WLSMV
multiple-group CFA. It applies when modification indices flag an item as
non-invariant. Other methods exist, and the analyst chooses among them.

Use this method only when the analyst asks for it. If the analyst has not named a
method, ask which one to use, and offer this one as an option.

Before you start, ask the analyst for these choices and record them in
`RULES_AND_LOGS/DECISIONS.md`:

- the unit of release: the whole item, as below, or one parameter at a time
- the p-value cutoff for the DIFFTEST
- the smallest gain in CFI that counts, if the analyst wants one
- whether a release must meet both criteria or only one
- the layout of the results table

**Premise.** The method treats a **whole item** as non-invariant when *any* of its
measurement parameters (loading, intercept or threshold, residual variance) shows
evidence of DIF. It releases all of that item's measurement parameters across
groups at the same time.

**Procedure.** Let `M_c` be the current (more-restrictive) baseline model.
To test releasing item `k`:

1. Build derivative model `M_d` that frees, across groups, every measurement
   parameter tied to item `k`:
   - continuous indicator: loading + intercept + residual variance
   - categorical indicator: loading + thresholds + scale factor (where applicable)
   All other parameters retain their `M_c` constraints. Save with
   ```
   SAVEDATA: DIFFTEST = <item>_deriv.dat ;
              H5RESULTS = <model>_deriv.h5 ;
   ```
2. Re-fit `M_c` (same constraints, same MODEL block) but add
   ```
   ANALYSIS: DIFFTEST = <item>_deriv.dat ;
   ```
   The output of this re-fit reports the WLSMV χ²-difference test of `M_c`
   nested in `M_d`.

3. Decide with the analyst's criteria, where ΔCFI = CFI(`M_d`) − CFI(`M_c`).
   One possible pair is a DIFFTEST p-value < .05 together with ΔCFI ≥ .010. Use
   these values only if the analyst chooses them.

   If the release does not meet the criteria, `M_c` remains the baseline. Try the
   next candidate item.

4. If accepted, `M_d` becomes the new baseline. Extract its top modification
   indices from H5 (`Model Modification Indices/Results` + `Statements`), apply
   the same filter (e.g. `MEM BY <item>` loadings + `Means/Intercepts/Thresholds`
   for that group), pick the new top item, and repeat from step 1.

**Notes.**
- The DIFFTEST file is **saved by the less-restrictive parent** (`M_d`) and
  **read by the more-restrictive child** (`M_c`). The χ²-difference statistic
  appears in `M_c`'s `.out` under "Chi-Square Test for Difference Testing".
- Reuse the same Mplus `.dat` file across both runs to avoid spurious data
  differences.
- In a large sample, the DIFFTEST alone can flag differences too small to matter.
  A second criterion, such as ΔCFI, guards against that.
- Releasing a whole item matches how many measures are interpreted, item by item.
  The cost is that it also frees parameters that show no evidence of DIF.

**One layout for the results.** The analyst chooses the layout. This one has the
columns in this order:

1. `Comparison`: a text label, such as "Constrained vs Derivative (y2 free)"
2. **Δχ²**: the chi-square difference statistic
3. **Δdf**: the difference in degrees of freedom
4. **p**: the DIFFTEST p-value
5. **ΔCFI**

Δχ², Δdf, and p belong to one test, so they stay together. ΔCFI is a separate
criterion and goes last.

A second table can show the focal-group factor mean and variance under `M_c` and
`M_d`, as "Estimate (SE)", with a `Change` column. It shows whether releasing the
item moved the group comparison as well as the fit indices.
