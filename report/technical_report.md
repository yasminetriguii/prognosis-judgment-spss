---
title: "Physician Judgment vs. Physiology-Based Prognosis in Serious Illness"
subtitle: "Incremental value, calibration and sources of disagreement in 7,472 hospitalized adults: a statistical analysis in IBM SPSS Statistics"
keywords: [prognosis, SUPPORT, Cox regression, ROC analysis, calibration, IBM SPSS Statistics]
author: "Yasmine Trigui"
date: "December 2026"
geometry: margin=2.3cm
fontsize: 11pt
mainfont: "DejaVu Serif"
sansfont: "DejaVu Sans"
monofont: "DejaVu Sans Mono"
linkcolor: blue
urlcolor: blue
toc: true
toc-depth: 2
numbersections: true
header-includes:
  - \usepackage{booktabs}
  - \usepackage{xurl}
  - \usepackage{float}
  - \floatplacement{figure}{H}
  - \usepackage{caption}
  - \captionsetup{font=small,labelfont=bf}
---

\newpage

# Executive summary

Prognostic models in clinical decision support are usually evaluated in isolation. The question an organization faces when deploying one is different: does the model add information to what the treating clinician already knows, and what should happen when the two disagree? This report answers that question with the SUPPORT cohort [1], [2]. For 7,472 seriously ill hospitalized adults, it holds a physiology-based 6-month survival estimate, the attending physician's own estimate recorded on the same day, and follow-up for death. All analyses were executed in IBM SPSS Statistics 31 through version-controlled syntax, and 20 headline estimates were independently re-derived outside SPSS.

**Findings.**

- **Discrimination.** Physicians and the model discriminate six-month mortality equally well: AUC 0.787 vs 0.785, difference 0.001 (95% CI -0.010 to 0.013).
- **Complementary information.** Combining the two raises the AUC to 0.826, a gain of 0.041 (95% CI 0.035 to 0.048). In Cox models each source adds information to the other: likelihood-ratio $\chi^2$ = 982 for adding the physician to the model, 822 for the reverse.
- **Calibration.** Physicians are markedly overconfident (calibration slope 0.62 vs 0.94 for the model). In the highest-risk decile they predicted 99.8% mortality against 89.6% observed.
- **Disagreement.** When the two sources differ by 20 or more percentage points, observed mortality falls between them.
- **Drivers of disagreement.** After adjustment for five physiology components and diagnosis, non-physiological factors explain additional variance in physician-model disagreement ($\Delta R^2$ = 0.046). The main ones are DNR status, functional impairment, age and race.

**Implications.** A decision-support tool should display both estimates, recalibrate clinician estimates before combining them, and treat large disagreement as a reason for review. The headline discrimination result replicates the original SUPPORT investigators' finding [1]. The calibration-slope, time-varying, disagreement and agreement analyses extend it.

# Problem identification

## The deployment question

Machine-learning and statistical prognostic tools are often reported with a single discrimination statistic. That statistic says nothing about whether the tool adds value over the clinician who would use it. If the model and the clinician carry the same information, the tool is redundant. If they carry different information, the combination should outperform either alone, and disagreement between them becomes clinically informative. Getting this wrong has costs in both directions: alert fatigue and automation bias on one side, discarded information on the other.

## Why this matters

Prognosis shapes decisions about life-sustaining treatment, code status and palliative care referral. Physicians' survival estimates are known to be systematically optimistic in terminally ill populations [5]. Calibration, the agreement between predicted and observed risk, is now widely regarded as at least as important as discrimination for clinical use [4]. A tool that is well calibrated but redundant, or complementary but uncalibrated, needs different deployment choices.

## Original concept

The analysis treats the physician as a second prognostic model, with the same evaluation framework applied to both:

- discrimination;
- calibration in the large and calibration slope;
- incremental value in nested time-to-event models;
- agreement and its structure.

It then asks which patient characteristics, beyond physiology, move physician estimates away from the model.

# Existing approaches and relevant research

