* Encoding: UTF-8.
* =============================================================================
* 06_logistic.sps
* Binary 6-month mortality model with hierarchical blocks, physician x
* disease-class interaction, and full case diagnostics.
* Complements the Cox analysis with odds-ratio interpretation and
* goodness-of-fit, influence and collinearity checks.
* =============================================================================.

OUTPUT NEW NAME=s06.
TITLE 'Stage 06 - Logistic regression with interaction and diagnostics'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/06_tables.txt'
  /TAG='t06'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.
SELECT IF (cohort = 1).
EXECUTE.

* ---------------------------------------------------- hierarchical model.
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER age dzclass_n lp_model
  /METHOD=ENTER lp_phys
  /METHOD=ENTER lp_phys*dzclass_n
  /CONTRAST (dzclass_n)=Indicator(1)
  /SAVE=PRED(pr_full) COOK(cook_full) LEVER(lev_full) ZRESID(zr_full) DEV(dev_full)
  /CASEWISE OUTLIER(3)
  /PRINT=GOODFIT CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

* Main-effects model (no interaction) for the sensitivity comparison below.
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER age dzclass_n lp_model lp_phys
  /CONTRAST (dzclass_n)=Indicator(1)
  /SAVE=PRED(pr_main) COOK(cook_main) LEVER(lev_main) ZRESID(zr_main)
  /PRINT=GOODFIT CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

* ---------------------------------------------- simple slopes by class.
SORT CASES BY dzclass_n.
SPLIT FILE LAYERED BY dzclass_n.
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER age lp_model lp_phys
  /PRINT=CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).
SPLIT FILE OFF.

* ------------------------------------------------------- collinearity.
REGRESSION
  /STATISTICS=COEFF TOL COLLIN
  /DEPENDENT=died6m
  /METHOD=ENTER age dz_copd dz_cancer dz_coma lp_model lp_phys.

* ------------------------------------------ linearity in the logit (age).
* Box-Tidwell: a significant age*ln(age) term indicates non-linearity.
COMPUTE age_ln_age = age * LN(age).
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER age age_ln_age dzclass_n lp_model lp_phys
  /CONTRAST (dzclass_n)=Indicator(1)
  /PRINT=CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

* ---------------------------------------------------------- influence.
* The 4/n rule for Cook's distance is calibrated for linear regression; the
* logistic Cook analog is on a different scale (applied here it flagged ~40%
* of cases). Influential cases are instead defined as a standardized Pearson
* residual beyond +/-3 or leverage above three times its mean (3p/n, p = 7).
AGGREGATE /OUTFILE=* MODE=ADDVARIABLES OVERWRITE=YES /n_fit=N(lev_main).
COMPUTE infl = (ABS(zr_main) > 3 OR lev_main > 3 * 7 / n_fit).
VARIABLE LABELS infl 'Influential: |std. Pearson residual| > 3 or leverage > 3p/n'.
FREQUENCIES VARIABLES=infl.
CROSSTABS /TABLES=infl BY died6m /CELLS=COUNT ROW.
DESCRIPTIVES VARIABLES=cook_full lev_full zr_full dev_full cook_main lev_main zr_main
  /STATISTICS=MEAN STDDEV MIN MAX.
GRAPH /SCATTERPLOT(BIVAR)=pr_main WITH cook_main
  /TITLE='Cook distance vs predicted probability (main-effects model)'.
GRAPH /HISTOGRAM=dev_full /TITLE='Deviance residuals (full model)'.

* Sensitivity: refit after removing high-influence cases.
TEMPORARY.
SELECT IF (infl = 0).
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER age dzclass_n lp_model lp_phys
  /CONTRAST (dzclass_n)=Indicator(1)
  /PRINT=CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

OMSEND TAG='t06'.

OUTPUT SAVE NAME=s06 OUTFILE='proj/results/spss_output/06_logistic.spv' LOCK=NO.
OUTPUT EXPORT NAME=s06
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/06_logistic.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
