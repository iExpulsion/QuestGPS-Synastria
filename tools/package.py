"""Zip the module for release: py -I -X utf8 tools/package.py [--pre] [output folder]

Writes <output>/QuestGPS_Synastria-<version>.zip (default output: dist/) with a top-level QuestGPS_Synastria/ folder
(extract it into Interface/AddOns): the .toc and the files it loads. --pre names it
QuestGPS_Synastria-<version>-pre-<commit>.zip, for a test build. The license note is in the repo README.
"""
import os, re, subprocess, sys, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = "QuestGPS_Synastria"
ADDON = os.path.join(ROOT, NAME)
args = [a for a in sys.argv[1:] if a != "--pre"]
PRE = "--pre" in sys.argv[1:]
DIST = args[0] if args else os.path.join(ROOT, "dist")

lines = open(os.path.join(ADDON, NAME + ".toc"), encoding="utf-8").read().splitlines()
version = next((m.group(1) for m in (re.match(r"##\s*Version:\s*(\S+)", l) for l in lines) if m), "0")
files = [NAME + ".toc"] + [l.strip().replace("\\", "/") for l in lines if l.strip() and not l.startswith("#")]
missing = [f for f in files if not os.path.isfile(os.path.join(ADDON, f))]
if missing:
    sys.exit("Not packaged, missing: " + ", ".join(missing))
if PRE:
    rev = subprocess.run(["git", "-C", ROOT, "rev-parse", "--short", "HEAD"], capture_output=True, text=True,
                         check=True).stdout.strip()
    version += "-pre-" + rev
os.makedirs(DIST, exist_ok=True)
out = os.path.abspath(os.path.join(DIST, "%s-%s.zip" % (NAME, version)))
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(os.path.join(ADDON, f), NAME + "/" + f)
print("%s  (%d files)" % (out, len(files)))
