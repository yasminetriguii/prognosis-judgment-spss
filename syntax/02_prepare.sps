* Encoding: UTF-8.
* =============================================================================
* 02_prepare.sps
* Build the analytic file: outcome definitions, categorical recodes,
* probability transforms, physician-model divergence, physiological fill-in
* values, cohort flags and analysis dummies.
* Input : proj/data/processed/support2_raw.sav
* Output: proj/data/processed/support2_analytic.sav
* =============================================================================.

OUTPUT NEW NAME=s02.
TITLE 'Stage 02 - Data preparation'.

GET FILE='proj/data/processed/support2_raw.sav'.
DATASET NAME support2 WINDOW=FRONT.

* ---------------------------------------------------------------- outcomes.
COMPUTE died6m   = (death = 1 AND d_time <= 180).
COMPUTE time6    = MIN(d_time, 180).
COMPUTE event6   = died6m.
COMPUTE time365  = MIN(d_time, 365).
COMPUTE event365 = (death = 1 AND d_time <= 365).
FORMATS died6m event6 event365 (F1.0) time6 time365 (F4.0).

* ---------------------------------------------------- categorical recodes.
* String values are trimmed before matching so that padding cannot cause misses.
STRING #s (A40).
COMPUTE #s = LOWER(LTRIM(RTRIM(sex))).
RECODE #s ('female'=1) ('male'=0) (ELSE=SYSMIS) INTO female.

COMPUTE #s = RTRIM(LTRIM(dzclass)).
RECODE #s ('ARF/MOSF'=1) ('COPD/CHF/Cirrhosis'=2) ('Cancer'=3) ('Coma'=4) (ELSE=SYSMIS) INTO dzclass_n.

COMPUTE #s = RTRIM(LTRIM(dzgroup)).
RECODE #s ('ARF/MOSF w/Sepsis'=1) ('MOSF w/Malig'=2) ('CHF'=3) ('COPD'=4)
  ('Cirrhosis'=5) ('Lung Cancer'=6) ('Colon Cancer'=7) ('Coma'=8) (ELSE=SYSMIS) INTO dzgroup_n.

COMPUTE #s = LOWER(RTRIM(LTRIM(race))).
RECODE #s ('white'=1) ('black'=2) ('hispanic'=3) ('asian'=4) ('other'=5) (ELSE=SYSMIS) INTO race_n.

COMPUTE #s = LOWER(RTRIM(LTRIM(income))).
RECODE #s ('under $11k'=1) ('$11-$25k'=2) ('$25-$50k'=3) ('>$50k'=4) (ELSE=9) INTO income_n.

COMPUTE #s = LOWER(RTRIM(LTRIM(dnr))).
RECODE #s ('no dnr'=0) ('dnr before sadm'=1) ('dnr after sadm'=2) (ELSE=SYSMIS) INTO dnr_n.

COMPUTE #s = LOWER(RTRIM(LTRIM(ca))).
RECODE #s ('no'=0) ('yes'=1) ('metastatic'=2) (ELSE=SYSMIS) INTO ca_n.
EXECUTE.

* ------------------------------------------------ prognostic probabilities.
* risk_* are unclipped 6-month death probabilities used for ROC analysis.
* p_* are survival probabilities clipped to [0.01, 0.99] so that logits are
* finite; physicians frequently recorded 0 or 1 exactly.
COMPUTE risk_phys  = 1 - prg6m.
COMPUTE risk_model = 1 - surv6m.
COMPUTE p_phys  = MIN(MAX(prg6m, 0.01), 0.99).
COMPUTE p_model = MIN(MAX(surv6m, 0.01), 0.99).
COMPUTE lp_phys  = LN((1 - p_phys)  / p_phys).
COMPUTE lp_model = LN((1 - p_model) / p_model).

* Divergence: positive = physician more optimistic than the model.
COMPUTE div_prob  = prg6m - surv6m.
COMPUTE div_logit = lp_model - lp_phys.
COMPUTE agree_mean = (prg6m + surv6m) / 2.

RECODE prg6m (LO THRU 0.25=1) (LO THRU 0.50=2) (LO THRU 0.75=3) (LO THRU HI=4) INTO phys_band.
RECODE div_prob (LO THRU -0.20=1) (-0.20 THRU 0.20=2) (0.20 THRU HI=3) INTO disagree_cat.
* RECODE takes the first matching range, so exactly -0.20 falls in category 1.

* ------------------------------------------------ physiology fill-in values.
* Normal-range fill-ins recommended by the dataset maintainers (HBiostat /
* UCI documentation): alb 3.5, pafi 333.3, bili 1.01, crea 1.01, bun 6.51,
* wblc 9. pH has no published fill-in; 7.40 (physiological normal) is used
* and flagged. Missing-indicator flags are retained for sensitivity analysis.
DO REPEAT v = alb pafi bili crea bun wblc ph
         /f = alb_i pafi_i bili_i crea_i bun_i wblc_i ph_i
         /m = m_alb m_pafi m_bili m_crea m_bun m_wblc m_ph
         /fill = 3.5 333.3 1.01 1.01 6.51 9 7.40.
  COMPUTE m = MISSING(v).
  COMPUTE f = v.
  IF (MISSING(v)) f = fill.
END REPEAT.

COMPUTE ln_wblc = LN(MAX(wblc_i, 0.1)).
COMPUTE ln_bili = LN(MAX(bili_i, 0.1)).
COMPUTE ln_crea = LN(MAX(crea_i, 0.1)).
COMPUTE ln_bun  = LN(MAX(bun_i, 0.1)).

* ---------------------------------------------------------- cohort flags.
COMPUTE has_prg = NOT MISSING(prg6m).
COMPUTE cohort  = (NOT MISSING(prg6m) AND NOT MISSING(surv6m)).
FORMATS has_prg cohort female (F1.0).

