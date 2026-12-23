-- Rhythm, levels 2 to 8.
return function(M)
local learn, build, piece, shape = M.learn, M.build, M.piece, M.shape

shape("Gb5", "Gb5", 6, "6/6 5/8 4/8")
shape("Ab5", "Ab5", 8, "6/8 5/10 4/10")
shape("Bb5", "Bb5", 10, "6/10 5/12 4/12")
shape("Db5", "Db5", 1, "6/1 5/3 4/3")
-- dyads
shape("C4", "G-C fourth", 0, "5/2 4/2")
shape("Eb4", "Bb-Eb fourth", 3, "5/5 4/5")
shape("F4", "C-F fourth", 5, "5/7 4/7")
shape("m3C", "C-Eb third", 0, "5/7 4/5")
shape("M3Ab", "Ab-C third", 8, "5/3 4/2")
shape("M3Bb", "Bb-D third", 10, "5/5 4/4")
shape("TT", "C-Gb tritone", 0, "6/0 5/1")
-- chords that keep strings open
shape("Cm7", "Cm7 open", 0, "6/0 5/2 4/2 3/0 2/3 1/0")
shape("Abadd", "Ab open", 8, "5/3 4/2 3/0 2/3 1/0")
shape("EbO", "Eb open", 3, "6/3 5/2 4/0 3/0 2/3 1/3")
shape("BbO", "Bb open", 10, "4/0 3/2 2/3 1/2")
shape("rub", "D-Eb rub", 0, "4/4 3/0")
shape("rub2", "Db-C rub", 0, "2/6 1/0")
shape("Cb9", "C with Db", 0, "6/0 5/2 4/3")

local function acc(a, b, c) return "X:"..a.." x x X:"..b.." x x X:"..c.." x" end
local function four(t) return (t.." "):rep(3)..t end
local function gal(a, b, c, d)
  local out = {}
  for i, n in ipairs({a, b or a, c or a, d or b or a}) do out[i] = (n == "x" and "x" or "X:"..n).." . x x" end
  return table.concat(out, " ")
end
local function trem(a, b) return ("X:"..a.." "):rep(8)..("X:"..(b or a).." "):rep(8) end