Knaus et al. [1] developed the SUPPORT model on Phase I patients and validated it in Phase II, comparing its predictions with physicians' independent estimates. They reported similar discrimination, slightly better model calibration, and an improved ROC area of 0.82 when the two were combined. Later work in intensive care found the same pattern: physicians and objective models each discriminate moderately well, and combinations outperform both [7]. Christakis and Lamont [5] documented systematic optimism in physicians' survival predictions for terminally ill patients. Methodological guidance [4], [8] recommends reporting calibration slope and calibration-in-the-large alongside AUC, and comparing correlated AUCs with nonparametric paired tests [3].

What earlier reports did not provide, and this analysis adds:

1. Calibration slopes for both sources on a common scale.
2. Nested Cox likelihood-ratio tests in both directions, with formal proportional-hazards checks.
3. Tests of heterogeneity by disease class.
4. A regression decomposition of disagreement into physiological and non-physiological components with heteroskedasticity-robust inference.
5. Formal agreement statistics (ICC, Bland-Altman with proportional bias).

# Dataset acquisition and justification

## Source and integrity

SUPPORT2 is distributed by the UCI Machine Learning Repository (dataset 880, CC BY 4.0) [9]. Acquisition is scripted inside SPSS (`syntax/01_acquire.sps`):

1. Query the UCI API for the file location.
2. Download the CSV.
3. Compute SHA-256 and record the provenance in `data/raw/PROVENANCE.json`.
4. Generate a `GET DATA` command from the file header.

Two independent retrievals produced the same hash (`9da794bb...a9f9cd2de`, 2,599,071 bytes, 9,105 rows × 48 columns).

## Justification

The dataset is suited to the question for four reasons:

- **Paired estimates:** both estimates exist for the same patients and were recorded on the same study day.
- **Hard outcome:** death is ascertained through the National Death Index.
- **Size:** 3,468 deaths within six months in the analytic cohort.
- **Clinical breadth:** nine serious diagnoses in four disease classes.

The physiology variables needed to adjust for illness severity are also present.

# Data preparation

Preparation is fully scripted (`syntax/02_prepare.sps`) and verified with crosstabs of every recode against its source string.

- **Outcomes.** `died6m` = death within 180 days. For Cox models, follow-up is censored at 180 days (`time6`) to match the prediction horizon.
- **Exposures.** Survival probabilities are converted to death risk and, after clipping to [0.01, 0.99], to the logit scale. 870 physician estimates (11.6%) fell outside this range, including 503 recorded as exactly 0% or 100%, which would otherwise give infinite logits.
- **Disagreement.** `div_prob` = physician minus model survival estimate, in probability units; positive means the physician is more optimistic.
- **Missing physiology.** Normal-range fill-ins published by the dataset maintainers [2] are used, each with a missing-value indicator. pH has no published value, so 7.40 is used. Income (30.8% missing) is kept as an explicit category.
- **Cohort.** The 7,472 patients (82.1%) with both estimates.

Table: Cohort characteristics (n = 7,472).

| Characteristic | Value |
|---|---|
| Age, mean (SD) | 62.7 (15.7) years |
| Female | 44.6% |
| Disease class: ARF/MOSF; COPD/CHF/Cirrhosis; Cancer; Coma | 47.6%; 30.9%; 15.2%; 6.3% |
| Six-month mortality (overall; by class) | 46.4%; 48.7%, 32.6%, 56.6%, 72.8% |
| Physician 6-month survival estimate, mean (median) | 0.500 (0.50) |
| Model 6-month survival estimate, mean (median) | 0.525 (0.58) |
| DNR order after study entry | 32.7% |

The patients excluded for lacking a physician estimate had similar six-month mortality (48.8% vs 46.4%; $\chi^2$ = 3.08, p = 0.079). They were slightly sicker by the model estimate (mean difference -0.025, 95% CI -0.040 to -0.011) and by coma score.

# Mathematical and technical foundations

