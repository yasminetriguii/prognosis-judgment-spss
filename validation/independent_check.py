"""Independent re-estimation of headline SPSS results.

Purpose: catch specification or transcription errors by re-deriving key
estimates with separate implementations (pandas, statsmodels, lifelines,
scikit-learn). SPSS Statistics output remains the analysis of record; this
script only checks it.

Usage:
    python validation/independent_check.py path/to/support2.csv

The input may be the UCI file (first column `id`) or a copy whose first column
is `sno`; the check verifies that cohort-level aggregates match the SPSS output
before comparing estimates.
"""

import json
import sys

import numpy as np
import pandas as pd
import statsmodels.api as sm
from statsmodels.duration.hazard_regression import PHReg
from scipy import stats
from sklearn.metrics import roc_auc_score

# Reference values transcribed from SPSS OMS tables (results/tables/*.txt).
# OLS references are from the raw-physiology specification (07_divergence.sps,
# sensitivity model 2), which this script reproduces directly.
SPSS = {
    "cohort_n": 7472,
    "deaths_180d": 3468,
    "mean_prg6m": 0.4996786915,
    "mean_surv6m": 0.5246500084,
    "auc_phys": 0.787,
    "auc_model": 0.785,
    "auc_combined": 0.826,
    "logit_combined_or_model": 1.951,
    "logit_combined_or_phys": 1.557,
    "calib_slope_phys": 0.624,
    "calib_slope_model": 0.942,
    "cox_hr_model": 1.427,
    "cox_hr_phys": 1.340,
    "cox_lr_add_phys": 982.023,
    "cox_lr_add_model": 821.722,
    "icc_absolute_single": 0.528,
    "wilcoxon_z": -7.148,
    "ols_dnr_after": -0.118,
    "ols_race_black": -0.023,
    "ols_r2_change": 0.047,
}


def prepare(path):
    d = pd.read_csv(path)
    d.columns = [c.replace(".", "_") for c in d.columns]
    for c in ("sex", "dzclass", "race", "income", "dnr", "ca"):
        d[c] = d[c].astype(str).str.strip().replace({"nan": np.nan, "NaN": np.nan})
    d["died6m"] = ((d["death"] == 1) & (d["d_time"] <= 180)).astype(int)
    d["time6"] = d["d_time"].clip(upper=180)
    clip = lambda p: p.clip(0.01, 0.99)
    d["lp_phys"] = np.log((1 - clip(d["prg6m"])) / clip(d["prg6m"]))
    d["lp_model"] = np.log((1 - clip(d["surv6m"])) / clip(d["surv6m"]))
    d["div_prob"] = d["prg6m"] - d["surv6m"]
    fills = {"alb": 3.5, "pafi": 333.3, "bili": 1.01, "crea": 1.01, "bun": 6.51, "wblc": 9, "ph": 7.40}
    for k, v in fills.items():
        d[f"m_{k}"] = d[k].isna().astype(int)
        d[f"{k}_i"] = d[k].fillna(v)
    for k in ("wblc", "bili", "crea", "bun"):
        d[f"ln_{k}"] = np.log(d[f"{k}_i"].clip(lower=0.1))
    dz = {"ARF/MOSF": 1, "COPD/CHF/Cirrhosis": 2, "Cancer": 3, "Coma": 4}
    d["dzclass_n"] = d["dzclass"].map(dz)
    d["dz_copd"] = (d["dzclass_n"] == 2).astype(int)
    d["dz_cancer"] = (d["dzclass_n"] == 3).astype(int)
    d["dz_coma"] = (d["dzclass_n"] == 4).astype(int)
    return d[d["prg6m"].notna() & d["surv6m"].notna()].copy()


