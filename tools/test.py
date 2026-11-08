"""Runs the module's tests inside QuestGPS's test harness, with the module loaded after QuestGPS as in game.

    py -I -X utf8 tools/test.py [path to a QuestGPS checkout]

Default: a QuestGPS checkout next to this repo. Exits non-zero if a check fails.
"""
import os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BASE = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "..", "QuestGPS")
HARNESS = os.path.join(BASE, "test", "run.py")

if not os.path.exists(HARNESS):
    sys.exit("QuestGPS's test harness not found (%s)" % HARNESS)
tests = [os.path.join(ROOT, "test", f) for f in sorted(os.listdir(os.path.join(ROOT, "test"))) if f.endswith(".lua")]
env = dict(os.environ, QGPS_MODULE=os.path.join(ROOT, "QuestGPS_Synastria"))
sys.exit(subprocess.run([sys.executable, "-I", "-X", "utf8", HARNESS] + tests, env=env).returncode)
