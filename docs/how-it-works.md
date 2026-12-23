# How Practice Coach works

It is plain Lua run by REAPER (a ReaScript), with no build step. `Practice Coach.lua` opens a `gfx` window, redraws it
every frame, and drives REAPER through `reaper.*`.

## Files

Everything the player needs is in `Reaper Practice/`.

| File | Job |
| --- | --- |
| `Practice Coach.lua` | Builds a REAPER project per level, plays, records, sets loops and tempo, saves clean passes, runs the window |
| `coach/levels.lua` | The level format: parses bars into notes, lays out sections, makes the drums, loads all levels, adds Recall |
| `coach/level1.lua` | Level 1 of each workout |
| `coach/rhythm.lua`, `dyads.lua`, `lead.lua` | Levels 2 to 8 of each workout |
| `coach/score.lua` | Engraving rules: beams, ties, rests, accidentals, stems. No drawing |
| `coach/page.lua`, `ink.lua` | Draw the engraved bars as staff and tab |
| `coach/glyphs.png`, `glyphs.lua` | Music symbols cut from Bravura, and where each one sits |
| `coach/screens.lua` | Every screen: title, map, stage, trophies, options, help |
| `coach/pixel.lua` | Pixel art, pixel type, panels, buttons |
| `coach/neck.lua` | Fretboard and chord boxes |
| `coach/progress.lua` | XP, ranks, stars, medals, day streak |
| `coach/worlds.lua` | World names and the one-line description of each level |
| `coach/art/` | Pictures and fonts, made by `tools/art/` |
| `coach/pc_guitar.jsfx`, `pc_bass.jsfx`, `pc_drums.jsfx` | The band's sounds |
| `coach/staff.lua` | Puts our engraving inside Guitar Tab View |
| `Guitar Tab View/` | Third-party note editor, opened from More > Note editor. Its staff drawing is changed |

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
  a bar with one of them fails the check.
- The smallest note is a sixteenth. Bars are 4/4 or 7/8.
- Bends and slides use a pitch wheel range of two half-steps, in both the coach and the synths.
- In the synths, velocity 64 or lower means palm-muted.

## Projects

The first time a level opens, `buildProject` makes a project with tracks for My guitar, guide, band and home notes, and saves it
in `Projects/`. Later it opens the saved file.

**If you change a level's bars, its saved `.rpp` no longer matches the page.** Rename or remove that project so it is rebuilt.
It may hold the player's recordings, so check before removing it.

## Saved data

Player data lives in REAPER's ExtState, section `PracticeCoach`: `xp`, `clean_*`, `piece_*`, `medal_*`, `window`, `dock`,
`view`, `last`, `take` and more. Projects carry `workout`, `level`, `version` and `clean` as project ExtState, and each track has a
`P_EXT:PracticeCoach` role. Renaming a key or a workout's `key` loses the player's progress.

Finishing loops or pieces while testing in someone's REAPER adds XP to their real score.

## REAPER lessons

- `Main_SaveProjectEx` needs option 8, so that the tab becomes the saved file.
- `TrackFX_SetParam` on the JSFX `slider1` did not stick. That is why the bass has its own file. `pc_guitar.jsfx` and
  `pc_bass.jsfx` differ only in their defaults, so change both.
- In 7/8 levels the tempo sits on the time signature markers, so `setTempo` changes every marker.
- `set_action_options` makes a second click on the toolbar button close the window and keeps the button lit while it is open.

## Checking a change

`lua5.4 tools/check.lua` parses all the code, compiles every bar and checks that each one can be engraved and adds up.
`tools/test/run.sh` goes further: it clicks through every level against a stand-in for REAPER and can save pictures of the screens.
Neither one is REAPER, so look at the change there too. Close and reopen Practice Coach to load new code.

What has been seen in real REAPER so far: the title, the Foundry map, Rhythm 5 with playback, and parts of Rhythm 8 and
Lead 2, 4, 7 and 8. Dyads 2 to 8, the results screen, trophies and options have not.
