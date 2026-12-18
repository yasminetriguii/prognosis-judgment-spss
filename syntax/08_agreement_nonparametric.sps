* Encoding: UTF-8.
* =============================================================================
* 08_agreement_nonparametric.sps
* RQ5 / H6: agreement between physician and model estimates (ICC, Bland-Altman).
* H4      : distribution-free comparisons of the two estimates (paired) and
*           of divergence across disease class, race and income.
* =============================================================================.

OUTPUT NEW NAME=s08.
TITLE 'Stage 08 - Agreement and nonparametric comparisons'.

* Capture every pivot table of this stage as tab-delimited text.
OMS /SELECT TABLES
  /EXCEPTIF SUBTYPES=['Casewise List' 'Case Summaries' 'Coordinates of the Curve']
  /DESTINATION FORMAT=TABTEXT OUTFILE='proj/results/tables/08_tables.txt'
  /TAG='t08'.

GET FILE='proj/data/processed/support2_analytic.sav'.
DATASET NAME support2 WINDOW=FRONT.
SELECT IF (cohort = 1).
EXECUTE.

* ---------------------------------------------------------------- ICC.
* Two-way mixed model; the two "raters" are fixed sources (physician, model).
RELIABILITY
  /VARIABLES=prg6m surv6m
  /SCALE('Physician vs model, 6-month survival') ALL
  /MODEL=ALPHA
  /STATISTICS=DESCRIPTIVE
  /ICC=MODEL(MIXED) TYPE(ABSOLUTE) CIN=95 TESTVAL=0.
RELIABILITY
  /VARIABLES=prg6m surv6m
  /SCALE('Physician vs model, 6-month survival') ALL
  /MODEL=ALPHA
  /ICC=MODEL(MIXED) TYPE(CONSISTENCY) CIN=95 TESTVAL=0.

* -------------------------------------------------------- Bland-Altman.
AGGREGATE /OUTFILE=* MODE=ADDVARIABLES OVERWRITE=YES
  /ba_bias=MEAN(div_prob) /ba_sd=SD(div_prob) /ba_n=N(div_prob).
COMPUTE ba_lo = ba_bias - 1.96 * ba_sd.
COMPUTE ba_hi = ba_bias + 1.96 * ba_sd.
COMPUTE ba_bias_se = ba_sd / SQRT(ba_n).
DESCRIPTIVES VARIABLES=ba_bias ba_sd ba_lo ba_hi ba_bias_se /STATISTICS=MEAN.
GRAPH /SCATTERPLOT(BIVAR)=agree_mean WITH div_prob
  /TITLE='Bland-Altman: physician minus model vs mean of the two'.
* Proportional bias: dependence of the difference on the level of the estimate.
REGRESSION
  /STATISTICS COEFF CI(95) R ANOVA
  /DEPENDENT div_prob
  /METHOD=ENTER agree_mean.

* Bland-Altman figure data: 20 equal-width bins of the mean estimate.
COMPUTE ba_bin = TRUNC(agree_mean * 20) / 20.
DATASET DECLARE ba.
AGGREGATE /OUTFILE=ba /BREAK=ba_bin
  /mean_x=MEAN(agree_mean) /mean_diff=MEAN(div_prob)
  /sd_diff=SD(div_prob) /median_diff=MEDIAN(div_prob) /n=N.
DATASET ACTIVATE ba.
SAVE TRANSLATE OUTFILE='proj/results/figure_data/bland_altman_bins.csv'
  /TYPE=CSV /ENCODING='UTF8' /FIELDNAMES /REPLACE.
DATASET ACTIVATE support2.
DATASET CLOSE ba.

* ------------------------------------------------- H4: paired comparison.
NPAR TESTS
  /WILCOXON=prg6m WITH surv6m (PAIRED)
  /STATISTICS DESCRIPTIVES QUARTILES
  /MISSING ANALYSIS.
NPAR TESTS
  /SIGN=prg6m WITH surv6m (PAIRED)
  /MISSING ANALYSIS.

SORT CASES BY dzclass_n.
SPLIT FILE LAYERED BY dzclass_n.
NPAR TESTS
  /WILCOXON=prg6m WITH surv6m (PAIRED)
  /STATISTICS DESCRIPTIVES QUARTILES
  /MISSING ANALYSIS.
SPLIT FILE OFF.

* ------------------------------------ divergence across patient groups.
NPAR TESTS /K-W=div_prob BY dzclass_n(1 4) /STATISTICS DESCRIPTIVES QUARTILES.
NPAR TESTS /M-W=div_prob BY race_bw(1 2) /STATISTICS DESCRIPTIVES QUARTILES.
NPAR TESTS /K-W=div_prob BY income_n(1 4) /STATISTICS DESCRIPTIVES QUARTILES.
NPAR TESTS /J-T=div_prob BY income_n(1 4).
NPAR TESTS /K-W=div_prob BY dnr_n(0 2) /STATISTICS DESCRIPTIVES QUARTILES.

* Pairwise follow-up with multiplicity adjustment (independent-samples,
* new nonparametric procedure).
NPTESTS
  /INDEPENDENT TEST (div_prob) GROUP (dzclass_n) KRUSKAL_WALLIS(COMPARE=PAIRWISE)
  /MISSING SCOPE=ANALYSIS USERMISSING=EXCLUDE
  /CRITERIA ALPHA=0.05 CILEVEL=95.

MEANS TABLES=div_prob BY dzclass_n race_bw income_n dnr_n
  /CELLS=MEAN MEDIAN COUNT STDDEV.

OMSEND TAG='t08'.

OUTPUT SAVE NAME=s08 OUTFILE='proj/results/spss_output/08_agreement_nonparametric.spv' LOCK=NO.
OUTPUT EXPORT NAME=s08
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/08_agreement_nonparametric.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
