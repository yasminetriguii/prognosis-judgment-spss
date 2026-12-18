# Statistical Methodology

All analyses were executed in IBM SPSS Statistics 31.0 through syntax (`syntax/01`-`08`). Python appears in two roles only: inside SPSS (`BEGIN PROGRAM PYTHON3`) for data download, file handling and moving result tables out of the remote session, and outside SPSS for an independent re-estimation of headline numbers (`validation/`) and for drawing figures from SPSS-exported data (`tools/make_figures.py`).

## 1. Design and cohort

Retrospective secondary analysis of the SUPPORT prospective cohort. The primary cohort is the 7,472 of 9,105 patients with a recorded physician 6-month survival estimate (`prg6m`) and model estimate (`surv6m`). Stage 03 compares included and excluded patients on mortality, disease class, DNR status, severity scores and the model estimate.

## 2. Outcomes

- **Binary:** death within 180 days of study entry (`died6m`), matching the horizon of both estimates.
- **Time-to-event:** days to death, administratively censored at 180 days for Cox models (`time6`). The 365-day version is used for descriptive Kaplan-Meier curves and life tables.

## 3. Exposure representation

Both estimates are survival probabilities. For modelling they are converted to death risk and then to the logit scale after clipping to [0.01, 0.99]. Physicians frequently recorded exactly 0% or 100%, and the clip keeps those logits finite. On the logit scale a calibration slope of 1 means the estimates are neither too extreme nor too timid. ROC analyses use the unclipped risks, because AUC depends only on ranks.

## 4. Methods by research question

| RQ | Question | SPSS procedure | Rationale |
|---|---|---|---|
| RQ1 | Discrimination | `ROC ANALYSIS ... /DESIGN PAIR=TRUE` | Nonparametric AUC with a paired comparison, because both estimates come from the same patients |
| RQ1 | Combined value | `LOGISTIC REGRESSION` on both logits, then a paired ROC of the fitted probability against the model | Apparent performance of the combination, the quantity a decision-support tool would deploy |
| RQ2 | Incremental value over time | `COXREG` with nested `/METHOD=ENTER` blocks in both orders | The block chi-square is a likelihood-ratio test of each source's added information, adjusted for age and disease class |
| RQ2 | Proportional hazards | `TIME PROGRAM` with `T_COV_ = x * LN(T_)`; stratified `/PLOT=LML`; partial residuals against time | Tests whether hazard ratios change across follow-up |
| RQ3 | Calibration | Calibration-in-the-large (`MEANS`), calibration slope (`LOGISTIC` on each logit), decile tables (`RANK /NTILES`), Hosmer-Lemeshow | Separates systematic bias from over- or under-confidence |
| H3 | Heterogeneity by disease | Interaction blocks (`lp_phys * dzclass_n`) in Cox and logistic models; stratified fits | Tests whether physician information is worth more in some diagnoses |
| RQ4 | Drivers of divergence | `FACTOR` (PCA, varimax, Kaiser criterion) on 12 physiology measures, then hierarchical `REGRESSION` with a block R-squared change test; `UNIANOVA /ROBUST=HC3` | Separates physiology from non-physiological patient factors; HC3 guards against heteroskedasticity in a bounded outcome |
| RQ5 | Agreement | `RELIABILITY /ICC=MODEL(MIXED) TYPE(ABSOLUTE)`; Bland-Altman limits; proportional-bias regression | The two sources are treated as fixed raters of the same quantity |
| H4 | Distributional differences | `NPAR TESTS /WILCOXON`, `/SIGN`, `/K-W`, `/M-W`, `/J-T`; `NPTESTS` pairwise comparisons with Bonferroni adjustment | Estimates are bounded and heaped on a 0.1 grid, so rank methods avoid normality assumptions |

## 5. Missing data

Physiological variables use the normal-range fill-in values published by the dataset maintainers. pH has no published fill-in, so 7.40 is used, and every filled variable carries a missing-value indicator. A sensitivity regression enters the raw physiology block plus those indicators in place of the components. Income is missing for 30.8% of the cohort and is modelled as an explicit "not recorded" category rather than dropped. Race (33 cases) and DNR status (26 cases) are handled listwise.

## 6. Diagnostics and robustness

- **Logistic regression:** Hosmer-Lemeshow test; Box-Tidwell test for linearity of age in the logit; collinearity (tolerance, VIF, condition indices); influence.
- **Influence rule:** cases with a standardized Pearson residual beyond ±3, or leverage above 3p/n (p = 7), are flagged and the model is refitted without them. An initial 4/n Cook's-distance rule was rejected because the SPSS logistic Cook analog is not on the linear-regression scale; it flagged about 40% of cases (see `DEVELOPMENT_LOG.md`).
- **Linear regression:** residual histograms and normal probability plots, standardized residuals, Cook's distance, leverage, VIF, and HC3 standard errors.
- **Scale and specification sensitivity:** the divergence regression is repeated on the logit scale and with raw physiology in place of the components.

## 7. Inference conventions

Two-sided tests at alpha = 0.05 with 95% confidence intervals. With n = 7,472, very small effects reach significance, so interpretation rests on effect sizes and confidence intervals. Hosmer-Lemeshow p-values in particular are read alongside the calibration plots, because the test rejects trivial miscalibration at this sample size.

## 8. Independent validation

`validation/independent_check.py` re-derives 20 headline quantities from the same data using separate implementations: scikit-learn AUC, statsmodels logistic and OLS models, statsmodels `PHReg` with Breslow ties to match `COXREG`, a hand-coded ICC(A,1), and SciPy's Wilcoxon test. All 20 agree with the SPSS output within rounding tolerance (`validation/validation_results.csv`). A first pass using lifelines (Efron ties) differed on the Cox likelihood-ratio statistics by about 20 chi-square units. That difference is a known tie-handling effect, and the check was switched to Breslow to compare like with like.