**Discrimination.** The AUC equals $P(\hat r_i > \hat r_j)$ for a randomly chosen patient $i$ who died and patient $j$ who survived. Correlated AUCs are compared with the nonparametric covariance estimator of DeLong et al. [3], as implemented in SPSS `ROC ANALYSIS` with a paired design.

**Calibration slope.** Fitting $\operatorname{logit} P(Y=1) = \alpha + \beta\,\operatorname{logit}(\hat r)$ gives $\beta$:

- $\beta = 1$: the estimate's spread is correct;
- $\beta < 1$: predictions are too extreme (overconfidence);
- $\beta > 1$: predictions are too timid.

**Incremental value.** For nested Cox models $M_0 \subset M_1$, the statistic $-2(\ell_0 - \ell_1)$ is asymptotically $\chi^2$ with degrees of freedom equal to the added parameters. Both nesting orders are reported. Ties are handled with the Breslow approximation.

**Proportional hazards.** A covariate $x$ is tested by adding $x \cdot \ln t$ as a time-dependent covariate. A coefficient different from zero indicates a hazard ratio that changes over follow-up.

**Agreement.** ICC(A,1) for two fixed sources is
$$\frac{MS_R - MS_E}{MS_R + (k-1)MS_E + \tfrac{k}{n}(MS_C - MS_E)},$$
with Bland-Altman limits of $\bar d \pm 1.96\,s_d$.

**Robust inference.** For the disagreement regression, HC3 standard errors use $(X^\top X)^{-1} X^\top \operatorname{diag}\!\big(\hat e_i^2/(1-h_{ii})^2\big) X (X^\top X)^{-1}$ [10].

# System architecture

SPSS Statistics runs as a published application inside the university's Horizon virtual lab. The environment imposed three constraints:

1. Keyboard modifiers and clipboard paste are unreliable through the browser client.
2. The SPSS-bundled Python could not verify the certificate chain for GitHub's archive endpoint.
3. Files on the lab profile are not directly reachable from outside.

The architecture below addresses all three. Code lives in the Git repository. A single-line loader fetches each file listed in a manifest from `raw.githubusercontent.com`, and SPSS output tables travel back through OMS text exports and the client's clipboard synchronization.

![Execution architecture: code flows from the repository into the SPSS session; results return as OMS tables and SPSS-written CSVs.](../docs/diagrams/pipeline_architecture.png){width=100%}

# Development methodology

Development followed the stages recorded in `DEVELOPMENT_LOG.md` and the commit history:

1. Research plan and hypotheses written first.
2. Acquisition and preparation implemented and verified.
3. Exploratory analysis.
4. Modelling stages.
5. Debugging.
6. A clean end-to-end run from a fresh sync, from which all reported numbers are taken.
7. Independent validation.

Every model is pre-specified in syntax; no stepwise selection is used.

# Implementation details

Table: Analysis stages and SPSS procedures.

| Stage | Main SPSS procedures |
|---|---|
| 03 Explore | `T-TEST`, `CROSSTABS`, `EXAMINE`, `NONPAR CORR`, `MEANS` |
| 04 Discrimination and calibration | `ROC ANALYSIS /DESIGN PAIR=TRUE`, `LOGISTIC REGRESSION`, `RANK /NTILES`, `AGGREGATE` |
| 05 Survival | `KM`, `SURVIVAL`, `COXREG` (blocks, interaction, `TIME PROGRAM`, `/PLOT=LML`, `/SAVE=PRESID`) |
| 06 Logistic | `LOGISTIC REGRESSION` (blocks, interaction, saved diagnostics), `REGRESSION /STATISTICS COLLIN` |
| 07 Divergence | `FACTOR` (PCA, varimax), `REGRESSION` with change statistics, `UNIANOVA /ROBUST=HC3` |
| 08 Agreement | `RELIABILITY /ICC`, `NPAR TESTS` (Wilcoxon, sign, K-W, M-W, J-T), `NPTESTS` |

Each stage opens a named viewer, captures every pivot table with OMS, and saves a `.spv` file and a PDF export.

![SPSS session: paired ROC analysis output (Stage 04).](../docs/screenshots/10_stage04_paired_roc_curves.png){width=85%}

