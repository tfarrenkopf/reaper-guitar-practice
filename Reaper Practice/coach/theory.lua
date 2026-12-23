-- Theory and jazz, levels 2 to 5. Level 1 is in level1.lua and uses the first two shapes here.
return function(M)
local learn, build, piece, shape = M.learn, M.build, M.piece, M.shape

for _, t in ipairs({
  {"Ab5","Ab5",8,"5/3 4/5 3/5"}, {"Bb5","Bb5",10,"5/5 4/7 3/7"},
  -- root, third and seventh. From string 6 the seventh is in the middle, from string 5 the third is.
  {"C","Cm7",0,"6/0 4/0 3/0"}, {"C2","Cm7, fret 7",0,"5/7 4/5 3/7"}, {"C3","Cm7, fret 12",0,"6/12 4/12 3/12"},
  {"F","Fm7",5,"6/5 4/5 3/5"}, {"G","Gm7",7,"5/2 4/0 3/2"}, {"G2","Gm7, fret 7",7,"6/7 4/7 3/7"},
  {"Bb","Bb7",10,"5/5 4/4 3/5"}, {"Bb2","Bb7, fret 10",10,"6/10 4/10 3/11"},
  {"Eb","Ebmaj7",3,"6/3 4/4 3/4"}, {"Ab","Abmaj7",8,"5/3 4/2 3/4"}, {"Ab2","Abmaj7, fret 8",8,"6/8 4/9 3/9"},
  {"D","Dm7b5",2,"6/2 4/2 3/2 2/1"},                      -- its flat fifth is what names it, so it has four notes
  -- drop 2 on the top four strings
  {"vC1","Cm7, Bb on the bottom",0,"4/0 3/0 2/0 1/0"}, {"vC2","Cm7, C on the bottom",0,"4/2 3/4 2/3 1/3"},
  {"vC3","Cm7, Eb on the bottom",0,"4/5 3/7 2/5 1/7"}, {"vC4","Cm7, G on the bottom",0,"4/9 3/9 2/8 1/10"},
  {"vF1","Fm7, Eb on the bottom",5,"4/5 3/5 2/5 1/5"}, {"vF2","Fm7, F on the bottom",5,"4/7 3/9 2/8 1/8"},
  {"vB1","Bb7, Bb on the bottom",10,"4/0 3/2 2/1 1/2"}, {"vB2","Bb7, D on the bottom",10,"4/4 3/5 2/3 1/5"}, {"vB3","Bb7, F on the bottom",10,"4/7 3/7 2/7 1/8"},
  {"vE2","Ebmaj7, Eb on the bottom",3,"4/5 3/7 2/7 1/7"},
  {"vA1","Abmaj7, Eb on the bottom",8,"4/5 3/5 2/5 1/7"}, {"vA3","Abmaj7, G on the bottom",8,"4/9 3/9 2/8 1/8"},
  {"vG1","Gm7, D on the bottom",7,"4/4 3/4 2/3 1/5"}, {"vG2","Gm7, F on the bottom",7,"4/7 3/7 2/7 1/7"},
}) do shape("t"..t[1], t[2], t[3], t[4]) end

local function h(a, b) return "X:t"..a.." . . . X:t"..b.." . . ." end
local function whole(a) return "X:t"..a.." . . . . . . ." end
local function q(a, b, c, d) return "X:t"..a.." . X:t"..b.." . X:t"..c.." . X:t"..d.." ." end
local function push(a, b) return "X:t"..a.." . . X:t"..a.." . . X:t"..(b or a).." ." end              -- 3+3+2
local function chug(a, b) return "X:t"..a.." . x X:t"..a.." . x X:t"..(b or a).." ." end               -- the same, with mutes
local function stab(a, b) return "X:t"..a.." . x x X:t"..a.." . X:t"..(b or a).." ." end
local function charleston(a) return "X:t"..a.." . . X:t"..a.." . . . -" end
local function two(a, b) return "X:t"..a.." . . - X:t"..b.." . . -" end
local function under(list) local out = {} for i, a in ipairs(list) do out[i] = push(a) end return out end

