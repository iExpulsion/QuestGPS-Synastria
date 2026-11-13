"""Zip the module for release: py -I -X utf8 tools/package.py [--pre] [--bundle] [output folder]

Writes <output>/QuestGPS_Synastria-<version>.zip (default output: dist/) with a top-level QuestGPS_Synastria/ folder
(extract it into Interface/AddOns): the .toc and the files it loads. --pre names it
QuestGPS_Synastria-<version>-pre-<commit>.zip, for a test build. --bundle also packages QuestGPS from its repo
beside this one and writes both folders into one QuestGPS-Bundle-<version>.zip (with --pre, both commits in the
name), for players who need the pair. The license note is in the repo README.
"""
import os, re, subprocess, sys, tempfile, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
NAME = "QuestGPS_Synastria"
ADDON = os.path.join(ROOT, NAME)
BASE_ROOT = os.path.join(os.path.dirname(ROOT), "QuestGPS")
args = [a for a in sys.argv[1:] if a not in ("--pre", "--bundle")]
PRE = "--pre" in sys.argv[1:]
BUNDLE = "--bundle" in sys.argv[1:]
DIST = args[0] if args else os.path.join(ROOT, "dist")


def revision(root):
    return subprocess.run(["git", "-C", root, "rev-parse", "--short", "HEAD"], capture_output=True, text=True,
                          check=True).stdout.strip()


lines = open(os.path.join(ADDON, NAME + ".toc"), encoding="utf-8").read().splitlines()
version = next((m.group(1) for m in (re.match(r"##\s*Version:\s*(\S+)", l) for l in lines) if m), "0")
files = [NAME + ".toc"] + [l.strip().replace("\\", "/") for l in lines if l.strip() and not l.startswith("#")]
missing = [f for f in files if not os.path.isfile(os.path.join(ADDON, f))]
if missing:
    sys.exit("Not packaged, missing: " + ", ".join(missing))
if PRE:
    version += "-pre-" + revision(ROOT)
os.makedirs(DIST, exist_ok=True)
out = os.path.abspath(os.path.join(DIST, "%s-%s.zip" % (NAME, version)))
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for f in files:
        z.write(os.path.join(ADDON, f), NAME + "/" + f)
print("%s  (%d files)" % (out, len(files)))

if BUNDLE:
    with tempfile.TemporaryDirectory() as tmp:
        cmd = [sys.executable, "-I", "-X", "utf8", os.path.join(BASE_ROOT, "tools", "package.py")]
        subprocess.run(cmd + (["--pre"] if PRE else []) + [tmp], check=True, stdout=subprocess.DEVNULL)
        base = os.path.join(tmp, os.listdir(tmp)[0])
        baseVersion = os.path.basename(base)[len("QuestGPS-"):-len(".zip")]
        name = "QuestGPS-Bundle-%s.zip" % (baseVersion + (("-" + revision(ROOT)) if PRE else ""))
        bundle = os.path.abspath(os.path.join(DIST, name))
        with zipfile.ZipFile(bundle, "w", zipfile.ZIP_DEFLATED) as z:
            with zipfile.ZipFile(base) as b:
                for info in b.infolist():
                    z.writestr(info, b.read(info))
            with zipfile.ZipFile(out) as m:
                for info in m.infolist():
                    z.writestr(info, m.read(info))
    print("%s  (QuestGPS %s with %s %s)" % (bundle, baseVersion, NAME, version))