![SPSS session: data acquisition log with SHA-256 and the variable dictionary generated on import (Stage 01).](../docs/screenshots/05_stage01_provenance_sha256.png){width=85%}

# Experiments and testing

**Diagnostics.**

- Proportional hazards: time-dependent covariates, log-minus-log curves by stratum, partial residuals.
- Linearity of age in the logit: Box-Tidwell, p = 0.934.
- Collinearity: maximum VIF 1.52 in the outcome models and 3.71 in the disagreement model; condition indices below 17.
- Influence: standardized residual or leverage criterion, with refit.

**Sensitivity analyses.** The disagreement model was refitted:

- on the logit scale;
- with raw physiology and missing-value indicators in place of principal components.

Key coefficients were stable across all three specifications (for example, DNR after study entry: -0.116, -0.118 and -0.876 on the logit scale).

**Independent validation.** Twenty quantities were re-derived outside SPSS:

- cohort counts, AUCs, odds ratios and calibration slopes;
- Cox hazard ratios and likelihood-ratio tests;
- ICC, the Wilcoxon statistic, and regression coefficients.

All agree within rounding. An initial Cox comparison differed by about 20 $\chi^2$ units because the reference library used Efron rather than Breslow ties. Matching the tie method closed the gap to below 0.02, which confirms the source of the discrepancy.

**Defects found and corrected during testing.**

- Three comments ending in "?" silently absorbed the following command.
- An unsupported `AGGREGATE` function.
- A Cook's-distance threshold that flagged 40% of cases in the logistic model and produced quasi-separation on refit.

Each is documented with its fix in the development log.

# Results and interpretation

## Discrimination and calibration (RQ1, RQ3)

Physician and model estimates discriminate equally (table below). The combined logistic model, with odds ratios of 1.95 for the model logit and 1.56 for the physician logit, raises discrimination substantially. Both sources overestimate risk slightly on average (physician mean 0.500 and model 0.475, against 0.464 observed). The physician calibration slope of 0.62 shows predictions that are too extreme at both ends (decile calibration figure). The model slope of 0.94 is close to ideal.

Table: Discrimination and calibration.

| Estimate | AUC (95% CI) | Calibration slope (SE) | Mean predicted risk |
|---|---|---|---|
| Physician | 0.787 (0.776-0.797) | 0.624 (0.018) | 0.500 |
| Model | 0.785 (0.775-0.796) | 0.942 (0.027) | 0.475 |
| Combined (logistic) | 0.826 (0.817-0.836) | (fitted) | (fitted) |

Discrimination did not differ significantly between sources within any disease class. The largest gap was in coma, where physicians led by 0.027 (p = 0.32).

![AUC with 95% confidence intervals.](../docs/figures/fig2_discrimination.png){width=78%}

![Decile calibration of physician and model estimates.](../docs/figures/fig1_calibration.png){width=70%}

## Incremental value over time (RQ2, H2, H3)

In Cox models for death within 180 days (3,468 events), adjusted for age and disease class:

- Each source adds substantially to the other (LR $\chi^2$ = 982 and 822, 1 df each).
- In the joint model, a one-unit increase in the logit of predicted risk carries a hazard ratio of 1.43 (1.40-1.46) for the model and 1.34 (1.32-1.36) for the physician.
- The physician-by-disease-class interaction was not significant ($\chi^2$ = 3.99, df = 3, p = 0.26), and stratum-specific hazard ratios were similar (physician 1.31-1.39).
- Both effects attenuate with follow-up time (HR for $x \cdot \ln t$: 0.93 physician, 0.92 model; p < 0.001), as expected for estimates made on day 3: early deaths are more predictable than late ones.

Logistic models confirm the block result ($\chi^2$ = 709). The conclusions held after removing 322 influential cases.

![Life-table survival by physician estimate band (log-rank $\chi^2$ = 2,677, df = 3).](../docs/figures/fig4_survival_by_band.png){width=78%}

## When the sources disagree

