# Development Log

Chronological record of how the project was built, including the problems encountered and how each was resolved. Times are Eastern (America/Toronto), 17 December 2026. Commit hashes refer to this repository.

## Milestone 1: Problem selection and dataset (19:01-19:10)

- **Domains considered:** clinical prognosis, readmission, technology adoption and education. Clinical decision support was chosen because it poses a concrete organizational question with a measurable answer: whether a statistical model adds anything to the judgment of the clinician who would use it.
- **Dataset:** SUPPORT2 (UCI id 880). It records, for the same 9,105 patients on the same day, a physiology-based 6-month survival estimate and the attending physician's estimate, with follow-up for death. Few public datasets allow a head-to-head comparison of human and model prognosis against outcomes.
- **Prior work:** Knaus et al. (1995) reported equal discrimination for the two sources and a gain from combining them. The project was scoped as a replication of that headline plus extensions the original paper did not report: calibration slopes, time-varying effects in Cox models, heterogeneity by disease, drivers of disagreement, and formal agreement statistics.
- **Feasibility check:** a profile of the data confirmed 7,472 patients with both estimates, 46% six-month mortality, and adequate cell sizes across four disease classes. An eigenvalue preview of the 12 physiology measures showed five eigenvalues above 1 explaining only 55% of the variance, so the PCA was framed as dimension reduction for adjustment, not as a latent construct.
- **Research plan:** questions, hypotheses and the analysis plan were written before any SPSS model was run (`docs/research_plan.md`, commit `0770833`).

## Milestone 2: Running SPSS inside the remote lab (19:02-19:22)

IBM SPSS Statistics 31 runs as a published application in the university's Omnissa Horizon HTML client. Four obstacles had to be solved before any analysis could run.

| Problem | Diagnosis | Resolution |
|---|---|---|
| Typed syntax arrived garbled (`(` became `9`, capitals lost) | The browser client dropped Shift and Ctrl from generated key events | Key events dispatched to the client's input element with explicit modifier state; brackets and capitals then arrived intact |
| Paste inserted stale clipboard contents | The client ignores a local paste while its "copied inside" flag is set from the last remote copy | Paste abandoned as a transport; code moved through the repository instead |
| SPSS autocomplete and auto-indent rewrote typed text | Editor features, including indentation of continuation lines inside `BEGIN PROGRAM` | Auto Complete turned off (Tools menu); the bootstrap loader typed as a single Python statement |
| Downloading the repository archive failed with `SSLCertVerificationError` (screenshot 02) | The SPSS-bundled Python cannot build the certificate chain for `codeload.github.com`; `raw.githubusercontent.com` and `archive.ics.uci.edu` verify normally | Certificate checking left on. `tools/sync.py` fetches each file listed in `tools/manifest.txt` from `raw.githubusercontent.com` (commit `357c6d1`) |

**Result:** a one-line loader typed into a syntax window syncs the repository into the lab profile and defines the `proj` file handle (screenshot 03). Every later code change was made in the repository and pulled into SPSS, never edited by hand on the lab machine.

## Milestone 3: Acquisition and preparation (19:24-19:27)

- `01_acquire.sps` queries the UCI API, downloads `data.csv`, and writes `PROVENANCE.json`. Result: SHA-256 `9da794bb...cd2de`, 2,599,071 bytes, 9,105 × 48 (screenshot 05). A second retrieval in the clean run produced an identical hash.
- **Variable names:** the UCI file's first column is `id`, while a widely circulated mirror uses `sno`. Column names are therefore read from the header, not hard-coded.
- **Missing strings:** UCI stores missing string values as the literal `NaN`. The income recode maps anything unmatched to "Not recorded", and a crosstab of source string against recode confirmed every case landed correctly (screenshot 06).

## Milestone 4: Exploratory analysis and result transport (19:29-19:40)

- **First EDA signal:** in the lowest physician band, 81% of patients died, against 90.5% predicted by physicians and 66% by the model. Observed outcomes fell between the two sources at both extremes (screenshot 07). This motivated the explicit disagreement analysis in Stage 04.
- **Moving results out of the session:**
  - Reading tables from screenshots was too slow and error-prone. OMS blocks were added so each stage writes every pivot table as tab-delimited text (commit `d15ed06`).
  - `tools/clip.py` places those files on the Windows clipboard, and Horizon's remote-to-local clipboard sync carries them back to the browser.
  - This gives exact SPSS numbers with no transcription error.

