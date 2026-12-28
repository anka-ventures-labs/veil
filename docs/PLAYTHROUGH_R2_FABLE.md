# Veil of the Mandate — Round 2 Playthrough & Holistic Critique (Fable)

**Build:** `HEAD` `122185b` on `claude/gifted-johnson-78beq0` · **Date:** 2026-12-28 · **Scope:** audit only, no code or story file touched.

**How this was done, so you can weigh it.** I went through the whole game in play order from the data the game runs on (all 72 missions, 158 cutscenes, talks, tales, papers, lessons, barks, epilogue) and the code that stages it, then rendered 60-odd frames through `tests/scene_views.gd` and `tests/act_views.gd` and looked at them. I did not hold a controller. Two consequences:

- Timings are computed from the data (`cinema.gd:340` line timing, shot `time` values, step distances), not stop-watched.
- The cutscene harness renders a scene without the mission state that precedes it. Where that could change the picture (the blackout in `end_lights_out`), I say so and mark it **verify in play**.

Everything Round 1 flagged as P0 and that I re-checked is fixed at this commit (Wu duel hint, Cao guard hours, `court_opens` chain, `fen_tools` gate, Cao doubles on the act card, `ledge`/`boat` hours, the solo fallback endings). This report is about what is left once the game no longer breaks: whether it is good.

---

## 1. Executive assessment

**The short version.** The systems are ahead of the fiction, and the fiction is ahead of the pictures. Underneath, this is a real stealth sandbox with a clock, light, disguise, a reputation that spreads through barks and street talk, and five endings that are the best writing in the project. On top of it sit two layers that currently let it down:

1. **The scripted "Delta Force from the future" layer tells instead of shows.** The premise is repeated in dialogue dozens of times and almost never put on screen. The two missions built to be its peak last about a minute each and their payoff cutscenes contradict their own text.
2. **The cutscene layer is 75 minutes of people standing still.** 90% of talking shots have no movement of any kind, 93% frame one face, and not one piece of the evidence the mystery turns on is ever shown.

A veteran player would say after the first hour: *good bones, lovely journal, I have been told four times that there are no power lines, and I have not yet been allowed to do anything clever.*

### Top 10 findings

| # | Sev | Finding | Why it matters |
|---|-----|---------|----------------|
| 1 | **P0** | **Neither showcase set-piece is a set-piece.** `lights_out` is two E-presses about 10 m apart; the four watchmen only spawn *after* the yard is dark. `kill_box` is one step in an open plaza with no gate and no walls, and its three ambush lines are spoken to an empty yard before the player arrives. | These are the two missions that exist to sell the fantasy. Right now they are the weakest missions in the game. |
| 2 | **P0** | **The payoff cutscenes contradict the play.** `end_lights_out` shows four lit guards in a yard that is not dark, with no night-vision look, and Tang taunts them aloud. `end_kill_box` shows five bodies for "eight spears", in flat daylight, and Tang says "Fresh magazine seated" even after a bare-handed clear. | The reward for the power fantasy is a scene that says the fantasy did not happen. |
| 3 | **P0** | **Cutscenes are static singles.** 158 scenes, 74.6 min. 467 of 520 talking shots (90%) have no act, pose, walk or fall. 484 (93%) frame one face. 126 scenes (80%) share one shape: fade in, singles, fade out. | An hour and a quarter of this reads as a visual novel with a 3D backdrop, not a GTA-class game. |
| 4 | **P0** | **The contrast is not on screen.** Tang is 1.78 m against a 1.675 m average, wears a topknot in every frame and a farmer's robe in most. Imperial guards are 1.73–1.79 m; General Wu is 1.78 m. Dialogue calls him a giant, a head taller than any soldier, nine feet tall. The Delta team in `storm` reads as five hooded monks in a cart. | The whole pitch is "he does not belong here". In silhouette he belongs here completely. |
| 5 | **P1** | **The mystery answers its questions before asking them.** Cao is named as the man running the Secretariat in Act 2 (`talks.json:27`), again in `beds`, and shown giving the order in `end_act_2`. Zhao's vermilion mark is stated in Lin's ending before `end_act_4` reveals it. "The Emperor winters in Lingzhou" is said at least five times before the gate scene reveals it. | Act 3's "whose hand wrote this?" and Act 4's two reveals have no question left in them. |
| 6 | **P1** | **The time-travel realization is skipped, then over-explained.** `wake` ("is this a re-enactment?") goes to `grave` minutes later ("eleven hundred years from here") with no evidence in between. After that the same proof is recited: "No power lines" ×6, boots ×7, "sorcerer" ×5. The era itself is inconsistent (eleven centuries back vs eleventh century). | The one beat a time-travel story must earn is absent; the beats it should play once are played six times. |
| 7 | **P1** | **The main-path voice regressed.** `docs/STORY.md` says "Dry, short, kind… No speeches." Main-path lines are now recap speeches with fixed tags ("the carter's little girl in bed six" ×8, "strange foreign knot" ×4) and mission blurbs in trailer voice ("bombshell", "cracked the lie wide open"). The side-mission endings still have the dry voice and are plainly better. | The game has two writers' voices and the worse one is on the critical path. |
| 8 | **P1** | **The opening hour is chores.** About three minutes of cutscene before first input, then fetch water, carry, eat, walk, inspect, climb 363 m, shoot three jars. First real choice (`thunder`) at 20–25 min; first infiltration (`second_column`) at 45–60 min. The crash is not playable. | A prestige stealth game should let you be dangerous in the first ten minutes. |
| 9 | **P1** | **The HUD is clean but shows everything at once**, and it gives away stealth. Four navigation aids run together; the objective panel always shows full help text; the minimap draws every guard within 80 m with a vision cone "whether he can be seen or not" (`ui/minimap.gd:63-66`). There is no on-screen state for night vision or a blackout. | Scouting, the thing binoculars and the ledge mission teach, is made pointless by the radar. |
| 10 | **P2** | **The boss template repeats.** Five of the named targets resolve as "shoot from perch X during hours Y" or the same kill / expose / persuade triple. The same lamp-and-night-vision sentence is pasted into about a dozen help texts. | By Act 3 the player has solved the game's one puzzle shape. |

