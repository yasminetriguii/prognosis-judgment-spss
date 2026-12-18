* Encoding: UTF-8.
* =============================================================================
* 01_acquire.sps
* Download SUPPORT2 from the UCI Machine Learning Repository (dataset id 880),
* record provenance (URL, timestamp, SHA-256, shape), and import into SPSS.
* Requires: tools/bootstrap.py run in this session (defines handle proj).
* =============================================================================.

OUTPUT NEW NAME=s01.
TITLE 'Stage 01 - Data acquisition and provenance'.

BEGIN PROGRAM PYTHON3.
import os, json, hashlib, csv, io, datetime, urllib.request, zipfile
import spss

root = os.environ["PJS_ROOT"]
raw_dir = os.path.join(root, "data", "raw")
api = "https://archive.ics.uci.edu/api/dataset?id=880"

def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return r.read()

meta = json.loads(fetch(api).decode("utf-8"))
data_url = meta["data"]["data_url"]
payload = fetch(data_url)

# The API may return either a CSV or a ZIP archive depending on repository version.
if payload[:2] == b"PK":
    zf = zipfile.ZipFile(io.BytesIO(payload))
    name = [n for n in zf.namelist() if n.lower().endswith(".csv")][0]
    payload = zf.read(name)

raw_path = os.path.join(raw_dir, "support2_uci.csv")
with open(raw_path, "wb") as fh:
    fh.write(payload)
sha = hashlib.sha256(payload).hexdigest()

text = payload.decode("utf-8-sig")
rows = list(csv.reader(io.StringIO(text)))
header, body = rows[0], [r for r in rows[1:] if r]

# SPSS variable names cannot contain dots; d.time -> d_time, num.co -> num_co.
names = [h.strip().replace(".", "_").replace(" ", "_") for h in header]

def is_num(v):
    v = v.strip()
    if v in ("", "NA", "nan", "NaN"):
        return True
    try:
        float(v)
        return True
    except ValueError:
        return False

specs = []
for j, n in enumerate(names):
    col = [r[j] for r in body if j < len(r)]
    if all(is_num(v) for v in col):
        specs.append("%s F16.8" % n)
    else:
        width = max(8, max(len(v) for v in col))
        specs.append("%s A%d" % (n, width))

prov = {
    "source": "UCI Machine Learning Repository, SUPPORT2 (id 880)",
    "landing_page": "https://archive.ics.uci.edu/dataset/880/support2",
    "api": api,
    "data_url": data_url,
    "license": meta["data"].get("license", "CC BY 4.0"),
    "doi": meta["data"].get("doi"),
    "retrieved_utc": datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds"),
    "sha256": sha,
    "bytes": len(payload),
    "n_rows": len(body),
    "n_columns": len(header),
    "original_columns": header,
    "spss_names": names,
}
with open(os.path.join(raw_dir, "PROVENANCE.json"), "w") as fh:
    json.dump(prov, fh, indent=2)

print("Data URL     :", data_url)
print("Retrieved UTC:", prov["retrieved_utc"])
print("SHA-256      :", sha)
print("Rows x cols  :", len(body), "x", len(header))

cmd = ["GET DATA /TYPE=TXT",
       "/FILE='%s'" % raw_path,
       "/ENCODING='UTF8'",
       "/DELCASE=LINE /DELIMITERS=\",\" /QUALIFIER='\"' /ARRANGEMENT=DELIMITED",
       "/FIRSTCASE=2 /DATATYPEMIN PERCENTAGE=95.0",
       "/VARIABLES=" + " ".join(specs) + "."]
spss.Submit("\n".join(cmd))
spss.Submit("DATASET NAME support2 WINDOW=FRONT.")
END PROGRAM.

* Verify the import: case count and missing-data profile on the raw file.
DISPLAY DICTIONARY.
DESCRIPTIVES VARIABLES=ALL
  /STATISTICS=MEAN STDDEV MIN MAX.

SAVE OUTFILE='proj/data/processed/support2_raw.sav' /COMPRESSED.

OUTPUT SAVE NAME=s01 OUTFILE='proj/results/spss_output/01_acquire.spv' LOCK=NO.
OUTPUT EXPORT NAME=s01
  /CONTENTS EXPORT=VISIBLE LAYERS=VISIBLE MODELVIEWS=PRINTSETTING
  /PDF DOCUMENTFILE='proj/results/spss_output/01_acquire.pdf' EMBEDBOOKMARKS=YES EMBEDFONTS=YES.