The physician was 20 or more points more pessimistic than the model for 24.5% of patients, and 20 or more points more optimistic for 18.5%.

- **Physician more pessimistic:** observed mortality 55.5%, between the physician's 76.8% and the model's 39.1%.
- **Physician more optimistic:** observed 42.6%, between the physician's 25.5% and the model's 61.3%.

Neither source dominates, which is the empirical basis for the combined estimate's advantage.

![Predicted and observed mortality by disagreement category.](../docs/figures/fig3_disagreement.png){width=75%}

## What drives disagreement (RQ4, H5)

**Physiology components.** Principal component analysis of 12 physiology measures (KMO = 0.598; Bartlett $\chi^2$ = 4,820, p < 0.001) retained five varimax-rotated components explaining 55.1% of variance:

1. systemic stress;
2. renal function;
3. hepatic and synthetic function;
4. acid-base and haemodynamic status;
5. leukocyte count.

The modest KMO and flat eigenvalue profile mean the components serve as orthogonal adjustment variables, not as latent constructs.

**Variance explained.** Physiology components, disease class and coma score explained 2.6% of variance in disagreement. Adding non-physiological patient factors explained a further 4.6% (F(15, 7387) = 24.6, p < 0.001).

**Coefficients.** With HC3 standard errors:

| Factor | Effect on physician estimate relative to the model (95% CI) |
|---|---|
| DNR before study entry | -13.3 points (-17.1 to -9.5) |
| DNR after study entry | -11.6 points (-13.1 to -10.1) |
| Black race (vs white) | -2.3 points (-4.0 to -0.6) |
| Each ADL impairment | -0.5 points |
| Each year of age | +0.2 points (the model penalizes age more steeply than physicians do) |

Income was not associated with disagreement after adjustment, although an unadjusted Jonckheere-Terpstra trend was significant (z = 3.38). The DNR association cannot be given a causal direction: physician pessimism may prompt DNR orders as plausibly as the reverse.

![Adjusted shifts in physician estimates relative to the model (HC3 95% CI).](../docs/figures/fig6_divergence_drivers.png){width=80%}

## Agreement (RQ5, H4, H6)

**Agreement statistics.** Absolute-agreement ICC(A,1) is 0.528 (0.511-0.545), which is moderate. The Bland-Altman bias is -2.5 points, with limits of agreement from -55 to +50 points.

**Proportional bias.** Regressing the difference on the mean gives a slope of 0.26 (0.235-0.284): physicians sit below the model for poor-prognosis patients and above it for good-prognosis patients. This is the same overconfidence seen in the calibration slope, viewed from a different angle.

**Rank tests.** The Wilcoxon signed-rank test confirms a systematic difference (z = -7.15, p < 0.001). The effect size is small (r = 0.08) and concentrated in COPD/CHF/cirrhosis and coma.

![Binned Bland-Altman plot with proportional bias.](../docs/figures/fig5_bland_altman.png){width=75%}

# Performance evaluation

Table: Hypotheses and outcomes.

| Hypothesis | Outcome |
|---|---|
| H1: both AUC > 0.5; AUCs differ | Both well above 0.5; no difference (p = 0.83). Partially supported |
| H2: physician adds to model in Cox | Supported (LR $\chi^2$ = 982) |
| H3: physician effect differs by disease | Not supported (p = 0.26) |
| H4: estimates differ in distribution | Supported overall; concentrated in two disease classes |
| H5: non-physiological factors explain disagreement | Supported ($\Delta R^2$ = 0.046) |
| H6: agreement moderate | Supported (ICC 0.53) |

# Limitations

- **Model advantage on development data.** The SUPPORT model was developed on Phase I of this cohort, and the dataset lacks the phase indicator needed to restrict the analysis to validation patients.
- **Possible contamination.** Phase II intervention physicians received model-based prognostic information, which may have narrowed disagreement in that arm.
- **Non-random missing estimates.** 18% of patients lack a physician estimate, and they are modestly sicker.
- **Apparent performance.** The combined AUC is not cross-validated, although optimism should be small with two predictors and 3,468 events.
- **Hosmer-Lemeshow.** The test rejects for both sources at this sample size; calibration is therefore judged from slopes and plots.
- **Age of the data.** The data are from 1989-1994; clinical practice and model families have changed since.

