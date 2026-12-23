-- Dyads and triads, levels 2 to 8.
return function(M)
local learn, build, piece, shape = M.learn, M.build, M.piece, M.shape

-- thirds on the F and Bb strings, and the same notes flipped into sixths
for _, t in ipairs({
  {"3G","G-Bb third",7,"5/2 4/0"}, {"3Ab","Ab-C third",8,"5/3 4/2"}, {"3Bb","Bb-D third",10,"5/5 4/4"},
  {"3C","C-Eb third",0,"5/7 4/5"}, {"3D","D-F third",2,"5/9 4/7"}, {"3Eb","Eb-G third",3,"5/10 4/9"},
  {"6G","G-Eb sixth",3,"5/2 3/0"}, {"6Ab","Ab-F sixth",5,"5/3 3/2"}, {"6Bb","Bb-G sixth",7,"5/5 3/4"},
  {"6C","C-Ab sixth",8,"5/7 3/5"}, {"6D","D-Bb sixth",10,"5/9 3/7"}, {"6Eb","Eb-C sixth",0,"5/10 3/9"},
  -- tense dyads and where they resolve
  {"tt","C-Gb tritone",0,"5/7 4/8"}, {"fifth","C-G fifth",0,"5/7 4/9"},
  {"hGAb","G-Ab half-step",0,"3/4 2/1"}, {"rGBb","G-Bb third",0,"3/4 2/3"},
  {"hDEb","D-Eb half-step",0,"4/4 3/0"}, {"rCEb","C-Eb third",0,"4/2 3/0"},
  -- triads on the Bb, Eb and G strings
  {"Cm1","Cm root on the bottom",0,"4/2 3/0 2/0"}, {"Cm2","Cm with Eb on the bottom",0,"4/5 3/4 2/5"}, {"Cm3","Cm with G on the bottom",0,"4/9 3/9 2/8"},
  {"Eb","Eb major",3,"4/0 3/0 2/0"}, {"Ddim","D diminished",2,"4/4 3/2 2/1"}, {"Fm","Fm",5,"4/2 3/2 2/1"},
  {"Gm","Gm",7,"4/4 3/4 2/3"}, {"Ab","Ab major",8,"4/2 3/0 2/1"}, {"Bb","Bb major",10,"4/4 3/2 2/3"},
  {"Fm7","Fm high",5,"4/7 3/5 2/5"}, {"Gm7","Gm high",7,"4/9 3/7 2/7"}, {"Ab10","Ab high",8,"4/10 3/9 2/8"}, {"Bb7","Bb high",10,"4/7 3/7 2/7"}, {"Eb5","Eb high",3,"4/5 3/4 2/3"},
  -- C minor triads on other string sets, named by the CAGED shape around them
  {"Elow","Cm, E shape, low",0,"5/2 4/2 3/0"}, {"Emid","Cm, E shape, middle",0,"4/2 3/0 2/0"}, {"Ehigh","Cm, E shape, high",0,"3/0 2/0 1/0"},
  {"Dhigh","Cm, D shape, high",0,"3/4 2/5 1/3"}, {"Clow","Cm, C shape, low",0,"5/7 4/5 3/4"}, {"Cmid","Cm, C shape, middle",0,"4/5 3/4 2/5"},
  {"Amid","Cm, A shape, middle",0,"4/9 3/9 2/8"}, {"Ahigh","Cm, A shape, high",0,"3/9 2/8 1/7"}, {"Glow","Cm, G shape, low",0,"5/10 4/9 3/9"},
  -- low power shapes for the song
  {"Lo","C5",0,"6/0 5/2 4/2"},
}) do shape("d"..t[1], t[2], t[3], t[4]) end

local function h(a, b) return "X:d"..a.." . . . X:d"..b.." . . ." end
local function whole(a) return "X:d"..a.." . . . . . . ." end
local function q(a, b, c, d) return "X:d"..a.." . X:d"..b.." . X:d"..c.." . X:d"..d.." ." end
local function push(a, b, c) return "X:d"..a.." . . X:d"..b.." . . X:d"..(c or b).." ." end
local function ped(a, b) return "x x X:d"..a.." . x x X:d"..b.." ." end

