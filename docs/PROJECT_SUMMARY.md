# Project Summary

## Portfolio overview

The SUPPORT study recorded two 6-month survival estimates for the same 7,472 seriously ill hospitalized adults: a physiology-based model's and the attending physician's. Their deaths were then followed. This project uses those data, in IBM SPSS Statistics, to test whether the model adds anything to clinical judgment.

- **Discrimination:** the two sources rank patients equally well (AUC 0.787 vs 0.785).
- **Complementary information:** combined, they reach 0.826, and in nested Cox models each adds substantial information to the other.
- **Calibration:** physicians are overconfident, with a calibration slope of 0.62 against 0.94 for the model.
- **Disagreement:** when the two disagree by 20 or more points, outcomes fall between them. After adjusting for physiology, DNR status, functional status, age and race shift physician estimates relative to the model.

All modelling runs from version-controlled SPSS syntax with provenance-checked data. Twenty headline estimates were independently re-derived outside SPSS.

## Resume

**Physician vs. Model Prognosis in Serious Illness** | IBM SPSS Statistics, Python, Git

- Compared physician and physiology-model 6-month survival estimates for 7,472 hospitalized adults in IBM SPSS Statistics. Methods included paired ROC analysis, nested Cox and logistic regression with interaction and proportional-hazards tests, calibration slopes, PCA and HC3-robust hierarchical regression.
- Showed equal discrimination (AUC 0.787 vs 0.785) but complementary information (combined AUC 0.826; likelihood-ratio χ² = 982), and quantified physician overconfidence (calibration slope 0.62 vs 0.94).
- Built a reproducible pipeline: scripted data acquisition with SHA-256 provenance, eight SPSS syntax stages with OMS table export, and independent re-estimation of 20 results in Python that matched SPSS within rounding.

## LinkedIn

**Physician vs. Model Prognosis in Serious Illness**

Most evaluations of clinical prediction models report how accurate the model is. This project asked a different question: does a model add anything to what the physician already knows?

The analysis used the SUPPORT study, where 7,472 seriously ill hospitalized adults had both a physiology-based survival estimate and their physician's own estimate recorded on the same day. In IBM SPSS Statistics I compared the two using paired ROC analysis, nested Cox regression, calibration slopes, principal component analysis and robust regression.

- **Same ranking ability, different information:** physicians and the model ranked patients equally well, but carried different information, and combining them raised the AUC from 0.785 to 0.826.
- **Overconfidence:** physicians' estimates were too extreme at both ends.
- **Disagreement:** when the two disagreed sharply, the outcome usually landed in between.
- **Non-physiological factors:** after accounting for physiology, DNR status, functional status, age and race shifted physician estimates relative to the model.

The full pipeline is scripted and reproducible, and the headline estimates were checked against an independent implementation.

Repository: https://github.com/yasminetriguii/prognosis-judgment-spss