**What is working and should be protected:** the systemic legend (barks, street remarks, legend stages, the stage play), the home/stay endings and epilogue, the untouched side-mission endings, the journal design, the binocular view, the Tian household's concrete stakes.

---

## 2. Visuals, cinematography and HUD

### 2.1 The numbers

Computed over all four cutscene files (`game/story/cutscenes.json`, `game/story/endings.json`, `places/border/story/cutscenes.json`, `places/capital/story/cutscenes.json`).

| Measure | Value |
|---|---|
| Scenes / total running time | 158 / about 4,476 s (74.6 min) |
| Shots | 809 (479 static camera, 330 moving) |
| Talking shots | 520, carrying 599 lines |
| Talking shots with no act, pose, walk or fall | **467 (90%)** |
| Talking shots framing a single face | **484 (93%)** |
| Talking shots at FOV 25–29 | 434 (83%) |
| Shots with any blocking action at all | 50 (6%) |
| Shots with a sound cue | 27 |
| Shots using `eyes` (look direction) | 6 |
| Scenes shaped fade-in → singles → fade-out | 126 (80%) |
| Scenes with no fixed `hour` | 72 |

The engine is not the limit. `game/cinema.gd` supports `go`, `act`, `pose`, `fall`, `eyes`, moving cameras with `then`, sound cues and per-shot lamp control. The scenes simply do not use them.

### 2.2 What the frames show against what the script says

| Scene | Script | Frame |
|---|---|---|
| `storm` (`cutscenes.json:2-4`) | Delta team in a vehicle, "Brake! Brace!" | Five near-identical figures in black hoods and red scarves, seated calmly in a boxy tan open vehicle. Owens cannot be told apart. No motion, no dust wall, no panic. Reads as monks in a cart. |
| `found` (`:5-7`) | Lan finds a wounded stranger in the turnip field after a freak storm | Lan stands bolt upright in idle pose over a spread-eagled body. The field is bare cracked sand between dunes. No blood, no wreckage, no door, no case. Clear blue sky. Tian delivers a 17-second monologue in A-pose. |
| `wake` (`:8-14`) | "He's sitting up." | Tang stands upright against an exterior mud wall, already in a farmer's robe with a period topknot. |
| `grave` (`:15-19`) | Tang at Owens's grave | Mid-single of a figure on a bare hill. No grave, post or tag in frame. |
| `after_shot` (`:25-28`) | "His chest just burst." | A soldier says it calmly to camera in an empty yard. No body, nobody running. |
| `reunion` (`:47-50`) | Vega's ward | Warm lantern-lit hospice interior. **The best frame I rendered.** |
| `court_opens` (`:60`) | Zhao at the gate | Good: Zhao in yellow at the gate, porter over-the-shoulder, throne hall behind. |
| `end_act_2` (`endings.json:30-31`) | Cao gives the order | Clean single against red lattice. Fine as a frame, wrong as a story choice (see 3.2). |
| `end_lights_out` (`endings.json:80`) | Pitch-black yard, blinded guards | Guards' faces fully lit warm by the camera fill lamp. Two red lanterns visibly lit down the quay. No green image, no goggles on Tang. The place reads as a canal quay with a water gate, not a salt yard. **Verify in play:** the harness did not apply the blackout, but in play it only douses lamps within 8 m while the shot looks about 25 m down the quay, and the fill lamp is applied regardless. |
| `end_kill_box` (`capital cutscenes:5235`) | Eight spears in a walled yard, gate locked | Wide open paved plaza with gaps between buildings. Five bodies, dropping at once in identical poses. Tang in A-pose, unarmed, blue robe, flat daylight. Then: "Fresh magazine seated." |
| `end_act_4` (`:3594`) | The vermilion mark | Wen in profile against a log wall. No ledger, no red mark. |
| `end_act_4_gate` (`:4050`) | The palace gate "wide open" | Good wide of the gate, but the gate is shut. Crowd evenly spaced, backs to camera, idle. |
| `stage_begins` (`:514`) | Cao at the theatre | Cao against flat red panels. Dark but acceptable. |

