-- Lead, levels 2 to 8.
return function(M)
local learn, build, piece = M.learn, M.build, M.piece

-- Boxes, lowest note first. A run names notes by their number in the box, so
-- run(E12, "1 2 3 4") climbs the first four notes. Technique letters still work: "8b".
local function box(list)
  local out = {}
  for str, frets in list:gmatch("(%d):([%d,]+)") do
    for f in frets:gmatch("%d+") do out[#out+1] = str.."/"..f end
  end
  return out
end
local function run(b, spec, shift)
  return (spec:gsub("%S+", function(tok)
    local n, t = tok:match("^(%d+)([bvshp]?)$")
    if not n then return tok end
    return assert(b[tonumber(n)+(shift or 0)], "no note "..tok)..t
  end))
end
local function runs(b, list, shift)
  local out = {}
  for i, spec in ipairs(list) do out[i] = run(b, spec, shift) end
  return out
end

-- C minor pentatonic, one box per CAGED shape
local E12 = box("6:12,15 5:12,14 4:12,14 3:12,14 2:12,15 1:12,15")
local E0  = box("6:0,3 5:0,2 4:0,2 3:0,2 2:0,3 1:0,3")
local D   = box("6:3,5 5:2,5 4:2,5 3:2,4 2:3,5 1:3,5")
local Cx  = box("6:5,7 5:5,7 4:5,7 3:4,7 2:5,8 1:5,7")
local A   = box("6:7,10 5:7,10 4:7,9 3:7,9 2:8,10 1:7,10")
local G   = box("6:10,12 5:10,12 4:9,12 3:9,12 2:10,12 1:10,12")
-- with the blue note
local B12 = box("6:12,15 5:12,13,14 4:12,14 3:12,14,15 2:12,15 1:12,15")
local B0  = box("6:0,3 5:0,1,2 4:0,2 3:0,2,3 2:0,3 1:0,3")
-- full C minor
local mE  = box("6:0,2,3 5:0,2,3 4:0,2,4 3:0,2 2:0,1,3 1:0,2,3")
local mD  = box("6:3,5 5:2,3,5 4:2,4,5 3:2,4,5 2:3,5 1:2,3,5")
local mC  = box("6:5,7,8 5:5,7 4:4,5,7 3:4,5,7 2:5,7,8 1:5,7,8")
local mA  = box("6:7,8,10 5:7,9,10 4:7,9,10 3:7,9 2:7,8,10 1:7,8,10")
local mG  = box("6:10,12 5:9,10,12 4:9,10,12 3:9,11,12 2:10,12,13 1:10,12")
local mE12 = box("6:12,14,15 5:12,14,15 4:12,14,16 3:12,14 2:12,13,15 1:12,14,15")
-- C Phrygian
local P12 = box("6:12,13,15 5:12,14,15 4:12,14,15 3:12,14 2:12,13,15 1:12,13,15")

local function chug(a, b) return "X:"..a.." . x x X:"..(b or a).." . x x" end
local function ring(a, b) return b and "X:"..a.." . . . X:"..b.." . . ." or "X:"..a.." . . . . . . ." end

-- The song from the last Rhythm level is the backing here.
local song
for _, sec in ipairs(M.workouts[1].levels[8].sections) do if sec.key == "piece" then song = sec end end

return {
  { name="Box 1, the E shape", target=90, start=60, picks="alternate", sections={
    learn(runs(E12, {"1 2 3 4", "5 6 7 8", "9 10 11 12", "11 . 6 ."}), {
      "The five notes you know, now at frets 12 to 15, wrapped around the E-shape minor chord.",
      "Fret 14 on the Bb string is C. Use it as your landmark in the middle of the box.",
      "Same finger spacing on the two outer strings, and they hold the same notes.",
      "Two of the Cs in this box. There is a third on the low string at fret 12." },
      {backing={ring("C5"), ring("C5"), ring("Eb5"), ring("C5")}}),
    build(runs(E12, {"1 2 3 4 5 6 7 8", "9 10 11 12 11 10 9 8", "3 2 1 4 3 2 5 4", "3 6 5 4 7 6 5 6"}), {
      "Straight up in eighths, with the picking strict: down, up, down, up.",
      "Over the top and back. Turn around without stopping.",
      "Groups of three: back two, jump ahead. The accent keeps moving, just like Rhythm level 2.",
      "The threes finish on C. Slow enough to hear every note is fast enough." },
      {backing={chug("C5"), chug("C5"), chug("C5"), chug("F5","Eb5")}}),
    piece("Watchtower", {
      runs(E12, {"6 . 7 8 9 . . -", "- - 8 7 6 . 5 .", "6 . 7 8 9 . . -", "8 . . 7 6 . . ."}),
      runs(E12, {"6 . 7 8 9 . . -", "- - 8 7 6 . 5 .", "4 5 6 5 6 7 6 7", "8 7 6 5 6 . . ."}),
      runs(E12, {"11 . . . . . . .", "12 . . . 10 . . .", "9 . . . . . . .", "10 . . . 9 . . ."}),
      runs(E12, {"3 2 1 4 3 2 5 4", "3 6 5 4 7 6 5 8", "9 10 11 . 9 . 8 .", "7 6 5 4 6 . . ."}),
    }, run(E12, "6 . . . . . . ."), {
      "The question starts on C and climbs. The answer falls back to it.",
      "Same question. This answer is a short run that ends at home.",
      "High and slow. Every long note belongs to the chord under it.",
      "Groups of three climbing the box, then down to C." },
      {backing={chug("C5"), chug("C5","Bb5"), chug("C5"), ring("F5","C5"),
                chug("C5"), chug("C5","Bb5"), chug("C5"), ring("F5","C5"),
                ring("C5"), ring("Ab5","Bb5"), ring("C5"), ring("Eb5","C5"),
                chug("C5"), chug("C5"), chug("C5","F5"), ring("Eb5","C5"), ring("C5")}}),
  }},

  { name="All five boxes", target=85, start=55, picks="alternate", sections={
    learn({run(E0,"1 2 3 4 5 6 7 8"), run(D,"1 2 3 4 5 6 7 8"), run(Cx,"1 2 3 4 5 6 7 8"), run(A,"1 2 3 4 5 6 7 8"),
           run(G,"1 2 3 4 5 6 7 8"), run(E12,"1 2 3 4 5 6 7 6")}, {
      "E shape, open to fret 3. This is where the scale started in level 1.",
      "D shape, frets 2 to 5. Its lower edge is the E shape's upper edge.",
      "C shape, frets 4 to 8. C is on the F string, fret 7.",
      "A shape, frets 7 to 10. That same C at fret 7 is now under your first finger.",
      "G shape, frets 9 to 12. C is on the low string, fret 12, at the top edge.",
      "And the E shape again, one octave up. The five boxes are one loop around the neck." },
      {backing={ring("C5"), ring("Eb5"), ring("F5"), ring("G5"), ring("Bb5"), ring("C5")}}),
    build({"6/0 6/3 6/5s 5/2 5/5 5/7s 4/5 4/7", "4/9s 3/7 3/9 3/12s 2/10 2/12 2/15s 1/12",
           "1/12 1/10s 2/12 2/10 2/8s 3/9 3/7 3/4s", "4/7 4/5 4/2s 5/5 5/2 6/5 6/3s 6/0"}, {
      "One diagonal line through all five boxes. Each slide carries you into the next one.",
      "Look at the fret you are sliding to, never at the finger that is moving.",
      "Now down again. Slides going down need more pressure than you think.",
      "Back to the open string. You have just crossed the whole neck in four bars." },
      {backing={chug("C5"), chug("C5"), chug("Eb5","F5"), chug("Eb5","C5")}}),
    piece("Switchback", {
      {run(E0,"6 . 7 8 9 . . -"), "- - 3/2 3/4s 2/3 . 3/4 .", run(D,"5 . 6 7 8 . . -"), "- - 3/4 3/7s 2/5 . . ."},
      {run(Cx,"4 . 5 6 7 . . -"), "- - 3/7 3/9s 2/8 . 3/9 .", run(A,"8 . 9 10 11 . . -"), "- - 2/10 2/12s 1/10 . 1/12 ."},
      {"1/12v . . . . . . .", "2/15v . . . 2/12 . . .", "2/8v . . . 2/10 . . .", "2/12v . . . . . . ."},
      {"1/12 1/10s 2/12 2/10 2/8s 3/9 3/7 3/4s", "4/7 4/5 4/2s 5/5 5/2 6/5 6/3 6/5", run(E0,"6 . 7 8 9 . 8 7"), run(E0,"8 7 6 5 6 . . .")},
    }, run(E0,"6 . . . . . . ."), {
      "Each phrase starts in one box and slides into the next.",
      "Same idea, higher up. The slide is the hinge between the two shapes.",
      "Top of the neck. Long notes with a slow, even vibrato.",
      "All the way down in two bars, then the first phrase brings it home." },
      {backing={chug("C5"), chug("Eb5"), chug("C5"), chug("F5","C5"),
                chug("C5"), chug("Eb5"), chug("C5"), chug("Bb5","C5"),
                ring("C5"), ring("Eb5"), ring("Ab5","F5"), ring("G5"),
                chug("C5"), chug("Eb5","F5"), chug("C5"), ring("F5","C5"), ring("C5")}}),
  }},

  { name="Phrasing", target=75, start=55, picks="alternate", sections={
    learn({"3/14b . . . 2/12 . . .", "2/15b . . . 1/12v . . .", "4/12 4/14h . . 3/14 3/12p . .", "3/9s . . . 4/14v . . ."}, {
      "Bend F up until it matches the G on the next string. Then play that G to check yourself.",
      "Bend Bb up to C, then the real C with vibrato. Make the bend the same pitch as the fretted note.",
      "Hammer-on: pick once, let the finger sound the second note. Pull-off: flick the string on the way out.",
      "Slide up into C, then vibrato. Slow and wide sounds heavier than fast and narrow." },
      {backing={ring("C5"), ring("C5"), ring("F5"), ring("C5")}}),
    build({"3/14b . . 2/12 3/14 3/12p 4/14 .", "- - - - 4/12 4/14h 3/12 .", "2/15b . . 1/12 2/15 2/12p 3/14 .", "- - 3/14 3/12p 4/14v . . ."}, {
      "Call. The bend is a voice going up at the end of a question.",
      "A small answer, and mostly silence. Leaving room is a technique too.",
      "The call again, one string higher. Same fingers, brighter sound.",
      "The answer lands on C with vibrato. Hold it longer than feels comfortable." },
      {drums="half", backing={ring("C5"), ring("C5","Eb5"), ring("C5"), ring("F5","C5")}}),
    piece("Slow Burn", {
      {"3/14b . . . 2/12 . 3/14 .", "3/12 . 4/14v . . . - -", "3/14b . . . 2/12 . 2/15 .", "2/12v . . . . . - -"},
      {"3/14b . . . 2/12 . 3/14 .", "3/12 . 4/14v . . . - -", "4/12 4/14h 3/12 . 3/14 3/12p 4/14 .", "4/14v . . . . . - -"},
      {"2/15b . . . . . 1/12 .", "1/15v . . . 1/12 . . .", "2/15b . . . . . 2/12 .", "3/14 . . . 3/12 . . ."},
      {"3/14b . . . 2/12 . 3/14 .", "3/12 . 4/14v . . . - -", "2/12 . 3/14 3/12p 4/14 . 4/12 .", "4/12 4/14h . . 4/14v . . ."},
    }, "4/14v . . . . . . .", {
      "Five or six notes per phrase, played like you mean them.",
      "Same call. The second answer uses the hammer-on and the pull-off.",
      "Bend to C at the top. This is the loudest moment, so save something for it.",
      "The first call returns, then settles." },
      {styles={"half","half","half","half"},
       backing={ring("C5"), ring("Eb5","C5"), ring("C5"), ring("G5"),
                ring("C5"), ring("Eb5","C5"), ring("Eb5","F5"), ring("C5"),
                ring("Ab5"), ring("Eb5","C5"), ring("Ab5"), ring("F5","Eb5"),
                ring("C5"), ring("Eb5","C5"), ring("G5","F5"), ring("Bb5","C5"), ring("C5")}}),
  }},

  { name="The blue note", target=85, start=60, picks="alternate", sections={
    learn({run(B0,"3 4 5 ."), run(B0,"9 10 11 ."), run(B12,"3 4 5 ."), run(B12,"11 10 9 8")}, {
      "One new note, Gb, squeezed between F and G. F string, fret 1. It is the sixth note of the scale.",
      "The same note an octave up: Eb string, fret 3.",
      "Up at the 12th fret it is on the F string, fret 13.",
      "And the Eb string, fret 15. Going down through it sounds even uglier than going up." },
      {backing={ring("C5"), ring("C5"), ring("C5"), ring("F5","Eb5")}}),
    build(runs(B12, {"1 2 3 4 5 4 3 2", "7 8 9 10 11 10 9 8", "11 10 9 8 7 6 5 4", "3 4 5 6 7 . . ."}), {
      "Pass through Gb without stopping. Its job is to lead somewhere.",
      "Same move an octave higher. Your fingers do nearly the same thing.",
      "The whole box going down with both blue notes in it.",
      "Three frets in a row, F, Gb, G, then home. That crawl is the sound." },
      {backing={chug("C5"), chug("C5"), chug("C5","Gb5"), chug("F5","C5")}}),
    piece("Oil Slick", {
      runs(B0, {"7 . 8 9 10 . 9 .", "8 7 6 7 . . - -", "7 . 8 9 10 . 9 .", "11 . . . . . - -"}),
      runs(B0, {"7 . 8 9 10 . 9 .", "8 7 6 7 . . - -", "3 4 5 4 3 4 5 6", "7 . . . . . - -"}),
      runs(B12, {"10 . . . . . . .", "11 . . . . . . .", "10 . . . 9 . . .", "8 . . . 7 . . ."}),
      runs(B12, {"11 10 9 8 7 6 5 4", "3 4 5 4 3 2 1 2", "3 4 5 6 7 8 9 10", "11 10 9 8 7 . . ."}),
    }, run(B12,"7 . . . . . . ."), {
      "The phrase stops on Gb on purpose. It should feel like a bad smell.",
      "The second time it crawls around G on the F string and finds its way home.",
      "Gb held over a Gb chord, then G over C. Same trick as the tritone dyad.",
      "The full box, down and up, with the blue note in every pass." },
      {backing={chug("C5"), chug("Eb5","C5"), chug("C5"), chug("G5"),
                chug("C5"), chug("Eb5","C5"), chug("F5"), chug("C5"),
                ring("Gb5"), ring("C5"), ring("Gb5","F5"), ring("Eb5","C5"),
                chug("C5"), chug("F5","Eb5"), chug("F5","Gb5"), chug("G5","C5"), ring("C5")}}),
  }},

  { name="Full C minor", target=95, start=60, picks="alternate", sections={
    learn({run(mE,"1 2 3 4 5 6 7 8"), run(mD,"1 2 3 4 5 6 7 8"), run(mC,"1 2 3 4 5 6 7 8"), run(mA,"1 2 3 4 5 6 7 8"),
           run(mG,"1 2 3 4 5 6 7 8"), run(mE12,"1 2 3 4 5 6 7 8")}, {
      "Two more notes, D and Ab, fill the gaps in the E shape. Everything you knew is still there.",
      "D shape. D is a whole step above home. Ab is a half-step above G.",
      "C shape. When you hit Ab, listen to how badly it wants to fall to G.",
      "A shape. C is on the F string, fret 7, and D is two frets above it.",
      "G shape. You have now seen every note of C minor up to the 12th fret.",
      "E shape again, an octave higher. Seven notes, five boxes, one loop." },
      {backing={ring("C5"), ring("Eb5"), ring("F5"), ring("G5"), ring("Bb5"), ring("C5")}}),
    build({run(mE12,"1 2 3 4 5 6 7 8"), run(mE12,"9 10 11 12 13 12 11 10"), run(mE12,"1 3 2 4 3 5 4 6"), run(mE12,"5 4 3 2 1 2 1 .")}, {
      "Climb the scale with even picking. Three notes on a string means the pick changes direction each time.",
      "Turn on Ab and come back. That half-step is the darkest corner of the scale.",
      "Skipping in thirds: C-Eb, D-F, Eb-G, F-Ab. These are your dyads, one note at a time.",
      "Down to C. D to C at the end is a soft landing compared with Bb to C." },
      {backing={chug("C5"), chug("Ab5","F5"), chug("C5","Eb5"), chug("Bb5","C5")}}),
    piece("Long Winter", {
      runs(mE12, {"8 . 9 10 12 . . .", "13 . 12 . 10 . 9 .", "8 . 9 10 12 . . .", "11 . 10 . 9 . . ."}),
      runs(mE12, {"8 . 9 10 12 . . .", "13 . 12 . 10 . 9 .", "10 9 8 7 8 9 10 11", "10 . 9 . 8 . . ."}),
      runs(mE12, {"15 . . . 13 . . .", "14 . . . 12 . . .", "13 . . . 11 . . .", "12 . . . . . . ."}),
      {run(mE12,"8 9 10 8 9 10 11 9"), run(mE12,"10 11 12 10 11 12 13 11"), run(mE12,"12 13 14 15 14 13 12 11"), run(mE12,"10 . 9 . 8 . . .")},
    }, run(mE12,"8 . . . . . . ."), {
      "Listen for Ab falling to G in bar 2. That is the note you just added doing its work.",
      "The second ending walks down through D to C.",
      "Long notes, one pair per chord. Each pair spells part of the chord underneath.",
      "Short climbing cells, each starting one note higher, then a run over the top." },
      {backing={chug("C5"), chug("Ab5","Eb5"), chug("C5"), chug("F5","Bb5"),
                chug("C5"), chug("Ab5","Eb5"), chug("Eb5","Bb5"), chug("Eb5","C5"),
                ring("Ab5"), ring("G5"), ring("F5"), ring("C5"),
                chug("C5","Bb5"), chug("Eb5","F5"), chug("C5","Ab5"), ring("Eb5","C5"), ring("C5")}}),
  }},

  (function()
    local low = runs(mE12, {"8 . 9 10 . 9 8 .", "7 . 8 9 . 8 7 .", "6 . 7 8 . 7 6 .", "7 . 8 . 9 . 10 ."})
    local high = runs(mE12, {"8 . 9 10 . 9 8 .", "7 . 8 9 . 8 7 .", "6 . 7 8 . 7 6 .", "7 . 8 . 9 . 10 ."}, 2)
    local fast = {"8 9 10 9 8 9 10 11", "9 10 11 10 9 10 11 12", "10 11 12 11 10 11 12 13", "12 . 11 . 10 . . ."}
    local slow = {"8 . . . . . . .", "10 . . . 9 . . .", "6 . . . 8 . . .", "7 . . . . . . ."}
    local last = "8 . . . . . . ."
    local join = M.join
    return { name="Harmony leads", target=100, start=65, picks="alternate", sections={
      learn({low[1], low[4], high[1], high[4]}, {
        "Two guitars, one melody. You have the low line, and the harmony guitar plays a third above.",
        "A third above means two scale steps up. You know these pairs from the thirds dyads.",
        "Now swap: you take the high line. Its shape is the same, two notes further up the scale.",
        "Some thirds are three frets apart and some are four. The scale decides, so you don't have to." },
        {harmony={high[1], high[4], low[1], low[4]}, backing={ring("C5"), ring("Bb5"), ring("C5"), ring("Bb5")}}),
      build(join(low, high), {
        "Low line. Listen to the other guitar as much as to yourself.",
        "High line. Try to match the length of every note, not only the start.",
        "The guide is out, the harmony stays. Low line again.",
        "High line alone. If you drift, the harmony tells you at once." },
        {harmony=join(high, low),
         backing={chug("C5"), chug("Bb5"), chug("Ab5"), chug("Bb5","Eb5"), chug("C5"), chug("Bb5"), chug("Ab5"), chug("Bb5","Eb5")}}),
      piece("Twin Peaks of Ash", {low, runs(mE12, fast), runs(mE12, slow, 2), high}, run(mE12, last, 2), {
        "You have the low line and the band's second guitar has the high one.",
        "Climbing cells, still in thirds. Lock the picking together.",
        "Long notes, and you are on top now. Match the vibrato if you can.",
        "The opening tune, with the parts swapped." },
        {harmony=join(high, runs(mE12, fast, 2), runs(mE12, slow), low, {run(mE12, last)}),
         backing={chug("C5"), chug("Bb5"), chug("Ab5"), chug("Bb5","Eb5"),
                  chug("C5"), chug("Bb5"), chug("Eb5"), ring("G5","C5"),
                  ring("C5"), ring("Eb5","Bb5"), ring("Ab5","C5"), ring("Bb5"),
                  chug("C5"), chug("Bb5"), chug("Ab5"), chug("Bb5","Eb5"), ring("C5")}}),
    }}
  end)(),

  { name="Phrygian, and a full solo", target=110, start=70, picks="alternate", takes=true, sections={
    learn({run(P12,"1 2 3 4 5 6 7 8"), run(P12,"8 9 10 9 8 . . ."), run(P12,"8 10 12 10"), run(P12,"9 . 8 .")}, {
      "Lower D to Db and C minor becomes C Phrygian. One fret, and it turns from sad to threatening.",
      "Db sits a half-step above home. Touch it and fall back.",
      "C, Eb, G: your C minor triad, inside the box. These are the safest notes to land on.",
      "Db over the C chord, then C. The most metal two notes there are." },
      {backing={ring("C5"), ring("Db5","C5"), ring("C5"), ring("Db5","C5")}}),
    build(runs(P12, {"8 9 10 9 8 7 8 9", "13 12 11 10 12 . . .", "8 9 10 11 12 13 14 15", "12 . 10 . 9 . . ."}), {
      "Circle around C, using Db above and Bb below.",
      "Land on G as the chord changes to G. Aim for the landing note and let the rest get you there.",
      "One octave of Phrygian, C to C.",
      "G and Eb fit the Eb chord, then Db as the chord drops to Db." },
      {drums="fast", backing={"X:C5 X:C5 X:C5 X:C5 X:C5 X:C5 X:C5 X:C5", "X:Ab5 X:Ab5 X:Ab5 X:Ab5 X:G5 X:G5 X:G5 X:G5",
                "X:C5 X:C5 X:C5 X:C5 X:C5 X:C5 X:C5 X:C5", "X:Eb5 X:Eb5 X:Eb5 X:Eb5 X:Db5 X:Db5 X:Db5 X:Db5"}}),
    piece("Peasant Fire, the solo", {
      runs(P12, {"8 . . . 10 . 9 .", "13 . . . 12 . . .", "8 . . . 10 . 12 .", "10 . . . 9 . . ."}),
      runs(P12, {"8 9 10 9 8 7 8 9", "13 12 11 10 12 . . .", "8 9 10 11 12 13 14 15", "12 . 10 . 9 . . ."}),
      runs(E12, {"11v . . . . . 10 .", "8b . . . 9 . 8 .", "6 . 7 8 9 . . .", "8 . . 7 . . 6 ."}),
      runs(E12, {"11 . 12 . 11 . 10 .", "10b . . . 11 . 9 .", "8 7 6 7 8 . 9 .", "8 . . 7 . . 6 ."}),
      runs(P12, {"15 . . . 14 . 15 .", "13 . . . 14 . . .", "12 13 14 13 12 11 10 9", "10 . . . 9 . . ."}),
      runs(P12, {"8 . . . . . . .", "9 . . . 11 . . .", "12v . . . . . . .", "9v . . . . . . ."}),
      runs(E12, {"3 2 1 4 3 2 5 4", "3 6 5 4 7 6 5 8", "9 10 11 12 11 10 9 .", "8 . 6 . 7 . 9 ."}),
      runs(E12, {"11v . . . . . 10 .", "8b . . . 9 . 8 .", "11 10 9 8 7 6 5 6", "8 . . 7 . . 6 ."}),
    }, run(E12,"6v . . . . . . ."), {
      "Your rhythm song from the other workout is the backing. Start with long notes that spell the chords.",
      "The line from Build. The landing notes are G, then Db.",
      "Chorus: back to pentatonic, with bends. Big and simple beats busy here.",
      "Chorus again, bending up to C at the top.",
      "Second verse, starting high and falling the whole way.",
      "Breakdown. Db over Gb, F over F, and a lot of space.",
      "Groups of three from level 2, climbing into the last chorus.",
      "Everything at once, then home. When this feels easy, ignore the notes and play your own." },
      {backing=song.bars, styles=song.styles}),
  }},
}
end