def main(path):
    d = prepare(path)
    out = {}
    out["cohort_n"] = len(d)
    out["deaths_180d"] = int(d["died6m"].sum())
    out["mean_prg6m"] = d["prg6m"].mean()
    out["mean_surv6m"] = d["surv6m"].mean()

    y = d["died6m"]
    out["auc_phys"] = roc_auc_score(y, 1 - d["prg6m"])
    out["auc_model"] = roc_auc_score(y, 1 - d["surv6m"])
    X = sm.add_constant(d[["lp_model", "lp_phys"]])
    fit = sm.Logit(y, X).fit(disp=0)
    out["auc_combined"] = roc_auc_score(y, fit.predict(X))
    out["logit_combined_or_model"] = float(np.exp(fit.params["lp_model"]))
    out["logit_combined_or_phys"] = float(np.exp(fit.params["lp_phys"]))
    out["calib_slope_phys"] = float(sm.Logit(y, sm.add_constant(d[["lp_phys"]])).fit(disp=0).params["lp_phys"])
    out["calib_slope_model"] = float(sm.Logit(y, sm.add_constant(d[["lp_model"]])).fit(disp=0).params["lp_model"])

    # Breslow handling of tied event times, matching SPSS COXREG.
    base = ["age", "dz_copd", "dz_cancer", "dz_coma"]
    def cox(cols):
        return PHReg(d["time6"], d[base + cols], status=d["died6m"], ties="breslow").fit()
    full = cox(["lp_model", "lp_phys"])
    names = base + ["lp_model", "lp_phys"]
    out["cox_hr_model"] = float(np.exp(full.params[names.index("lp_model")]))
    out["cox_hr_phys"] = float(np.exp(full.params[names.index("lp_phys")]))
    out["cox_lr_add_phys"] = 2 * (full.llf - cox(["lp_model"]).llf)
    out["cox_lr_add_model"] = 2 * (full.llf - cox(["lp_phys"]).llf)

    # ICC(A,1), two-way model, absolute agreement (McGraw & Wong, 1996).
    Y = d[["prg6m", "surv6m"]].to_numpy()
    n, k = Y.shape
    gm = Y.mean()
    msr = k * ((Y.mean(1) - gm) ** 2).sum() / (n - 1)
    msc = n * ((Y.mean(0) - gm) ** 2).sum() / (k - 1)
    mse = ((Y - Y.mean(1, keepdims=True) - Y.mean(0) + gm) ** 2).sum() / ((n - 1) * (k - 1))
    out["icc_absolute_single"] = (msr - mse) / (msr + (k - 1) * mse + k * (msc - mse) / n)

    w = stats.wilcoxon(d["surv6m"], d["prg6m"], zero_method="wilcox", correction=False, method="approx")
    out["wilcoxon_z"] = -abs(float(w.zstat)) if hasattr(w, "zstat") else float(stats.norm.isf(w.pvalue / 2) * -1)

    # Hierarchical OLS on divergence, raw-physiology specification.
    phys = ["meanbp", "hrt", "resp", "temp", "ln_wblc", "pafi_i", "alb_i", "ln_bili", "ln_crea", "sod", "ph_i", "ln_bun",
            "m_alb", "m_pafi", "m_bili", "m_crea", "m_bun", "m_wblc", "m_ph", "dz_copd", "dz_cancer", "dz_coma", "scoma"]
    d["female"] = (d["sex"] == "female").astype(int)
    d["race_black"] = (d["race"] == "black").astype(int)
    d["race_other"] = d["race"].isin(["hispanic", "asian", "other"]).astype(int)
    for lab, col in (("$11-$25k", "inc_11_25"), ("$25-$50k", "inc_25_50"), (">$50k", "inc_50plus")):
        d[col] = (d["income"] == lab).astype(int)
    d["inc_unknown"] = d["income"].isna().astype(int)
    d["dnr_before"] = (d["dnr"] == "dnr before sadm").astype(int)
    d["dnr_after"] = (d["dnr"] == "dnr after sadm").astype(int)
    d["ca_meta"] = (d["ca"] == "metastatic").astype(int)
    pat = ["age", "female", "race_black", "race_other", "inc_11_25", "inc_25_50", "inc_50plus", "inc_unknown",
           "dnr_before", "dnr_after", "num_co", "adlsc", "dementia", "diabetes", "ca_meta"]
    dd = d.dropna(subset=phys + pat + ["div_prob", "race", "dnr"])
    m1 = sm.OLS(dd["div_prob"], sm.add_constant(dd[phys])).fit()
    m2 = sm.OLS(dd["div_prob"], sm.add_constant(dd[phys + pat])).fit()
    out["ols_dnr_after"] = float(m2.params["dnr_after"])
    out["ols_race_black"] = float(m2.params["race_black"])
    out["ols_r2_change"] = float(m2.rsquared - m1.rsquared)
    out["ols_n"] = int(m2.nobs)

    rows = []
    for key, ref in SPSS.items():
        val = out[key]
        tol = 0.5 if key.startswith("cox_lr") else (0.002 if abs(ref) < 2 else 0.01 * abs(ref))
        if key in ("cohort_n", "deaths_180d"):
            tol = 0
        if key == "wilcoxon_z":
            tol = 0.05
        rows.append({"quantity": key, "spss": ref, "independent": round(float(val), 6),
                     "abs_diff": round(abs(float(val) - ref), 6), "match": abs(float(val) - ref) <= tol + 1e-9})
    res = pd.DataFrame(rows)
    print(res.to_string(index=False))
    print("\nOLS n =", out["ols_n"], "(SPSS raw-physiology model: 7412)")
    return res


if __name__ == "__main__":
    res = main(sys.argv[1] if len(sys.argv) > 1 else "data/raw/support2_uci.csv")
    res.to_csv("validation/validation_results.csv", index=False)
    json.dump({"all_match": bool(res["match"].all())}, open("validation/validation_summary.json", "w"))