### 2.3 Four gaps that cause most of the above

1. **There is no insert shot.** A scene's cast is people only (`game/cinema.gd`, cast via `who`, `role+seed+hold`, or `me`). So the three red stitches, the cart-wheel stamp, Cao's long final stroke, the vermilion mark and the 5.56 case exist only as words. I also found no red-stitched sack prop anywhere in the world. A mystery built on physical evidence never shows the evidence.
2. **Night scenes are lit by the camera.** `cinema.gd:424-431` puts a fill lamp on the camera and raises it in the dark (`BY_NIGHT := 3.2`, `cinema.gd:32`). It keeps faces readable and removes darkness as a subject. For a scene whose point is that nobody can see, it is the wrong default.
3. **Night vision cannot appear in a cutscene.** The goggles overlay is only visible on the bare game page (`game/goggles.gd:33`). The game's most distinctive image, a green-lit yard full of blind men, is unavailable to the one scene that needs it.
4. **Nobody acts while talking.** No facial or emotional pose is used in talk shots, `eyes` is used six times, and a line's screen time is `1.3 + length × 0.056` s (`cinema.gd:340`), so a long line is a long hold on a still face.

### 2.4 Tang and the team as images

- Player height 1.78 m; average man 1.675 m; guards +0.03, captains +0.04, imperial 1.73–1.79, soldiers up to 1.86, Wu 1.78 (`people/stock.gd:238-264`). A 10 cm edge over a farmer and none over a soldier is not "giant".
- The topknot and robe are right for disguise play and wrong for every scene where someone is meant to see a foreigner. In the frames his silhouette is a local's.
- The opening needs the team to look like 2026 for ninety seconds so the rest of the game can miss it. They currently look like the people they are about to land among.

Rumour exaggerating him ("nine feet tall", `places/capital/story/talks.json:115`) is good legend writing. Eyewitnesses saying it to his face is a continuity error.

### 2.5 HUD

Observed in the rendered ledge frame (mission 4, Tang overlooking the levy). On screen at once: ward name, a lesson card, compass and clock, a gold notice bar, a centred step card, the objective panel (title, way, step, three lines of help, "3 other ways", timer), the Trouble panel, minimap, health and stamina, an eight-key strip, and stacked "126 m" target labels overlapping each other.

- **Typography and palette are good.** It looks like one designer made it. The problem is quantity.
- **Objective panel** (`ui/hud.gd:705-769`): the full `help` paragraph is always shown in a 336 px panel. Help texts run to 44 words (`steward/cao`, `second_column/ledger`). It should collapse to title plus step after a few seconds and reopen on a key.
- **Four navigation aids at once:** beacon shaft, ring and chevrons (`game/beacon.gd`), ground arrows (`game/trail.gd`), a gold route on the minimap (`ui/minimap.gd:84-90`) and the compass diamond. The arrows have a setting (`trail.gd:39`); I found no single reduced-HUD preset.
- **Minimap radar** (`ui/minimap.gd:63-66`): every guard within 80 m, seen or not, with a facing cone coloured by alert state. This removes the reason to scout and makes binoculars a formality.
- **No state for the modern kit.** Night vision has no icon, no battery and no cost (`game/goggles.gd`). A blackout has no indicator. Light is reported only as text ("Dark / Half light / In the light, up to N m", `ui/trouble.gd:120-126`). The feature the fantasy rests on is invisible in the HUD.
- **Binocular view** (rendered): the strongest HUD state. Clean vignette, compact objective, clear marking ring. Small faults: the "Marking" label sits under the reticle, and range is printed three times (126 m above, 126 m below, 125 m at the foot).
- **Act title card** (`ui/act_card.gd:14`, `ui/ink.gd:37-40`): the act blurb is drawn with a single-line text call at size 20. Act One's 153 characters touch both screen edges at 1280 px. Acts 4 and 5 (170 and 165 characters) will clip.
- **Journal, Missions tab:** well designed and readable. One fault: the bottom key hints overprint the fourth way row ("Escape close" over "Bribe Kou with your wristwatch").
- **Lesson cards** (`ui/hud.gd:888-901`, 65 rows in `lessons.json`): coverage is now complete, which fixes Round 1, but they arrive as a steady stream of cards beside an already full screen.