return {
  { name="Three-note sevenths", target=95, start=60, picks="down", sections={
    learn({h("C","C2"), h("F","Bb"), h("Eb","Ab"), h("G","C")}, {
      "Cm7: root, seventh, third on strings 6, 4, 3. Then root, third, seventh on 5, 4, 3.",
      "Fm7 to Bb7. Only one of the top two notes moves, by one fret. The bass does the rest.",
      "Major sevenths. The seventh sits a half-step under the root, so the chord sounds soft and wide.",
      "Gm7 back to Cm7. Touch string 5 lightly with your fretting hand when a chord skips it." }),
    build({chug("C"), chug("F","Bb"), chug("C","Eb"), chug("Ab","G")}, {
      "The fifth is left out on purpose. It adds little, and with distortion it turns to mud.",
      "The third says major or minor, and the seventh says which kind of seventh. You need no more.",
      "The guide guitar is out. Pick through all the strings and let your fretting hand do the muting.",
      "If a chord sounds like noise, turn the gain down a little. The two inner notes should be clear." }),
    piece("Small Machines", {
      {chug("C"), chug("F","Bb"), chug("C","Eb"), chug("Ab","G")},
      {stab("C2"), stab("Ab","Bb"), stab("C2"), h("Bb","G")},
      {whole("F"), whole("Bb"), whole("Eb"), whole("Ab")},
      {chug("C"), chug("F","Bb"), chug("C","Eb"), h("Ab","G")},
    }, whole("C"), {
      "The riff: seventh chords in the 3+3+2 rhythm from the Rhythm workout.",
      "Up to Cm7 at fret 7. The chugs stay on the open string.",
      "One chord per bar. Listen to the inner notes: they move by a step or stay where they are.",
      "The riff again. Two long chords at the end, then home." }),
  }},

  { name="Sevenths in the key", target=110, start=70, picks="down", swing=true, sections={
    learn({h("C","D"), h("Eb","F"), h("G2","Ab2"), h("Bb2","C3")}, {
      "Build a seventh chord on each note of C minor and you get these seven. Cm7 is home.",
      "Dm7b5 was the tense one. Ebmaj7 is calm. Fm7 leans away from home.",
      "Gm7 points back at Cm7, gently. Abmaj7 is calm again.",
      "Bb7 wants to go to Eb. Then Cm7 at fret 12, and you have played the whole key." }),
    build({charleston("C2"), two("F","Bb"), two("Eb","Ab"), two("D","G")}, {
      "Swing: the off-beats come late. This rhythm is called the Charleston, and jazz players use it all the time.",
      "The bass climbs a fourth each time: C, F, Bb, Eb, Ab. A lot of jazz moves this way.",
      "The guide guitar is out. Cut each chord off cleanly. The silence is part of the groove.",
      "Ab to D is the one odd step. It keeps the chain inside the key and brings you home." }),
    piece("Seven Lamps", {
      {charleston("C2"), two("F","Bb"), charleston("Eb"), "X:tAb . . . . . - -"},
      {two("D","G"), charleston("C2"), two("D","G"), "X:tC2 . . . . . - -"},
      {h("C","D"), h("Eb","F"), h("G2","Ab2"), whole("Bb2")},
      {charleston("C2"), two("F","Bb"), two("Eb","Ab"), two("D","G")},
    }, whole("C"), {
      "Fm7, Bb7, Ebmaj7. Jazz calls this a two-five-one, here in Eb major, the bright side of your key.",
      "Dm7b5, Gm7, Cm7 is the dark side: a two-five-one in C minor. A stronger version comes in a later level.",
      "Climb through all seven chords on one set of strings, and stop on the one that wants to move.",
      "The full chain, two chords per bar. Hear it before you play it." }),
  }},

  { name="Drop 2 shapes", target=85, start=55, picks="down", sections={
    learn({h("vC1","vC2"), h("vC3","vC4"), h("vF2","vB3"), h("vE2","vA1")}, {
      "Drop 2: stack a seventh chord, then drop the second note from the top an octave. Now it fits your hand.",
      "The same four notes in four places, each with another one on the bottom. It is CAGED for sevenths.",
      "Fm7 to Bb7. Two notes stay in place and two move down, by one or two frets.",
      "Ebmaj7 to Abmaj7. Two notes stay again. Use the nearest shape and no change is a jump." }),
    build({push("vC4"), push("vF2","vB3"), push("vE2"), push("vA1","vG1")}, {
      "Most of the chain from the last level, now on the top four strings. The bass guitar has the roots.",
      "Watch your hand drift down from fret 9 to fret 4. That is voice leading.",
      "The guide guitar is out. Look for the fingers that can stay down when the chord changes.",
      "Four notes need less gain than a power chord. Turn it down until you hear all of them." }),
    piece("Stairwell", {
      {push("vC4"), push("vF2","vB3"), push("vE2"), push("vA1","vG1")},
      {q("vC1","vC2","vC3","vC4"), whole("vF2"), q("vC4","vC3","vC2","vC1"), whole("vB1")},
      {whole("vA3"), whole("vG2"), whole("vF1"), whole("vB2")},
      {push("vC4"), push("vF2","vB3"), push("vE2"), h("vA1","vG1")},
    }, whole("vC2"), {
      "Down the neck, one near shape at a time.",
      "Cm7 up the stairs, one shape per beat, and back down again. Look at the next fret, not this one.",
      "One chord per bar. The bottom note walks down: G, F, Eb, D.",
      "The first tune once more. End on Cm7 with C on the bottom." }),
  }},

  { name="Arpeggios", target=90, start=60, picks="alternate", sections={
    learn({"5/7 5/10 4/9 3/7 3/9 2/8 1/7 1/10", "4/7 4/10 3/9 2/8 2/10 1/8 2/10 2/8", "5/9 4/7 4/10 3/7 2/7 2/10 1/8 1/10", "5/10 4/9 3/7 2/7 2/8 . . ."}, {
      "An arpeggio is a chord one note at a time. Cm7: C, Eb, G, Bb. Every note fits the chord below it.",
      "Fm7 without moving your hand: F, Ab, C, Eb. Four chords fit in these four frets.",
      "Bb7, starting from its third: D, F, Ab, Bb.",
      "Ebmaj7: Eb, G, Bb, D. The D is a half-step below Eb. Hear it reach up." },
      {backing=under({"C","F","Bb","Eb"})}),
    build({"5/7 5/10 4/9 3/7 3/9 2/8 3/9 3/7", "4/10 3/9 2/8 2/10 1/8 2/10 2/8 3/9", "2/7 2/10 1/8 1/10 1/8 2/10 2/7 1/8", "1/7 2/8 2/7 3/7 4/9 . 3/7 ."}, {
      "Up the Cm7 arpeggio, then turn around on Bb.",
      "Bb falls to Ab, the third of Fm7. Landing on the third says which chord it is.",
      "C steps up to D, the third of Bb7. The changes are in your line, even without a band.",
      "Ab falls a half-step to G, the third of Ebmaj7. This is the strongest move in the loop.",
      "The guide guitar is out. Aim for beat 1 of each bar and let the other notes lead there.",
      "Ab first. If you miss the run, hit the next beat 1 and carry on.",
      "D first.",
      "G first. Later, make up your own way from one landing note to the next." },
      {backing=under({"C","F","Bb","Eb"})}),
    piece("Long Exposure", {
      {"5/7 5/10 4/9 3/7 3/9 . - -", "4/10 3/9 2/8 2/10 1/8 . - -", "2/7 . 1/8 2/10 2/7 . 3/7 .", "4/9v . . . . . - -"},
      {"3/9 2/8 1/7 1/8 1/7 2/8 3/9 .", "5/9 4/7 4/10 3/9 2/7 . 3/9 .", "3/7 2/7 2/10 1/7 2/10 2/7 3/7 .", "2/8 . 3/9 . 4/9 . 5/7 ."},
      {"1/10v . . . . . . .", "1/8v . . . . . . .", "1/8 . . . 2/7 . . .", "1/7v . . . . . . ."},
      {"5/7 5/10 4/9 3/7 3/9 2/8 3/9 3/7", "4/10 3/9 2/8 2/10 1/8 2/10 2/8 3/9", "2/7 2/10 1/8 1/10 1/8 2/10 2/7 1/8", "1/7 2/8 2/7 3/7 4/9 . 3/7 ."},
    }, "3/9v . . . . . . .", {
      "Short phrases with room after them. Each one starts on a note of its chord.",
      "Fm7, from its third.",
      "Bb7. D and Ab together are a tritone, and that is why it wants to move.",
      "G, the third of Ebmaj7. Arrived.",
      "Abmaj7, starting on C, its third.",
      "Dm7b5: D, F, Ab, C. The C falls to Bb in the next bar.",
      "Gm7, starting on Bb, its third.",
      "Eb, C, G, C. Home, one note at a time.",
      "Half-time. Bb is the seventh of Cm7, and it wants to fall.",
      "It falls to Ab, the third of Fm7.",
      "The Ab stays while the chord changes to Bb7, and becomes the seventh.",
      "Then down to G, the third of Ebmaj7. That slow line is called a guide tone line.",
      "The full run from Build. The landing notes are the same.",
      "Ab.",
      "D.",
      "G, and then home to C." },
      {backing=M.join(under({"C","F","Bb","Eb", "Ab","D","G","C"}), {whole("C"), whole("F"), whole("Bb"), whole("Eb")},
        under({"C","F","Bb","Eb"}), {whole("C")})}),
  }},
}
end
