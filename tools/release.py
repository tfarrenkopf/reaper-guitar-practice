#!/usr/bin/env python3
"""Makes the two files people install from: a zip, and the index that ReaPack reads.

Run from the top of the repo:  python3 tools/release.py [OUTPUT FOLDER, "dist" if not given]

Only files that are committed to git go in, so a player's Projects folder can't. It stops if a
song, REAPER project or recording was committed by mistake, or if the version numbers differ.
"""
import pathlib
import re
import subprocess
import sys
import zipfile
from urllib.parse import quote
from xml.sax.saxutils import escape, quoteattr

REPO = "https://github.com/tfarrenkopf/reaper-guitar-practice"
RAW = "https://raw.githubusercontent.com/tfarrenkopf/reaper-guitar-practice"
APP = "Reaper Practice"
NAME = "Reaper Guitar Practice"
MAIN = NAME + ".lua"
# These become actions in REAPER.
ACTIONS = {MAIN, "Metal Drum Browser/Metal Drum Browser.lua"}
ZIP = "Reaper-Guitar-Practice.zip"
# Only for toolbar buttons from before the app was renamed. New players don't need a second script.
NOT_IN_REAPACK = {"Practice Coach.lua"}
KINDS = {".lua", ".jsfx", ".png", ".txt", ""}


def git(*args):
    return subprocess.run(["git", *args], check=True, capture_output=True, text=True).stdout


def main():
    out = pathlib.Path(sys.argv[1] if len(sys.argv) > 1 else "dist")
    files = sorted(f[len(APP) + 1:] for f in git("ls-files", "-z", "--", APP).split("\0") if f)
    for f in files:
        path = pathlib.PurePosixPath(f)
        if path.parts[0].lower() == "projects" or path.suffix.lower() not in KINDS:
            sys.exit(f"This should not be published: {APP}/{f}")

    code = pathlib.Path(APP, MAIN).read_text(encoding="utf-8")
    readme = pathlib.Path("README.md").read_text(encoding="utf-8")
    found = [re.search(p, text) for p, text in (
        (r"-- @version (\S+)", code), (r'local VERSION = "([^"]+)"', code), (r"Current version: (\d+(?:\.\d+)+)", readme))]
    versions = [m.group(1) if m else "missing" for m in found]
    if len(set(versions)) != 1 or versions[0] == "missing":
        sys.exit("The versions differ (@version, VERSION, README.md): " + ", ".join(versions))
    version = versions[0]
    about = " ".join(re.search(r"-- @about\n((?:--   .*\n)+)", code).group(1).replace("--   ", "").split())

    out.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(out / ZIP, "w", zipfile.ZIP_DEFLATED) as z:
        for f in files:
            z.write(pathlib.Path(APP, f), f"{APP}/{f}")

    # ReaPack puts these in REAPER's Scripts/Reaper Guitar Practice/Reaper Practice folder.
    sources = "\n".join(
        '        <source%s file=%s>%s</source>' % (
            ' main="main"' if f in ACTIONS else "", quoteattr(f), escape(f"{RAW}/v{version}/{quote(APP + '/' + f)}"))
        for f in files if f not in NOT_IN_REAPACK)
    rtf = r"{\rtf1\ansi " + re.sub(r"([\\{}])", r"\\\1", about) + r"\par}"
    (out / "index.xml").write_text(f"""<?xml version="1.0" encoding="utf-8"?>
<index version="1" name="{NAME}">
  <category name="{APP}">
    <reapack name="{MAIN}" type="script" desc="{NAME}">
      <metadata>
        <description>{escape(rtf)}</description>
        <link rel="website">{REPO}</link>
      </metadata>
      <version name="{version}" time="{git("log", "-1", "--format=%cI").strip()}">
{sources}
      </version>
    </reapack>
  </category>
  <metadata>
    <description>{escape(rtf)}</description>
    <link rel="website">{REPO}</link>
  </metadata>
</index>
""", encoding="utf-8")
    print(version)


main()
