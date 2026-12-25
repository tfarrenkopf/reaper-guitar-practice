#!/bin/sh
# Usage: ./run.sh "path/to/Reaper Practice" [levels|engraving|tabview|all|switch|shots|zip|songs FILE...|library FOLDER|crash FOLDER|big [COUNT]|doubles FOLDER|record|board FOLDER|rename|drums|pitch [FILE]|screens [FILE]|scroll|readme]
# Needs Lua 5.4 (or gcc and liblua5.4) and, for pictures, Python 3 with Pillow.
# WW and HH set the window size, 1600 x 1000 if not given.
set -e
here=$(cd "$(dirname "$0")" && pwd)
src=$(cd "$1" && pwd)
export PC_TMP=${PC_TMP:-/tmp/pc-test}
rm -rf "$PC_TMP"; mkdir -p "$PC_TMP"
# Work on a copy, because the run writes a Projects folder next to the script.
cp -r "$src" "$PC_TMP/src"; rm -rf "$PC_TMP/src/Projects"
export PC_SRC="$PC_TMP/src"
if command -v lua5.4 >/dev/null; then lua=lua5.4
else lua="$PC_TMP/luahost"; gcc "$here/luahost.c" -o "$lua" -l:liblua5.4.so.0; fi
case "${2:-all}" in
  levels) $lua "$here/check_levels.lua" ;;
  engraving) $lua "$here/check_engraving.lua" ;;
  tabview) $lua "$here/check_tabview.lua" ;;
  all) $lua "$here/run_all_levels.lua" ;;
  record) $lua "$here/run_record.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  pitch) PC_SONG=${3:+$(realpath "$3")}; export PC_SONG
    $lua "$here/run_pitch.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  screens) PC_SONG=${3:+$(realpath "$3")}; export PC_SONG
    $lua "$here/run_screens.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  scroll) $lua "$here/run_scroll.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  board)
    [ -d "$3" ] || { echo "Give a folder of Guitar Pro files."; exit 1; }
    PC_FOLDER=$(realpath "$3"); export PC_FOLDER
    $lua "$here/run_board.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  rename) $lua "$here/run_rename.lua" ;;
  drums) $lua "$here/run_drums.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  switch) $lua "$here/run_switch.lua" ;;
  shots) $lua "$here/shots.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  songs)
    shift 2; [ $# -gt 0 ] || { echo "Give one or more Guitar Pro files."; exit 1; }
    PC_SONGS=$(for f in "$@"; do realpath "$f"; done); export PC_SONGS
    $lua "$here/run_songs.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  library)
    [ -d "$3" ] || { echo "Give a folder of Guitar Pro files."; exit 1; }
    PC_FOLDER=$(realpath "$3"); export PC_FOLDER
    $lua "$here/run_library.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  crash)
    [ -d "$3" ] || { echo "Give a small folder of Guitar Pro files."; exit 1; }
    PC_FOLDER=$(realpath "$3"); export PC_FOLDER
    $lua "$here/run_crash.lua" ;;
  big) PC_COUNT=${3:-6000}; export PC_COUNT
    $lua "$here/run_big.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  doubles) PC_FOLDER=$(realpath "$3"); export PC_FOLDER
    $lua "$here/run_doubles.lua"; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt; echo "Pictures in $PC_TMP" ;;
  readme) $lua "$here/run_readme.lua"; $lua "$here/run_drums.lua"; rm "$PC_TMP"/sh_drums_*.txt; python3 "$here/render.py" "${WW:-1600}" "${HH:-1000}" "$PC_TMP"/sh_*.txt
    out="$here/../../docs/pictures"; mkdir -p "$out"
    for f in "$PC_TMP"/sh_*.png; do n=$(basename "$f"); cp "$f" "$out/${n#sh_}"; done; echo "Pictures in docs/pictures" ;;
  zip) out="$PWD/Reaper Practice.zip"; rm -f "$out"; (cd "$PC_TMP" && mv src "Reaper Practice" && zip -qr "$out" "Reaper Practice"); echo "$out" ;;
esac