# Future development

- **External validation.** Repeat the evaluation in a contemporary cohort that pairs an electronic-health-record model with clinician estimates.
- **Optimism correction.** Fit the combined model with bootstrap internal validation (or cross-validation), and add decision-curve analysis to express net benefit at clinically relevant thresholds.
- **Time-varying effects.** Model them explicitly (for example, piecewise or spline-based Cox models) rather than testing for them.
- **Equity audit.** Investigate the race association with physician-level clustering. The SUPPORT data do not identify physicians, so this requires a different source.

# References

[1] W. A. Knaus, F. E. Harrell, J. Lynn *et al.*, "The SUPPORT prognostic model: Objective estimates of survival for seriously ill hospitalized adults," *Annals of Internal Medicine*, vol. 122, no. 3, pp. 191-203, 1995. [Online]. Available: <https://www.rand.org/pubs/external_publications/EP19950201.html>

[2] F. E. Harrell Jr., "SUPPORT: Study to Understand Prognoses Preferences Outcomes and Risks of Treatment, data description," Vanderbilt University Department of Biostatistics. [Online]. Available: <https://hbiostat.org/data/repo/supportdesc>

[3] E. R. DeLong, D. M. DeLong, and D. L. Clarke-Pearson, "Comparing the areas under two or more correlated receiver operating characteristic curves: a nonparametric approach," *Biometrics*, vol. 44, no. 3, pp. 837-845, 1988.

[4] B. Van Calster, D. J. McLernon, M. van Smeden, L. Wynants, and E. W. Steyerberg, "Calibration: the Achilles heel of predictive analytics," *BMC Medicine*, vol. 17, art. 230, 2019.

[5] N. A. Christakis and E. B. Lamont, "Extent and determinants of error in doctors' prognoses in terminally ill patients: prospective cohort study," *BMJ*, vol. 320, no. 7233, pp. 469-473, 2000.

[6] D. R. Cox, "Regression models and life-tables," *Journal of the Royal Statistical Society, Series B*, vol. 34, no. 2, pp. 187-220, 1972.

[7] L. Minne, T. Toma, E. de Jonge, and A. Abu-Hanna, "Assessing and combining repeated prognosis of physicians and temporal models in the intensive care," *Artificial Intelligence in Medicine*, vol. 57, no. 2, pp. 111-117, 2013, doi: 10.1016/j.artmed.2012.08.005.

[8] E. W. Steyerberg, *Clinical Prediction Models: A Practical Approach to Development, Validation, and Updating*, 2nd ed. Cham, Switzerland: Springer, 2019.

[9] UCI Machine Learning Repository, "SUPPORT2," dataset 880, CC BY 4.0. [Online]. Available: <https://archive.ics.uci.edu/dataset/880/support2>

[10] J. S. Long and L. H. Ervin, "Using heteroscedasticity consistent standard errors in the linear regression model," *The American Statistician*, vol. 54, no. 3, pp. 217-224, 2000.

[11] K. O. McGraw and S. P. Wong, "Forming inferences about some intraclass correlation coefficients," *Psychological Methods*, vol. 1, no. 1, pp. 30-46, 1996.

[12] J. M. Bland and D. G. Altman, "Statistical methods for assessing agreement between two methods of clinical measurement," *The Lancet*, vol. 327, no. 8476, pp. 307-310, 1986.

[13] IBM Corporation, "ROC ANALYSIS," *IBM SPSS Statistics Command Syntax Reference*. [Online]. Available: <https://www.ibm.com/docs/SSLVMB_sub/statistics_reference_project_ddita/spss/base/syn_roc_analysis.html>

[14] Project repository and analysis files. [Online]. Available: <https://github.com/yasminetriguii/prognosis-judgment-spss>
