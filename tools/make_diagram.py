"""Draw the analysis pipeline / execution architecture diagram (docs/diagrams)."""

from pathlib import Path

import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch

OUT = Path(__file__).resolve().parents[1] / "docs" / "diagrams"
OUT.mkdir(parents=True, exist_ok=True)
INK, INK2, EDGE = "#191919", "#666666", "#b9b9b9"
BLUE, ORANGE, AQUA = "#e8f1fc", "#fdece3", "#e0f6f1"
plt.rcParams.update({"font.family": "DejaVu Sans", "text.parse_math": False})

fig, ax = plt.subplots(figsize=(12, 7.2))
ax.set_xlim(0, 12)
ax.set_ylim(0, 7.2)
ax.axis("off")


def box(x, y, w, h, head, body, fill):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.02,rounding_size=0.08", fc=fill, ec=EDGE, lw=1))
    ax.text(x + 0.12, y + h - 0.17, head, fontsize=9.5, fontweight="bold", color=INK, va="top")
    ax.text(x + 0.12, y + h - 0.47, body, fontsize=8, color=INK2, va="top", linespacing=1.35)


def arrow(x1, y1, x2, y2, label=None, dx=0, dy=0.1):
    ax.add_patch(FancyArrowPatch((x1, y1), (x2, y2), arrowstyle="-|>", mutation_scale=11, color=INK2, lw=1.1))
    if label:
        ax.text((x1 + x2) / 2 + dx, (y1 + y2) / 2 + dy, label, fontsize=7.5, color=INK2, ha="center")


# Zones
ax.text(0.2, 7.0, "Development workstation", fontsize=10, color=INK, fontweight="bold")
ax.text(4.1, 7.0, "uOttawa Horizon lab session  -  IBM SPSS Statistics 31 (Python 3.13 integration)", fontsize=10, color=INK, fontweight="bold")
ax.plot([3.85, 3.85], [0.2, 7.05], color=EDGE, lw=1, ls=(0, (3, 3)))

box(0.2, 5.3, 3.4, 1.45, "GitHub repository", "syntax/*.sps   tools/*.py\nmanifest.txt   docs/   validation/", BLUE)
box(0.2, 3.3, 3.4, 1.55, "Independent validation", "statsmodels / PHReg (Breslow) / sklearn\n20 headline estimates vs SPSS:\nall within tolerance", AQUA)
box(0.2, 1.2, 3.4, 1.65, "Reporting", "figure_data CSV -> make_figures.py\nkey_results.json -> README, report\nscreenshots of the live session", AQUA)

box(4.1, 5.3, 3.4, 1.45, "Session bootstrap", "tools/sync.py: per-file fetch from\nraw.githubusercontent.com\nbootstrap.py: FILE HANDLE proj, seed", ORANGE)
box(8.3, 5.3, 3.5, 1.45, "01 Acquire", "UCI API id 880 -> data.csv\nSHA-256 9da794bb...cd2de\n9,105 x 48 -> support2_raw.sav", ORANGE)
box(8.3, 3.35, 3.5, 1.5, "02 Prepare", "outcomes (180 d), logits, divergence\nphysiology fill-ins + missing flags\ncohort n = 7,472 -> analytic.sav", ORANGE)
box(4.1, 2.85, 3.4, 2.0, "03-08 Analysis stages", "03 EDA, selection check\n04 paired ROC, calibration\n05 Kaplan-Meier, nested Cox, PH tests\n06 logistic, interaction, influence\n07 PCA + hierarchical OLS (HC3)\n08 ICC, Bland-Altman, rank tests", ORANGE)
box(4.1, 1.0, 3.4, 1.35, "Outputs (per stage)", "OMS tab-text tables  |  .spv viewer\nPDF export  |  figure_data CSV", ORANGE)
box(8.3, 1.0, 3.5, 1.85, "Transfer back", "clip.py: SPSS tables -> clipboard\n(Horizon remote-to-local sync)\n-> committed as results/tables/*.txt\n.spv/.pdf stay in lab profile", ORANGE)

arrow(3.6, 6.03, 4.1, 6.03)
ax.text(3.85, 6.95 - 0.68, "push /\nsync", fontsize=7.5, color=INK2, ha="center", va="bottom", bbox=dict(fc="white", ec="none", pad=1))
arrow(7.5, 6.03, 8.3, 6.03)
arrow(10.05, 5.3, 10.05, 4.85)
arrow(8.3, 4.1, 7.5, 3.95)
arrow(5.8, 2.85, 5.8, 2.35)
arrow(7.5, 1.68, 8.3, 1.68)
ax.plot([10.05, 10.05, 1.9], [1.0, 0.55, 0.55], color=INK2, lw=1.1)
arrow(1.9, 0.55, 1.9, 1.2)
ax.text(6.0, 0.62, "SPSS result tables, figure data, provenance", fontsize=7.5, color=INK2, ha="center")

fig.savefig(OUT / "pipeline_architecture.png", dpi=170, bbox_inches="tight", facecolor="white")
print("written", OUT / "pipeline_architecture.png")
