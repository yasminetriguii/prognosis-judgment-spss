# Copy a text file (or one slice of it) to the Windows clipboard from inside
# the SPSS Python integration. Used to move SPSS-generated result tables out of
# the remote lab session without retyping them.
#
#   BEGIN PROGRAM PYTHON3.
#   exec(open(r'<root>\tools\clip.py').read()); clip('results/tables/04_tables.txt', part=0)
#   END PROGRAM.

import os
import subprocess

CHUNK = 60000  # characters per clipboard transfer


def clip(relpath, part=0):
    root = os.environ["PJS_ROOT"]
    with open(os.path.join(root, *relpath.split("/")), encoding="utf-8", errors="replace") as fh:
        text = fh.read()
    n_parts = max(1, -(-len(text) // CHUNK))
    piece = text[part * CHUNK:(part + 1) * CHUNK]
    header = "### %s part %d/%d chars %d\n" % (relpath, part + 1, n_parts, len(text))
    subprocess.run("clip", input=("\ufeff" + header + piece).encode("utf-16-le"), shell=True, check=True)
    print(header.strip())


def clip_files(relpaths):
    """Concatenate several result files and place them on the clipboard at once."""
    root = os.environ["PJS_ROOT"]
    parts = []
    for rel in relpaths:
        path = os.path.join(root, *rel.split("/"))
        if os.path.exists(path):
            with open(path, encoding="utf-8", errors="replace") as fh:
                parts.append("### FILE %s\n%s" % (rel, fh.read()))
        else:
            parts.append("### FILE %s MISSING" % rel)
    text = "\n".join(parts)
    subprocess.run("clip", input=("\ufeff" + text).encode("utf-16-le"), shell=True, check=True)
    print("clipboard: %d files, %d chars" % (len(relpaths), len(text)))
