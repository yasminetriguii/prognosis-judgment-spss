# Physician Judgment vs. Physiology-Based Prognosis in Serious Illness

**A statistical evaluation in IBM SPSS Statistics of whether a prognostic model adds information to physicians' own survival estimates, and where the two disagree.**

[Technical report (PDF)](report/technical_report.pdf) · [Methodology](docs/methodology.md) · [Development log](DEVELOPMENT_LOG.md) · [Screenshots](docs/screenshots/README.md) · [Data dictionary](docs/data_dictionary.md) · [SPSS syntax](syntax/) · [Project summary](docs/PROJECT_SUMMARY.md) · [Portfolio index](docs/PORTFOLIO.md)

![Pipeline](docs/diagrams/pipeline_architecture.png)

## Problem

Clinical decision-support tools are usually judged on the model alone: its AUC and its calibration. Deployment raises a different question: does the model tell the clinician anything they do not already know? And when the two disagree, which should be trusted?

The SUPPORT study [1] recorded both quantities for the same patients on the same day:

- a physiology-based estimate of 6-month survival;
- the attending physician's own estimate.

It then followed every patient for death. That makes it one of very few public datasets where human and model prognosis can be compared head to head against outcomes.

## Results at a glance

Cohort: 7,472 seriously ill hospitalized adults; 3,468 (46.4%) died within six months.

| Question | Finding | Evidence (SPSS) |
|---|---|---|
| Who discriminates better? | Neither. AUC .787 (physician) vs .785 (model); difference +.001, 95% CI -.010 to .013 | `ROC ANALYSIS` paired design, p = .826 |
| Do they carry the same information? | No. Combined, AUC rises to .826 (+.041, 95% CI .035 to .048) | Paired ROC, z = 12.57, p < .001 |
| Is each source independently prognostic? | Yes, in both directions. Adding the physician to the model: LR χ² = 982 (1 df); adding the model to the physician: LR χ² = 822 | Nested `COXREG` blocks, 180-day horizon |
| Are physicians calibrated? | Overconfident: calibration slope 0.62 vs 0.94 for the model. In the top decile physicians predicted 99.8% mortality against 89.6% observed | `LOGISTIC` calibration slope, decile tables |
| Does it depend on diagnosis? | Not detectably | Interaction LR χ² = 3.99, df = 3, p = .26 (Cox); p = .37 (logistic) |
| Are the effects constant over follow-up? | No. Both hazard ratios attenuate with time (x·ln t: HR .93 and .92 per unit, p < .001) | Time-dependent covariate tests |
| When they disagree by 20 or more points, who is right? | Neither. The truth lies between them (pessimistic physicians: 76.8% predicted, 39.1% model, 55.5% observed) | Crosstab, χ² = 81.3, p < .001 |
| What pushes physicians away from the model? | DNR status (-11.6 to -13.3 points), Black race (-2.3 points), functional impairment, age (+0.2 points/year). Together these add ΔR² = .046 beyond physiology | Hierarchical OLS, HC3 SEs, F(15, 7387) = 24.6 |
| How well do they agree? | Moderately. ICC(A,1) = .53; Bland-Altman limits -55 to +50 points, with proportional bias | `RELIABILITY /ICC`, regression slope .26 |

The discrimination and combination results replicate Knaus et al. [1], who reported equal discrimination and a combined ROC area of 0.82. The calibration-slope, time-varying, divergence and agreement analyses extend that work.

<p align="center"><img src="docs/figures/fig1_calibration.png" width="48%"> <img src="docs/figures/fig3_disagreement.png" width="48%"></p>
<p align="center"><img src="docs/figures/fig2_discrimination.png" width="48%"> <img src="docs/figures/fig6_divergence_drivers.png" width="48%"></p>

## Practical implications