return {
  { name="Moving accents", target=115, start=80, picks="down", sections={
    learn({acc("C5","C5","C5"), acc("C5","C5","C5"), acc("Eb5","Eb5","Eb5"), acc("F5","F5","Eb5")}, {
      "Count the groups: 1 2 3, 1 2 3, 1 2. The accents move, but your hand keeps the same even eighths.",
      "The second accent lands on the + after 2. That off-beat hit is what pushes the riff.",
      "Same grouping, new chord. Let the chord change land with an accent, never on a mute.",
      "Two chords in one bar. The short group of 2 gives you the quickest change, so prepare for it." }),
    build({acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","Eb5","C5"), acc("F5","Eb5","C5")}, {
      "The drums stay in plain 4/4 while you play 3+3+2. The pull between the two is the groove.",
      "The last accent of each bar is a pickup into the next bar.",
      "The guide guitar is out. Tap your foot on 1, 2, 3, 4 and let the accents fall around it.",
      "If the accents drift, sing the rhythm first: DUM da da DUM da da DUM da." }),
    piece("Tectonic", {
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Eb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Gb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
      {"X:Ab5 . . . . . . .", "X:Eb5 . . . . . . .", "X:F5 . . . . . . .", "X:G5 . . X:G5 . . X:G5 ."},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Gb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
    }, "X:C5 . . . . . . .", {
      "Main riff. Bar 4 drops the mutes and leaves only the 3+3+2 skeleton.",
      "One chord changed: Gb5 in place of Eb5. One darker note is enough to raise the tension.",
      "Wide chords, half-time. Bar 12 brings the 3+3+2 back to hint at the riff.",
      "The riff returns. Dig in on the accents and keep the mutes quiet." }),
  }},

  { name="Gallops and bursts", target=105, start=65, picks="sixteenth", sections={
    learn({gal("x"), gal("C5","x","C5","x"), gal("Eb5","x","Eb5","x"), gal("F5","x","Eb5","x")}, {
      "One gallop per beat: long, short, short. Down on the long one, then down-up on the two quick ones.",
      "The chord takes the long note. The two quick mutes are a run-up to the next beat.",
      "Keep the quick notes light. The gallop comes from evenness, and force only slows it down.",
      "Move to the new chord during the two quick mutes, while the open string is ringing." }),
    build({gal("C5","x","x","x"), gal("C5","x","Eb5","x"), gal("C5","x","x","x"), "X:F5 . x x X:Eb5 . x x x x x x X:C5 . . ."}, {
      "Chord on beat 1 only, then three plain gallops. Leave your picking wrist loose.",
      "Bar 4 has a burst: four sixteenths in a row, down-up-down-up, then a chord to land on.",
      "The guide guitar is out. The kick drum is your partner, so lock the long notes to it.",
      "If the gallop turns into three even notes, slow down. The first note is twice as long as the others." }),
    piece("Iron Hooves", {
      {gal("C5","x","x","x"), gal("C5","x","Eb5","x"), gal("C5","x","x","x"), gal("F5","x","Eb5","x")},
      {gal("C5","x","x","x"), gal("C5","x","Eb5","x"), gal("C5","x","x","x"), "X:F5 . x x X:Eb5 . x x x x x x X:C5 . . ."},
      {"X:Ab5 . . . x x x x", "X:Bb5 . . . x x x x", "X:Ab5 . . . x x x x", "X:G5 . . . X:G5 . . ."},
      {gal("C5","x","C5","x"), gal("Eb5","x","Eb5","x"), gal("F5","x","F5","x"), "X:G5 . x x X:F5 . x x X:Eb5 . x x X:C5 . . ."},
    }, "X:C5 . . . . . . .", {
      "Main gallop. Think of it as one motion per beat, not three separate picks.",
      "Same riff with the burst at the end of the phrase, where it acts like a drum fill.",
      "Back to plain eighths. Slower picking under big chords gives your wrist a rest.",
      "Two chords per bar and climbing. The walk-down in the last bar brings it home." }),
  }},

  { name="Slow and heavy", target=70, start=55, picks="down", swing=true, sections={
    learn({"X:C5 . . . - - x x", "X:Eb5 . . . - - x x", "X:F5 . . . X:Gb5 . X:F5 .", "X:Eb5 . . . X:C5 . . ."}, {
      "The eighths swing: the on-beat is long and the + is late. Lean back instead of rushing.",
      "Let the chord ring, then stop it with both hands. The silence is part of the riff.",
      "Gb5 sits between F and G. Passing through it gives sludge and desert rock their drag.",
      "Long notes at slow tempos are hard. Count all the way through them." }),
    build({"X:C5 . . x X:Eb5 . X:C5 .", "- - x x X:F5 . X:Gb5 .", "X:C5 . . x X:Eb5 . X:C5 .", "X:F5 . X:Eb5 . X:C5 . . ."}, {
      "The riff leaves a hole at the start of bar 2. Trust it, and let the drums fill the space.",
      "Gb5 hangs at the end of the bar, so the return to C feels like a release.",
      "The guide guitar is out. Sit just behind the snare. Late sounds heavy, early sounds nervous.",
      "Try your looser fuzz sound here. Slow riffs have room for a messier tone." }, {drums="half"}),
    piece("Dune Mover", {
      {"X:C5 . . x X:Eb5 . X:C5 .", "- - x x X:F5 . X:Gb5 .", "X:C5 . . x X:Eb5 . X:C5 .", "X:F5 . X:Eb5 . X:C5 . . ."},
      {"X:C5 . . x X:Eb5 . X:C5 .", "- - x x X:F5 . X:Gb5 .", "X:C5 . . x X:Eb5 . X:C5 .", "X:F5 . X:Gb5 . X:F5 . X:Eb5 ."},
      {"X:Ab5 . . . . . . .", "X:Gb5 . . . . . . .", "X:F5 . . . . . . .", "X:Eb5 . . . - - - -"},
      {"X:C5 . . x X:Eb5 . X:C5 .", "- - x x X:F5 . X:Gb5 .", "X:C5 . . x X:Eb5 . X:C5 .", "X:F5 . . . X:Gb5 . . ."},
    }, "X:C5 . . . . . . .", {
      "Main riff. Picture something big moving slowly. Nothing should sound hurried.",
      "Same riff with a longer walk through Gb at the end.",
      "One chord per bar, sinking. Bar 12 goes silent on beat 3: stop the strings cleanly.",
      "The riff returns and ends on Gb5, the most unsettled chord in it, before the last C." },
      {styles={"half","half","half","half"}}),
  }},

  { name="Odd groupings", target=115, start=75, picks="down", sections={
    learn({"[7] X:C5 x x X:C5 x X:C5 x", "[7] X:C5 x x X:C5 x X:C5 x", "[7] X:Eb5 x x X:Eb5 x X:C5 x", "[7] X:F5 x x X:Eb5 x X:C5 x"}, {
      "Seven eighths per bar: 3+2+2. It is level 2 with one eighth cut off, so the riff comes back early.",
      "Do not count to seven. Feel long, short, short, and the bar takes care of itself.",
      "New chord on the long group. The two short groups are your turnaround.",
      "One chord per group. Say it out loud: ONE two three ONE two ONE two." }),
    build({"[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:C5 x x X:F5 x X:Eb5 x", "[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:Gb5 . . X:F5 . X:Eb5 ."}, {
      "The drums play the same 3+2+2 with you. Listen for the snare on the second group.",
      "Bar 4 drops the mutes so you can hear the bare shape of the seven.",
      "The guide guitar is out. If you get lost, stop, listen for the crash, and come back in.",
      "Move your head on the three accents. That is how this stops feeling like maths." }),
    piece("Seven Teeth", {
      {"[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:C5 x x X:F5 x X:Eb5 x", "[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:Gb5 . . X:F5 . X:Eb5 ."},
      {"[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:C5 x x X:F5 x X:Eb5 x", "[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:Gb5 . . X:F5 . X:Eb5 ."},
      {"X:C5 x x X:C5 x x X:C5 x", "x X:C5 x x X:C5 x x X:C5", "x x X:C5 x x X:C5 x x", "X:Eb5 . . . X:F5 . . ."},
      {"[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:C5 x x X:F5 x X:Eb5 x", "[7] X:C5 x x X:Eb5 x X:C5 x", "[7] X:Gb5 . X:F5 . X:Eb5 . ."},
    }, "X:C5 . . . . . . .", {
      "Seven to the bar. Long, short, short.",
      "Same again. Let the missing eighth pull you forward into each new bar.",
      "Now plain 4/4 drums, but you keep playing groups of 3. They drift across three bars, then meet again.",
      "Back to seven. The last bar flips to 2+2+3 to slow the ending down." }),
  }},

  { name="Dyad riffs", target=110, start=70, picks="down", sections={
    learn({"X:C4 . x x X:Eb4 . x x", "X:m3C . x x X:M3Bb . x x", "X:TT . x x X:TT . x x", "X:F4 . X:Eb4 . X:C4 . . ."}, {
      "Two notes in place of a power chord. Fourths are lean and quick: one finger, two strings.",
      "Thirds carry the mood. C with Eb is minor, Bb with D is major, and you can hear the light change.",
      "C with Gb is the tritone, the most tense interval there is. Let it be ugly.",
      "Fourths walking down. Your finger never leaves the strings, so mute with the picking hand." }),
    build({"X:C4 x x X:C4 x x X:Eb4 x", "X:F4 x x X:Eb4 x x X:C4 x", "X:m3C x x X:m3C x x X:M3Bb x", "X:TT . . X:TT . . x x"}, {
      "The level 2 rhythm with new shapes. Your picking hand already knows this one.",
      "Fourths, then thirds, then the tritone: lean, then sad, then wrong. Same rhythm all along.",
      "The guide guitar is out. Check that both notes of every shape speak, even through gain.",
      "The tritone wants to resolve. Going back to the C fourth at the top of the loop is the payoff." }),
    piece("Rust Bloom", {
      {"X:C4 x x X:C4 x x X:Eb4 x", "X:F4 x x X:Eb4 x x X:C4 x", "X:C4 x x X:C4 x x X:Eb4 x", "X:TT . . X:TT . . x x"},
      {"X:C4 x x X:C4 x x X:Eb4 x", "X:F4 x x X:Eb4 x x X:C4 x", "X:C4 x x X:C4 x x X:Eb4 x", "X:TT . . . X:C4 . . ."},
      {"X:m3C . . . X:M3Bb . . .", "X:M3Ab . . . X:M3Bb . . .", "X:m3C . . . X:M3Bb . . .", "X:M3Ab . . . . . . ."},
      {"X:TT x x X:TT x x X:TT x", "X:C4 x x X:Eb4 x x X:F4 x", "X:TT x x X:TT x x X:TT x", "X:F4 . X:Eb4 . X:C4 . . ."},
    }, "X:C5 . . . . . . .", {
      "Fourths up front. The tritone in bar 4 interrupts like a wrong turn.",
      "This time the tritone resolves to the fourth. Feel how much that settles it.",
      "Thirds, held long. The same two-note idea turned into a melody.",
      "Tritone on the accents now. Noise-rock ugliness, but locked to a tight rhythm." }),
  }},

  { name="Strums that ring and clash", target=105, start=70, picks="alternate", sections={
    learn({"X:Cm7 . X:Cm7 X:Cm7 . X:Cm7 X:Cm7 X:Cm7", "X:Abadd . X:Abadd X:Abadd . X:Abadd X:Abadd X:Abadd",
           "X:EbO . X:EbO X:EbO . X:EbO X:EbO X:EbO", "X:BbO . X:BbO X:BbO . X:BbO X:rub X:rub"}, {
      "Down, down-up, up-down-up. Your hand swings on every eighth and misses the strings on the rests.",
      "This is the open C-chord shape you know with a finger added. Low tuning makes it an Ab.",
      "Back the gain off for these. Six strings through heavy gain turns to fog.",
      "D against Eb, a half-step apart, one of them open. Do not fix it. The rub is the point." }),
    build({"X:Cm7 . X:Cm7 X:Cm7 . X:Cm7 X:Cm7 X:Cm7", "X:Abadd . X:Abadd X:Abadd . X:Abadd X:Abadd X:Abadd",
           "X:EbO . X:EbO X:EbO . X:EbO X:BbO X:BbO", "X:Cb9 . . . X:C5 . . ."}, {
      "Notes shared between chords keep ringing on the open strings. That is what makes it sound wide.",
      "Bar 4 adds Db to a C power chord, then takes it away. Tension, then release.",
      "The guide guitar is out. Keep the strumming hand swinging through every gap.",
      "Aim up-strums at the thin strings only. Down-strums get the weight." }),
    piece("Pale Harbor", {
      {"X:Cm7 . X:Cm7 X:Cm7 . X:Cm7 X:Cm7 X:Cm7", "X:Abadd . X:Abadd X:Abadd . X:Abadd X:Abadd X:Abadd", "X:EbO . X:EbO X:EbO . X:EbO X:EbO X:EbO", "X:BbO . X:BbO X:BbO . X:BbO X:BbO X:BbO"},
      {"X:Cm7 . X:Cm7 X:Cm7 . X:Cm7 X:Cm7 X:Cm7", "X:Abadd . X:Abadd X:Abadd . X:Abadd X:Abadd X:Abadd", "X:EbO . X:EbO X:EbO . X:EbO X:BbO X:BbO", "X:Abadd . . . X:BbO . . ."},
      {"X:Cb9 . . . X:Cb9 . . .", "X:rub . . . X:rub2 . . .", "X:Cb9 . . . X:Cb9 . . .", "X:rub X:rub X:rub X:rub X:rub2 X:rub2 X:rub2 X:rub2"},
      {"X:Cm7 . X:Cm7 X:Cm7 . X:Cm7 X:Cm7 X:Cm7", "X:Abadd . X:Abadd X:Abadd . X:Abadd X:Abadd X:Abadd", "X:EbO . X:EbO X:EbO . X:EbO X:BbO X:BbO", "X:Abadd . . . X:BbO . . ."},
    }, "X:Cm7 . . . . . . .", {
      "Four ringing chords. Let the open strings blur into each other.",
      "Same chords, with the last two held to open the space up.",
      "Now the clash. Half-steps rubbing together, louder and more broken with each bar.",
      "The wide chords return, and they sound warmer because of what came before." },
      {styles={"rock","rock","half","rock"}}),
  }},

  { name="Speed, then a song", target=120, start=80, picks="sixteenth", sections={
    learn({trem("C5"), trem("Eb5"), trem("F5","Eb5"), "X:C5 . . . X:C5 . . . x x x x x x x x"}, {
      "Sixteenths, strict down-up. Small motion from the wrist, with the pick barely leaving the strings.",
      "Tense up and you slow down. If your forearm tightens, drop the tempo until it lets go.",
      "The fretting hand changes slowly while the picking hand flies. Let them be independent.",
      "Rest for two beats, then pick again. Short bursts build speed better than long grinds." }),
    build({trem("C5"), trem("Ab5","G5"), trem("C5"), trem("Eb5","Db5")}, {
      "Tremolo chords moving by half-steps: Ab to G. That small step is the sound of blackened metal.",
      "Db5 is one fret above home. It leans hard on C, so the loop always wants to start again.",
      "The guide guitar is out. Accent the first note of each beat to stay with the drums.",
      "Play it at a tempo where every up-stroke is as loud as every down-stroke." }, {drums="fast"}),
    piece("Peasant Fire", {
      {trem("C5"), trem("Ab5","G5"), trem("C5"), trem("Eb5","Db5")},
      {trem("C5"), trem("Ab5","G5"), trem("C5"), trem("Eb5","Db5")},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Eb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Eb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
      {trem("C5"), trem("Ab5","G5"), trem("C5"), trem("Eb5","Db5")},
      {"X:C5 . . . . . x x", "X:Gb5 . . . X:F5 . . .", "X:C5 . . . . . x x", "X:Db5 . . . . . . ."},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Eb5"), gal("F5","x","Eb5","x")},
      {acc("C5","C5","Eb5"), acc("C5","C5","F5"), acc("C5","C5","Eb5"), "X:F5 . . X:Eb5 . . X:C5 ."},
    }, "X:C5 . . . . . . .", {
      "Verse: tremolo. Pace yourself, this is a full song.",
      "Second half of the verse. Breathe, and keep the wrist loose.",
      "Chorus: the moving accents from level 2. Going from sixteenths to eighths makes it feel huge.",
      "Chorus again. Let the accents ring as long as you can.",
      "Verse: tremolo returns, half as long this time.",
      "Breakdown: slow and heavy from level 4. Do not rush the space.",
      "Last chorus. Bar 28 slips in a gallop from level 3.",
      "Record this take. It becomes the backing for the last lead level." },
      {styles={"fast","fast","rock","rock","fast","half","rock","rock"}}),
  }},
}
end
