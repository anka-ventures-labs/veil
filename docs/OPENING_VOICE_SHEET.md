# Voice Sheet — Opening & Act V Finale (`storm`, `found`, `wake`, `last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay`)

This sheet lists every spoken line in *Ghost in the Twelfth Year of Zhao* (48 recorded lines plus 5 new lines to record in `wake` = 53 lines in the opening cutscenes, and 25 recorded lines in the Act V radio/return finale — 78 lines total) in playback order, plus the ambient beds and sound effects in `game/sets/lines/` that would benefit from higher-quality recordings.

## Recording & Installation Workflow

- **File naming:** Save one file per line named `<id>.wav`, `<id>.mp3`, or `<id>.m4a` (matching the `ID` column below).
- **Recording specs:** Clean, dry room (minimal reverb), mono preferred, 44.1 kHz or 48 kHz WAV/FLAC/M4A/MP3. Leave ~0.1–0.2 s of clean room silence at the start and end; do not hard-clip shouts. For Dolan's radio lines in `last_carrier` and `five_seconds`, record clean (any radio-filter EQ can be applied in post or left crisp).
- **Lengths in the tables below** are a guide for the reading, not a floor. The shot is cut to what was recorded; a short word may be short.
- **Installing into the game:** Put your recordings in a folder and run:
  ```bash
  uv run tools/install_opening_voices.py path/to/recordings            # every line there is
  uv run tools/install_opening_voices.py path/to/recordings cake why   # these alone
  python3 tools/install_opening_voices.py --check path/to/recordings   # what is missing
  uv run tools/install_opening_voices.py --report                      # how each installed line is timed
  uv run tools/install_opening_voices.py --words                       # mouths for the squad's lines without recordings
  sh tests/check.sh lipsync                                            # faces against sound, line by line
  ```
  `uv` fetches PocketSphinx, NumPy and soundfile by itself; the game needs none of them. Import the new `.ogg` files afterwards (`tools/play.sh` does it).

### What the installer does

1. **Timing.** `tools/mouths.py` lays the sounds of the *known* words along the recording (PocketSphinx forced alignment) and then moves each m, b and p to where the voice really stops. Words with an unusual reading stand in `SPOKEN` there. A line whose words were changed while recording is aligned to the wrong words: change the script, or record it again.
2. **Trimming.** 0.06 s are left before the first sound and 0.14 s after the last; pauses over 0.8 s are shortened (`pause` in `CUT` for one line).
3. **Sound.** −18 LUFS, 32 kHz mono Vorbis in `game/sets/lines/<id>.ogg`, dry. The truck, the farmhouse, the open field and the radio band are buses made by `game/sets/speech.gd` (`ROOMS`), so never put a radio filter on a recording.
4. **Mouth.** `game/story/performances.json`, one line for each recording: `[seconds, open, round, wide, press, tuck, marks]`, 60 a second, 0 to 100. `marks` holds where the words, the closed lips, the loud vowels, the stresses and the pauses are.
5. **Cut.** The length and lead of the shot, and the moment of whatever belongs to a word in it (`insert`, a radio click). These are judgements, and they stand in the `CUT` table of the installer so that they survive the next recording. Do not change `time` and `lead` of a spoken shot in the JSON: change `CUT`, and install the line again. `wait` holds the silences of one line longer than they were recorded, `air` marks a gasp or a cough, which is no word: the words are aligned beside it, `speech.gd` (`air`) gives it to the mouth and the body, `views` ties the close pictures inside a long shot to its words (the clasps to "clasps", the helmet to "shell").

### How it is played

`game/sets/speech.gd` serves `first_light.gd` and `last_call.gd` alike. The mouth reads its place from the sound that has left the loudspeaker, and after a hitch the picture and the words below follow the voice, not the other way round. A shot with `sentences: true` shows its words below the picture one sentence at a time, each when it is said (`danny`, `watch`). `game/sets/lips.gd` works out what the heads lack when a scene is set up, for the squad's own performers, for the faces that ship in their place and for the stock heads alike; no head has to be made again for it:

- lips that pass each other by about a millimetre on m, b and p, drawn wide, parted to an o, the lower one under the teeth. The line between the lips is found on every head, so a new face needs no numbers of its own.
- the inside of the mouth. The fitted heads run on behind their lips in the plain colour of the skin; that part becomes a red lining, darker farther in. The lamps of a film throw no shadows, so what is in a mouth is turned to the front and is lit from there only. The stray lower teeth of the fitted bodies are taken out (`_clear_mouth` in `people/v32/cast.gd`).

### Where nobody is recorded

Vega in `reunion` and the infirmary, Pike at the powder, and what the two of them confide have words below the picture and no voice. `game/sets/mime.gd` moves their lips and Tang's to those words, from `game/story/mimed.json`. That file is made from the words alone and is found by them: after a change to such a line run the installer with `--words`. A line that is not in it keeps the simple talking jaw everybody in the street has, and `lipsync` says so.

Pictures of every mouth: `tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/mouth_views.gd -- OUT`.

## Cast Guide (Consistent Across Opening & Act V)

Keep the exact same voice actor, age, accent, and vocal colour for `me` (Eli Tang) and `dolan` (Captain Dolan) across both the opening (`storm`, `wake`) and Act V (`last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay`).

| Tag | Character | Age | Accent / Voice | Character Note |
|---|---|---|---|---|
| `me` | Sgt. Eli Tang | Early 30s | General American (Chinese-American, grew up hearing Chinese at home) | Calm, observant, dry; rarely wastes words. In Act V he has lived through a full winter—quieter, steadier, carrying the weight of the people he saved. |
| `owens` | Sgt. Danny Owens | Early 30s | Warm American (Midwest / Southwest) | Driver, easy laugh, doting dad to 4-year-old Grace. |
| `dolan` | Capt. Dolan | 55 (voice) | Crisp General American | Team lead; steady authority that snaps tight when things go wrong. In Act V only minutes have passed for him—relieved, urgently grounding Eli, then quietly rocked when he learns about Danny. |
| `vega` | Cpl. Maya Vega | Late 20s / early 30s | American (El Paso / Southwest) | Squad medic; sharp, understated warmth, quick under pressure. |
| `pike` | Spc. R. Pike | Late 20s | American (working-class / slightly raspy) | Demolitions; dry humour, restless hands. |
| `lan` | Tian Lan | 26 | Natural English (slight warmth, rural northern poise — never caricatured) | Practical, stubborn, tender underneath; misses her brother at the northern wall. |
| `tian` | Old Tian | 72 (voice) | Weathered, grounded English (low, plainspoken farmer's cadence) | Cautious, tired back, deeply protective of his wife and daughter. |
| `zhou` | Auntie Zhou | 70 (voice) | Warm, brisk, no-nonsense English | Runs the hearth; heals first, asks questions second, dry motherly humour. |

---

## Scene 1: `storm` (Inside Chalk Two's Armored Truck — 26 Lines)

Context: Late afternoon, October 17, 2026. Five Delta Force operators in an armored Humvee driving across a western desert highway toward the airfield. Starts warm and relaxed over engine hum; then an ancient wall stands in the desert where this morning there was nothing: all five stare at it, the truck slows, nobody speaks for three and a half seconds. After that the tension only climbs, peaking in a dead stop and a blinding optical shear.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 01 | `ears` | `vega` (Vega) | Danny, is that you with the big ears? | 2.5 s | Late 20s, American, teasing warmth, conversational volume over cabin hum. She's leaning forward looking at Grace's crayon drawing clipped to the sun visor. |
| 02 | `chopper` | `owens` (Owens) | That's a helicopter, Doc. I'm the little guy underneath. | 3.7 s | Early 30s, warm American, amused and proud, easy laugh in the voice, conversational over engine hum. Eyes on the desert road, grinning. |
| 03 | `call` | `me` (Eli) | Did Grace pick up when you called? | 2.3 s | Early 30s, calm General American, gentle smile in the voice, quiet conversational level. Leaning forward from the rear seat. |
| 04 | `fridge` | `owens` (Owens) | Yeah. She put the phone in the fridge. | 2.5 s | Early 30s, warm American, deadpan amusement, conversational. Letting the odd image land for a beat. |
| 05 | `why` | `vega` (Vega) | Why? | 1.6 s | Late 20s, American, genuinely baffled and half-laughing, light conversational volume. |
| 06 | `cake` | `owens` (Owens) | To show me my piece of cake. | 1.9 s | Early 30s, warm American, fond and soft-hearted, slight chuckle. Camera cuts to Grace's drawing on the visor. |
| 07 | `four` | `me` (Eli) | Four already. | 1.6 s | Early 30s, General American, quiet warmth, affectionate, low volume. Reflecting on how fast time goes. |
| 08 | `candles` | `owens` (Owens) | I promised we'd blow out the candles together. | 3.2 s | Early 30s, warm American, quieter and sincere, wistful. Driving home to keep a promise. |
| 09 | `pliers` | `pike` (Pike) | Hey, Tang. Got your pliers? My key clip's jammed with sand. | 3.7 s | Late 20s, American, mildly annoyed/casual, conversational. In the rear center seat, working at a steel key clip on his chest rig that sand has jammed. |
| 10 | `house_key` | `me` (Eli) | Still got your sister's house key on there? | 3.6 s | Early 30s, General American, dry teasing humour, relaxed. Glancing over at Pike's vest. |
| 11 | `jammed` | `pike` (Pike) | And my truck key. It won't open. Guess I'm climbing through a window. | 4.0 s | Late 20s, American, wry self-mocking humour, conversational. Tries the clip once more as the first dust haze gathers outside. |
| 12 | `clock` | `dolan` (Dolan) | Tang. Ten o'clock. What the hell is that? | 2.5 s | 55, crisp General American. Starts as an order ("Tang. Ten o'clock."), and then the discipline slips: he has never seen the like. Not loud. |
| 13 | `wall` | `me` (Eli) | That's... a wall. There are people on top of it. | 3.0 s | Early 30s, General American. He has looked for a long time before he answers. Flat disbelief, a stop after "That's", quieter on the people. |
| 14 | `castle` | `vega` (Vega) | Is that... is that a castle? | 2.1 s | Late 20s, American, hardly above a breath. She hears how mad it is while she says it: the second half comes slower, and it is a real question. |
| 15 | `nowhere` | `pike` (Pike) | Out here? In the middle of the desert? | 3.4 s | Late 20s, American. For once no joke in it: thin, high, looking from the wall to the others for somebody who can explain it. |
| 16 | `desert` | `owens` (Owens) | We drove through here this morning. There was nothing here! | 3.1 s | Early 30s, American, unsettled, voice tighter and faster, medium-loud over rising wind; "nothing" almost cracks. |
| 17 | `third` | `pike` (Pike) | Where's the truck behind us? | 1.8 s | Late 20s, American, sharp alarm, slightly raised voice. Looking out the rear glass—Chalk Three has vanished. |
| 18 | `two` | `dolan` (Dolan) | Chalk Three, this is Two. Come in. | 2.2 s | 55, crisp American, tight radio-discipline voice, firm and clear, slightly louder into the handset. |
| 19 | `gps` | `vega` (Vega) | I've lost the signal too. | 1.6 s | Late 20s, American, clipped worry, medium-loud. Staring at a dead GPS screen as dust swallows the truck. |
| 20 | `line` | `dolan` (Dolan) | Danny, stay on the white line. | 1.9 s | 55, American, urgent command, loud enough to cut through roaring wind and cabin vibration. |
| 21 | `ends` | `owens` (Owens) | It stops. The road just ends! | 1.8 s | Early 30s, American, alarmed shout, strained and fast. The paved highway cuts off into bare dirt ahead. |
| 22 | `brake` | `dolan` (Dolan) | Brake! | 1.6 s | 55, American, sharp, explosive bark—maximum urgency, loud. Truck slams to a skidding halt. |
| 23 | `net` | `dolan` (Dolan) | If anyone can hear me, click your radio three times. | 3.9 s | 55, American, eerie quiet after the engine stops and a distant bronze bell rings; controlled, tense radio call, medium volume. |
| 24 | `signal` | `dolan` (Dolan) | Two long. One short. | 1.6 s | 55, American, deliberate, measured, clear—planting the signal that anchors the whole campaign. |
| 25 | `eli` | `vega` (Vega) | Eli. Look at your hand. | 1.6 s | Late 20s, American, hushed shock, breath caught—low to medium volume. Blue-white light is tearing across Eli's left hand. |
| 26 | `danny` | `me` (Eli) | Owens? Doc? Pike? Captain Dolan? | 7.6 s | Early 30s, American. On his back in the sand after the fall. A gasp first, then four calls, each to another side, each weaker than the last and with silence after it; he coughs before "Pike?". No shout: the last one is hardly more than breath. The gasp and the cough are no words (`air` in `CUT`). |

---

## Scene 2: `found` (Rice Field Outside Stone Ford, First Light — 9 Lines)

Context: Cold winter dawn in Great Zhao, eleven centuries earlier (about 926 AD). Ripe rice, not cut yet, rustles in the frost. Tian Lan and her father Old Tian find an unconscious man wearing impossible 21st-century tactical gear: synthetic camo cloth, plastic quick-release buckles, a glowing wristwatch, and a composite helmet. They have no vocabulary for what they are looking at.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 27 | `father` | `lan` (Lan) | Father! Over here! | 1.6 s | 26, urgent outdoor call across a cold rice field, loud enough to carry 10–15 paces, breathless. |
| 28 | `feel` | `lan` (Lan) | He's breathing. Father—what in heaven's name is he wearing? | 4.1 s | 26, kneeling beside Eli; starts relieved ("He's breathing"), then drops into hushed, genuine shock as her hand hits Kevlar plates and synthetic fabric. Medium-quiet. |
| 29 | `cloth` | `tian` (Tian) | That cloth isn't hemp and it isn't silk. Look at those clasps—no buttons, no ties. | 5.7 s | 72, weathered low voice, baffled and wary, medium-quiet. Staring down at Multicam fabric and polymer fastex buckles he has never seen in his life. |
| 30 | `wrist_light` | `lan` (Lan) | There's a light on his wrist with no flame in it. And that hard shell on his head... | 5.7 s | 26, hushed awe with an edge of fear, trailing off slightly on the helmet. Soft outdoor voice, close to Eli. |
| 31 | `watch_fear` | `tian` (Tian) | Ghost or foreigner, if the guards find him here dressed like that, we're finished. | 5.5 s | 72, tight, low urgency: fear of the county guards, not anger. A protective father weighing real danger. |
| 32 | `brother` | `lan` (Lan) | Ghosts don't bleed on our rice, Father. What if it were my brother? | 3.8 s | 26, first half dry and stubborn (a flash of humour under stress), second half quiet and piercing. Looking straight up at her father. |
| 33 | `lift` | `tian` (Tian) | Try his shoulder. Can you lift him? | 2.4 s | 72, resigned practicality—he gives in without arguing, gruff and direct, medium volume. |
| 34 | `no` | `lan` (Lan) | Not with all this weight strapped to him. | 2.7 s | 26, strained, slightly winded, matter-of-fact. Testing the dead weight of a grown man in body armour. |
| 35 | `cart` | `tian` (Tian) | Then fetch the handcart and two rice sacks. We'll get him home before anyone sees. | 5.5 s | 72, decisive, low and brisk, already planning how to hide him before neighbours pass on the lane. |

---

## Scene 3: `wake` (Inside the Tian Farmhouse, Two Days Later — 13 Recorded Lines + 5 New Lines to Record)

Context: Early morning by a straw-fed hearth. Warm firelight, steaming rice porridge. Eli wakes up in the Tians' son's borrowed homespun hemp coat, forehead bandaged, disoriented. The family's astonishment at his alien gear is still fresh—and now they have to decide what to tell the neighbours and the guards. Right after Tian tells him to keep his sleeve over the glowing wristwatch, Eli asks what year it is and learns he has woken in Great Zhao, in the twelfth year of Zhao.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 36 | `easy` | `zhou` (Zhou) | Easy. You'll pull the stitches out. | 2.4 s | 70, warm, brisk, firm-but-kind indoor voice. Eli tries to sit up too fast; she steadies him without fuss. |
| 37 | `home` | `lan` (Lan) | You're in our house. Two days you've been out. | 3.2 s | 26, calm, reassuring, quiet indoor voice. Standing nearby watching him get his bearings. |
| 38 | `understand` | `tian` (Tian) | Do you understand us? Where on earth did you come from? | 3.7 s | 72, cautious, leaning forward slightly, plainspoken curiosity mixed with wariness. Indoor medium-quiet. |
| 39 | `mother` | `me` (Eli) | Most of it. My mother spoke Chinese at home. | 3.0 s | Early 30s, General American, slightly dry-throated and groggy from two days out, quiet and earnest. |
| 40 | `five` | `me` (Eli) | There were five of us in the truck. Four men and a woman. | 3.8 s | Early 30s, General American, waking up sharper now—anxious to account for his squad, medium-quiet. |
| 41 | `found` | `tian` (Tian) | We don't know what a 'truck' is. We found two men. | 3.4 s | 72, puzzled on "'truck'", then sober and heavy on "We found two men." Quiet indoor voice. |
| 42 | `other` | `me` (Eli) | Where's the other one? | 1.6 s | Early 30s, General American, tense, guarded dread—he hears the weight in Tian's pause. |
| 43 | `walk` | `lan` (Lan) | When you can walk, I'll take you to him. | 2.8 s | 26, gentle, steady, compassionate—sparing him the blow until he's on his feet. Soft indoor voice. |
| 44 | `clothes` | `zhou` (Zhou) | We put you in my son's coat. Your strange clothes broke my scissors, and those tiny metal teeth bit me! | 7.5 s | 70, dry, practical bewilderment with a flash of tart humour: she fought a zipper and tough cloth and is still mildly affronted. Conversational indoor volume. |
| 45 | `watch` | `tian` (Tian) | I hid your vest and that hard shell in the barn. Keep your sleeve over that light. If anyone asks, you're my wife's nephew. Let me do the talking. | 9.2 s | 72, uneasy at first, then firm: he has thought it over and lays down the rules of the house. A glance at Eli's wrist on "that light". |
| 45a *(NEW)* | `year` | `me` (Eli) | Hold on. What year is it? | 1.9 s | Early 30s, General American, quiet and sudden—Eli looks down at the sleeve covering his watch, then up at the mud stove and paper window. Dry-throated, trying to anchor himself. |
| 45b *(NEW)* | `twelfth` | `tian` (Tian) | The twelfth year of Zhao. | 2.1 s | 72, weathered, matter-of-fact indoor voice. Answering a strange question plainly, slightly puzzled he had to ask. Clear and unhurried on "twelfth year of Zhao." |
| 45c *(NEW)* | `song_guess` | `me` (Eli) | Zhao... like the Song Dynasty? Around nine-seventy AD? | 3.6 s | Early 30s, General American. A half-beat pause after "Zhao..." as half-remembered school history surfaces through a headache; starts searching, hears how mad it sounds by "nine-seventy AD?" |
| 45d *(NEW)* | `great_zhao` | `tian` (Tian) | What's 'AD'? Never heard of 'Song,' either. This is Great Zhao—Emperor Zhao is on the throne. | 5.3 s | 72, weathered, dryly baffled with a small flash of wry humour on "What's 'AD'?" and "Never heard of 'Song,' either," then solid, plain bedrock certainty on "This is Great Zhao—Emperor Zhao is on the throne." |
| 45e *(NEW)* | `nineteen` | `lan` (Lan) | Nineteenth of his line. You really don't know where you are? | 3.4 s | 26, quiet, gentle realization—she watches Eli's face and sees he isn't joking. First phrase simple and steady; the question drops softer, leaving a beat of silence before Zhou breaks it on #46 (`name`). |
| 46 | `name` | `zhou` (Zhou) | What's your name, nephew? | 1.7 s | 70, warm, dry smile in the voice—adopting the cover story on the spot as she lifts the porridge bowl. |
| 47 | `name2` | `me` (Eli) | Tang. Eli Tang. | 1.6 s | Early 30s, General American, quiet, grounded, accepting their kindness. |
| 48 | `breakfast` | `zhou` (Zhou) | Well, Eli Tang. Eat some rice before you try to explain the rest. | 5.0 s | 70, warm, wry, hospitable, offering the steaming bowl. Ends the opening on domestic warmth and earned mystery. |

**Staging & installer note for new `wake` shots (`45a`–`45e`):**
- **Exact insertion point:** In `game/story/cutscenes.json` (`wake.shots`), insert five shots directly after `beat: "watch"` (#45) and before `beat: "name"` (#46). No existing recorded lines in `storm`, `found`, or `wake` change.
- **Suggested beats & camera:** Reuse the existing `wake` indoor angles—close on `me` for `year` (glancing from his covered wrist to Tian), over-shoulder on `tian` for `twelfth`, back to `me` for `song_guess`, on `tian` for `great_zhao` (optional reaction cut to `me` on the second sentence), on `lan` for `nineteen` with an extra ~0.8–1.0 s hold/reaction on `me` at the tail so the shock lands before Zhou gently cuts in with `name` (#46).
- **Alignment dictionary (`tools/mouths.py` `SPOKEN`):** Add pronunciations for `"zhao"` (`JH AW`) and `"ad"` (`EY D IY`, or `"a"`/`"d"` if punctuated) before running `tools/install_opening_voices.py`.

---

## Scene 4 (Act V): `last_carrier` (Radio Breaking Through the Static — 4 Lines)

Context: Months later, back in Stone Ford as the copper wind returns. Eli's PRC radio crackles to life on `EMER 1` with Captain Dolan answering the question Eli asked back in Act I (*"Who put the phone in the fridge?"*). Same voices as `storm`—Dolan is speaking over radio static from just moments after the storm hit.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 49 | `ford_grace` | `dolan` (Dolan · Radio) | Grace. | 1.6 s | 55, crisp General American, soft relief cutting through radio hiss—answering Eli's identity-check question plainly and steadily. |
| 50 | `ford_cake` | `dolan` (Dolan · Radio) | It was Grace, Eli. She wanted him to see his piece of cake. | 4.1 s | 55, crisp General American, warm, steady reassurance over the net—proving it's really Dolan on the other end. Medium radio volume. |
| 51 | `ford_captain` | `me` (Eli) | Captain. | 1.6 s | Early 30s, General American, breath caught—months of winter releasing in one quiet, stunned word into the handset. |
| 52 | `ford_heard` | `dolan` (Dolan · Radio) | I’m here. I heard your question. Why’d you cut out? | 3.5 s | 55, crisp General American, alert team-lead cadence—relieved to hear Eli, mildly puzzled why transmission dropped five seconds earlier. |

---

## Scene 5 (Act V): `five_seconds` (Farm Gate Radio Exchange — 9 Lines)

Context: Morning at Stone Ford's farm gate (`hour 8.3`). Eli stands in the cold wind holding the handset while Dolan sits in the stalled Humvee on the desert highway—where only seconds have elapsed since Eli's mountain radio call. Quiet, eerie, intimate.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 53 | `ford_mountain` | `me` (Eli) | I was on the mountain when I asked you that. | 3.1 s | Early 30s, General American, quiet disbelief—low, steady voice into the handset, still wrapping his head around the gap in time. |
| 54 | `ford_city` | `me` (Eli) | I hadn’t even been to the city yet. | 2.5 s | Early 30s, General American, hushed, reflective—an entire winter of people and choices compressed into a single plain sentence. |
| 55 | `ford_five` | `dolan` (Dolan · Radio) | Eli, you asked me five seconds ago. | 2.5 s | 55, crisp General American, bewildered concern—firm, grounding, thinking Eli may be concussed. |
| 56 | `ford_sight` | `me` (Eli) | What can you see, sir? | 1.6 s | Early 30s, General American, calm and focused—checking what's on the other side of the copper haze. Quiet outdoor handset level. |
| 57 | `ford_farm` | `dolan` (Dolan · Radio) | There’s a farmhouse in the middle of the road. | 3.2 s | 55, crisp General American, startled quiet—peering through thinning dust at something that shouldn't exist on a desert highway. |
| 58 | `ford_figure` | `dolan` (Dolan · Radio) | Someone’s standing at the gate. | 2.2 s | 55, crisp General American, hushed, squinting forward into the haze—recognition dawning. |
| 59 | `ford_here` | `me` (Eli) | That’s me. | 1.6 s | Early 30s, General American, quiet, level, completely present. Low volume into the handset. |
| 60 | `ford_see` | `dolan` (Dolan · Radio) | I can see you. | 1.6 s | 55, crisp General American, relieved exhale—quiet, warm, certain. |
| 61 | `ford_follow` | `dolan` (Dolan · Radio) | Walk out into the field. Just follow my voice. | 3.2 s | 55, crisp General American, steady, gentle command—guiding his man home through the clearing storm. |

---

## Scene 6 (Act V — Home Ending): `end_weather_home` (Back Inside Chalk Two's Truck — 8 Lines)

Context: Eli chose to walk back through the storm. He is sitting in the rear seat of the stalled Humvee again beside Dolan; the driver's seat is empty. Outside, the dust is finally clearing. Same voices and cabin intimacy as `storm`, but hushed and heavy with grief and nineteen minutes vs. a whole winter.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 62 | `home_check_in` | `dolan` (Dolan) | Eli, look at me. Are you hit? | 2.1 s | 55, crisp General American, urgent but controlled—turned back from the passenger seat checking Eli over in the dim cabin. Medium volume. |
| 63 | `home_elapsed` | `me` (Eli) | How long was I gone? | 1.6 s | Early 30s, General American, quiet, slightly hoarse—testing the weight of the moment, low volume. |
| 64 | `home_minutes` | `dolan` (Dolan) | Nineteen minutes. I heard you on the radio. | 3.1 s | 55, crisp General American, baffled relief—still holding the handset, watching Eli closely. |
| 65 | `home_missing` | `dolan` (Dolan) | Where’s Danny? Did you see him? | 2.2 s | 55, crisp General American, voice tightening—glancing at the empty driver's seat, bracing for the answer. |
| 66 | `home_buried` | `me` (Eli) | He’s buried at Stone Ford. | 1.9 s | Early 30s, General American, quiet, plain, no drama—letting the truth sit cleanly in the silence. |
| 67 | `home_ford` | `dolan` (Dolan) | Where’s Stone Ford? | 1.6 s | 55, crisp General American, hushed, off-balance—trying to place a name that isn't on any map he knows. |
| 68 | `home_promise` | `me` (Eli) | I promised I’d tell his little girl. | 2.5 s | Early 30s, General American, quiet, steady resolve—eyes on Grace's crayon drawing still clipped to the sun visor. |
| 69 | `home_visit` | `me` (Eli) | Will you come with me? | 1.6 s | Early 30s, General American, soft, vulnerable—quietest line of the scene. Dolan answers with a single silent nod. |

---

## Scene 7 (Act V — Stay Ending): `end_weather_stay` (Cloud Mountain Hermitage — 4 Lines)

Context: Eli chose to stay in Stone Ford. Early morning (`hour 7.45`) on the ridge overlooking the valley. Cold wind in the grass. Eli keys his radio one last time to give Dolan closure for Grace before letting the storm close.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 70 | `ford_found` | `me` (Eli) | Captain, this is Tang. I found Owens. | 2.6 s | Early 30s, General American, calm, clear radio discipline softened by grief—speaking into the handset on a cold ridge. |
| 71 | `ford_girl` | `me` (Eli) | Tell his little girl we look after him here. | 3.1 s | Early 30s, General American, warm, steady, deeply sincere—"we" includes Lan and the Tians. |
| 72 | `ford_stay` | `me` (Eli) | I’m staying, sir. | 1.6 s | Early 30s, General American, quiet peace, zero hesitation—his mind is made up. |
| 73 | `ford_out` | `me` (Eli) | Tang out. | 1.6 s | Early 30s, General American, crisp, gentle finality—lowers the handset and watches the valley. |

---

## Sound Effects & Ambience Worth Upgrading (`game/sets/lines/`)

All 12 non-voice `.ogg` files below are currently kept and playing. Replacing any of them with richer field recordings or foley (at the same filename in `game/sets/lines/`, 32 kHz mono Ogg Vorbis) will immediately lift the opening without touching code:

| File | Current Role | Priority | What a Better Recording Should Sound Like |
|---|---|---|---|
| `hum.ogg` | Looping bed (`storm`, `end_weather_home`) | High | Deep, physical armored-truck cabin drone: low diesel vibration, subtle suspension creaks, faint desert wind pressure outside thick glass. Seamless loop. |
| `diesel.ogg` | `storm` shots 00–01 (`road`, `driver`) | High | Heavy 6.5 L turbo-diesel exterior pass-by + tire rumble over sun-baked desert asphalt, transitioning cleanly into cabin interior. |
| `halt.ogg` | `storm` shot 22 (`brake`) | High | Heavy 6-ton vehicle emergency stop: ABS chatter, rubber biting asphalt, loose desert gravel spraying under the chassis. |
| `toll.ogg` | `storm` shot 24 (`bell`) | High | Deep, haunting tenth-century bronze temple bell struck once in the far distance, long dark shimmer fading into eerie silence. |
| `crossing.ogg` | `storm` shot 28 (`eli`) | High | Uncanny atmospheric pressure drop + dry static crackle + low sub-bass optical shear (restrained, tactile—not sci-fi laser zap). |
| `field.ogg` | Looping bed (`found`, `wake`, Act V radio) | Medium | Crisp winter dawn wind moving through dry rice straw, faint faraway winter crow or bare branches, clean seamless loop. |
| `buckle.ogg` | `storm` shots 11 & 13 (`pliers`, `jammed`) | Medium | Crisp, gritty metallic clicks of a sand-fouled steel key clip and two brass keys clinking against chest webbing. |
| `radio.ogg` | `storm` shots 18 & 25 (`two`, `net`) | Medium | Authentic tactical VHF/UHF handset PTT click + brief dry squelch tail (not generic movie walkie-talkie beep). |
| `keys.ogg` | `storm` shot 27 (`keys`) | Medium | Three unmistakable dead-carrier radio key-ups in rhythm: **two long, one short** (subtle mic click + carrier hiss, clean gaps). |
| `rustle.ogg` | `found` shots 00 & 02 (`stalk`, `feel`) | Low–Med | Dry ripe rice stalks parting against coarse hemp sleeves and boots on frosted dirt. |
| `fall.ogg` | `storm` shot 35 (`drop`), 1.14 s in, as he lands | Med | Heavy thud of an armored body dropping onto hard, dry sand. |
| `bowl.ogg` | `wake` shot 00 (`bowl`) | Low | Warm stoneware porridge bowl set gently onto a worn wooden stool, faint liquid settle. |
