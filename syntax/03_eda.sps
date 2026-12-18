* Encoding: UTF-8.
* =============================================================================
* 03_eda.sps
* Exploratory analysis: cohort description, distributions of the two
* prognostic estimates, outcome rates by disease class, rank correlations,
* and a selection check comparing patients with and without a physician
* estimate.
* =============================================================================.

OUTPUT NEW NAME=s03.
TITLE 'Stage 03 - Exploratory data analysis'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/03_tables.txt'
  /TAG='t03'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.

* ---------------------------------------------- selection check (all patients).
* Are patients without a recorded physician estimate systematically different?
T-TEST GROUPS=has_prg(0 1)
  /VARIABLES=age num_co sps aps surv6m scoma
  /CRITERIA=CI(.95).
CROSSTABS /TABLES=has_prg BY died6m dzclass_n dnr_n
  /STATISTICS=CHISQ PHI
  /CELLS=COUNT ROW.

* --------------------------------------------------------- analytic cohort.
FILTER BY cohort.

DESCRIPTIVES VARIABLES=age num_co edu scoma sps aps adlsc surv6m prg6m surv2m prg2m
    div_prob meanbp hrt resp temp
  /STATISTICS=MEAN STDDEV MIN MAX SKEWNESS KURTOSIS.

FREQUENCIES VARIABLES=female dzclass_n race_n income_n dnr_n ca_n died6m phys_band disagree_cat.

* Outcome by disease class.
CROSSTABS /TABLES=dzclass_n BY died6m
  /STATISTICS=CHISQ
  /CELLS=COUNT ROW.

* Distributions of the two estimates and their difference, by disease class.
EXAMINE VARIABLES=prg6m surv6m div_prob BY dzclass_n
  /PLOT=BOXPLOT HISTOGRAM NPPLOT
  /COMPARE=GROUPS
  /STATISTICS=DESCRIPTIVES
  /CINTERVAL 95
  /MISSING=LISTWISE.

* Physicians record estimates on a coarse grid: inspect the heaping.
FREQUENCIES VARIABLES=prg6m /FORMAT=NOTABLE /HISTOGRAM.
GRAPH /HISTOGRAM=surv6m /TITLE='Model 6-month survival estimate'.

* Rank correlations among prognostic measures and severity scores.
NONPAR CORR /VARIABLES=prg6m surv6m prg2m surv2m sps aps scoma age adlsc
  /PRINT=SPEARMAN TWOTAIL NOSIG
  /MISSING=PAIRWISE.

GRAPH /SCATTERPLOT(BIVAR)=surv6m WITH prg6m
  /TITLE='Physician vs model 6-month survival estimate'.

* Observed 6-month mortality against mean estimated risk within physician bands.
MEANS TABLES=died6m risk_phys risk_model BY phys_band
  /CELLS=MEAN COUNT.

FILTER OFF.
USE ALL.

OMSEND TAG='t03'.

OUTPUT SAVE NAME=s03 OUTFILE='proj/results/spss_output/03_eda.spv' LOCK=NO.
OUTPUT EXPORT NAME=s03
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/03_eda.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
