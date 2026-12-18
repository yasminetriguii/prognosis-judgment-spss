* Encoding: UTF-8.
* =============================================================================
* 04_discrimination_calibration.sps
* RQ1 / H1: discrimination of 6-month mortality by the physician and model
*           estimates, with a paired comparison of the two ROC curves.
* RQ3     : calibration (calibration-in-the-large, calibration slope,
*           decile calibration tables), overall and by disease class.
* Also    : who is right when the two sources disagree.
* =============================================================================.

OUTPUT NEW NAME=s04.
TITLE 'Stage 04 - Discrimination and calibration'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/04_tables.txt'
  /TAG='t04'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.
SELECT IF (cohort = 1).
EXECUTE.

* ------------------------------------------------ H1: paired ROC comparison.
ROC ANALYSIS risk_phys risk_model BY died6m (1)
  /MISSING USERMISSING=EXCLUDE
  /CRITERIA CUTOFF=INCLUDE TESTPOS=LARGE CI=95 DISTRIBUTION=FREE
  /DESIGN PAIR=TRUE
  /PLOT CURVE=ROC(REFERENCE) MODELQUALITY=FALSE
  /PRINT SE=TRUE.

* Combined estimate: logistic model using both logits (apparent performance).
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER lp_model lp_phys
  /SAVE=PRED(p_both)
  /PRINT=CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

ROC ANALYSIS p_both risk_model BY died6m (1)
  /MISSING USERMISSING=EXCLUDE
  /CRITERIA CUTOFF=INCLUDE TESTPOS=LARGE CI=95 DISTRIBUTION=FREE
  /DESIGN PAIR=TRUE
  /PLOT CURVE=NONE
  /PRINT SE=TRUE.

* AUC of each source within each disease class.
SORT CASES BY dzclass_n.
SPLIT FILE LAYERED BY dzclass_n.
ROC ANALYSIS risk_phys risk_model BY died6m (1)
  /MISSING USERMISSING=EXCLUDE
  /CRITERIA CUTOFF=INCLUDE TESTPOS=LARGE CI=95 DISTRIBUTION=FREE
  /DESIGN PAIR=TRUE
  /PLOT CURVE=NONE
  /PRINT SE=TRUE.
SPLIT FILE OFF.

* ---------------------------------------------------------- RQ3: calibration.
* Calibration-in-the-large: mean predicted risk vs observed event rate.
MEANS TABLES=died6m risk_phys risk_model BY dzclass_n
  /CELLS=MEAN COUNT STDDEV.

* Calibration slope: logistic regression of the outcome on each source's logit.
* A slope below 1 indicates estimates that are too extreme (overconfident).
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER lp_phys
  /PRINT=GOODFIT CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).
LOGISTIC REGRESSION VARIABLES died6m
  /METHOD=ENTER lp_model
  /PRINT=GOODFIT CI(95)
  /CRITERIA=PIN(0.05) POUT(0.10) ITERATE(20) CUT(0.5).

* Decile calibration tables.
RANK VARIABLES=risk_phys risk_model (A)
  /NTILES(10) INTO dec_phys dec_model
  /PRINT=NO /TIES=MEAN.

MEANS TABLES=risk_phys died6m BY dec_phys /CELLS=MEAN COUNT.
MEANS TABLES=risk_model died6m BY dec_model /CELLS=MEAN COUNT.

DATASET DECLARE cal_phys.
AGGREGATE /OUTFILE=cal_phys /BREAK=dec_phys
  /mean_pred=MEAN(risk_phys) /obs_rate=MEAN(died6m) /n=N.
DATASET DECLARE cal_model.
AGGREGATE /OUTFILE=cal_model /BREAK=dec_model
  /mean_pred=MEAN(risk_model) /obs_rate=MEAN(died6m) /n=N.

DATASET ACTIVATE cal_phys.
SAVE TRANSLATE OUTFILE='proj/results/figure_data/calibration_physician.csv'
  /TYPE=CSV /ENCODING='UTF8' /FIELDNAMES /REPLACE.
GRAPH /SCATTERPLOT(BIVAR)=mean_pred WITH obs_rate
  /TITLE='Calibration by decile - physician estimate'.
DATASET ACTIVATE cal_model.
SAVE TRANSLATE OUTFILE='proj/results/figure_data/calibration_model.csv'
  /TYPE=CSV /ENCODING='UTF8' /FIELDNAMES /REPLACE.
GRAPH /SCATTERPLOT(BIVAR)=mean_pred WITH obs_rate
  /TITLE='Calibration by decile - model estimate'.
DATASET ACTIVATE support2.
DATASET CLOSE cal_phys.
DATASET CLOSE cal_model.

* ------------------------------------------- when the sources disagree.
CROSSTABS /TABLES=disagree_cat BY died6m
  /STATISTICS=CHISQ
  /CELLS=COUNT ROW.
MEANS TABLES=died6m risk_phys risk_model BY disagree_cat
  /CELLS=MEAN COUNT.
MEANS TABLES=died6m risk_phys risk_model BY dzclass_n BY disagree_cat
  /CELLS=MEAN COUNT.

DATASET DECLARE dis.
AGGREGATE /OUTFILE=dis /BREAK=dzclass_n disagree_cat
  /obs_rate=MEAN(died6m) /mean_risk_phys=MEAN(risk_phys) /mean_risk_model=MEAN(risk_model) /n=N.
DATASET ACTIVATE dis.
SAVE TRANSLATE OUTFILE='proj/results/figure_data/disagreement_outcomes.csv'
  /TYPE=CSV /ENCODING='UTF8' /FIELDNAMES /REPLACE.
DATASET ACTIVATE support2.
DATASET CLOSE dis.

OMSEND TAG='t04'.

OUTPUT SAVE NAME=s04 OUTFILE='proj/results/spss_output/04_discrimination_calibration.spv' LOCK=NO.
OUTPUT EXPORT NAME=s04
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/04_discrimination_calibration.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