return {
  { name="Thirds and sixths", target=90, start=60, picks="down", sections={
    learn({h("3G","3Ab"), h("3Bb","3C"), h("6G","6Ab"), h("6Bb","6C")}, {
      "Thirds on two strings. G-Bb is minor, Ab-C is major: the gap between your fingers tells you which.",
      "Every note is from C minor, so the shape changes as you move. Two frets apart is minor, one is major.",
      "Flip a third and it becomes a sixth: Eb-G turned over is G-Eb. Skip a string and mute it.",
      "Sixths sound wider and sweeter. Rest a fingertip on the string between to keep it quiet." }),
    build({q("3G","3Ab","3Bb","3C"), h("3D","3C"), q("6C","6Bb","6Ab","6G"), h("6Ab","6G")}, {
      "Climb in thirds. Keep one finger on the F string as a rail and let the other one adjust.",
      "Down in sixths. The top note is the tune, so let it ring slightly louder.",
      "The guide guitar is out. Say major or minor out loud as you land each third.",
      "If the middle string rings in the sixths, flatten your first finger until it touches it." }),
    piece("Glass Quarry", {
      {q("3G","3Ab","3Bb","3C"), h("3D","3C"), q("3G","3Ab","3Bb","3C"), h("3Bb","3G")},
      {q("3G","3Ab","3Bb","3C"), h("3D","3Eb"), q("3D","3C","3Bb","3Ab"), whole("3G")},
      {h("6Eb","6D"), h("6C","6Bb"), h("6Ab","6Bb"), whole("6G")},
      {q("3G","3Ab","3Bb","3C"), h("3D","3Eb"), q("6Eb","6D","6C","6Bb"), h("6Ab","6G")},
    }, whole("3C"), {
      "A melody in thirds. Two notes at a time is enough to hear the chords underneath.",
      "It climbs one step higher this time, to Eb-G, before coming back down.",
      "Sixths, held long. Same notes, more air between them.",
      "Up in thirds, down in sixths. Ending on C-Eb tells the ear it is minor and it is home." }),
  }},

  { name="Tense dyads", target=90, start=60, picks="down", sections={
    learn({h("tt","fifth"), h("tt","fifth"), h("hGAb","rGBb"), h("hDEb","rCEb")}, {
      "C with Gb, then C with G. Slide one finger up one fret and the whole thing relaxes.",
      "Tension is only useful if you know where it goes. Here the top note moves up one fret.",
      "G against Ab, a half-step apart. The top note jumps to Bb to let go.",
      "D against open Eb. Slide the D down to C and the clash becomes a plain minor third." }),
    build({push("tt","tt","fifth"), push("hGAb","hGAb","rGBb"), push("tt","tt","fifth"), push("hDEb","hDEb","rCEb")}, {
      "Hold the clash for two hits and release on the last. The longer the wait, the bigger the relief.",
      "Play the clash louder than the release. That is backwards from habit, and it works.",
      "The guide guitar is out. Listen for the beating sound inside the half-steps.",
      "Dig in. These shapes sound timid when played politely." }),
    piece("Bad Water", {
      {push("tt","tt","fifth"), "x x x x X:drCEb . . .", push("tt","tt","fifth"), "x x x x X:dhDEb . . ."},
      {push("tt","tt","fifth"), "x x x x X:drCEb . . .", push("hGAb","hGAb","hGAb"), whole("rGBb")},
      {whole("hDEb"), whole("hDEb"), whole("hGAb"), whole("tt")},
      {push("tt","tt","fifth"), "x x x x X:drCEb . . .", push("tt","tt","tt"), h("tt","fifth")},
    }, whole("fifth"), {
      "The tritone leads and the chugs answer. Bar 4 leaves the clash hanging.",
      "Three half-step hits in a row, then a clean third. That is the first real release.",
      "Four bars with no release at all. Hold them and let it get uncomfortable.",
      "Now it resolves. The last fifth feels earned because you waited for it." }),
  }},

  { name="C minor triad, three ways", target=80, start=55, picks="down", sections={
    learn({whole("Cm1"), whole("Cm2"), whole("Cm3"), h("Cm2","Cm1")}, {
      "C, Eb, G with C on the bottom: frets 2-0-0. This is root position.",
      "Same three notes with Eb on the bottom: 5-4-5. Called first inversion.",
      "G on the bottom: 9-9-8. Second inversion. Three notes, three places, one chord.",
      "Coming back down. Look at the shape you are going to before you leave the one you are on." }),
    build({h("Cm1","Cm2"), h("Cm3","Cm2"), push("Cm1","Cm2","Cm3"), h("Cm2","Cm1")}, {
      "Each inversion puts a different note on top: G, then C, then Eb. That top note is your melody.",
      "Three triads in one bar. The rhythm is 3+3+2, straight from the Rhythm workout.",
      "The guide guitar is out. Name the bottom note of each shape: C, Eb, G.",
      "Try Notes on Hidden. You only have three shapes to remember." }),
    piece("Three Doors", {
      {h("Cm1","Cm2"), whole("Cm3"), h("Cm2","Cm1"), "x x x x X:dCm1 . . ."},
      {h("Cm1","Cm2"), whole("Cm3"), push("Cm3","Cm2","Cm1"), whole("Cm1")},
      {whole("Cm3"), whole("Cm2"), whole("Cm1"), push("Cm1","Cm2","Cm3")},
      {push("Cm1","Cm2","Cm3"), h("Cm2","Cm1"), push("Cm1","Cm2","Cm3"), h("Cm3","Cm1")},
    }, whole("Cm1"), {
      "One chord the whole way through. Movement comes from where you play it.",
      "Up through the three doors and back down in one bar.",
      "Starting from the top. The highest shape has the most bite, so let it ring.",
      "Now in rhythm. This is how a single chord becomes a riff." }),
  }},

  { name="All the chords in the key", target=80, start=55, picks="down", sections={
    learn({h("Cm1","Ddim"), h("Eb","Fm"), h("Gm","Ab"), h("Bb","Cm1")}, {
      "Every chord in C minor, all within frets 0 to 4. D diminished is the unstable one: two minor thirds stacked.",
      "Eb is three open strings. Fm is one fret off a flat barre. Small moves, new chords.",
      "Gm to Ab is a half-step in the bass of the key. It is one of metal's favourite moves.",
      "Bb pulls home to Cm. Three major chords, three minor, one diminished: that is the whole key." }),
    build({h("Cm1","Ab"), h("Eb","Bb"), h("Fm","Cm1"), h("Ddim","Gm")}, {
      "Cm to Ab: only one note changes, G to Ab. Leave the other two fingers alone.",
      "Eb to Bb lifts, Fm to Cm sinks. Same key, opposite moods.",
      "The guide guitar is out. Look for the finger that can stay put in every change.",
      "D diminished to Gm sets up the return to Cm. Tension, half-release, home." }),
    piece("Low Cathedral", {
      {h("Cm1","Ab"), h("Eb","Bb"), h("Cm1","Ab"), whole("Gm")},
      {h("Cm1","Ab"), h("Eb","Bb"), h("Fm","Ddim"), whole("Gm")},
      {whole("Ab"), whole("Bb"), whole("Cm1"), whole("Cm2")},
      {h("Fm","Cm1"), h("Ab","Eb"), h("Fm","Ddim"), h("Gm","Bb")},
    }, whole("Cm1"), {
      "Two chords a bar. Let each one ring right up to the change.",
      "Same start, darker turn: Fm to D diminished instead of repeating.",
      "Ab, Bb, Cm: the climb behind a lot of big metal choruses.",
      "All seven chords appear in these last four bars. Listen for D diminished pushing into Gm." },
      {styles={"half","half","half","rock"}}),
  }},

  { name="Triads inside CAGED", target=85, start=60, picks="down", sections={
    learn({h("Elow","Emid"), "X:dEhigh . . . X:dDhigh . . .", h("Clow","Cmid"), h("Amid","Ahigh"), h("Glow","Amid"), h("Cmid","Emid")}, {
      "Hold the open E-shape minor chord. This triad, and the next one, are already inside it.",
      "Top three strings: open is still the E shape. Frets 4-5-3 is the top of the D shape you know.",
      "The C shape, higher up. The low set is thick, and the middle set is clearer.",
      "The A shape at the 7th fret. The middle and top triads both sit in one barre chord.",
      "The G shape at 9 and 10 overlaps the A shape. Neighbouring shapes always share notes.",
      "Back down through C to E. The order up the neck is always E, D, C, A, G." }),
    build({push("Elow","Emid","Ehigh"), push("Dhigh","Dhigh","Cmid"), push("Clow","Cmid","Amid"), push("Ahigh","Amid","Elow")}, {
      "Low, middle, high inside one shape. Same chord, three weights.",
      "Climbing the neck without leaving C minor. Picture the full CAGED chord behind each triad.",
      "The guide guitar is out. Name the shape before you play it.",
      "Low sets for riffs, high sets for leads. You are choosing a tone as much as a chord." }),
    piece("Five Rooms", {
      {push("Elow","Elow","Emid"), h("Ehigh","Dhigh"), push("Elow","Elow","Emid"), whole("Ehigh")},
      {push("Clow","Clow","Cmid"), h("Cmid","Amid"), push("Clow","Clow","Cmid"), whole("Amid")},
      {whole("Ahigh"), whole("Amid"), whole("Glow"), whole("Clow")},
      {push("Elow","Emid","Ehigh"), push("Dhigh","Cmid","Clow"), push("Amid","Ahigh","Amid"), h("Cmid","Emid")},
    }, whole("Elow"), {
      "First room: the E shape, low to high.",
      "Up to the C and A shapes. The tune is the same, and the colour changes.",
      "Slow and high, then sinking through the G shape back to C.",
      "The whole neck in four bars. Look ahead one shape at a time." }),
  }},

  { name="Triads over a pedal", target=95, start=65, picks="down", sections={
    learn({ped("Cm1","Cm1"), ped("Ab","Ab"), ped("Bb","Bb"), ped("Fm","Eb")}, {
      "Chug the low string, then let the triad ring over it. Lift your palm for the triad only.",
      "Ab over a low C: the bass never moves, so the chord above seems to float.",
      "Bb over C has no C in it at all. That distance is what gives it width.",
      "Two triads per bar. The open string gives your fretting hand time to move." }),
    build({ped("Cm1","Ab"), ped("Cm1","Bb"), ped("Cm1","Ab"), ped("Fm","Eb")}, {
      "One guitar doing two jobs: the low string is the rhythm part, the triads are the lead part.",
      "Aim your pick. The chugs are one string, the triads are three.",
      "The guide guitar is out. If the triads sound choked, your palm is still down.",
      "Listen to the top notes of the triads. They make a tune of their own." }),
    piece("Two Weights", {
      {ped("Cm1","Ab"), ped("Cm1","Bb"), ped("Cm1","Ab"), ped("Fm","Eb")},
      {ped("Cm1","Ab"), ped("Cm1","Bb"), ped("Cm2","Cm2"), "X:dBb . . . X:dGm . . ."},
      {whole("Ab10"), whole("Bb7"), whole("Cm3"), whole("Gm7")},
      {ped("Cm2","Fm7"), ped("Cm2","Fm7"), ped("Cm1","Ab"), ped("Bb","Cm1")},
    }, whole("Lo"), {
      "Chug, ring, chug, ring. Keep the two layers clearly different in volume.",
      "The triad jumps to its first inversion at frets 5-4-5 while the pedal stays put.",
      "No pedal now. High triads, one per bar, with the bass and drums holding the floor.",
      "Pedal and high triads together, then back down to where it started." }),
  }},

  { name="Write with them", target=100, start=70, picks="down", sections={
    learn({push("tt","tt","fifth"), ped("Cm1","Ab"), h("Eb","Bb"), q("3G","3Ab","3Bb","3C")}, {
      "Mood one, menace: a tritone that resolves.",
      "Mood two, weight: triads over a pedal.",
      "Mood three, lift: plain major triads.",
      "Mood four, movement: thirds climbing. Four moods, and you can order them any way you like." }),
    build({ped("Cm1","Ab"), push("tt","tt","fifth"), ped("Cm1","Bb"), q("3G","3Ab","3Bb","3C")}, {
      "Weight, menace, weight, movement. The odd bars repeat so the even bars can surprise.",
      "The thirds at the end climb straight back to the start.",
      "The guide guitar is out. Now swap in your own shape for bar 2 or bar 4.",
      "Anything built from C Eb F G Ab Bb will fit. Try something and keep what you like." }),
    piece("Your Move", {
      {ped("Cm1","Ab"), push("tt","tt","fifth"), ped("Cm1","Bb"), q("3G","3Ab","3Bb","3C")},
      {ped("Cm1","Ab"), push("tt","tt","fifth"), ped("Cm1","Bb"), h("Gm","Bb")},
      {h("Ab","Eb"), h("Bb","Cm1"), h("Ab","Eb"), whole("Bb")},
      {ped("Cm1","Ab"), push("tt","tt","fifth"), ped("Cm1","Bb"), q("3G","3Ab","3Bb","3C")},
      {whole("tt"), whole("hGAb"), whole("tt"), whole("hDEb")},
      {h("Ab10","Bb7"), whole("Cm3"), h("Ab10","Bb7"), whole("Cm3")},
    }, whole("Cm1"), {
      "Riff: weight and menace trading bars.",
      "Riff again, opening up at the end to lead into the chorus.",
      "Chorus: major triads ringing. This is the lift.",
      "Riff returns. Change one shape of your own here if you feel like it.",
      "Bridge: nothing resolves. Hold your nerve.",
      "Final chorus, high on the neck. The biggest moment comes last." },
      {styles={"rock","rock","half","rock","half","half"}}),
  }},
}
end
