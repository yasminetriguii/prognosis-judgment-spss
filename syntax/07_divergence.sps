* Encoding: UTF-8.
* =============================================================================
* 07_divergence.sps
* RQ4 / H5: what explains physician-model divergence?
* Step 1: principal component analysis of 12 acute physiology measures to
*         obtain uncorrelated physiology dimensions for adjustment.
* Step 2: hierarchical linear regression of divergence (percentage points)
*         on physiology + diagnosis (block 1), then non-physiological patient
*         factors (block 2). R-squared change tests H5.
* Step 3: heteroskedasticity-consistent (HC3) inference via UNIANOVA, and a
*         logit-scale sensitivity model.
* =============================================================================.

OUTPUT NEW NAME=s07.
TITLE 'Stage 07 - Sources of physician-model divergence'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/07_tables.txt'
  /TAG='t07'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.
SELECT IF (cohort = 1).
EXECUTE.

* ------------------------------------------------------- Step 1: PCA.
FACTOR
  /VARIABLES meanbp hrt resp temp ln_wblc pafi_i alb_i ln_bili ln_crea sod ph_i ln_bun
  /MISSING LISTWISE
  /ANALYSIS meanbp hrt resp temp ln_wblc pafi_i alb_i ln_bili ln_crea sod ph_i ln_bun
  /PRINT UNIVARIATE INITIAL CORRELATION KMO EXTRACTION ROTATION
  /FORMAT SORT BLANK(.30)
  /PLOT EIGEN
  /CRITERIA MINEIGEN(1) ITERATE(25)
  /EXTRACTION PC
  /CRITERIA ITERATE(25)
  /ROTATION VARIMAX
  /SAVE REG(ALL pc)
  /METHOD=CORRELATION.

* ------------------------------------- Step 2: hierarchical regression.
* Physiology components are saved as pc1, pc2, ... (one per retained
* component). The macro below collects whichever were saved.
BEGIN PROGRAM PYTHON3.
import spss
names = [spss.GetVariableName(i) for i in range(spss.GetVariableCount())]
pcs = [v for v in names if v.lower().startswith("pc") and v[2:].isdigit()]
print("Retained physiology components:", pcs)
spss.SetMacroValue("!pcs", " ".join(pcs))
END PROGRAM.

REGRESSION
  /DESCRIPTIVES MEAN STDDEV N
  /MISSING LISTWISE
  /STATISTICS COEFF OUTS CI(95) R ANOVA COLLIN TOL CHANGE ZPP
  /CRITERIA=PIN(.05) POUT(.10)
  /NOORIGIN
  /DEPENDENT div_prob
  /METHOD=ENTER !pcs dz_copd dz_cancer dz_coma scoma
  /METHOD=ENTER age female race_black race_other inc_11_25 inc_25_50 inc_50plus inc_unknown
     dnr_before dnr_after num_co adlsc dementia diabetes ca_meta
  /SCATTERPLOT=(*ZRESID ,*ZPRED)
  /RESIDUALS HISTOGRAM(ZRESID) NORMPROB(ZRESID)
  /SAVE ZRESID(zr_div) COOK(cook_div) LEVER(lev_div).

* ------------------------------------------------ Step 3: HC3 inference.
UNIANOVA div_prob WITH !pcs dz_copd dz_cancer dz_coma scoma
    age female race_black race_other inc_11_25 inc_25_50 inc_50plus inc_unknown
    dnr_before dnr_after num_co adlsc dementia diabetes ca_meta
  /METHOD=SSTYPE(3)
  /INTERCEPT=INCLUDE
  /PRINT=PARAMETER ETASQ HOMOGENEITY
  /ROBUST=HC3
  /CRITERIA=ALPHA(.05)
  /DESIGN=!pcs dz_copd dz_cancer dz_coma scoma
    age female race_black race_other inc_11_25 inc_25_50 inc_50plus inc_unknown
    dnr_before dnr_after num_co adlsc dementia diabetes ca_meta.

* Sensitivity 1: logit-scale divergence.
REGRESSION
  /MISSING LISTWISE
  /STATISTICS COEFF CI(95) R ANOVA CHANGE
  /DEPENDENT div_logit
  /METHOD=ENTER !pcs dz_copd dz_cancer dz_coma scoma
  /METHOD=ENTER age female race_black race_other inc_11_25 inc_25_50 inc_50plus inc_unknown
     dnr_before dnr_after num_co adlsc dementia diabetes ca_meta.

* Sensitivity 2: raw physiology variables and missing-value flags instead of
* components.
REGRESSION
  /MISSING LISTWISE
  /STATISTICS COEFF CI(95) R ANOVA CHANGE
  /DEPENDENT div_prob
  /METHOD=ENTER meanbp hrt resp temp ln_wblc pafi_i alb_i ln_bili ln_crea sod ph_i ln_bun
     m_alb m_pafi m_bili m_crea m_bun m_wblc m_ph dz_copd dz_cancer dz_coma scoma
  /METHOD=ENTER age female race_black race_other inc_11_25 inc_25_50 inc_50plus inc_unknown
     dnr_before dnr_after num_co adlsc dementia diabetes ca_meta.

DESCRIPTIVES VARIABLES=cook_div lev_div zr_div /STATISTICS=MEAN STDDEV MIN MAX.

OMSEND TAG='t07'.

OUTPUT SAVE NAME=s07 OUTFILE='proj/results/spss_output/07_divergence.spv' LOCK=NO.
OUTPUT EXPORT NAME=s07
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/07_divergence.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
