"""Render publication figures from SPSS-exported results.

Inputs are produced by the SPSS syntax (results/figure_data/*.csv) or
transcribed from SPSS output tables (results/key_results.json). No statistic
is re-estimated here; this script only draws.

    python tools/make_figures.py
"""

import json
from pathlib import Path

import matplotlib.pyplot as plt
import pandas as pd
from matplotlib.lines import Line2D

ROOT = Path(__file__).resolve().parents[1]
FD = ROOT / "results" / "figure_data"
OUT = ROOT / "docs" / "figures"
OUT.mkdir(parents=True, exist_ok=True)
K = json.loads((ROOT / "results" / "key_results.json").read_text())

PHYS, MODEL, OBS = "#257de0", "#f47230", "#191919"
INK, INK2, GRID = "#191919", "#666666", "#e6e6e6"
BANDS = ["#9cc3f2", "#5e9ee9", "#257de0", "#164b87"]  # one hue, light -> dark

plt.rcParams.update({
    "text.usetex": False, "text.parse_math": False,
    "font.family": "DejaVu Sans", "font.size": 10, "axes.edgecolor": INK2, "axes.labelcolor": INK,
    "xtick.color": INK2, "ytick.color": INK2, "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "grid.color": GRID, "grid.linewidth": 0.8, "axes.axisbelow": True,
    "figure.dpi": 150, "savefig.bbox": "tight", "savefig.facecolor": "white",
})


def title(ax, t, sub):
    ax.set_title(t, loc="left", fontsize=12, fontweight="bold", color=INK, pad=22)
    ax.text(0, 1.02, sub, transform=ax.transAxes, fontsize=9, color=INK2, va="bottom")


# 1. Calibration -------------------------------------------------------------
cp = pd.read_csv(FD / "calibration_physician.csv")
cm = pd.read_csv(FD / "calibration_model.csv")
fig, ax = plt.subplots(figsize=(6.2, 5.4))
ax.plot([0, 1], [0, 1], color=INK2, lw=1, ls=(0, (4, 3)))
ax.text(0.80, 0.86, "perfect calibration", rotation=41, color=INK2, fontsize=8)
ax.plot(cm.mean_pred, cm.obs_rate, color=MODEL, lw=2, marker="o", ms=7, mec="white", mew=1.5)
ax.plot(cp.mean_pred, cp.obs_rate, color=PHYS, lw=2, marker="o", ms=7, mec="white", mew=1.5)
ax.legend(handles=[Line2D([], [], color=PHYS, marker="o", lw=2, label=f"Physician estimate (calibration slope {K['calibration']['slope_physician']['est']:.2f})"),
                   Line2D([], [], color=MODEL, marker="o", lw=2, label=f"Physiology model (calibration slope {K['calibration']['slope_model']['est']:.2f})")],
          loc="upper left", frameon=False)
ax.set(xlim=(0, 1.02), ylim=(0, 1.02), xlabel="Mean predicted 6-month death risk (decile)", ylabel="Observed 6-month mortality")
title(ax, "Physicians are overconfident at both extremes",
      "Decile calibration, n = 7,472. Points below the diagonal at high risk = overestimated risk.")
fig.savefig(OUT / "fig1_calibration.png")
plt.close(fig)

# 2. Discrimination ----------------------------------------------------------
d = K["discrimination"]
rows = [("Physician estimate", d["auc_physician"], PHYS), ("Physiology model", d["auc_model"], MODEL),
        ("Both combined (logistic)", d["auc_combined"], OBS)]
fig, ax = plt.subplots(figsize=(6.4, 2.8))
for i, (lab, v, c) in enumerate(rows[::-1]):
    ax.plot(v["ci"], [i, i], color=c, lw=2, solid_capstyle="round")
    ax.plot(v["est"], i, "o", color=c, ms=9, mec="white", mew=1.5)
    ax.text(v["ci"][1] + 0.004, i, f"{v['est']:.3f}  ({v['ci'][0]:.3f}-{v['ci'][1]:.3f})", va="center", fontsize=9, color=INK)
ax.set_yticks(range(3), [r[0] for r in rows[::-1]], color=INK)
ax.set_xlim(0.76, 0.87)
ax.set_xlabel("Area under the ROC curve (95% CI)")
ax.grid(axis="y", visible=False)
title(ax, "Equal discrimination; complementary information",
      f"Physician vs model: difference {d['auc_diff_phys_minus_model']['est']:+.3f} (p = {d['auc_diff_phys_minus_model']['p']}). "
      f"Combining adds {d['auc_combined_minus_model']['est']:.3f} (p < .001).")
fig.savefig(OUT / "fig2_discrimination.png")
plt.close(fig)

# 3. Who is right when they disagree ----------------------------------------
dis = K["disagreement"]
cats = [("Physician more\npessimistic (>=20 pts)", dis["physician_more_pessimistic"]),
        ("Within 20 points", dis["within_20_points"]),
        ("Physician more\noptimistic (>=20 pts)", dis["physician_more_optimistic"])]
fig, ax = plt.subplots(figsize=(6.6, 4.2))
for i, (lab, v) in enumerate(cats):
    lo, hi = min(v["physician"], v["model"]), max(v["physician"], v["model"])
    ax.plot([lo, hi], [i, i], color=GRID, lw=6, solid_capstyle="round", zorder=1)
    ax.plot(v["physician"], i, "o", color=PHYS, ms=10, mec="white", mew=2, zorder=3)
    ax.plot(v["model"], i, "o", color=MODEL, ms=10, mec="white", mew=2, zorder=3)
    ax.plot(v["observed"], i, "D", color=OBS, ms=8, mec="white", mew=1.5, zorder=4)
    ax.text(1.0, i, f"n = {v['n']:,}", va="center", ha="right", fontsize=8.5, color=INK2)
