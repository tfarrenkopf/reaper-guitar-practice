# How Reaper Guitar Practice works

It is plain Lua run by REAPER (a ReaScript), with no build step. `Reaper Guitar Practice.lua` opens a `gfx` window, redraws it
every frame, and drives REAPER through `reaper.*`.

## Files

Everything the player needs is in `Reaper Practice/`.

| File | Job |
| --- | --- |
| `Reaper Guitar Practice.lua` | Builds a REAPER project per level, plays, records, sets loops and tempo, saves clean passes, runs the window |
| `coach/levels.lua` | The level format: parses bars into notes, lays out sections, makes the drums, loads all levels, adds Recall |
| `coach/level1.lua` | Level 1 of each workout |
| `coach/rhythm.lua`, `dyads.lua`, `lead.lua` | Levels 2 to 8 of those workouts |
| `coach/theory.lua` | Levels 2 to 5 of Theory and jazz. Levels 6 to 8 are planned: harmonic minor and ii-V-i, Dorian, tritone substitution and minor blues |
| `coach/score.lua` | Engraving rules: beams, ties, rests, accidentals, stems. No drawing |
| `coach/page.lua`, `ink.lua` | Draw the engraved bars as staff and tab |
| `coach/scroll.lua` | Which lines of the page show: follows the playhead, or the mouse wheel |
| `coach/glyphs.png`, `glyphs.lua` | Music symbols cut from Bravura, and where each one sits |
| `coach/symbols.png`, `symbols.lua` | More symbols, for imported songs. Made by `tools/art/symbols.py` |
| `coach/screens.lua` | The game's screens: title, map, stage, trophies, options, help |
| `Practice Coach.lua`, `coach/rename.lua` | The old name of the app: opens the new file, and renames a toolbar button from before |
| `coach/record.lua` | Record and play: which track is armed, and the screen that asks |
| `coach/board.lua` | The practice board: its columns, its file, and the question where a level or song goes |
| `coach/tuning.lua` | The player's tuning: where it is kept, and the screen that sets it |
| `coach/library.lua` | The library: its list of songs, search, copies, and importing whole folders |
| `coach/import/describe.lua` | A song's name and description, from its folders, file name and music |
| `coach/songs.lua` | Imported songs: the library screen, the import screen, the practice screen and its transport |
| `coach/songpage.lua` | Staff and tab for one track of a song, in any key, meter and tuning |
| `coach/import/container.lua` | Unpacks `.gp` and `.gpx` files |
| `coach/import/gpif.lua`, `binary.lua` | Read Guitar Pro 6 to 8, and 3 to 5, into the same tables |
| `coach/import/song.lua` | Writes out repeats, works out pitches, times, tempo map, sections and MIDI |
| `coach/import/project.lua` | Lays the song out as a REAPER project |
| `coach/import/bake.lua` | Fits a track's MIDI to Dexed or MT Power Drum Kit, and moves its pitch |
| `coach/import/dexed.lua` | Dexed sounds, one for each kind of instrument |
| `coach/signs.lua` | The small signs on buttons, as text you can edit |
| `coach/pixel.lua` | Pixel art, pixel type, panels, buttons |
| `coach/neck.lua` | Fretboard and chord boxes |
| `coach/progress.lua` | XP, ranks, stars, medals, day streak |
| `coach/worlds.lua` | World names and the one-line description of each level |
| `coach/art/` | Pictures and fonts, made by `tools/art/` |
| `coach/pc_guitar.jsfx`, `pc_bass.jsfx`, `pc_drums.jsfx` | The band's sounds |
| `coach/pc_song.jsfx` | The sounds of imported songs without those plugins, eight kinds in one file |
| `coach/staff.lua` | Puts our engraving inside Guitar Tab View |
| `Metal Drum Browser/` | Drum patterns to drop onto tracks. A script with its own window, opened by Metal drums. It uses `pixel.lua`, `signs.lua`, the art and `pc_drums.jsfx` from `coach/`. Its settings are in the ExtState section `MetalDrumBrowser` |
| `Guitar Tab View/` | Third-party note editor, opened from Options > Note editor. Its staff drawing is changed |

## Writing a level

A level has a name, a target and start tempo, a picking style and a list of sections. Most use three helpers from
`levels.lua`: `learn(bars, why)`, `build(bars, why)` and `piece(title, phrases, lastBar, why)`. See any level in
`coach/rhythm.lua`.

- **Learn** loops slowly with the guide guitar.
- **Build** plays the bars with the guide, then the same bars without it. The tempo rises 5 BPM each loop up to the target.
- **Piece** is a short tune, played once.
- **Recall** is added automatically from level 2 on: the first four bars of the previous level's Build.

A bar is a string of tokens that split the bar evenly:

| Token | Meaning |
| --- | --- |
| `X:C5` | Play a named shape and let it ring. Shapes are in `levels.lua` and at the top of the workout files |
| `x` | Palm-muted chug on the open low C |
| `6/3` | String 6, fret 3 |
| `m6/3` | The same note, palm-muted |
| `.` | Keep ringing |
| `-` | Silence |
| `3/14b` | Technique after the fret: `b` whole-step bend, `v` vibrato, `s` slide in, `h` hammer-on, `p` pull-off |
| `[7]` | At the start of a bar: seven eighths long instead of eight |

`"X:C5 x x x X:C5 x x x"` is one bar of eighths. String 1 is the highest, 6 the lowest. A note cannot ring over a barline.
`why` lines are spread evenly over the bars.

A new level also needs its line in `coach/worlds.lua`, in the same order.

### Limits to know

- Notation assumes C minor (three flats). `score.lua` has no spelling for E, A or B natural (pitch classes 4, 9 and 11), so
  a bar with one of them fails the check. Levels 6 to 8 of Theory and jazz need A and B natural (and C flat).
- The smallest note is a sixteenth. Bars are 4/4 or 7/8.
- Bends and slides use a pitch wheel range of two half-steps, in both the coach and the synths.
- In the synths, velocity 64 or lower means palm-muted.

## Projects

The first time a level opens, `buildProject` makes a project with tracks for My guitar, guide, band and home notes, and saves it
in `Projects/`. Later it opens the saved file.

**If you change a level's bars, its saved `.rpp` no longer matches the page.** Rename or remove that project so it is rebuilt.
It may hold the player's recordings, so check before removing it.

## Imported songs

A Guitar Pro file goes through `song.lua` (`L.read`, then `L.build`), `project.lua` (`P.build`) and `songpage.lua`. The first
two need no REAPER, so they can be tested with plain Lua.

What the REAPER project holds:

- A tempo map with every tempo and time signature change, after one bar of clicks. **REAPER's bar numbers are therefore one
  ahead of the song's.** Repeats are written out. The window shows Guitar Pro's own bar numbers.
- My guitar (input 1, armed, monitoring off), Count-in, then one track per Guitar Pro track with its name, volume, pan
  and mute. A family with two or more tracks sits in a folder: Guitars, Basses, Drums, Keys and others. Each family has one
  color, close to the same instrument's in the levels. The colors in the Guitar Pro file are not used.
- MIDI on the channels the file names. Bent notes go to the track's second channel, so a bend moves only its own note. Bank,
  program and a pitch wheel range of twelve half-steps are sent first, so any other synth can take over a track.
- Chord names and text as MIDI text events, drum names in the piano roll, and a region for each section. Sections come from
  the file, or else from text written over a bar, or else are groups of eight bars.
- For six-string tracks, the string of every note, for Guitar Tab View.

The sheet music is drawn from the copy of the Guitar Pro file next to the project, not from the MIDI. Edits to the MIDI change
the sound, not the page.

The player asked for Dexed on every instrument track and MT Power Drum Kit on the drums, in the levels as well.

- The plugin is the only effect on the track. The player asked for that. Up to version 2.5 a small JSFX in front of it changed the
  notes on their way in. Now `bake.lua` makes the same changes in the MIDI itself, once per take, and marks the take
  (`P_EXT:PRACTICE_FITTED_V1`). The result was compared with the old JSFX on 8,227 notes: the same notes, lengths and bends.
- For Dexed it takes out program changes, which would swap Dexed's sound, and makes palm-muted and dead notes short. Dexed bends
  all its notes together unless each held note has a channel of its own (MPE), and then has a fixed range of 24 half-steps. So
  notes move to channels 2 to 16, but only in takes that have bends. Two held notes on one channel turn Dexed's MPE off for good.
- The mark also holds the written length of the shortened notes, so Guitar Tab View still shows them right.
- `dexed.lua` sets a sound through Dexed's parameters, by name. Dexed 1.0 and 1.1 spell some names differently: both are there.
  A track gets the sound for the program that plays most of its notes.
- MT Power Drum Kit follows General MIDI except for the hi-hat pedal (65, while 44 is half open), and has no second ride or hand
  percussion. `bake.lua` moves those to the nearest piece. The map came from a third-party table, not from the maker.
- The levels bend by two half-steps, the songs by twelve. `P.levelTracks` in `project.lua` holds the levels' sounds, set as loud
  as the built-in ones were.
- `U.modernize` in `songs.lua` moves an older project over once, when it is open and stopped. It saves only if nothing else was
  unsaved, after copying the file to `...rpp-before-synths`. The project ExtState `synths` marks it
  as done: 1 is a project from 2.3 to 2.5 with the extra JSFX, which goes away the next time it is open (copy: `...rpp-before-one-effect`), 2 is current.
