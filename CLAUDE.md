# Reaper Guitar Practice

Play-along guitar workouts for REAPER: Lua ReaScript plus small JSFX synths, no build step. The app is the
`Reaper Practice/` folder. Read `docs/how-it-works.md` before changing code or levels.

## Check

`lua5.4 tools/check.lua` from the top of the repo (on Debian or Ubuntu: `apt-get install lua5.4`) is quick. For changes to screens, playback
or notation, also run `tools/test/run.sh "Reaper Practice" all` (about 3 minutes), `engraving` and `tabview`. They use a stand-in for REAPER:
see `tools/test/README.md`. REAPER itself is not available in a cloud
session, so say plainly what was and wasn't seen in REAPER.

## Decisions already made

- The levels are written in C standard, which is also the default tuning. The player can set another under Options: imports and
  levels are then moved in pitch to fit it. Style is metal: Baroness, Converge, Gojira, Chat Pile, Kyuss, Netherwilds.
- Sheet music must follow standard notation rules.
- Notes: All is the default in every part, Recall included. Hiding notes is only ever the player's choice.
- Every level is open from the start. Star 1 is for playing the piece to the end, stars 2 and 3 are clean passes at the goal tempo.
- The player judges clean passes. The game does not listen to the guitar. Early/late timing feedback is an idea only: ask first.
- The practice board is the player's own list. The app never moves a card by itself.
- Imported songs (Guitar Pro) are played from the Library screen. They earn no XP. Never commit someone's Guitar Pro file.
- Levels and imported songs play through Dexed, and their drums through MT Power Drum Kit. Built-in sounds are only the fallback.
  The synth is the only effect on its track: no JSFX beside it.
- Everything happens in one window. Guitar Tab View is only the note editor, and the Metal Drum Browser has its own window.
- The app is under GPL version 3 (the player's choice). Third-party work in it keeps its own licence. `LICENSE` is there twice, also in
  the app folder, so that every install has it.
- Don't read or copy code from A-intheCode/ReaperNotator. Its licence bars that.

## Care

- Changing a level's bars makes its saved project stale. Projects can hold the player's recordings, so never delete one unasked.
- The app was called Practice Coach. `Practice Coach.lua` stays, for old toolbar buttons, and so does the key `PracticeCoach`.
- Don't rename ExtState keys or workout keys: they hold the player's progress.
- Keep the licence files, and never commit `Projects/` or recordings.
- For a release, raise the version in both places at the top of `Reaper Guitar Practice.lua`, and in `README.md`.
  Merging it to `main` publishes it: `.github/workflows/release.yml` makes the GitHub release that ReaPack and the zip download use.
- Other people install this. Keep the player's own songs, names, folders and gear out of the repo and the app's texts.
