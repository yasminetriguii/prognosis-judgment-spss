# Data Dictionary

Source: SUPPORT2, UCI Machine Learning Repository, dataset 880 ([landing page](https://archive.ics.uci.edu/dataset/880/support2)), licensed CC BY 4.0. Original study: Knaus et al., 1995 [1]. Variable definitions follow the maintainers' documentation at the [HBiostat repository](https://hbiostat.org/data/repo/supportdesc) [2].

- **Unit:** one row per patient; 9,105 patients, 48 columns.
- **Enrolment:** five U.S. teaching hospitals, Phase I (1989-1991) and Phase II (1992-1994).
- **Measurement day:** physiological and prognostic variables were recorded on study day 3 unless stated otherwise.

SPSS variable names replace `.` with `_` (for example `d.time` becomes `d_time`); `syntax/01_acquire.sps` records both forms in `data/raw/PROVENANCE.json`.

## Source variables

| Variable | Type | Description | Missing (of 9,105) |
|---|---|---|---|
| `id` | integer | Patient identifier | 0 |
| `age` | numeric | Age in years | 0 |
| `death` | 0/1 | Died at any time up to the National Death Index date | 0 |
| `sex` | string | female / male | 0 |
| `hospdead` | 0/1 | Died in hospital | 0 |
| `slos` | days | Days from study entry to discharge | 0 |
| `d_time` | days | Days of follow-up | 0 |
| `dzgroup` | string | Disease group (8 levels) | 0 |
| `dzclass` | string | Disease class: ARF/MOSF, COPD/CHF/Cirrhosis, Cancer, Coma | 0 |
| `num_co` | integer | Number of comorbidities | 0 |
| `edu` | years | Years of education | 1,634 |
| `income` | string | Household income band | 2,982 |
| `scoma` | 0-100 | SUPPORT day-3 coma score (Glasgow-based) | 1 |
| `charges`, `totcst`, `totmcst` | USD | Hospital charges and costs | 172 / 888 / 3,475 |
| `avtisst` | score | Average TISS (therapeutic intervention) days 3-25 | 82 |
| `race` | string | white, black, hispanic, asian, other | 42 |
| `sps` | score | SUPPORT physiology score | 1 |
| `aps` | score | APACHE III physiology score | 1 |
| `surv2m`, `surv6m` | probability | **SUPPORT model** estimate of 2- and 6-month survival | 1 |
| `hday` | day | Hospital day at study entry | 0 |
| `diabetes`, `dementia` | 0/1 | Comorbidity indicators | 0 |
| `ca` | string | Cancer: no / yes / metastatic | 0 |
| `prg2m`, `prg6m` | probability | **Attending physician's** estimate of 2- and 6-month survival | 1,649 / 1,633 |
| `dnr` | string | DNR order: no dnr / dnr before sadm / dnr after sadm | 30 |
| `dnrday` | day | Day of DNR order (negative = before study entry) | 30 |
| `meanbp`, `hrt`, `resp`, `temp` | numeric | Mean arterial pressure, heart rate, respiratory rate, temperature | 1 each |
| `wblc` | 10^3/uL | White blood count | 212 |
| `pafi` | ratio | PaO2/FiO2 | 2,325 |
| `alb`, `bili`, `crea`, `sod` | numeric | Albumin, bilirubin, creatinine, sodium | 3,372 / 2,601 / 67 / 1 |
| `ph`, `glucose`, `bun`, `urine` | numeric | Arterial pH, glucose, BUN, urine output | 2,284 / 4,500 / 4,352 / 4,862 |
| `adlp`, `adls`, `adlsc` | 0-7 | ADL index (patient, surrogate, calibrated surrogate) | 5,641 / 2,867 / 0 |
| `sfdm2` | string | Functional disability at 2 months | 1,400 |

## Derived variables (`syntax/02_prepare.sps`)

| Variable | Definition |
|---|---|
| `died6m` | `death = 1` and `d_time <= 180` |
| `time6`, `event6` | Follow-up censored at 180 days; event indicator (Cox models) |
| `time365`, `event365` | Follow-up censored at 365 days (Kaplan-Meier, life tables) |
| `risk_phys`, `risk_model` | 1 - `prg6m`, 1 - `surv6m` (6-month death risk) |
| `p_phys`, `p_model` | Survival estimates clipped to [0.01, 0.99]; physicians often recorded exactly 0 or 1 |
| `lp_phys`, `lp_model` | Logit of death risk from the clipped estimates |
| `div_prob` | `prg6m - surv6m`; positive means the physician is more optimistic than the model |
| `div_logit` | The same difference on the logit scale |
| `agree_mean` | Mean of the two survival estimates (Bland-Altman x-axis) |
| `phys_band` | `prg6m` banded 0-25 / 26-50 / 51-75 / 76-100% |
| `disagree_cat` | `div_prob` <= -0.20 / within ±0.20 / >= 0.20 |
| `alb_i`, `pafi_i`, `bili_i`, `crea_i`, `bun_i`, `wblc_i`, `ph_i` | Fill-in values for missing physiology: 3.5, 333.3, 1.01, 1.01, 6.51, 9, 7.40 (pH: physiological normal, not a published fill-in) |
| `m_*` | Missing-value indicators for each filled variable |
| `ln_wblc`, `ln_bili`, `ln_crea`, `ln_bun` | Natural log of the filled value (floor 0.1) |
| `female`, `dz_*`, `race_*`, `inc_*`, `dnr_*`, `ca_meta` | Indicator coding for regression |
| `has_prg`, `cohort` | Physician estimate present; primary analytic cohort (n = 7,472) |
| `pc1`-`pc5` | Varimax-rotated principal component scores of 12 physiology measures (`syntax/07_divergence.sps`) |

## References

[1] W. A. Knaus *et al.*, "The SUPPORT prognostic model: Objective estimates of survival for seriously ill hospitalized adults," *Annals of Internal Medicine*, vol. 122, no. 3, pp. 191-203, 1995.

[2] F. E. Harrell Jr., "SUPPORT: Study to Understand Prognoses Preferences Outcomes and Risks of Treatment," Vanderbilt Department of Biostatistics data repository. Available: https://hbiostat.org/data/repo/supportdesc
