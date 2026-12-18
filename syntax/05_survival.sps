* Encoding: UTF-8.
* =============================================================================
* 05_survival.sps
* Kaplan-Meier description and Cox proportional hazards models.
* RQ2 / H2: incremental value of the physician estimate over the model
*           estimate (and the reverse), via nested blocks.
* H3      : physician estimate x disease class interaction.
* Diagnostics: time-dependent covariate tests of proportional hazards and
*           log-minus-log plots.
* Time-to-event models use follow-up censored at 180 days, matching the
* 6-month prediction horizon.
* =============================================================================.

OUTPUT NEW NAME=s05.
TITLE 'Stage 05 - Survival analysis'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/05_tables.txt'
  /TAG='t05'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.
SELECT IF (cohort = 1).
EXECUTE.

* ------------------------------------------------------------ Kaplan-Meier.
KM time365 BY phys_band
  /STATUS=event365(1)
  /PRINT=MEAN
  /PLOT=SURVIVAL
  /TEST=LOGRANK BRESLOW TARONE
  /COMPARE=OVERALL POOLED.

KM time365 BY disagree_cat
  /STATUS=event365(1)
  /PRINT=MEAN
  /PLOT=SURVIVAL
  /TEST=LOGRANK
  /COMPARE=OVERALL POOLED.

KM time365 BY dzclass_n
  /STATUS=event365(1)
  /PRINT=MEAN
  /PLOT=SURVIVAL
  /TEST=LOGRANK
  /COMPARE=OVERALL POOLED.

* KM curve data for publication figures: survival estimates at fixed days
* by physician band, from the life-table procedure (30-day intervals).
SURVIVAL TABLE=time365 BY phys_band(1 4)
  /INTERVAL=THRU 365 BY 30
  /STATUS=event365(1)
  /PRINT=TABLE.

* --------------------------------------------- H2: nested Cox models.
* Block 1: age, disease class, model estimate. Block 2 adds physician estimate.
* The block chi-square (change in -2LL) is the likelihood-ratio test of H2.
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_model
  /METHOD=ENTER lp_phys
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

* Reverse nesting: test whether the model adds to the physician.
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_phys
  /METHOD=ENTER lp_model
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

* --------------------------------------------- H3: interaction with class.
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_model lp_phys
  /METHOD=ENTER lp_phys*dzclass_n
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

* Stratum-specific hazard ratios (simple effects) for interpretation.
SORT CASES BY dzclass_n.
SPLIT FILE LAYERED BY dzclass_n.
COXREG time6
  /STATUS=event6(1)
  /METHOD=ENTER age lp_model lp_phys
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).
SPLIT FILE OFF.

* ------------------------------------ proportional hazards diagnostics.
* Time-dependent covariate test: a significant coefficient on x*ln(t)
* indicates that the hazard ratio for x changes over follow-up.
TIME PROGRAM.
COMPUTE T_COV_ = lp_phys * LN(T_).
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_model lp_phys T_COV_
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

TIME PROGRAM.
COMPUTE T_COV_ = lp_model * LN(T_).
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_model lp_phys T_COV_
  /PRINT=CI(95)
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

* Log-minus-log curves by disease class (stratified model).
COXREG time6
  /STATUS=event6(1)
  /STRATA=dzclass_n
  /METHOD=ENTER age lp_model lp_phys
  /PLOT=LML
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).

* Partial (Schoenfeld-type) residuals for the two estimates, plotted
* against time among patients who died.
COXREG time6
  /STATUS=event6(1)
  /CONTRAST (dzclass_n)=Indicator(1)
  /METHOD=ENTER age dzclass_n lp_model lp_phys
  /SAVE=PRESID
  /CRITERIA=PIN(.05) POUT(.10) ITERATE(20).
* PRESID saves one residual per model term in order: PR1_1 age, PR2_1..PR4_1
* disease-class indicators, PR5_1 lp_model, PR6_1 lp_phys.
TEMPORARY.
SELECT IF (event6 = 1).
GRAPH /SCATTERPLOT(BIVAR)=time6 WITH PR6_1
  /TITLE='Partial residuals: physician estimate vs time (deaths)'.
TEMPORARY.
SELECT IF (event6 = 1).
GRAPH /SCATTERPLOT(BIVAR)=time6 WITH PR5_1
  /TITLE='Partial residuals: model estimate vs time (deaths)'.
TEMPORARY.
SELECT IF (event6 = 1).
NONPAR CORR /VARIABLES=time6 PR5_1 PR6_1 /PRINT=SPEARMAN TWOTAIL NOSIG.

OMSEND TAG='t05'.

OUTPUT SAVE NAME=s05 OUTFILE='proj/results/spss_output/05_survival.spv' LOCK=NO.
OUTPUT EXPORT NAME=s05
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/05_survival.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