* -------------------------------------------------------- analysis dummies.
COMPUTE dz_copd   = (dzclass_n = 2).
COMPUTE dz_cancer = (dzclass_n = 3).
COMPUTE dz_coma   = (dzclass_n = 4).
COMPUTE race_black = (race_n = 2).
COMPUTE race_other = (race_n >= 3).
COMPUTE inc_11_25  = (income_n = 2).
COMPUTE inc_25_50  = (income_n = 3).
COMPUTE inc_50plus = (income_n = 4).
COMPUTE inc_unknown = (income_n = 9).
COMPUTE dnr_before = (dnr_n = 1).
COMPUTE dnr_after  = (dnr_n = 2).
COMPUTE ca_meta    = (ca_n = 2).
COMPUTE race_bw = $SYSMIS.
IF (race_n = 1) race_bw = 1.
IF (race_n = 2) race_bw = 2.
EXECUTE.

* ------------------------------------------------------------- metadata.
VARIABLE LABELS
  died6m 'Died within 180 days of study entry'
  time6 'Follow-up days, censored at 180'
  event6 'Death by day 180 (event indicator)'
  time365 'Follow-up days, censored at 365'
  event365 'Death by day 365 (event indicator)'
  female 'Female sex'
  dzclass_n 'Disease class'
  dzgroup_n 'Disease group'
  race_n 'Race'
  income_n 'Household income'
  dnr_n 'DNR status at study entry'
  ca_n 'Cancer status'
  risk_phys 'Physician-estimated 6-month death risk (1 - prg6m)'
  risk_model 'Model-estimated 6-month death risk (1 - surv6m)'
  p_phys 'Physician 6-month survival estimate, clipped [0.01, 0.99]'
  p_model 'Model 6-month survival estimate, clipped [0.01, 0.99]'
  lp_phys 'Logit of physician-estimated 6-month death risk'
  lp_model 'Logit of model-estimated 6-month death risk'
  div_prob 'Physician minus model 6-month survival estimate (probability scale)'
  div_logit 'Physician minus model 6-month survival estimate (logit scale)'
  agree_mean 'Mean of physician and model 6-month survival estimates'
  phys_band 'Physician 6-month survival estimate band'
  disagree_cat 'Physician-model disagreement category'
  ln_wblc 'Log white blood count (fill-in applied)'
  ln_bili 'Log bilirubin (fill-in applied)'
  ln_crea 'Log creatinine (fill-in applied)'
  ln_bun 'Log blood urea nitrogen (fill-in applied)'
  alb_i 'Serum albumin (fill-in applied)'
  pafi_i 'PaO2/FiO2 ratio (fill-in applied)'
  ph_i 'Arterial pH (fill-in applied)'
  has_prg 'Physician 6-month estimate recorded'
  cohort 'Primary analytic cohort'
  race_bw 'Race (white vs Black only)'.

VALUE LABELS died6m event6 event365 0 'Alive' 1 'Died'
  /female 0 'Male' 1 'Female'
  /dzclass_n 1 'ARF/MOSF' 2 'COPD/CHF/Cirrhosis' 3 'Cancer' 4 'Coma'
  /dzgroup_n 1 'ARF/MOSF w/Sepsis' 2 'MOSF w/Malignancy' 3 'CHF' 4 'COPD'
     5 'Cirrhosis' 6 'Lung cancer' 7 'Colon cancer' 8 'Coma'
  /race_n 1 'White' 2 'Black' 3 'Hispanic' 4 'Asian' 5 'Other'
  /income_n 1 'Under $11k' 2 '$11-25k' 3 '$25-50k' 4 'Over $50k' 9 'Not recorded'
  /dnr_n 0 'No DNR' 1 'DNR before study entry' 2 'DNR after study entry'
  /ca_n 0 'No cancer' 1 'Cancer' 2 'Metastatic cancer'
  /phys_band 1 '0-25%' 2 '26-50%' 3 '51-75%' 4 '76-100%'
  /disagree_cat 1 'Physician more pessimistic (>=20 pts)' 2 'Within 20 pts'
     3 'Physician more optimistic (>=20 pts)'
  /has_prg cohort 0 'No' 1 'Yes'
  /race_bw 1 'White' 2 'Black'.

VARIABLE LEVEL dzclass_n dzgroup_n race_n dnr_n ca_n disagree_cat race_bw (NOMINAL)
  /income_n phys_band (ORDINAL)
  /died6m event6 event365 female has_prg cohort (NOMINAL).

* ------------------------------------------------------------ verification.
FREQUENCIES VARIABLES=died6m female dzclass_n dzgroup_n race_n income_n dnr_n ca_n
    phys_band disagree_cat has_prg cohort.
FREQUENCIES VARIABLES=m_alb m_pafi m_bili m_crea m_bun m_wblc m_ph /FORMAT=NOTABLE
  /STATISTICS=MEAN.
DESCRIPTIVES VARIABLES=risk_phys risk_model lp_phys lp_model div_prob div_logit
    ln_wblc ln_bili ln_crea ln_bun alb_i pafi_i ph_i
  /STATISTICS=MEAN STDDEV MIN MAX.
* Cross-check recodes against the source strings.
CROSSTABS /TABLES=dzclass BY dzclass_n /CELLS=COUNT.
CROSSTABS /TABLES=income BY income_n /CELLS=COUNT.

SAVE OUTFILE='proj/data/processed/support2_analytic.sav' /COMPRESSED.

OUTPUT SAVE NAME=s02 OUTFILE='proj/results/spss_output/02_prepare.spv' LOCK=NO.
OUTPUT EXPORT NAME=s02
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/02_prepare.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