- If REAPER doesn't list a plugin, its tracks fall back to `pc_song.jsfx` or `pc_drums.jsfx`, and the coach says so.

Names, descriptions and favorites are in `Projects/Songs/library.txt`, one line per song with tabs between the fields. A change
is added at the end, so the last line for a folder counts. Versions 2.2 and 2.3 kept a `name and description.txt` in each song's
folder, which is still read for songs the list doesn't have. The folder and project file keep the name from the import, because
REAPER may have the project open.

Once an import is done, or when the Library opens with songs that were never compared and no import waits, `compare` in `library.lua` looks for tabs that
are nearly the same. It reads only songs that share a name, or tempo, length and tuning. `D.alike` wants nine in ten different bars
to match, counted from both sides, so another version, a solo or a bass part of the song stays. A copy is written to `duplicates.txt`
and left out of `B.songs`. Its folder is not deleted. `mine` lists what is never taken out.

Genre and type are worked out when the Library needs them (`settle` in `library.lua`), not stored. A genre comes from the names of
the folders the file was in (`D.style` in `describe.lua`), else from a description made on import, else it is the one most songs by
the same artist have. The type comes from words in the name and folders (`D.kind`); a piece under 30 seconds is part of a song. Only
what the player chose is saved, in `genres and types.txt`. It is a file of its own because versions before 2.9 skip lines of
`library.txt` with more fields. `B.within` says which genres count as metal, rock or jazz.

`tools/test/run.sh "Reaper Practice" big` times the Library with 6,000 made-up songs. Keep these in mind there: the list is searched
only when something in the search changed, songs are inserted at their place instead of sorting again, and song folders are looked
through at most every 30 seconds. While importing, a file with the same bytes as an earlier one isn't read as music, and a copy
isn't built to describe it.

Importing a folder works in small steps from the frame loop (`B.work` in `library.lua`) and waits while something plays.

- `folders to import.txt` has a line for each import with its state. One without a state goes on by itself the first time the
  Library is opened, so an import survives closing the window or a crash. A paused one waits for the player, under Import status.
- `imported files.txt` holds every file that was looked at, so the same folder can be imported again for what is new. A file that
  didn't come in has the reason in the last field, and gets another try with every import of its folder.
- Files are looked for and brought in by turns. A file that fails is tried once more at the end of the import.
- Nothing half goes in. The size of what was read has to match. `L.read` refuses files that were cut off, have a long run of
  zeros, fail their checksum, or are locked with a password in Guitar Pro. The copy is written as `.part`, read back, listed in `library.txt`, and only then gets its real name.
- `D.print` in `describe.lua` makes a number from tunings, frets and note values. Files with the same number are the same music.
- A song from a folder has only its Guitar Pro file. It has a project once it went through the import screen, on first opening.

`installSounds` writes `pc_song.jsfx` out eight times, each with another default for `slider1`. The list is in `project.lua` and
must match `kind_of` in the synth.

`L.fit` compares the practice track with the player's guitar. If only the pitch differs, the import screen offers to move the
whole song but the drums. Drop tunings keep their lowest string, and the screen says what to tune it to.

The player's guitar is `L.guitar`, read from the ExtState `tuning` (six MIDI pitches, highest string first). C standard is the default.

**Pitch** moves the band while it plays. The frets stay as they are, so it is for a guitar in another tuning, not for another key on
the same guitar.

- `F.move` in `bake.lua` rewrites the notes of every take but the drums, with the strings and tuning that Guitar Tab View reads. Each
  take keeps how far it was moved in `P_EXT:PRACTICE_MOVED_V1`. REAPER's undo takes that along, and `U.pitchWatch` puts the page right.
- A song's page is built again at the new pitch, so its key, notes and chord names are the real ones. `songshift` stays what the
  song was built with. `songtuning` is the player's tuning when the pitch was last chosen.
- A level's page stays written in C standard, as is usual for guitars tuned up or down, and says what it sounds in. The explanations
  name notes and strings, so they stay right. Guitar Tab View shows the real pitch.
- Levels follow the player's tuning by themselves, unless the player moved one (project ExtState `pitch` is then `own`). Songs that
  were built before stay as they are, and the coach says so when one no longer fits.
- Recordings don't move.

A Guitar Pro track can be written at another pitch than it sounds (`Transpose` in the file), such as a guitar in C standard that is read
as if in E. `lift` in `song.lua` is the distance. The page, neck and chord names then stay as written at every pitch, like those of the levels.
Right-hand letters (p i m a) stand over the notes. A note that two voices share is played once, and a section after a double bar starts a new line.

Not carried over: lyrics, turns, mordents and rasgueados, effect settings and amp sounds, and the audio track of Guitar
Pro 8 files. Drums and tracks without frets play, but have no sheet music. Only the upper staff of a two-staff track is drawn.

