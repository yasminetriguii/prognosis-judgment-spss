# Session setup for IBM SPSS Statistics (Python 3 integration).
#
# Run from an SPSS syntax window with:
#   BEGIN PROGRAM PYTHON3.
#   R = r'<path to the extracted repository>'
#   exec(open(R + r'\tools\bootstrap.py').read())
#   END PROGRAM.
#
# Defines the file handle `proj` used by every syntax file, creates the
# output folders, and applies session settings so that runs are reproducible.

import os
import spss

root = globals().get("R") or os.environ.get("PJS_ROOT")
if not root:
    raise RuntimeError("Set R to the repository folder before running bootstrap.py")
root = os.path.abspath(root)
os.environ["PJS_ROOT"] = root

for sub in ("data/raw", "data/processed", "results/tables", "results/spss_output", "results/figure_data"):
    os.makedirs(os.path.join(root, *sub.split("/")), exist_ok=True)

spss.Submit("FILE HANDLE proj /NAME='%s'." % root)
spss.Submit("SET SEED=20261217 PRINTBACK=ON TNUMBERS=VALUES ONUMBERS=VALUES TVARS=NAMES OVARS=NAMES.")
spss.Submit("SET RNG=MT MTINDEX=20261217.")

print("Project root:", root)
print("SPSS version:", spss.GetDefaultPlugInVersion() if hasattr(spss, "GetDefaultPlugInVersion") else "n/a")
