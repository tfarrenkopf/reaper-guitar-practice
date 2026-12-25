# Reaper Guitar Practice

**Learn, play along and record, all inside [REAPER](https://www.reaper.fm/).** A free guitar practice game with a metal heart.

- **Play along with built-in lessons** in rhythm, chords, lead, and theory and jazz. There are 29, and a band backs you.
- **Bring your own Guitar Pro files.** Each part gets its own track and instrument automatically.
- **Record yourself quickly.** Press Record and play, with your guitar track already picked.
- **Build your own beats** with the metal drums. Pick from 292 patterns, drop them into your project and change them as you like.
- **See what you're playing and why,** with sheet music, tab and a fretboard.

![The title screen](docs/pictures/title.png)

[**Install it**](#install) | [The free sounds](#the-sounds-dexed-and-mt-power-drum-kit) | Current version: 2.15.0

## What it does

### 29 lessons that build on each other

![The map of the Rhythm workout](docs/pictures/map.png)

| World | Workout | Teaches |
| --- | --- | --- |
| The Foundry | Rhythm | Palm mutes, accents, gallops, swing, 7/8, tremolo picking |
| The Sunken Hall | Dyads and triads | Fifths, thirds, sixths, tritones, triads and CAGED shapes |
| The Storm Spire | Lead | C minor pentatonic, blues, natural minor and Phrygian, bends and phrasing |
| The Observatory | Theory and jazz | Finding notes on the neck, seventh chords, chords of the key, drop 2 shapes, arpeggios. Three more levels are planned |

The lessons are called levels in the app, and all are open from the start. Each one begins slowly with **Learn**, gets faster in **Build** each time you make it round the loop,
and ends in a short **Piece**. From level 2 on, **Recall** brings back the last riff first. The levels are written in C standard
(C F Bb Eb G C).

### See what to play, and why

![A level while it plays, with staff, tab, fretboard and chord boxes](docs/pictures/level.png)

The notes light up as they play. The fretboard shows where your fingers go now and next, and the line at the bottom says what
to listen for. You can hide the notes to play from memory.

The page scrolls along with REAPER's playhead. Move the playhead in REAPER and the page goes there too, or use the mouse wheel to look
through the whole tab.

### Build your own drum tracks

![The Metal Drum Browser](docs/pictures/drums.png)

**Metal drums** opens a browser with 292 ready-made patterns: intros, grooves, half-time parts, breakdowns, fills and endings, from doom
and thrash to djent, in 4/4 and odd times such as 7/8 and 5/4.

- Drag a pattern onto a track, or add one after another to build a whole song.
- It can set the project's time signature and tempo to match.
- Every pattern is a normal MIDI item, so you can move, loop or change each hit in REAPER.
- Workout Grooves are made to go with the lessons.

### A band that plays with you

- **Drums made for each part**: a light beat while you learn, rock, half-time or fast beats as you build, and a full part with
  crashes for the piece. There are 7/8 beats too.
- **Bass and guitars** follow the riff. The guide guitar plays your part until you want it alone.
- **Imported songs keep their own drum track** and every other instrument, each on its own REAPER track. Mute, mix or change them there.
- **Speed and pitch** can change while the band plays. With **Auto speed** on, each loop gets a little faster.
- **Record** puts your playing on its own track, with a count-in.

### Your own songs, one track for each instrument

![An imported song while it plays](docs/pictures/song.png)

Drop a Guitar Pro file on the window (`.gp`, `.gpx`, `.gp5`, `.gp4`, `.gp3`) and pick your part. The app builds a REAPER project
with a named track and a fitting sound for each instrument. You get your part's sheet music, tab and fretboard, sections to loop, and a speed control.

![The song library](docs/pictures/library.png)

The **Library** is made for thousands of songs. Import a whole folder at once, then search, sort, star, and filter by genre and type.
No songs come with the app: it starts empty.

### Keep track of your practice

![The practice board](docs/pictures/board.png)

The **practice board** holds what you want to practice, what you are practicing and what is done, for levels and songs alike.
Stars, XP, ranks and trophies show how far you are.

*The songs, bands and progress in these pictures are made up. The pictures are drawn by the project's test tools, so small details
can look different in REAPER.*

## The sounds: Dexed and MT Power Drum Kit

The band plays through two plugins. Both are free, and neither is part of this download, so get them from their makers:

| Plugin | Plays | Get it | Cost |
| --- | --- | --- | --- |
| [Dexed](https://asb2m10.github.io/dexed/), an FM synth | Guitars, bass, keys and everything else but the drums | [Download page](https://asb2m10.github.io/dexed/), for Windows, Mac and Linux | Free and open source (GPL v3) |
| [MT Power Drum Kit 2](https://www.powerdrumkit.com/), a sampled drum kit | The drums | [Download page](https://www.powerdrumkit.com/download76187.php), for Windows and Mac. The [Linux version](https://www.powerdrumkit.com/linux.php) is a beta | Free, under the maker's own licence. Donations are optional |

1. Download and install one or both. Choose the VST3 version if you are asked.
2. Restart REAPER. If a plugin doesn't show up, open **Options > Preferences > Plug-ins > VST** and scan again.
3. Open a level or song. The app finds the plugins and sets their sounds by itself. Projects you made before move over too.

**You can start without them.** The app has its own small synths, written as REAPER JSFX (its built-in JS effects): guitar, bass and
drums for the levels, and eight kinds of instrument plus drums for songs. Any track whose plugin is missing uses these instead. They sound simpler.
Metal drums uses the same built-in drums when MT Power Drum Kit is missing.

## Install

You need [REAPER](https://www.reaper.fm/). The app was built and tried on REAPER 7.86 for Windows. Mac and Linux are untested.
No songs come with it: the Library starts empty and is for your own Guitar Pro files.

### With ReaPack, which also brings updates

1. Install [ReaPack](https://reapack.com/) if you don't have it, and restart REAPER.
2. Choose **Extensions > ReaPack > Import repositories**, paste this address and press OK:

   ```
   https://github.com/tfarrenkopf/reaper-guitar-practice/releases/latest/download/index.xml
   ```

3. Choose **Extensions > ReaPack > Browse packages**, search for Reaper Guitar Practice, right-click it, choose **Install**, and
   press **Apply**.
4. Choose **Actions > Show action list**, search for Reaper Guitar Practice, and run it.

### Without ReaPack

1. Download [Reaper-Guitar-Practice.zip](https://github.com/tfarrenkopf/reaper-guitar-practice/releases/latest/download/Reaper-Guitar-Practice.zip)
   and unpack it somewhere permanent, such as Documents.
2. In REAPER, choose **Actions > Show action list > New action > Load ReaScript**, pick `Reaper Guitar Practice.lua` in that folder,
   and run it.

### First steps

- For a button, right-click an empty spot on the main toolbar, choose **Customize toolbar > Add**, and pick Reaper Guitar Practice.
- Is your guitar not in C standard? Set your tuning under **Options** first.
- For better sounds, install the two free plugins: see [The sounds](#the-sounds-dexed-and-mt-power-drum-kit).
- Choose **Pick a level**. The first time you open a level, it builds a REAPER project in the `Projects` folder next to the app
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

### Updating a copy you already use

With ReaPack, choose **Extensions > ReaPack > Synchronize packages**. Your `Projects` folder stays.

Without it, close Reaper Guitar Practice, then copy the contents of `Reaper Practice/` over your installed folder. Keep its `Projects` folder:
your level projects and recordings are in there. XP, stars and medals are kept in REAPER's own settings, so they survive.

`Projects/` and audio files are ignored by git, and so are Guitar Pro files, so your recordings and songs are not uploaded.

## Working on it

- [docs/how-it-works.md](docs/how-it-works.md): the code, the level format, saved data, and how to change things safely.
- [CLAUDE.md](CLAUDE.md): what a new Claude conversation needs to know first.
- `lua5.4 tools/check.lua`: checks every level and the song import without REAPER.
- [tools/test/README.md](tools/test/README.md): plays every level against a stand-in for REAPER, and saves pictures of the screens.
- `python3 tools/release.py`: builds the zip and the ReaPack index in `dist/`. GitHub does this by itself when a new version is merged.
- `tools/test/run.sh "Reaper Practice" readme`: takes the pictures on this page again, with made-up songs.
- [tools/art/README.md](tools/art/README.md): how to redraw the pixel art.

## Licence

Copyright (C) 2026 tfarrenkopf. Reaper Guitar Practice is free software under the [GNU General Public License, version 3](LICENSE),
without any warranty. You may use, change and share it. Versions you share must come with their code, under the same licence.
The third-party work below keeps its own licences.

## Third-party work

| What | Where | Licence |
| --- | --- | --- |
| [Guitar Tab View](https://github.com/sprill22/reaper-guitar-tab-view) by SPRILL22, with its staff drawing changed | `Reaper Practice/Guitar Tab View/` | [MIT](Reaper%20Practice/Guitar%20Tab%20View/LICENSE) |
| Music symbols from Bravura by Steinberg | `glyphs.png` and `symbols.png` in `Reaper Practice/coach/` | [SIL OFL 1.1](Reaper%20Practice/coach/glyphs%20LICENSE.txt) |
| Press Start 2P, Jersey 10 and Metal Mania | baked into `font_big.png`, `font_body.png` and `icons.png` in `Reaper Practice/coach/art/` | [SIL OFL 1.1](Reaper%20Practice/coach/art/fonts%20LICENSE.txt) |

Keep the licence files next to the work they cover.