Speed is REAPER's play rate, because a song can have many tempo markers. Playing songs adds to the time played, never to XP.

## The page and the playhead

`page.lua` and `songpage.lua` lay out all lines of the music and ask `scroll.lua` which ones show. They draw on a picture of their own, so
a line that is halfway out is cut off at the edge.

- While it plays, the page follows `GetPlayPositionEx`. While it is stopped, it follows REAPER's edit cursor (`E.cursor`).
  Right after a stop or a change of section the cursor waits at the count-in. That is shown as bar 1 without a playhead.
- In a level, putting the cursor in another section picks that section. Only a move of the cursor does that, never a stop.
- In a loop that doesn't fit on the page, the first line is drawn again after the last one, so the player always sees what comes next.
- Scrolling by hand lets go of the playhead until it is moved, playback starts, or the player presses Back to playhead.
- Play in the app still starts at the section's count-in, not at the cursor. Scrolling or clicking the page doesn't move REAPER's cursor.

## Words and signs on screen

One word for one thing, in plain language:

- **Level**: one of the 29. **Section**: Recall, Learn, Build, Piece, or a stretch of a song. **Part**: the instrument you play in a song.
- **Guide**: the band plays your part too, in levels and songs alike. **Clean run**: played without slips. **Goal**: the tempo to reach.
- **Pitch** moves the band. **Tuning** is how the player's guitar is tuned. **Import** is the only word for bringing songs in.

A sign from `signs.lua` always means the same thing. Buttons that go somewhere or start something have one, with words beside it.
Settings that switch on a click have words only, and most say what they did in the bar at the bottom.

## Saved data

Player data lives in REAPER's ExtState, section `PracticeCoach`: `xp`, `clean_*`, `piece_*`, `medal_*`, `window`, `dock`,
`view`, `last`, `take`, `takepitch`, `tuning` and more. Projects carry `workout`, `level`, `version` and `clean` as project ExtState, and each track has a
`P_EXT:PracticeCoach` role. Songs carry `song`, `songfile`, `songshift` and `songpart` instead of `workout` and `level`. The practice board is in
`Projects/practice board.txt`, not in ExtState; the top of `board.lua` explains its lines. Renaming a key or a workout's `key` loses the player's progress.

Finishing loops or pieces while testing in someone's REAPER adds XP to their real score.

## REAPER lessons

- `Main_SaveProjectEx` needs option 8, so that the tab becomes the saved file.
- `TrackFX_SetParam` on the JSFX `slider1` did not stick. That is why the bass has its own file. `pc_guitar.jsfx` and
  `pc_bass.jsfx` differ only in their defaults, so change both.
- In 7/8 levels the tempo sits on the time signature markers, so `setTempo` changes every marker.
- `set_action_options` makes a second click on the toolbar button close the window and keeps the button lit while it is open.

## Releases

`tools/release.py` makes a zip of the app and `index.xml`, the list that ReaPack reads. Both hold only files committed under
`Reaper Practice/`, and it stops on anything that isn't code, a picture or text. `.github/workflows/release.yml` runs it, and on `main`
publishes any version that has no release yet. The index points at the files under that version's tag, so a release never changes.

ReaPack installs to `Scripts/Reaper Guitar Practice/Reaper Practice/` in REAPER's resource folder. It only replaces and removes files
from the index, so `Projects/` next to them stays. The names in `release.py` decide that folder: changing one would leave players'
projects behind. If the repo gets another name, change its address in `release.py` and `README.md` and release again. The repo has to be public for either way of installing to work.

## Checking a change

`lua5.4 tools/check.lua` parses all the code, compiles every bar and checks that each one can be engraved and adds up.
It also imports a small made-up song.
`tools/test/run.sh` goes further: it clicks through every level, and any Guitar Pro files you give it, against a stand-in for
REAPER, and can save pictures of the screens.
Neither one is REAPER, so look at the change there too. Close and reopen Reaper Guitar Practice to load new code.

What has been seen in real REAPER so far: the title, the Foundry map, Rhythm 5 with playback, and parts of Rhythm 8 and
Lead 2, 4, 7 and 8. Dyads 2 to 8, the results screen and trophies have not. Imported songs were
tried with one song (Guitar Pro 6, one clean guitar, 11 bars): the file dialog, import, build, tracks, regions, tempo map, playback,
section loop, speed-up, Stage and Sheet view and the list of songs work. Not seen there: a song with drums, bass or several parts,
dropping a file, original pitch, recording over a song, and opening a song that isn't already in a project tab. The rest was checked
only in the stand-in: 190 Guitar Pro files. Nobody has judged the song sounds by ear. The Dexed sounds and bends were measured
in the Linux builds of Dexed 1.0.1 and 1.1.1. Dexed, MT Power Drum Kit, the text fields and the move to the synths have not been
seen in REAPER by Claude.