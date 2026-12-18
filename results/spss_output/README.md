# SPSS viewer and PDF outputs

Each stage writes `NN_<stage>.spv` (SPSS Statistics viewer document) and `NN_<stage>.pdf` (PDF export) to this folder when the syntax is run (see `OUTPUT SAVE` and `OUTPUT EXPORT` at the end of every file in `syntax/`).

The outputs from the reported run are not committed here. They were produced inside the university's virtual lab, which blocks file downloads from the session. Every table those files contain is committed as text in [`../tables/`](../tables/) (OMS exports from the same run), and the charts are shown in [`../../docs/screenshots/`](../../docs/screenshots/). Running `syntax/00_run_all.sps` regenerates all sixteen files in about two minutes.

Files produced by the reported run (bytes):

| File | Size |
|---|---|
| 01_acquire.spv / .pdf | 20,210 / 29,464 |
| 02_prepare.spv / .pdf | 44,877 / 12,929 |
| 03_eda.spv / .pdf | 1,131,760 / 2,515,274 |
| 04_discrimination_calibration.spv / .pdf | 140,814 / 121,266 |
| 05_survival.spv / .pdf | 257,891 / 606,437 |
| 06_logistic.spv / .pdf | 316,971 / 627,233 |
| 07_divergence.spv / .pdf | 419,304 / 1,052,738 |
| 08_agreement_nonparametric.spv / .pdf | 192,083 / 570,971 |
