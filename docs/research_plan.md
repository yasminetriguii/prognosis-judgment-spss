# Research Plan

## Problem

Clinicians caring for seriously ill hospitalized adults make decisions about life-sustaining treatment, code status and palliative care referral with an implicit estimate of how long the patient is likely to live. Statistical prognostic models offer an explicit alternative. The practical question for any organization deploying a clinical decision support tool is not whether a model is accurate in isolation, but whether it adds information beyond what the treating physician already knows, where the two disagree, and which of them is right when they do.

The SUPPORT study (Study to Understand Prognoses, Preferences, Outcomes and Risks of Treatment) recorded both quantities for the same patients on the same day: a physiology-based model estimate of 2- and 6-month survival, and the attending physician's own estimate. Follow-up for death extends up to several years, which makes it possible to evaluate both estimates against observed survival.

## Research questions

**RQ1. Discrimination.** How well do the physician estimate and the physiology-based model estimate each separate patients who die within six months from those who survive, and is the difference between them statistically meaningful?

**RQ2. Incremental value.** Does the physician estimate carry prognostic information that is independent of the model estimate (and vice versa), once both are entered in the same time-to-event model?

**RQ3. Calibration.** Are physician estimates systematically optimistic or overconfident relative to observed outcomes, and does this differ by disease class?

**RQ4. Sources of divergence.** After accounting for acute physiology and diagnosis, do patient characteristics that are not part of the physiology model (age, functional status, DNR status, income, race, comorbidity burden) shift physician estimates away from the model?

**RQ5. Agreement.** How closely do the two sources agree on the probability scale, and where on that scale does disagreement concentrate?

## Hypotheses

| ID | Hypothesis | Primary test |
|----|-----------|--------------|
| H1 | Both estimates discriminate 6-month mortality better than chance (AUC > 0.5); the two AUCs differ. | Paired ROC comparison (ROC ANALYSIS, PAIR=TRUE) |
| H2 | Adding the physician estimate to a Cox model already containing the model estimate, age and disease class improves fit. | Likelihood-ratio change in -2LL between nested Cox blocks |
| H3 | The physician estimate's association with mortality differs across disease classes. | Block test of physician estimate x disease class interaction (Cox and logistic) |
| H4 | Physician and model estimates differ in central tendency, overall and within disease class. | Wilcoxon signed-rank; Kruskal-Wallis on the paired difference |
| H5 | Non-physiological patient factors explain variance in physician-model divergence beyond physiology and diagnosis. | Hierarchical linear regression, R-squared change, HC3 robust inference |
| H6 | Absolute agreement between the two sources is moderate rather than high. | Two-way mixed intraclass correlation (absolute agreement); Bland-Altman limits |

All tests are two-sided at alpha = 0.05. Because several families of tests are reported, effect sizes and confidence intervals are treated as the primary evidence and p-values as secondary.

## Unit of analysis and cohort

One row per patient (n = 9,105). The primary analytic cohort is patients with a recorded physician 6-month estimate. Patients without a physician estimate are compared against the cohort to assess selection.

## Outcome definitions

- `died6m`: death within 180 days of study entry.
- `time6` / `event6`: follow-up administratively censored at 180 days, for time-to-event models aligned with the 6-month prediction horizon.
- Full follow-up (`d_time`, `death`) for Kaplan-Meier description.

## Analysis plan

1. Acquisition from the UCI Machine Learning Repository with SHA-256 recorded at download.
2. Preparation: recoding, physiological fill-in values recommended by the dataset maintainers, logit transforms of probabilities, cohort flags.
3. Exploratory analysis and selection check.
4. Discrimination and calibration (ROC, calibration regression, decile calibration tables).
5. Survival analysis (Kaplan-Meier, nested Cox models, interaction, proportional hazards checks).
6. Logistic regression with interaction and case diagnostics.
7. Principal component analysis of acute physiology; hierarchical regression on divergence.
8. Agreement and nonparametric comparisons.

## Methods considered and not used

- **MANOVA:** the outcomes of interest are one binary/time-to-event outcome and one continuous divergence measure; there is no set of correlated dependent variables whose joint mean structure is the question.
- **Exploratory factor analysis of a questionnaire / Cronbach's alpha:** the dataset contains no multi-item scale. Reliability is instead addressed as inter-source agreement (ICC).
- **Stepwise selection:** avoided; all models are pre-specified.