---

## 3. Story, emotional arc, mystery and the time-travel spine

### 3.1 The spine as written and as delivered

The design is sound: a small debt (the Tians' seed grain) leads up a chain of paper to a city being starved on purpose, to a Steward who drafts and an Emperor who cannot sleep and signs. A soldier with a way home has to decide whether a place that is not his is his problem. That is a good story and the endings prove the writers can land it.

The delivery has three faults that run through every act.

**Fault 1: the premise is recited, not staged.**

| Device | Count | Where |
|---|---|---|
| "No power lines…" | 6 | incl. `talks.json:103, 116, 215` |
| Boots / black-soled boots | 7 | `talks.json:105` and `:133` use "moulded black-soled boots" word for word in two different mouths |
| "sorcerer" | 5 | `talks.json:117` and others |
| "giant" / "head taller" / "size of him" | 9+ | across acts |
| "You have watched empires rot" said by a boss | 3 | Wu `talks.json:86, 91`; Zhao `:96`; Lin `capital talks.json:115` |
| "no province / no frontier on any map" | 3 | `talks.json:91, 162, 201` |

Six of the clothing observations land in the first ten minutes. Once is characterisation; six times is a checklist. Three different bosses arriving at the same compliment makes them one voice.

**Fault 2: the realization is missing.** `wake` ends with Tang half-believing he is on a film set. A few minutes later in `grave` he states the distance home in years. Nothing in between shows him finding out. Worse, the field notebook inside the case he has not opened since the crash (`game/story/papers.json:2`) already says "eleventh-century China", gives Lingzhou's direction and the gate's closing hour. The player is handed the answer by a prop that cannot know it.

**Fault 3: facts do not agree with each other.**

- *When:* the Act One card says "eleven centuries from home" (`missions.json:3`), others say "eleven hundred years" and "a thousand years", four lines say "eleventh century" (`talks.json:218, 235, 238`; `epilogue.json:2`). Eleven centuries back from 2026 is the 920s, not the eleventh century. Pick one and sweep.
- *Where:* Lingzhou is "sixty li south" (`talks.json:104`), "west of Stone Ford" (`papers.json:2`) and "an hour's walk" (`endings.json:11`). Sixty li is about thirty kilometres.
- *Who knew what:* Wu "never got an answer" from the palace, yet `end_act_2` shows Cao ordering riders to Wu.

### 3.2 Act by act

**Prologue and Act 1, Stone Ford.** The strongest material is the household: a turnip field, a family that feeds a stranger, a levy that takes the seed. The stakes are small enough to care about. The weakest is the first five minutes of picture (2.2) and the skipped realization. `thunder` is the right first climax: one shot, four ways, an honest consequence. Its five ending variants (`endings.json:5-10`) are nearly the same nine-shot scene and run about 50 s each. `mountain_kept` and `barrow` are fine quiet beats but sit between the player and their first real decision.

**Act 2, Lingzhou.** The ledger with a second column is a good, physical clue and the mission built on it (`second_column`) is the game finding its feet. `names` and `only_door` work. Vega's ward gives the act a face. Then the act gives away the whole plot:

- Ma Kuan, a boatman, tells you the Emperor is in town and Cao runs the Secretariat in Yunjing (`talks.json:27`).
- `beds` has a clerk say "leave the date blank for the Grand Steward".
- `end_act_2` (`endings.json:30-31`) cuts to a named Cao in the West Hall ordering the roadblock.

The villain reveal at an act break is a legitimate thriller move. Here it costs you Act 3's central question and is not paid for with dread, because the scene is one static single.

**Act 3, the border.** Wu is the most complete antagonist: a man starving his own soldiers on orders he cannot verify. The duel and the caravan raid give the act different verbs. What undercuts it: the player already knows whose hand the orders are in, so Su Yin's handwriting comparison confirms rather than reveals. Pike is the act's emotional chance and it is rushed. One conversation, one choice, and a man who deserted his team is forgiven or not. `first_horse` is still a side mission (`missions.json:380-388`) in an act that assumes you can ride.

**Act 4, Yunjing.** The capital has the best set dressing and the theatre play about the Ghost is the cleverest idea in the script: the legend has outrun the man and he has to watch it. Lin's archive and the Cao doubles are good stealth premises. Two reveals are meant to close the act and both are pre-spent: Lin's own ending says "Cao drafts the orders — Emperor Zhao's vermilion mark makes them law" (`capital cutscenes:1460`, scene at `:1338`) before `end_act_4` discovers the mark, and the Emperor's whereabouts have been common knowledge since Act 2. One leftover: the Act 4 legacy `ends` text still says Cao's boat "never left the river" (`missions.json:6`).

**Act 5, the chair and the weather.** This is where the game is good. Zhao works because his lines are small ("I slept six hours… my physician woke me"). `end_weather_home` ("knock on a four-year-old's door"), the red thread in the seat-belt buckle (`tales.json`, `home`) and Tian shouting for his nephew (`stay`) are specific, quiet and earned. The epilogue rows (`game/story/epilogue.json`) keep that voice: consequences told as one image each. This is the register the rest of the main path should be rewritten toward.

### 3.3 The mystery as a ledger of questions

| Question | Intended reveal | First answered | Gap |
|---|---|---|---|
| Who is taking the grain twice? | `second_column`, Act 2 | same | none; works |
| Who writes the unsigned orders? | Su Yin's handwriting, Act 3 | `talks.json:27` and `end_act_2`, Act 2 | a full act early |
| Whose seal makes them law? | `end_act_4` | Lin's ending, `capital cutscenes:1460` | a mission early, by a side route |
| Where is the Emperor? | `end_act_4_gate` | Ma Kuan, Act 2, then four more times | two acts early |
| Why would an Emperor starve a city? | `chair`, `empty_granary` | same | none; works |

On top of the leaks, act cards and mission `why` blurbs summarise what you are about to find in trailer voice: "dropped a bombshell" (`missions.json:94`), "cracked the lie wide open" (`:101`), "full machine laid bare" (`:177`), "final bombshell" (`:183`). Mission blurbs average 41 words. They should state what Tang knows and wants, not what the player is about to feel.

### 3.4 Emotional through-lines

- **Owens's daughter.** Planted in the storm (the birthday cake) and paid off very well at the end. Between those points she is absent from the main path. `owens_letter` is a side mission of two interactions. This is the reason to go home; it needs one beat per act on the critical path.
- **The Tians' seed grain.** The best-handled thread. Concrete, visible in the endings, and the reason "stay" is a real option.
- **Vega and Pike.** Vega has a place, a job and a point of view. Pike has an explanation. He needs time on screen before the choice, and the choice needs a cost either way.
- **The starving city.** Carried by systems (prices, remarks, the hospice), which is right, and by one tag line repeated eight times, which is not. One named child seen three times beats "the carter's little girl in bed six" said eight times.
- **The sleepless Emperor.** Lands. Do not add to it.
- **Home or stay.** Lands at the end because both sides were given something specific. It is barely present as a pressure in Acts 2–4.

### 3.5 The Ghost legend

Two layers, and they pull against each other.

**The systemic layer is the best thing in the game.** Fear and fame move a legend through four stages (`game/legend.gd`); guards bark specific superstitions when a lamp dies or a shot comes from nowhere (`calls.json`; triggers at `game/player/rifle.gd:569-571`, `game/watch/guard.gd:115-117, 457`, `game/player/fight.gd:1112-1123`, `game/player/throwing.gd:160`); townspeople repeat it by stage (`remarks.json:15-17`); it ends up on a stage. That is organic. It comes from what the player did.

**The scripted layer narrates it for him.** Tang says, aloud, to four armed men he is hiding from, "Four spears in pitch darkness, and none of you can see two feet past your own hands" (`endings.json:80`). He says "These men really have no idea what century they just picked a fight with" (`capital cutscenes:5391`). The mission text says it too (`missions.json:424`). A professional does not explain the joke, and a legend is what other people say. Every line where Tang describes his own advantage should go to a frightened witness or be cut.

---

## 4. Gameplay pacing, set-pieces and onboarding

### 4.1 The opening hour

| Minute (est.) | What the player does |
|---|---|
| 0:00–3:00 | Watches: `storm` (87 s), act card, `found` (38 s), `wake` (59 s) |
| 3–10 | `warm_room`: fetch water, carry, eat (`missions.json:11-18`) |
| 10–15 | `two_of_you`: walk to the grave, inspect |
| 15–22 | `mountain_kept`: climb 363 m, shoot three wine jars at 50 m |
| 22–30 | `thunder`: first decision with consequence |
| 30–45 | `barrow`, road to Lingzhou, `teahouse` |
| 45–60 | `second_column`: first infiltration |

Problems:

- **No input for three minutes, and the event is the best action beat in the story.** The crash should be played: thirty seconds of driving into a wall of dust teaches movement and camera and gives the team faces.
- **The first twenty minutes are errands with a locked case on your back.** The player is a Delta operator and is asked to carry water. One beat of that is charm; three missions is delay.
- **The rifle is introduced on wine jars.** The first modern shot in this world should be an event. Fold the zeroing into `thunder`, or make the first shot cost something.
- **Lessons** cover everything now and arrive as many cards. Teach by one forced use in context, then get out of the way.

### 4.2 `lights_out` — Lights Out in the Salt Yard (`missions.json:419-423`, `scenes.json:28`)

What happens, read from the data:

1. The mission starts itself when `teahouse` ends (`game/missions.gd:220`). Nobody asks Tang for anything. He simply knows about grain receipts in a salt yard.
2. Step `dark`: after 20:00, press E on one "master lantern", or have every lamp within 8 m out. One interaction.
3. Only now do the four watchmen exist. Step `take` runs `scene salt_blackout` in its `on`. The player never sees the lit yard with guards in it, so there is no problem to solve and no before/after.
4. The guards' four lines fire on timers at 2, 8, 15 and 22 s from spawn. They do not react to anything.
5. The tally is at offset `[5, 0, -2.5]` with a reach of 6 m. The guards stand at z 6.8 to 10.1, on the other side of the store. "Slip past them" is optional. One more interaction.
6. `strike salt_blackout` removes the guards. The ending recasts four new ones.

That is roughly a minute of play once you are at the yard at night. Further:

- The blurb promises "spears and crossbows". There are no crossbows.
- The tally gives no paper and no fact that anything else reads. It has no consequence.
- Night vision is free, unlimited and has no HUD state, so darkness costs the player nothing and the guards everything. There is no tension to manage.
- The mission teaches nothing new: the same "shoot lamps, use night vision" sentence is already in about a dozen earlier help texts.

**Is it a peak "they have no idea" set-piece? No.** It is a switch and a pickup with a caption.

**What it should be.** A giver at dusk and a look at the problem from a roof: a lit yard, patrols, a platform with two crossbowmen. Five or six lamps that must go out one by one, each changing a patrol. Guards who answer the dark in stages: one lights a torch, one goes for the gate bell, one freezes. A tally that becomes a paper used later (Shen's or Jin's exposure). An ending in green, with no fill lamp, where Tang says nothing and the last line is a guard's: he was standing right there.

### 4.3 `kill_box` — Eight Spears in a Yard (`missions.json:424-427`, `scenes.json:29`)

1. Starts itself when `ears` ends. The journal tells Tang it is a trap and to walk in. An ambush the victim is briefed on is not an ambush.
2. The scene spawns when the mission begins (`game/scenes.gd:91-104`) and its `says` timers run from then (`scenes.gd:222-247`): "Keep still. He walks in, that gate shuts behind him…" at 1 s, then 6 s, then 11 s. They are audible within 45 m. The player is elsewhere in the capital. Nobody hears the setup.
3. There is no gate, and `guild_yard` is an open exchange court. In the frame it is a plaza with gaps between buildings. Nothing shuts. The player can also stand outside and shoot in.
4. `attacks: 18` means eight men rush when he is within 18 m. One wave, no phases, no captain behaviour, no one breaking and running.
5. No fixed hour, so it usually plays in flat daylight where lamps and night vision are irrelevant.
6. Ending: five bodies, all at once, identical poses; "Fresh magazine seated" whatever was used.

**Is it a peak set-piece? No.** It is a street brawl with a title.

**What it should be.** Bait the player believes (a note in Su Yin's or Wen's hand asking for a meeting at dusk). A real walled court. A `meets` intro when he steps in, with the gate shutting behind him and the captain's lines said to his face. Two crossbows on the wall so the first second is a decision. A break point at four down where the rest run for a gate that is now their problem. The captain left alive to choose: spare him and the story travels (fame), or do not (fear). An ending that branches on how it was done, shows as many bodies as there were, and again gives the last word to a witness.

### 4.4 Bosses and repetition

- Jin, Lin, Wu, Zhao, Cao and the paymaster all offer a kill route of the form "from this perch, between these hours" and most add the same expose and persuade pair (`game/story/options.json`). The first time, with Shen, it is a strong statement of intent. By the fifth it is a form to fill in.
- The targets differ in character far more than in play. Wu's duel is the only boss with a verb of his own. Give each one: Lin's archive as a pure no-kill reading puzzle against a clock, Cao's doubles as an identification problem for the binoculars, Zhao as a conversation you can only reach unarmed.
- Night vision plus shooting lamps solves most night infiltrations in the same way, at no cost.

### 4.5 Immersion breaks and missed opportunities

- Missions that begin by themselves with no giver (`lights_out`, `kill_box`) feel like items on a list in a game whose main path is otherwise given by people.
- The radar minimap (2.5) and the permanent help text play the game for you.
- 43 side missions against 29 main is generous, and the side endings are well written. Several are thin fetches; the good ones (`wolf_well`, `toll_post`, `teachers_box`, `swallow_race`) deserve to be on the critical path more than `barrow` does.
- **Missed:** the modern kit is never scarce. No battery, no visible cost to a spent magazine in the story, nothing that runs down. The quiet horror of this premise is that every round fired is gone for a thousand years. Even one line and one counter would change how every fight feels.
- **Missed:** nobody in the world ever handles a modern object on screen. A child with the wristwatch, Lan turning a brass case over, a guard captain holding a spent flashbang body. The insert-shot gap (2.3) is also a gameplay-fiction gap.

---

## 5. Prioritized action table

Owner tags: `[Neon]` writing and non-visual data; `[Opus/Fable/Astra]` visual, UI, cutscene staging and mission staging.

| # | Sev | File / ID | Owner | Recommendation |
|---|-----|-----------|-------|----------------|
| 1 | P0 | `game/story/missions.json:419-423` `lights_out`; `scenes.json:28` | [Opus/Fable/Astra] | Rebuild as a staged mission: give it a quest-giver; spawn the watchmen in the lit yard at mission start; require several lamps, not one master lantern; key guard lines to the blackout, not to a spawn timer; put the tally behind the guards. |
| 2 | P0 | `game/story/missions.json:424-427` `kill_box`; `scenes.json:29` | [Opus/Fable/Astra] | Move to a walled court with a gate that closes; replace the timed `says` with a `meets` intro on entry; fix an evening hour; add wall crossbows, a break point and a surviving captain with a spare/kill choice. |
| 3 | P0 | `game/story/endings.json:80` `end_lights_out` | [Opus/Fable/Astra] | Restage dark: fill lamp off for the scene, lamps out to the depth of the shot, night-vision look on Tang's shots. Cut Tang's line; end on a guard. |
| 4 | P0 | `places/capital/story/cutscenes.json:5235` `end_kill_box` | [Opus/Fable/Astra] | Eight bodies or matching survivors, staggered falls, fixed hour. Branch the scene on how the yard was cleared. Remove "Fresh magazine seated" from the bare-handed path. |
| 5 | P0 | `game/cinema.gd` (cast and shot model) | [Opus/Fable/Astra] | Add a prop/insert primitive and a per-scene switch for the camera fill lamp (`cinema.gd:424-431`) and the goggles look (`game/goggles.gd:33`). Then shoot the five evidence inserts: red stitches, cart-wheel stamp, Cao's stroke, vermilion mark, 5.56 case. |
| 6 | P0 | `people/stock.gd:238-264`; player model | [Opus/Fable/Astra] | Make Tang read as foreign in silhouette whenever undisguised: taller and broader, cropped hair, kit shape. Keep the topknot and robe as the disguise state only. |
| 7 | P0 | `game/story/cutscenes.json:2-14` `storm`, `found`, `wake` | [Opus/Fable/Astra] | Restage the first three scenes: modern uniforms and a recognisable vehicle; a dust wall and motion; wreckage and blood in the field; Lan kneeling; Tang actually on a bed. These are the game's first impression. |
| 8 | P0 | All four cutscene files | [Opus/Fable/Astra] | Blocking pass on the 20 scenes that matter most (act openers and endings, boss confrontations, home/stay). Target: every talking shot has one action or a two-shot; cut running time by a third. |
| 9 | P1 | `game/story/talks.json:27`; `cutscenes.json` `beds` (~:55); `endings.json:30-31` | [Neon] | Stop naming Cao before Act 3. Ma Kuan knows "someone in the Secretariat". `beds` says "the hand that drafts these". `end_act_2` shows a hand, a brush and a seal, not a named face. |
| 10 | P1 | `places/capital/story/cutscenes.json:1460` | [Neon] | Remove the vermilion mark from Lin's ending so `end_act_4` owns it. |
| 11 | P1 | `talks.json` and cutscenes, Emperor's whereabouts | [Neon] | Keep "the Emperor winters in Lingzhou" as rumour once, contradicted once, so the gate scene is a reveal. |
| 12 | P1 | `game/story/cutscenes.json:8-19` `wake` → `grave`; `papers.json:2` | [Neon] + [Opus/Fable/Astra] | Write and stage one wordless realization beat between them (night sky with nothing moving in it, a dead radio, a coin with a reign name). Rewrite the field note so it contains only what a 2026 notebook could. |
| 13 | P1 | `missions.json:3`; `talks.json:215, 218, 235, 238`; `epilogue.json:2` | [Neon] | Choose one date and sweep: either "eleventh century" and "about a thousand years", or a tenth-century setting and "eleven centuries". |
| 14 | P1 | `talks.json:104`; `papers.json:2`; `endings.json:11` | [Neon] | Fix the geography of Stone Ford to Lingzhou to one direction and one distance. |
| 15 | P1 | `talks.json:103, 105, 116, 117, 133, 135, 215` and others | [Neon] | Cut the repeated proofs: "No power lines" to one use, boots to one, "sorcerer" to one. Give each of Wu, Zhao and Lin a different reading of Tang instead of the shared "empires rot" line (`talks.json:86, 91, 96`; `capital talks.json:115`). |
| 16 | P1 | Main-path talks and endings since `7ea9f57` | [Neon] | Voice pass back to the `docs/STORY.md` rule. Use the side-mission endings and `epilogue.json` as the reference register. Remove fixed tags ("bed six", "strange foreign knot", `endings.json:16-17`). |
| 17 | P1 | `missions.json:94, 101, 177, 183` and act `line` rows `:3-7` | [Neon] | Rewrite blurbs to what Tang knows and wants, under 25 words. No "bombshell". Fix the stale Cao text at `:6`. |
| 18 | P1 | `capital cutscenes:5391`; `endings.json:80`; `missions.json:424` | [Neon] | Remove every line where Tang states his own advantage. Reassign to witnesses or cut. |
| 19 | P1 | `ui/minimap.gd:63-66` | [Opus/Fable/Astra] | Show only guards the player has seen or marked. Unseen guards are what binoculars are for. |
| 20 | P1 | `ui/hud.gd:705-769` | [Opus/Fable/Astra] | Collapse the objective panel to title and step after a few seconds; help on a key. Add a reduced-HUD preset that leaves one navigation aid on. |
| 21 | P1 | `game/goggles.gd`; `ui/hud.gd`; `ui/trouble.gd:120-126` | [Opus/Fable/Astra] | Give night vision an on-screen state and a limit (battery or noise). Give light and blackout a visual indicator instead of a text line. |
| 22 | P1 | `ui/act_card.gd:14, 17`; `ui/ink.gd:37-40` | [Opus/Fable/Astra] | Wrap or shorten the act blurb; Acts 4 and 5 clip at 1280 px. |
| 23 | P1 | Prologue; `missions.json:11-33` | [Opus/Fable/Astra] + [Neon] | Make the crash playable. Compress `warm_room`, `two_of_you` and `mountain_kept` into one mission so `thunder` arrives inside ten minutes. |
| 24 | P1 | `missions.json:380-388` `first_horse` | [Neon] | Move onto the main path before Act 3. |
| 25 | P1 | `owens_letter`; Acts 2–4 main path | [Neon] | Put one Owens's-daughter beat per act on the critical path; give Pike a second scene before his choice. |
| 26 | P2 | `game/story/endings.json:5-10` `end_thunder_*` | [Opus/Fable/Astra] | Share the common shots and vary only the two that differ. Each should look different, not just read different. |
| 27 | P2 | `game/story/options.json` (Jin, Lin, Wu, Zhao, Cao) | [Opus/Fable/Astra] + [Neon] | Give each target one route no other target has. Stop pasting the lamp-and-goggles sentence into help texts. |
| 28 | P2 | `ui/book.gd` Missions tab; `ui/hud.gd:967-992` | [Opus/Fable/Astra] | Stop key hints overprinting the fourth way row. Print range once in the glass and move "Marking" clear of the reticle. |
| 29 | P2 | 72 scenes with no `hour` | [Opus/Fable/Astra] | Fix an hour on every scene whose mood depends on light. |
| 30 | P2 | `game/story/lessons.json` | [Neon] | Replace card runs with one forced use in context per skill. |

**Suggested order:** rows 1–4 and 9–11 are data-only and can ship first; they fix the two flagship missions' logic and the three leaks. Rows 5–8 need the small cinema additions and are the largest visible gain. Rows 12–18 are one writing pass.
