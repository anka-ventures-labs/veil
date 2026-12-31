# Opening Voice Sheet (`storm`, `found`, `wake`)

This sheet lists every spoken line in the three opening cutscenes of *Veil of the Mandate* in playback order, plus the ambient beds and sound effects in `game/sets/lines/` that would benefit from higher-quality recordings.

## Recording & Installation Workflow

- **File naming:** Save one file per line named `<id>.wav`, `<id>.mp3`, or `<id>.m4a` (matching the `ID` column below).
- **Recording specs:** Clean, dry room (minimal reverb), mono preferred, 44.1 kHz or 48 kHz WAV/FLAC/M4A/MP3. Leave ~0.1–0.2 s of clean room silence at the start and end; do not hard-clip shouts.
- **Installing into the game:** Put your recordings in a folder and run:
  ```bash
  python3 tools/install_opening_voices.py --check path/to/recordings
  python3 tools/install_opening_voices.py path/to/recordings
  ```
  The script normalizes loudness (`-18 LUFS`), converts to 32 kHz mono Ogg Vorbis in `game/sets/lines/<id>.ogg`, updates shot lengths in `game/story/cutscenes.json`, regenerates 30 fps lip-sync tracks in `game/story/performances.json`, and reports any missing lines. `game/sets/first_light.gd` automatically plays any installed `.ogg` with no code change.

## Cast Guide

