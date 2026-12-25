# Test tools for Reaper Guitar Practice

These run the coach outside REAPER, against a stand-in for its script functions. Passing here does not prove that it works in REAPER.

From the top of the repo, run `tools/test/run.sh "Reaper Practice" COMMAND`. For a quick check that needs only Lua, use `lua5.4 tools/check.lua`. The run works on a copy in `/tmp/pc-test` (change it with `PC_TMP`). `WW` and `HH` set the window size, 1600 x 1000 if not given. It needs `lua5.4`, or gcc with `liblua5.4.so.0`. Pictures also need Python 3, Pillow and the Liberation Sans or DejaVu Sans font.

| Command | File | What it checks |
|---|---|---|
| `levels` | `check_levels.lua` | Level data: bar and "why" counts, backing, scale notes. Look for `bad 0`. |
| `engraving` | `check_engraving.lua` | Notation rules in every bar and Notes mode. Look for `bad 0`. |
| `all` | `run_all_levels.lua` | Clicks through all 29 levels and plays each part. Ends with `ALL OK 29`. Takes about 3 minutes. Also try 660x430, 1080x720 and 3440x1360. |
| `tabview` | `check_tabview.lua` | Opens each level's guide in the bundled Guitar Tab View. Look for `fallbacks 0`. |
| `shots` | `shots.lua`, `render.py` | Saves pictures of the screens as PNG files. |
| `switch` | `run_switch.lua` | Builds every level without the plugins, then reopens it with them: tracks move over once, and other effects, recordings and unsaved work are left alone. |
| `library FOLDER` | `run_library.lua`, `render.py` | Picks and imports a whole folder of Guitar Pro files, pauses and continues, imports it again, tries broken files, picks a favorite, searches, and opens a song. Ends with `ALL OK` and the number of songs. |
| `record` | `run_record.lua`, `render.py` | Records on My guitar, on a track of the player's own and on a new one, and checks which tracks are armed. Set `PC_SONG` to a Guitar Pro file to try a song too. |
| `screens [FILE]` | `run_screens.lua`, `render.py` | Takes a picture of every screen, and checks on each that no button is cut off, covered or too small for its words. Run it with `WW=640 HH=420` too. |
| `scroll` | `run_scroll.lua`, `render.py` | Scrolls the tab of a level and a made-up song: with the cursor in REAPER, while playing, around a loop, and with the wheel, the keys and the bar at the side. |
| `pitch [FILE]` | `run_pitch.lua`, `render.py` | Sets the tuning, moves levels and a song up and down while they play, and compares every note, string and chord name |
| `board FOLDER` | `run_board.lua`, `render.py` | Puts levels and songs on the practice board from every screen, drags and moves cards, and reads the board again after a restart and a cut-off line. |
| `drums` | `run_drums.lua`, `render.py` | Checks every pattern of the Metal Drum Browser, then browses, searches, and adds patterns with and without MT Power Drum Kit. |
| `rename` | `run_rename.lua` | Opens the app by its old name and checks the toolbar button. |
| `big [COUNT]` | `run_big.lua` | Times the Library with 6,000 made-up songs, or COUNT, and tries genres, types, sorting, changing many songs and undo. |
| `doubles FOLDER` | `run_doubles.lua` | Changes a .gpx file from the folder a little and a lot, and checks which copies leave the Library. The folder needs a .gpx with at least 12 different bars. |
| `crash FOLDER` | `run_crash.lua` | Imports a small folder again and again, with a crash at every write, and checks the library after each restart. |
| `songs FILE...` | `run_songs.lua`, `render.py` | Imports each Guitar Pro file, builds it, plays it, and saves pictures of the import and practice screens. It also types a name and description and switches between the built-in sounds and the plugins. Ends with `ALL OK` and the number of songs. |
| `readme` | `run_readme.lua`, `render.py` | Takes the pictures for the main README into `docs/pictures`, with made-up songs and progress. |
| `zip` | `run.sh` | Writes `Reaper Practice.zip` to the current folder. |

Other files:

- `fake_reaper.lua` is the stand-in. An API function it doesn't know raises an error, so add new ones there.
- `luahost.c` is a tiny Lua runner, used only when `lua5.4` is missing.
- `make_glyphs.py` rebuilds `coach/glyphs.png` and `glyphs.lua`: `PC_SRC="path/to/Reaper Practice" python3 make_glyphs.py Bravura.otf`. Get `Bravura.otf` from github.com/steinbergmedia/bravura (SIL Open Font License).
- `listen_synth.c` is a hand port of the two JSFX synths to C for listening checks. It can drift from the JSFX. Build with `gcc listen_synth.c -o listen_synth -lm`. Arguments: mode (0 guitar, 1 bass, 2 drums), drive, volume in dB, events file (`seconds note velocity` per line, velocity 0 is note off), length in seconds, output file (raw 32-bit float, mono, 48 kHz).