## Milestone 5: Modelling stages 04-08 and debugging (19:40-19:55)

Stages 05-08 were run as one batch. Reviewing the OMS text exposed three defects.

1. **Commands silently absorbed by comments.**
   - *Symptom:* the selection-check T-TEST (Stage 03), the reverse-nesting Cox model (Stage 05) and the Bland-Altman proportional-bias REGRESSION (Stage 08) produced no output and no error.
   - *Cause:* in SPSS a `*` comment runs until a line ending in a period. Each of those comments ended in a question mark, so the next command became part of the comment.
   - *Fix:* rewrote the three comments. A scan of all syntax files for any comment not ending in a period, followed by a non-comment line, now returns nothing (commit `61148ad`).
2. **Unsupported aggregate function.** `AGGREGATE` has no `PTILE` function, so the Bland-Altman bin file was never written. It was replaced with SD and MEDIAN.
3. **An influence rule that does not transfer to logistic regression.**
   - *Problem:* the 4/n Cook's-distance cutoff flagged 39.8% of cases. The "sensitivity" refit on the remainder separated almost perfectly (Nagelkerke R² = .991, no convergence in 20 iterations), which is an artifact, not robustness.
   - *Diagnosis:* the SPSS logistic Cook analog is not on the linear-regression scale, so the 4/n threshold does not apply to it.
   - *Fix:* influence is now defined as a standardized Pearson residual beyond ±3 or leverage above 3p/n. That flags 322 cases (4.3%) whose mortality matches the rest (46.9% vs 46.4%), and the refit leaves the conclusions unchanged.

A suspected fourth defect, missing collinearity tables in Stage 06, came from an over-broad filter applied when trimming SPSS "Resources" tables on the receiving side. The command had run correctly, and re-running it in isolation confirmed the tables.

## Milestone 6: Clean end-to-end run (19:44-19:47)

- All output viewers were closed (`OUTPUT CLOSE ALL`) and `00_run_all.sps` was run from a fresh sync (screenshot 13).
- The run re-downloaded the data (same SHA-256), rebuilt both `.sav` files, and wrote eight `.spv` viewers, eight PDF exports, six OMS table files and four figure-data CSVs.
- The numbers in the README and report come from this run.
- The Horizon web client timed out during the run, but the remote application session survived reconnection, so no output was lost.

## Milestone 7: Validation, figures and documentation (19:50 onward)

- **Independent re-estimation** (`validation/independent_check.py`): 20 headline quantities were re-derived outside SPSS and all match within tolerance.
- **Cox tie handling:** the first comparison used lifelines (Efron ties) and differed on the Cox likelihood-ratio statistics by about 20 chi-square units. Switching to statsmodels `PHReg` with Breslow ties, the method SPSS `COXREG` uses, closed the gap to under 0.02.
- **Figures:** drawn only from SPSS-exported CSVs and transcribed SPSS estimates (`tools/make_figures.py`). The categorical palette was checked for colour-vision-deficiency separation.

## Milestone 8: Committing SPSS outputs (20:00 onward)

The lab's Horizon policy allows uploads into the session but not downloads, so the binary `.spv` and PDF outputs cannot leave it. They remain in the lab profile, and the reported run's tables were preserved another way. The OMS text exports were moved through the clipboard into the browser and committed through GitHub's web editor, one file per stage, giving `results/tables/03-08_tables.txt`. These commits carry GitHub's web-editor metadata rather than the local Git configuration. `results/spss_output/README.md` lists the binary files and their sizes.

## Technical decisions worth noting

- **Logit-scale modelling of probability estimates.** Calibration slopes and hazard ratios are then interpretable, and a slope below 1 directly measures overconfidence.
- **180-day censoring for Cox models.** It matches the prediction horizon. Longer follow-up would test something neither estimate claims to predict.
- **Both nesting orders.** The incremental-value test is run in both directions, because the question is symmetric for a decision-support deployment.
- **HC3 standard errors for the divergence regression.** The outcome is a bounded difference of probabilities with visibly unequal spread across the prognosis range (see the Bland-Altman figure).
- **Income kept as an explicit category.** It is missing for 31% of the cohort; listwise deletion would have discarded those patients.