| Tag | Character | Age | Accent / Voice | Character Note |
|---|---|---|---|---|
| `me` | Sgt. Eli Tang | Early 30s | General American (Chinese-American, grew up hearing Chinese at home) | Calm, observant, dry; rarely wastes words. |
| `owens` | Sgt. Danny Owens | Early 30s | Warm American (Midwest / Southwest) | Driver, easy laugh, doting dad to 4-year-old Grace. |
| `dolan` | Capt. Dolan | Early 40s | Crisp General American | Team lead; steady authority that snaps tight when things go wrong. |
| `vega` | Cpl. Maya Vega | Late 20s / early 30s | American (El Paso / Southwest) | Squad medic; sharp, understated warmth, quick under pressure. |
| `pike` | Spc. R. Pike | Late 20s | American (working-class / slightly raspy) | Demolitions; dry humour, restless hands. |
| `lan` | Tian Lan | 26 | Natural English (slight warmth, rural northern poise — never caricatured) | Practical, stubborn, tender underneath; misses her brother at the northern wall. |
| `tian` | Old Tian | Late 50s | Weathered, grounded English (low, plainspoken farmer's cadence) | Cautious, tired back, deeply protective of his wife and daughter. |
| `zhou` | Auntie Zhou | Mid-50s | Warm, brisk, no-nonsense English | Runs the hearth; heals first, asks questions second, dry motherly humour. |

---

## Scene 1: `storm` (Inside Chalk Two's Armored Truck — 24 Lines)

Context: Late afternoon, October 17, 2026. Five Delta Force operators in an armored Humvee driving across a western desert highway toward the airfield. Starts warm and relaxed over engine hum; tension climbs sharply once the ancient wall appears in the dust, peaking in a dead stop and a blinding optical shear.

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
| 09 | `pliers` | `pike` (Pike) | Hey, Tang. Got your pliers? My carabiner's seized with sand. | 4.0 s | Late 20s, American, mildly annoyed/casual, conversational. Sitting in the rear center seat, clicking a stuck steel carabiner on his chest rig. |
| 10 | `house_key` | `me` (Eli) | Still got your sister's house key clipped to your rig? | 3.6 s | Early 30s, General American, dry teasing humour, relaxed. Glancing over at Pike's vest. |
| 11 | `jammed` | `pike` (Pike) | Truck key too. Collar's locked solid—guess I'm climbing through a window. | 4.8 s | Late 20s, American, wry self-mocking humour, conversational. Twisting the jammed collar as the first dust haze gathers outside. |
| 12 | `clock` | `dolan` (Dolan) | Tang. Ten o'clock. What do you see? | 2.3 s | Early 40s, crisp General American, sudden shift to business—alert, clipped, medium-firm volume. Tone turns serious here. |
| 13 | `wall` | `me` (Eli) | A wall. There are people up there. | 2.3 s | Early 30s, General American, tense disbelief, steady and focused, medium volume. Peering out into copper haze where an ancient city wall shouldn't exist. |
| 14 | `desert` | `owens` (Owens) | We came through here this morning. That was open desert. | 3.6 s | Early 30s, American, unsettled, voice tighter and faster, medium-loud over rising wind. |
| 15 | `third` | `pike` (Pike) | Where's the truck behind us? | 1.8 s | Late 20s, American, sharp alarm, slightly raised voice. Looking out the rear glass—Chalk Three has vanished. |
| 16 | `two` | `dolan` (Dolan) | Chalk Three, this is Two. Come in. | 2.2 s | Early 40s, crisp American, tight radio-discipline voice, firm and clear, slightly louder into the handset. |
| 17 | `gps` | `vega` (Vega) | I've lost the signal too. | 1.6 s | Late 20s, American, clipped worry, medium-loud. Staring at a dead GPS screen as dust swallows the truck. |
| 18 | `line` | `dolan` (Dolan) | Danny, stay on the white line. | 1.9 s | Early 40s, American, urgent command, loud enough to cut through roaring wind and cabin vibration. |
| 19 | `ends` | `owens` (Owens) | It stops. The road just ends! | 1.8 s | Early 30s, American, alarmed shout, strained and fast. The paved highway cuts off into bare dirt ahead. |
| 20 | `brake` | `dolan` (Dolan) | Brake! | 1.6 s | Early 40s, American, sharp, explosive bark—maximum urgency, loud. Truck slams to a skidding halt. |
| 21 | `net` | `dolan` (Dolan) | Anyone on this net, key your radio three times. | 3.1 s | Early 40s, American, eerie quiet after the engine stops and a distant bronze bell rings; controlled, tense radio call, medium volume. |
| 22 | `signal` | `dolan` (Dolan) | Two long. One short. | 1.6 s | Early 40s, American, deliberate, measured, clear—planting the signal that anchors the whole campaign. |
| 23 | `eli` | `vega` (Vega) | Eli. Look at your hand. | 1.6 s | Late 20s, American, hushed shock, breath caught—low to medium volume. Blue-white light is tearing across Eli's left hand. |
| 24 | `danny` | `me` (Eli) | Danny? Danny! | 1.6 s | Early 30s, American, sudden disorientation rising into a desperate shout. The truck and everyone in it are gone; Eli is hanging in empty air. |

---

## Scene 2: `found` (Millet Field Outside Stone Ford, First Light — 9 Lines)

Context: Cold winter dawn in Song-era China, eleven centuries earlier. Dry millet stalks rustle in frost. Tian Lan and her father Old Tian find an unconscious man wearing impossible 21st-century tactical gear: synthetic camo cloth, plastic quick-release buckles, a glowing wristwatch, and a composite helmet. They have no vocabulary for what they are looking at.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 25 | `father` | `lan` (Lan) | Father! Over here! | 1.6 s | 26, urgent outdoor call across a cold millet field, loud enough to carry 10–15 paces, breathless. |
| 26 | `feel` | `lan` (Lan) | He's breathing. Father—what in heaven's name is he wearing? | 4.1 s | 26, kneeling beside Eli; starts relieved ("He's breathing"), then drops into hushed, genuine shock as her hand hits Kevlar plates and synthetic fabric. Medium-quiet. |
| 27 | `cloth` | `tian` (Tian) | That cloth isn't hemp and it isn't silk. Look at those clasps—no buttons, no ties. | 5.7 s | Late 50s, weathered low voice, baffled and wary, medium-quiet. Staring down at Multicam fabric and polymer fastex buckles he has never seen in his life. |
| 28 | `wrist_light` | `lan` (Lan) | There's a light on his wrist with no flame in it. And that hard shell on his head... | 5.7 s | 26, hushed awe with an edge of fear, trailing off slightly on the helmet. Soft outdoor voice, close to Eli. |
| 29 | `watch_fear` | `tian` (Tian) | Spirit or foreigner, if the watch finds clothes like that here, we're finished. | 5.3 s | Late 50s, tight, low urgency—fear of the county watch and officials, not anger. Protective father weighing real danger. |
| 30 | `brother` | `lan` (Lan) | Spirits don't bleed on our millet, Father. What if it were my brother? | 4.7 s | 26, first half dry and stubborn (a flash of humour under stress), second half quiet and piercing. Looking straight up at her father. |
| 31 | `lift` | `tian` (Tian) | Try his shoulder. Can you lift him? | 2.4 s | Late 50s, resigned practicality—he gives in without arguing, gruff and direct, medium volume. |
| 32 | `no` | `lan` (Lan) | Not with all this weight strapped to him. | 2.7 s | 26, strained, slightly winded, matter-of-fact. Testing the dead weight of a grown man in body armour. |
| 33 | `cart` | `tian` (Tian) | Then fetch the handcart and two grain sacks. We'll haul him home before the road wakes. | 5.9 s | Late 50s, decisive, low and brisk, already planning how to hide him before neighbours pass on the lane. |

---

## Scene 3: `wake` (Inside the Tian Farmhouse, Two Days Later — 14 Lines)

Context: Early morning by a straw-fed hearth. Warm firelight, steaming millet porridge. Eli wakes up in the Tians' son's borrowed homespun hemp coat, forehead bandaged, disoriented. The family's astonishment at his alien gear is still fresh—and now they have to decide what to tell the neighbours and the watch.

| # | ID | Speaker | Exact Words | Target Length | Delivery Note |
|---|---|---|---|---|---|
| 34 | `easy` | `zhou` (Zhou) | Easy. You'll pull the stitches out. | 2.4 s | Mid-50s, warm, brisk, firm-but-kind indoor voice. Eli tries to sit up too fast; she steadies him without fuss. |
| 35 | `home` | `lan` (Lan) | You're in our house. Two days you've been out. | 3.2 s | 26, calm, reassuring, quiet indoor voice. Standing nearby watching him get his bearings. |
| 36 | `understand` | `tian` (Tian) | Do you understand us? Where on earth did you come from? | 3.7 s | Late 50s, cautious, leaning forward slightly, plainspoken curiosity mixed with wariness. Indoor medium-quiet. |
| 37 | `mother` | `me` (Eli) | Most of it. My mother spoke Chinese at home. | 3.0 s | Early 30s, General American, slightly dry-throated and groggy from two days out, quiet and earnest. |
| 38 | `five` | `me` (Eli) | There were five of us in the truck. Four men and a woman. | 3.8 s | Early 30s, General American, waking up sharper now—anxious to account for his squad, medium-quiet. |
| 39 | `found` | `tian` (Tian) | We don't know what a 'truck' is. We found two men. | 3.4 s | Late 50s, puzzled on "'truck'", then sober and heavy on "We found two men." Quiet indoor voice. |
| 40 | `other` | `me` (Eli) | Where's the other one? | 1.6 s | Early 30s, General American, tense, guarded dread—he hears the weight in Tian's pause. |
| 41 | `walk` | `lan` (Lan) | When you can walk, I'll take you to him. | 2.8 s | 26, gentle, steady, compassionate—sparing him the blow until he's on his feet. Soft indoor voice. |
| 42 | `clothes` | `zhou` (Zhou) | We put you in my son's coat. Your cloth turned my shears, and those iron teeth bit me. | 5.8 s | Mid-50s, dry, practical bewilderment with a flash of tart humour—she fought a modern zipper and Kevlar weave and is still mildly affronted. Conversational indoor volume. |
| 43 | `gear_hidden` | `tian` (Tian) | I hid your vest and that hard shell in the barn. What are we supposed to tell the neighbours? | 6.2 s | Late 50s, uneasy, practical worry—real stakes for a small farm family hiding impossible foreign gear. Indoor medium. |
| 44 | `watch` | `tian` (Tian) | Keep your sleeve over that light. If the watch comes, you're my wife's nephew. Let me talk. | 6.1 s | Late 50s, firm, settled, laying down house rules cleanly. Glancing toward Eli's wrist, then laying out the cover story. |
| 45 | `name` | `zhou` (Zhou) | What's your name, nephew? | 1.7 s | Mid-50s, warm, dry smile in the voice—adopting the cover story on the spot as she lifts the porridge bowl. |
| 46 | `name2` | `me` (Eli) | Tang. Eli Tang. | 1.6 s | Early 30s, General American, quiet, grounded, accepting their kindness. |
| 47 | `breakfast` | `zhou` (Zhou) | Well, Eli Tang. Eat some millet before you try to explain the rest. | 4.6 s | Mid-50s, warm, wry, hospitable—offering the steaming bowl. Ends the opening on domestic warmth and earned mystery. |

---

## Sound Effects & Ambience Worth Upgrading (`game/sets/lines/`)

All 12 non-voice `.ogg` files below are currently kept and playing. Replacing any of them with richer field recordings or foley (at the same filename in `game/sets/lines/`, 32 kHz mono Ogg Vorbis) will immediately lift the opening without touching code:

| File | Current Role | Priority | What a Better Recording Should Sound Like |
|---|---|---|---|
| `hum.ogg` | Looping bed (`storm`, `end_weather_home`) | High | Deep, physical armored-truck cabin drone: low diesel vibration, subtle suspension creaks, faint desert wind pressure outside thick glass. Seamless loop. |
| `diesel.ogg` | `storm` shots 00–01 (`road`, `wheel`) | High | Heavy 6.5 L turbo-diesel exterior pass-by + tire rumble over sun-baked desert asphalt, transitioning cleanly into cabin interior. |
| `halt.ogg` | `storm` shot 22 (`brake`) | High | Heavy 6-ton vehicle emergency stop: ABS chatter, rubber biting asphalt, loose desert gravel spraying under the chassis. |
| `toll.ogg` | `storm` shot 24 (`bell`) | High | Deep, haunting Song-era bronze temple bell struck once in the far distance, long dark shimmer fading into eerie silence. |
| `crossing.ogg` | `storm` shot 28 (`eli`) | High | Uncanny atmospheric pressure drop + dry static crackle + low sub-bass optical shear (restrained, tactile—not sci-fi laser zap). |
| `field.ogg` | Looping bed (`found`, `wake`, Act V radio) | Medium | Crisp winter dawn wind moving through dry millet stubble, faint faraway winter crow or bare branches, clean seamless loop. |
| `buckle.ogg` | `storm` shots 10 & 12 (`pliers`, `jammed`) | Medium | Crisp, gritty metallic clicks of a sand-fouled steel carabiner collar and two brass keys clinking against chest webbing. |
| `radio.ogg` | `storm` shots 18 & 25 (`two`, `net`) | Medium | Authentic tactical VHF/UHF handset PTT click + brief dry squelch tail (not generic movie walkie-talkie beep). |
| `keys.ogg` | `storm` shot 27 (`keys`) | Medium | Three unmistakable dead-carrier radio key-ups in rhythm: **two long, one short** (subtle mic click + carrier hiss, clean gaps). |
| `rustle.ogg` | `found` shots 00 & 02 (`stalk`, `feel`) | Low–Med | Dry winter millet stalks parting against coarse hemp sleeves and boots on frosted dirt. |
| `fall.ogg` | `storm` shot 31 (`empty`) | Low–Med | Heavy, muted thud of an armored body dropping two feet onto dry frosted earth and stubble. |
| `bowl.ogg` | `wake` shot 00 (`bowl`) | Low | Warm stoneware porridge bowl set gently onto a worn wooden stool, faint liquid settle. |
