# Screenshots

Unedited captures of the IBM SPSS Statistics 31 session running in the university's Horizon lab environment, in the order they were taken. Image 01 was captured at reduced resolution.

| # | File | What it shows |
|---|---|---|
| 01 | [`01_environment_python_connectivity_test.png`](01_environment_python_connectivity_test.png) | Environment check: SPSS's embedded Python 3.13 reports the working directory, gets HTTP 200 from GitHub, and gets a 404 from a guessed UCI path, which confirms the host is reachable and the path was wrong |
| 02 | [`02_debug_tls_certificate_error.png`](02_debug_tls_certificate_error.png) | Debugging: `SSLCertVerificationError` when downloading the repository archive from `codeload.github.com`. This led to the per-file `tools/sync.py` design |
| 03 | [`03_setup_sync_from_github.png`](03_setup_sync_from_github.png) | Session bootstrap: every project file synced from the repository into the lab profile, and the `proj` file handle defined |
| 04 | [`04_stage01_acquisition_syntax.png`](04_stage01_acquisition_syntax.png) | `01_acquire.sps` open in the Syntax Editor: UCI API query, download, SHA-256 and import |
| 05 | [`05_stage01_provenance_sha256.png`](05_stage01_provenance_sha256.png) | Acquisition output: data URL, retrieval time, SHA-256 and shape (9,105 × 48), followed by the variable dictionary SPSS generated on import |
| 06 | [`06_stage02_recode_verification.png`](06_stage02_recode_verification.png) | Data preparation check: source income strings crossed with the numeric recode. Every case maps to exactly one category, including UCI's literal `NaN` |
| 07 | [`07_stage03_observed_vs_estimated_by_band.png`](07_stage03_observed_vs_estimated_by_band.png) | First result signal: observed 6-month mortality against mean physician and model risk within physician-estimate bands |
| 08 | [`08_stage03_scatter_physician_vs_model.png`](08_stage03_scatter_physician_vs_model.png) | Physician estimates are recorded on a coarse 0.1 grid (horizontal bands); the model estimate is continuous |
| 09 | [`09_stage03_spearman_correlations.png`](09_stage03_spearman_correlations.png) | Spearman correlations: physician and model 6-month estimates correlate at ρ = .533; the model tracks physiology scores much more closely than physicians do |
| 10 | [`10_stage04_paired_roc_curves.png`](10_stage04_paired_roc_curves.png) | `ROC ANALYSIS` with paired design: the two ROC curves are almost indistinguishable (AUC .787 vs .785) |
| 11 | [`11_stage05_km_by_physician_band.png`](11_stage05_km_by_physician_band.png) | Kaplan-Meier survival to 365 days by physician-estimate band |
| 12 | [`12_stage05_km_by_disagreement.png`](12_stage05_km_by_disagreement.png) | Kaplan-Meier survival by disagreement category: patients the physician judged worse than the model had lower survival |
| 13 | [`13_clean_end_to_end_run_script.png`](13_clean_end_to_end_run_script.png) | The clean reproducibility run: close all viewers, sync, run `00_run_all.sps`, export result tables |
