* Encoding: UTF-8.
* =============================================================================
* 00_run_all.sps
* Runs the full pipeline in order. Run tools/bootstrap.py first (see README),
* which defines the file handle proj used below.
* =============================================================================.
INSERT FILE='proj/syntax/01_acquire.sps' ERROR=STOP.
INSERT FILE='proj/syntax/02_prepare.sps' ERROR=STOP.
INSERT FILE='proj/syntax/03_eda.sps' ERROR=CONTINUE.
INSERT FILE='proj/syntax/04_discrimination_calibration.sps' ERROR=CONTINUE.
INSERT FILE='proj/syntax/05_survival.sps' ERROR=CONTINUE.
INSERT FILE='proj/syntax/06_logistic.sps' ERROR=CONTINUE.
INSERT FILE='proj/syntax/07_divergence.sps' ERROR=CONTINUE.
INSERT FILE='proj/syntax/08_agreement_nonparametric.sps' ERROR=CONTINUE.
