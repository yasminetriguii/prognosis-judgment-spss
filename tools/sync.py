# Fetch the project files listed in tools/manifest.txt from GitHub into a
# local working copy, then run tools/bootstrap.py.
#
# Used inside the IBM SPSS Statistics Python 3 integration on machines where
# git is unavailable. Files are fetched individually from
# raw.githubusercontent.com (the archive endpoint fails certificate
# verification under the SPSS-bundled Python on the lab image).
#
#   BEGIN PROGRAM PYTHON3.
#   import urllib.request as u
#   exec(u.urlopen('https://raw.githubusercontent.com/yasminetriguii/prognosis-judgment-spss/main/tools/sync.py').read())
#   END PROGRAM.

import os
import time
import urllib.request

BASE = "https://raw.githubusercontent.com/yasminetriguii/prognosis-judgment-spss/main/"
R = os.environ.get("PJS_ROOT") or os.path.join(os.path.expanduser("~"), "pjs", "prognosis-judgment-spss")
stamp = "?t=%d" % int(time.time())  # bypass the raw CDN cache after a push


def _get(path):
    with urllib.request.urlopen(BASE + path + stamp, timeout=60) as r:
        return r.read()


manifest = [p.strip() for p in _get("tools/manifest.txt").decode("utf-8").splitlines()
            if p.strip() and not p.startswith("#")]
for p in manifest:
    dest = os.path.join(R, *p.split("/"))
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    data = _get(p)
    with open(dest, "wb") as fh:
        fh.write(data)
    print("synced %-48s %7d bytes" % (p, len(data)))

exec(open(os.path.join(R, "tools", "bootstrap.py"), encoding="utf-8").read(), {"R": R, "__name__": "__main__"})