ax.set_yticks(range(3), [c[0] for c in cats], color=INK)
ax.invert_yaxis()
ax.set_xlim(0.15, 1.0)
ax.set_xlabel("6-month death risk")
ax.grid(axis="y", visible=False)
ax.legend(handles=[Line2D([], [], color=PHYS, marker="o", ls="", ms=9, label="Physician predicted"),
                   Line2D([], [], color=MODEL, marker="o", ls="", ms=9, label="Model predicted"),
                   Line2D([], [], color=OBS, marker="D", ls="", ms=8, label="Observed")],
          loc="lower center", bbox_to_anchor=(0.5, -0.38), ncol=3, frameon=False)
title(ax, "When they disagree, the truth lies in between",
      "Mean predicted vs observed 6-month mortality by physician-model disagreement.")
fig.savefig(OUT / "fig3_disagreement.png")
plt.close(fig)

# 4. Life-table survival by physician band -----------------------------------
lt = pd.read_csv(FD / "life_table_by_physician_band.csv")
labels = {1: "0-25%", 2: "26-50%", 3: "51-75%", 4: "76-100%"}
fig, ax = plt.subplots(figsize=(6.4, 4.4))
for b in (1, 2, 3, 4):
    s = lt[lt.phys_band == b]
    x = [0] + list(s.interval_start + 30)
    y = [1.0] + list(s.cum_surv_end)
    ax.step(x, y, where="pre", color=BANDS[b - 1], lw=2)
    ax.text(392, y[-1], labels[b], va="center", fontsize=9, color=INK)
ax.axvline(180, color=INK2, lw=1, ls=(0, (2, 3)))
ax.text(183, 0.97, "6-month horizon", fontsize=8, color=INK2)
ax.text(392, 0.93, "Physician\nestimate", fontsize=8.5, color=INK2, va="bottom")
ax.set(xlim=(0, 390), ylim=(0, 1.05), xlabel="Days from study entry", ylabel="Cumulative proportion surviving")
title(ax, "Physician estimates stratify survival sharply",
      "SPSS life table (30-day intervals) by physician 6-month estimate band; log-rank chi-sq = 2,677, df = 3.")
fig.savefig(OUT / "fig4_survival_by_band.png")
plt.close(fig)

# 5. Bland-Altman ------------------------------------------------------------
ba = pd.read_csv(FD / "bland_altman_bins.csv")
ba = ba[ba.n >= 20]
ag = K["agreement"]
fig, ax = plt.subplots(figsize=(6.4, 4.2))
ax.fill_between(ba.mean_x, ba.mean_diff - ba.sd_diff, ba.mean_diff + ba.sd_diff, color=PHYS, alpha=0.15, lw=0)
ax.plot(ba.mean_x, ba.mean_diff, color=PHYS, lw=2, marker="o", ms=6, mec="white", mew=1.2)
for yv, lab in ((ag["ba_bias"], f"bias {ag['ba_bias']:+.3f}"), (ag["ba_loa"][0], f"-1.96 SD {ag['ba_loa'][0]:+.2f}"),
                (ag["ba_loa"][1], f"+1.96 SD {ag['ba_loa'][1]:+.2f}")):
    ax.axhline(yv, color=INK2, lw=1, ls=(0, (4, 3)))
    ax.text(0.99, yv + 0.015, lab, fontsize=8, color=INK2, ha="right")
ax.axhline(0, color=INK, lw=0.8)
ax.set(xlim=(0, 1), ylim=(-0.62, 0.6), xlabel="Mean of physician and model 6-month survival estimates",
       ylabel="Physician minus model")
title(ax, "Disagreement depends on prognosis level",
      f"Binned Bland-Altman (mean +/- 1 SD). Proportional bias slope {ag['proportional_bias_slope'][0]:.2f}; ICC(A,1) = {ag['icc_absolute'][0]:.2f}.")
fig.savefig(OUT / "fig5_bland_altman.png")
plt.close(fig)

# 6. Drivers of divergence (HC3) ---------------------------------------------
dr = K["divergence_regression"]["hc3"]
items = list(dr.items())[::-1]
fig, ax = plt.subplots(figsize=(6.8, 5.6))
for i, (lab, (b, lo, hi, p)) in enumerate(items):
    sig = (p == "<.001") or (isinstance(p, float) and p < 0.05)
    c = PHYS if sig else "#9c9c9c"
    ax.plot([lo * 100, hi * 100], [i, i], color=c, lw=2, solid_capstyle="round")
    ax.plot(b * 100, i, "o", color=c, ms=7, mec="white", mew=1.2)
ax.axvline(0, color=INK, lw=0.8)
ax.set_yticks(range(len(items)), [k for k, _ in items], color=INK, fontsize=9)
ax.set_xlabel("Shift in physician estimate relative to model (percentage points, 95% CI, HC3)")
ax.grid(axis="y", visible=False)
r = K["divergence_regression"]
title(ax, "Non-physiological factors move physician estimates",
      f"Adjusted for 5 physiology components, disease class and coma score. Block R-sq change = {r['r2_change']:.3f}; blue = p < .05.")
fig.savefig(OUT / "fig6_divergence_drivers.png")
plt.close(fig)

print("figures written to", OUT)