1. **Show both estimates.** The combination outperforms either alone by a margin larger than any difference between them. A decision-support display that hides the clinician's estimate, or replaces it, discards information.
2. **Recalibrate before using clinician estimates in a score.** Physicians rank patients as well as the model but compress toward 0% and 100%. A calibration slope of 0.62 means the log-odds implied by a physician estimate should be shrunk by roughly 40% before it enters a combined risk score.
3. **Treat large disagreement as a signal, not an error.** When the two differ by 20 or more points, outcomes fall between them. A practical rule is to average, or to flag the case for discussion.
4. **Audit non-clinical drivers.** After adjusting for physiology and diagnosis, physicians were more pessimistic for Black patients by about 2.3 percentage points. The effect is small, but any tool that learns from clinician judgment would inherit it. The DNR association runs in an unknown direction: pessimism may prompt DNR orders, or vice versa.

These are statistical findings from 1989-1994 data and are not clinical guidance.

## Data

| Item | Value |
|---|---|
| Source | UCI Machine Learning Repository, [SUPPORT2, id 880](https://archive.ics.uci.edu/dataset/880/support2) (CC BY 4.0); original study [1], documentation [2] |
| Retrieved | Inside SPSS by `syntax/01_acquire.sps` via the [UCI API](https://archive.ics.uci.edu/api/dataset?id=880) |
| Integrity | SHA-256 `9da794bbd5c3a6a816e677cc17535e58c122d9ef4cbefd404489330a9f9cd2de`, 2,599,071 bytes, 9,105 × 48 ([provenance](data/raw/PROVENANCE.json)) |
| Dictionary | [docs/data_dictionary.md](docs/data_dictionary.md) |

Raw data files are not committed; the acquisition syntax downloads and verifies them.

## Methods

Full detail is in [docs/methodology.md](docs/methodology.md).

| Stage | Syntax | Techniques |
|---|---|---|
| Acquire | [`01_acquire.sps`](syntax/01_acquire.sps) | API download, SHA-256, schema-driven `GET DATA` |
| Prepare | [`02_prepare.sps`](syntax/02_prepare.sps) | Outcome definitions, logit transforms, physiology fill-ins with missing-value flags, recode verification |
| Explore | [`03_eda.sps`](syntax/03_eda.sps) | Selection check (t-tests, χ²), distributions, normality tests, Spearman correlations |
| Discrimination and calibration | [`04_discrimination_calibration.sps`](syntax/04_discrimination_calibration.sps) | Paired ROC, calibration slope, decile calibration, Hosmer-Lemeshow, disagreement outcomes |
| Survival | [`05_survival.sps`](syntax/05_survival.sps) | Kaplan-Meier, life tables, nested Cox in both orders, interaction, time-dependent covariate tests, LML plots, partial residuals |
| Logistic | [`06_logistic.sps`](syntax/06_logistic.sps) | Hierarchical blocks, interaction, Box-Tidwell, VIF, residual-and-leverage influence with refit |
| Divergence | [`07_divergence.sps`](syntax/07_divergence.sps) | PCA (KMO, Bartlett, varimax), hierarchical OLS with ΔR², HC3 robust SEs, two sensitivity specifications |
| Agreement | [`08_agreement_nonparametric.sps`](syntax/08_agreement_nonparametric.sps) | ICC (absolute, consistency), Bland-Altman, Wilcoxon, sign test, Kruskal-Wallis, Mann-Whitney, Jonckheere-Terpstra, Bonferroni pairwise |

Not used, and why: MANOVA (there is no set of correlated outcomes) and Cronbach's alpha for scale reliability (the dataset contains no multi-item scale; reliability is addressed as inter-source agreement).

## Validation

[`validation/independent_check.py`](validation/independent_check.py) re-derives 20 headline estimates from the same data with separate implementations: scikit-learn, statsmodels (including `PHReg` with Breslow ties), SciPy and a hand-coded ICC. All 20 match SPSS within rounding ([results](validation/validation_results.csv)). Diagnostics include proportional-hazards tests, influence analysis with refit, collinearity checks, a linearity test for age, and two alternative specifications of the divergence model.

## Repository layout

```
syntax/            SPSS syntax, stages 00-08 (00 runs everything)
tools/             session bootstrap, GitHub sync, clipboard export, figure and diagram generators
results/
  tables/          OMS tab-delimited exports of every SPSS pivot table (reported run)
  spss_output/     where each stage writes its .spv viewer and PDF export (see folder README)
  figure_data/     CSVs written by SPSS for the figures
  key_results.json headline estimates transcribed from SPSS output
validation/        independent re-estimation and comparison table
docs/              research plan, methodology, data dictionary, figures, diagrams, screenshots
report/            technical report (Markdown source and PDF)
```

## Reproducing the analysis

Requirements: IBM SPSS Statistics 26 or later (tested on 31.0) with the Python 3 integration, plus internet access to `archive.ics.uci.edu` and `raw.githubusercontent.com`.

1. Open a new syntax window in SPSS and run:
   ```
   BEGIN PROGRAM PYTHON3.
   import urllib.request as u; exec(u.urlopen('https://raw.githubusercontent.com/yasminetriguii/prognosis-judgment-spss/main/tools/sync.py').read())
   END PROGRAM.
   ```
   This copies the project into `%USERPROFILE%\pjs\prognosis-judgment-spss` and defines the `proj` file handle. If the repository is already cloned locally, set `R` to its path and run `tools/bootstrap.py` instead.
2. Run `INSERT FILE='proj/syntax/00_run_all.sps'.` A full run takes about two minutes and writes `.spv`, PDF, OMS text and CSV outputs under `results/`.
3. Optional:
   - `python validation/independent_check.py data/raw/support2_uci.csv` re-checks the estimates outside SPSS.
   - `python tools/make_figures.py` redraws the figures.

## Limitations

- **Model advantage.** The SUPPORT model was developed on Phase I of this same cohort, which may favour the model on Phase I patients. The dataset does not include the phase indicator needed to restrict to the validation phase.
- **Possible contamination.** The Phase II intervention gave physicians in one arm model-based prognostic information. Where that preceded their recorded estimate, it may have pulled those estimates toward the model and understated disagreement.
- **Missing estimates.** About 18% of patients have no physician estimate. They were slightly sicker by model estimate and coma score, though their mortality did not differ significantly.
- **Apparent performance.** The combined-estimate AUC is not cross-validated. With two predictors and 3,468 events, optimism should be small, but it is not zero.
- **Age of the data.** The data are from 1989-1994; both clinical practice and prognostic models have changed since.

## References

[1] W. A. Knaus *et al.*, "The SUPPORT prognostic model: Objective estimates of survival for seriously ill hospitalized adults," *Ann. Intern. Med.*, vol. 122, no. 3, pp. 191-203, 1995.
[2] F. E. Harrell Jr., "SUPPORT data description," Vanderbilt Biostatistics. https://hbiostat.org/data/repo/supportdesc
[3] E. R. DeLong, D. M. DeLong and D. L. Clarke-Pearson, "Comparing the areas under two or more correlated receiver operating characteristic curves: a nonparametric approach," *Biometrics*, vol. 44, no. 3, pp. 837-845, 1988.
[4] B. Van Calster *et al.*, "Calibration: the Achilles heel of predictive analytics," *BMC Med.*, vol. 17, art. 230, 2019.
[5] N. A. Christakis and E. B. Lamont, "Extent and determinants of error in doctors' prognoses in terminally ill patients: prospective cohort study," *BMJ*, vol. 320, pp. 469-473, 2000.
[6] IBM, "ROC ANALYSIS," *IBM SPSS Statistics Command Syntax Reference*. https://www.ibm.com/docs/SSLVMB_sub/statistics_reference_project_ddita/spss/base/syn_roc_analysis.html

Full reference list: [technical report](report/technical_report.pdf).

## License

Code: MIT. Data: SUPPORT2 via the UCI Machine Learning Repository, CC BY 4.0.
