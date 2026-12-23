# Reaper Guitar Practice

Play-along guitar workouts for [REAPER](https://www.reaper.fm/), presented as a retro game in one window.
There are 29 metal-flavoured levels in C standard (C F Bb Eb G C), in four workouts that each build on themselves:

| World | Workout | Teaches |
| --- | --- | --- |
| The Foundry | Rhythm | Palm mutes, accents, gallops, swing, 7/8, tremolo picking |
| The Sunken Hall | Dyads and triads | Fifths, thirds, sixths, tritones, triads and CAGED shapes |
| The Storm Spire | Lead | C minor pentatonic, blues, natural minor and Phrygian, bends and phrasing |
| The Observatory | Theory and jazz | Finding notes on the neck, seventh chords, chords of the key, drop 2 shapes, arpeggios. Three more levels are planned |

Every level shows standard notation, tab, the fretboard, chord boxes and a line on why each part is there.
A band plays along, through Dexed and MT Power Drum Kit or small built-in synths. Current version: 2.12.0.

A **practice board** keeps what you want to practice, what you are practicing and what is done, for levels and songs alike.

Playing in another tuning? Set it under Options. Imported songs and the levels are then moved in pitch until their frets fit your
guitar. **Pitch** moves the band up or down while it plays.

It also imports your own **Guitar Pro songs** (`.gp`, `.gpx`, `.gp5`, `.gp4`, `.gp3`). Each one becomes a REAPER project with a
named track for every instrument, and opens in the same window with its sheet music, tab and fretboard.

## Set up

You need REAPER. It was built and tried on REAPER 7.86 for Windows, and needs no extensions.

1. Clone or download this repo.
2. In REAPER, choose **Actions > Show action list > New action > Load ReaScript** and pick
   `Reaper Practice/Reaper Guitar Practice.lua`. Then run it.
3. Optional: right-click an empty spot on the main toolbar, choose **Customize toolbar > Add**, and pick Reaper Guitar Practice.
4. Choose **Pick a level**. The first time you open a level, it builds a REAPER project in `Reaper Practice/Projects/`
   and copies its sound files into REAPER's `Effects/PracticeCoach` folder.

Controls, reading the music and guitar input are explained in [START HERE.txt](Reaper%20Practice/START%20HERE.txt).

### Importing songs

Choose **Song library > One song**, or drop a Guitar Pro file on the window. The next screen has the song's name and description, which
you can change, and lists its tracks with their instruments,
MIDI channels and tunings. Pick the one you want to practice, choose between your own tuning and the original pitch,
and press **Add and open**. The song and a copy of the file are kept in `Reaper Practice/Projects/Songs/`.

**Song library > Whole folder** lets you pick any folder on the computer. It, or dropping a folder on the window, brings in every Guitar Pro file in it and its subfolders. The originals
stay as they are. Copies of the same music come in once, also when they are saved in another format. Each song gets a name and
a description from its folders and its music: artist, album, style, tempo, length, tuning, instruments and techniques. Its
REAPER project is built the first time you open it.

An import can be paused. **Import status** lists what is not finished, to continue with any of them, and the files that did not come
in, with the reason. A damaged or half-downloaded file never becomes a song. It can be tried again.

After an import, tabs that are nearly the same as another one (nine in ten bars) are taken out of the list. The fuller one stays, and
so does every song you starred, edited, opened or put on the practice board. **Import status** lists them and can put them back.

The Library is made for thousands of songs. It has a search, a star on every song (those are listed first, under Favorites), and
buttons that narrow the list by **Genre** and **Type**: song, part of a song, riff, lesson or exercise. Both come from the names of
the folders and files. **Edit** corrects one song, **Change ... songs** corrects everything that was found, and can be undone.

Levels and songs play through two free plugins: [Dexed](https://asb2m10.github.io/dexed/) for the instruments and
[MT Power Drum Kit](https://www.powerdrumkit.com/) for the drums. A track whose plugin isn't installed uses a small built-in
sound. After installing one, open the level or song again and it moves over by itself.

### Updating a copy you already use

Close Reaper Guitar Practice, then copy the contents of `Reaper Practice/` over your installed folder. Keep its `Projects` folder:
your level projects and recordings are in there. XP, stars and medals are kept in REAPER's own settings, so they survive.

`Projects/` and audio files are ignored by git, so your recordings are not uploaded.

## Working on it

- [docs/how-it-works.md](docs/how-it-works.md): the code, the level format, saved data, and how to change things safely.
- [CLAUDE.md](CLAUDE.md): what a new Claude conversation needs to know first.
- `lua5.4 tools/check.lua`: checks every level and the song import without REAPER.
- [tools/test/README.md](tools/test/README.md): plays every level against a stand-in for REAPER, and saves pictures of the screens.
- [tools/art/README.md](tools/art/README.md): how to redraw the pixel art.

## Third-party work

| What | Where | Licence |
| --- | --- | --- |
| [Guitar Tab View](https://github.com/sprill22/reaper-guitar-tab-view) by SPRILL22, with its staff drawing changed | `Reaper Practice/Guitar Tab View/` | [MIT](Reaper%20Practice/Guitar%20Tab%20View/LICENSE) |
| Music symbols from Bravura by Steinberg | `glyphs.png` and `symbols.png` in `Reaper Practice/coach/` | [SIL OFL 1.1](Reaper%20Practice/coach/glyphs%20LICENSE.txt) |
| Press Start 2P, Jersey 10 and Metal Mania | baked into `font_big.png`, `font_body.png` and `icons.png` in `Reaper Practice/coach/art/` | [SIL OFL 1.1](Reaper%20Practice/coach/art/fonts%20LICENSE.txt) |

Keep the licence files next to the work they cover.
