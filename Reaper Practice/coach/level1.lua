-- Level 1 of each workout.
return function(M)
local rep, join, lines = M.rep, M.join, M.lines
local C, E, F = "X:C5 x x x ", "X:Eb5 x x x ", "X:F5 x x x "
local riff = {C..C, E..F, C..C, "X:Eb5 . x x X:F5 . X:Eb5 ."}

return {
  {
    key="rhythm", title="Rhythm", file="1 Rhythm",
    level=1, name="Chug and power chords", target=110, start=75, picks="down",
    sections = {
      { key="learn", title="Learn", loop=true, drums="soft",
        bars = {C..C, C..C, E..E, F..E},
        why = {
          "Notes marked P.M. are palm-muted, the others ring. The hit sounds big because the mutes around it are small.",
          "Rest the edge of your palm where the strings meet the bridge. Too far forward and the note dies.",
          "Same picking hand, new chord. Move your fretting hand during the last mute, while the open string covers you.",
          "Two chords in one bar. Keep the shape locked and slide the whole hand.",
        } },
      { key="build", title="Build", loop=true, ramp=true, drums="rock", guideBars=4,
        bars = rep({C..C, C..E, C..C, F..E}, 2),
        why = join(lines(2, {
          "Every pick stroke goes down. That is what makes the chugs even and heavy.",
          "The chords land on beats 1 and 3. The snare answers on 2 and 4.",
        }), lines(2, {
          "The guide guitar is out. You are the only guitar now, so keep the mutes as loud as each other.",
          "If your forearm burns, drop the tempo. Tight and slow beats fast and loose.",
        })) },
      { key="piece", title="Piece: Low Tide", drums="piece",
        bars = join(riff, {riff[1], riff[2], riff[3], "X:F5 . . . X:Eb5 . . ."},
          {"X:C5 . . . . . . .", "X:Eb5 . . . X:F5 . . .", "X:C5 . . . . . . .", "X:F5 . . . X:Eb5 . . ."},
          {riff[1], riff[2], riff[1], "x x x x x x x x", "X:C5 . . . . . . ."}),
        why = join(lines(4, {
          "Main riff. The last bar lets two chords ring longer, which tells the listener the phrase is ending.",
          "Same riff again. Bar 8 opens up to set up the slow part.",
          "Half-time. The drums feel twice as slow, so let every chord ring for its full length.",
        }), {
          "Main riff returns. It hits harder because of the space before it.",
          "Main riff returns. It hits harder because of the space before it.",
          "Hold it steady. One more bar, then straight chugs.",
          "All mutes, no chords. Holding back here makes the last chord land.",
          "Let it ring out.",
        }) },
    },
  },
  {
    key="dyads", title="Dyads and triads", file="2 Dyads and triads",
    level=1, name="Fifths and fourths", target=100, start=70, picks="down",
    sections = {
      { key="learn", title="Learn", loop=true, drums="soft",
        bars = {"X:C . . . X:Cf . . .", "X:Eb . . . X:Ebf . . .", "X:F . . . X:Ff . . .", "X:G . . . X:Gf . . ."},
        why = {
          "C then G is a fifth. Flip it so G is underneath and it becomes a fourth: same two notes, tighter sound.",
          "The fifth takes two fingers. The flipped shape is one finger flat across two strings on the same fret.",
          "Notice the flip always sits on the same fret as the top note of the fifth you just played.",
          "Fifths sound rooted. Fourths sound like they want to move, so riffs built on them feel restless.",
        } },
      { key="build", title="Build", loop=true, ramp=true, drums="rock", guideBars=4,
        bars = rep({"X:C . X:Cf X:Cf X:C . X:Cf .", "X:Eb . X:Ebf X:Ebf X:Eb . X:Ebf .",
                    "X:F . X:Ff X:Ff X:F . X:Ff .", "X:G . X:Gf X:Gf X:F . X:Eb ."}, 2),
        why = join(lines(2, {
          "The low fifth is the kick drum, the flipped fourth is the snare. One shape, two weights.",
          "Mute the strings you are not playing with the tip and underside of your first finger.",
        }), lines(2, {
          "The guide guitar is out. Listen for both notes in each shape. If one is missing, press nearer the fret.",
          "C, Eb, F, G: the first four notes of the C minor pentatonic scale. Lead uses the same path.",
        })) },
      { key="piece", title="Piece: Two Fingers", drums="piece",
        bars = {
          "x x X:Cf x x X:Cf x x", "X:Ff . x x X:Ebf . x x", "x x X:Cf x x X:Cf x x", "X:Gf . . . X:Ff . . .",
          "x x X:Cf x x X:Cf x x", "X:Ff . x x X:Ebf . x x", "x x X:Cf x x X:Cf x x", "X:Ff . X:Ebf . X:Cf . . .",
          "X:C . . . . . . .", "X:Eb . . . . . . .", "X:F . . . . . . .", "X:G . . . . . . .",
          "x x X:Cf x x X:Cf x x", "X:Ff . x x X:Ebf . x x", "x x X:Cf x x X:Cf x x", "X:Gf . X:Ff . X:Ebf . X:Cf .",
          "X:C . . . . . . .",
        },
        why = join(lines(4, {
          "The fourths stab through the low chugs. They sit higher, so they cut without getting louder.",
          "Same riff. The last bar walks the flipped shape down the neck to home.",
          "Now the full fifths, one per bar. After all those fourths, they sound huge.",
        }), {
          "Back to the riff. Keep the chugs quiet so the stabs stand out.",
          "Back to the riff. Keep the chugs quiet so the stabs stand out.",
          "Get ready to walk down: frets 9, 7, 5, 2.",
          "One finger, four frets: 9, 7, 5, 2.",
          "The open fifth is home. Let it ring out.",
        }) },
    },
  },
  {
    key="lead", title="Lead", file="3 Lead",
    level=1, name="Five notes", target=90, start=60, picks="alternate",
    sections = {
      { key="learn", title="Learn", loop=true, drums="soft",
        bars = {"6/0 6/3 5/0 5/2", "4/0 4/2 4/0 5/2", "5/0 6/3 5/0 6/3", "6/0 . . ."},
        backing = {"X:C5 . . .", "X:C5 . . .", "X:F5 . X:Eb5 .", "X:C5 . . ."},
        why = {
          "C minor pentatonic: C, Eb, F, G, Bb. Five notes, no wrong ones over a C minor riff.",
          "Fret 2 on the Bb string is C again, one octave up. That is the whole scale: home to home.",
          "Eb is the note that makes it minor. Lean on it and the line turns dark.",
          "C is home. Phrases that end here sound finished.",
        } },
      { key="build", title="Build", loop=true, ramp=true, drums="rock", guideBars=4,
        bars = rep({"6/0 6/3 5/0 5/2 4/0 4/2 4/0 5/2", "5/0 6/3 6/0 6/3 5/0 5/2 4/0 5/2",
                    "6/0 5/0 6/3 5/2 5/0 4/0 5/2 4/2", "4/0 5/2 5/0 6/3 6/0 . . ."}, 2),
        backing = rep({"X:C5 . x x X:C5 . x x", "X:C5 . x x X:C5 . x x", "X:C5 . x x X:C5 . x x", "X:Eb5 . . . X:C5 . . ."}, 2),
        why = join(lines(2, {
          "Down on the beat, up on the +. Strict alternate picking is where speed comes from later.",
          "Now the scale skips a note each time. Skipping forces you to know it, not just run it.",
        }), lines(2, {
          "The guide guitar is out. Say the note names in your head as you play them.",
          "Try this with Notes set to Home only, then Hidden. That is how the scale gets into memory.",
        })) },
      { key="piece", title="Piece: Undertow", drums="piece",
        bars = {
          "6/0 . 6/3 5/0 5/2 . . -", "- - 4/0 5/2 5/0 . 6/3 .", "6/0 . 6/3 5/0 5/2 . . -", "4/2 . . . 4/0 . 5/2 .",
          "6/0 . 6/3 5/0 5/2 . . -", "- - 4/0 5/2 5/0 . 6/3 .", "5/2 4/0 5/2 5/0 6/3 . 5/0 .", "6/0 . . . . . - -",
          "4/2 . . . 4/0 . . .", "5/2 . . . 5/0 . . .", "4/2 . 4/0 . 5/2 . 5/0 .", "5/2 . . . . . - -",
          "6/0 . 6/3 5/0 5/2 . . -", "- - 4/0 5/2 5/0 . 6/3 .", "6/3 5/0 5/2 4/0 4/2 4/0 5/2 5/0", "6/3 5/0 6/3 . 6/0 . . .",
          "6/0 . . . . . . .",
        },
        backing = {
          "X:C5 . x x X:C5 . x x", "X:F5 . x x X:Eb5 . x x", "X:C5 . x x X:C5 . x x", "X:C5 . . . X:G5 . . .",
          "X:C5 . x x X:C5 . x x", "X:F5 . x x X:Eb5 . x x", "X:G5 . x x X:F5 . x x", "X:C5 . . . . . . .",
          "X:C5 . . . . . . .", "X:Eb5 . . . X:F5 . . .", "X:C5 . . . X:F5 . . .", "X:G5 . . . . . . .",
          "X:C5 . x x X:C5 . x x", "X:F5 . x x X:Eb5 . x x", "X:C5 . x x X:C5 . x x", "X:Eb5 . . . X:C5 . . .",
          "X:C5 . . . . . . .",
        },
        why = join(lines(4, {
          "Call and response. One bar asks a question, the next one answers. The gaps are part of the melody.",
          "Same call, new ending. It comes down to C, so this time it sounds finished.",
          "Long notes over ringing chords. Let each one bloom, and add vibrato if you like.",
        }), {
          "The call comes back.",
          "Listen for F and Eb matching the chords underneath.",
          "One full run through the scale. Alternate pick it, no rushing.",
          "Falling back to home.",
          "Home. Let it ring out.",
        }) },
    },
  },
  {
    key="theory", title="Theory and jazz", file="4 Theory and jazz",
    level=1, name="Map the neck", target=90, start=60, picks="alternate",
    sections = {
      M.learn({"6/0 . 4/2 .", "4/2 . 2/5 .", "5/7 . 3/9 .", "3/9 . 1/12 .", "5/7 4/5 5/7 4/5", "5/7 4/7 5/7 4/7", "5/7 4/9 5/7 4/9", "5/7 3/7 5/7 3/7"}, {
        "An octave: the same note, higher. From string 6 or 5, go two strings over and two frets up.",
        "From string 4 or 3, it is two strings over and three frets up, because of how string 2 is tuned.",
        "The same shape from string 5. With these two shapes you can find any note from one you know.",
        "C at fret 9, then C at fret 12. Say the note name out loud each time you land.",
        "C up to Eb is a minor third: next string, two frets back. This one makes a chord minor.",
        "C up to F is a fourth: next string, same fret. It is the one-finger shape from Dyads.",
        "C up to G is a fifth: next string, two frets up. This is your power chord.",
        "C up to Bb is a minor seventh: two strings over, same fret. It is the new color in this workout.",
      }, {backing=rep({"X:C5 . . ."}, 8)}),
      M.build({"6/0 . 5/2 4/0 4/2 . 4/0 5/2", "6/5 . 5/7 4/5 4/7 . 4/5 5/7", "6/7 . 5/9 4/7 4/9 . 4/7 5/9", "5/5 . 4/7 3/5 3/7 . 3/5 4/7"}, {
        "Root, fifth, seventh, octave. Learn it once on C.",
        "The same shape from F, fret 5. Only the starting fret changes.",
        "And from G, fret 7. Think of the root first, and the rest follows.",
        "From Bb on string 5. The shape stays the same one string set higher.",
        "The guide guitar is out. Say the root of each bar before you play it: C.",
        "F. Your first finger covers the root and the seventh, on the same fret.",
        "G. If you get lost, find the root and start again from there.",
        "Bb, which steps up to C and starts the loop again.",
      }, {backing={"X:C5 . x x X:C5 . x x", "X:F5 . . . X:F5 . . .", "X:G5 . . . X:G5 . . .", "X:tBb5 . . . X:tBb5 . . ."}}),
      M.piece("North Star", {
        {"6/0 . 4/2 . 6/0 . 4/0 4/2", "6/5 . 4/7 . 6/5 . 4/5 4/7", "6/0 . 4/2 . 6/0 . 4/0 4/2", "6/7 . 4/9 . 5/9 . 4/7 ."},
        {"5/7 . 3/9 . 4/9 . 3/7 3/9", "5/3 . 3/5 . 4/5 . 3/5 .", "5/5 . 3/7 . 4/7 . 3/5 3/7", "5/7 . 3/9 . 3/7 . 4/9 ."},
        {"6/0 . . . 4/2 . . .", "4/14 . . . 3/9 . . .", "2/5 . . . 1/0 . . .", "1/12v . . . . . . ."},
        {"6/0 . 4/2 . 6/0 . 4/0 4/2", "6/5 . 4/7 . 6/5 . 4/5 4/7", "5/5 . 3/7 . 4/7 . 3/5 3/7", "6/7 . 4/9 . 5/9 . 4/7 ."},
      }, "6/0 . . . . . . .", {
        "Octaves from string 6: root, octave, then the seventh leads back up.",
        "F next. Look at the root before your hand moves.",
        "Back to C. Let the low note ring while you reach for the octave.",
        "G, with its fifth and seventh. It pulls back toward C.",
        "Now from string 5. C at fret 7, with the same octave shape.",
        "Ab at fret 3. Root, octave, fifth, octave.",
        "Bb at fret 5, one step below home.",
        "Home again: C, octave, seventh, fifth.",
        "Only C from here. The note stays and the chord under it changes. Here it is the root.",
        "Strings 4 and 3 hold the very same C. Over Ab, it becomes the third.",
        "Strings 2 and 1: the same C again. Over F, it is the fifth.",
        "The top C, fret 12. It is the root again, so it sounds settled.",
        "The first tune returns. C.",
        "F.",
        "Bb, from string 5.",
        "G, then home.",
      }, {backing={
        "X:C5 . x x X:C5 . x x", "X:F5 . . . X:F5 . . .", "X:C5 . x x X:C5 . x x", "X:G5 . . . X:G5 . . .",
        "X:C5 . x x X:C5 . x x", "X:tAb5 . . . X:tAb5 . . .", "X:tBb5 . . . X:tBb5 . . .", "X:C5 . x x X:C5 . x x",
        "X:C5 . . . . . . .", "X:tAb5 . . . . . . .", "X:F5 . . . . . . .", "X:C5 . . . . . . .",
        "X:C5 . x x X:C5 . x x", "X:F5 . . . X:F5 . . .", "X:tBb5 . . . X:tBb5 . . .", "X:G5 . . . X:G5 . . .",
        "X:C5 . . . . . . .",
      }}),
    },
  },
}
end
