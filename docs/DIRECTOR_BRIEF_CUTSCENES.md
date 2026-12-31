# Director's Brief: Act-Finale Cutscenes & Opening Sequence Audit

**Prepared by:** Head Screenwriter (Neon) — Stage 2A (`feat/act-finale-scripts`)  
**For:** Director (Opus 5.6) — Stage 2B Visual Direction, Blocking, Lighting & Photorealism  
**Scope:** All 5 Act-Finale / Act-Bridge Cutscene Suites (`game/story/endings.json`, `game/story/cutscenes.json`, `places/border/story/cutscenes.json`, `places/capital/story/cutscenes.json`, `game/story/tales.json`, `game/story/episodes.json`) + Opening Sequence (`storm`, `found`, `wake`) Audio/Visual Audit.

---

## 1. Handoff Contract & Technical Guardrails for Stage 2B

Every Act-Finale cutscene has been written, paced, wired into the campaign ending chains, and given clean baseline blocking (`place`, `hour`, `cast`, `put`, `go`, `cam`, `eyes`, `fade`, `text`) so every scene plays cleanly out of the box and passes all headless regression suites.

**As Director in Stage 2B, Opus 5.6 owns:**
- Camera choreography (`from`, `to`, `look`, `then`, `fov`, `fov_to`, `insert` cutaways, `drift`, `lamp`), shallow-DOF / lens aesthetics, and `hour` / lighting mood.
- Character blocking, poses, micro-gestures (`act`, `pose`, `eyes`, `go`), custom tabletop/harbour/courtyard props or set extensions (`game/sets/*.gd`), and atmospheric VFX (winter breath, lantern smoke, desert dust, bruised copper storm clouds).

**Hard invariants Opus 5.6 MUST preserve (enforced by automated tests):**
1. **60-Second Scene Cap (`tests/game_endings.gd:94`):** Every individual cutscene in `game/story/endings.json`, `places/border/story/cutscenes.json`, and `places/capital/story/cutscenes.json` must keep total duration `<= 60.0s` (current Stage 2A scripts sit at `21–57.8s`, giving `2.2–38s` headroom; multi-part chains deliver `90–185s` per Act Finale).
2. **Camera Clearance & Sightlines (`tests/game_endings.gd:82-93`, `tests/game_act4.gd:_seen`):**
   - Every shot must have a valid `cam` block.
   - When `cam.look` is a cast tag string, camera distance to the subject must be `>= 0.8m`, and no other visible actor may sit within `7° + atan(0.25 / dist)` of the sightline.
   - In Yunjing (`places/capital/story/cutscenes.json`), camera-to-look LOS must clear world geometry (`< 12m`), camera must not clip inside geometry, and no cast actor may stand below `y = -0.9` (harbour water).
3. **Exact Ending Chain IDs (`tests/game_acts.gd`, `tests/game_act3.gd`, `tests/game_act4.gd`, `tests/game_palace.gd`):**
   - Act I: `end_ford_alive` / `end_ford_dead` / `end_thunder_*` → `end_thunder_road` → `act_1_closed` → `act_2`
   - Act II: `end_only_door_<how>` → `ghost`; then `end_only_door_beds` (or `end_only_door_receipt`) → `end_act_2` (or `end_act_2_shot`) → `act_2_closed` → `act_3`; later `end_act_2_road`
   - Act III: `end_nine_letters_<how>` → `end_act_3` / `end_act_3_broken` (fallback `end_act_3_alone`) → `act_3_closed` → `act_4`
   - Act IV: `end_steward_<how>` → `end_act_4` (`_wen` / `_alone`) → `end_act_4_gate` → `end_act_4_pike` (when `pike.with` & `!pike.dead`) → `act_4_closed` → `act_5`
   - Act V: `court_opens` / `court_falls` / `end_chair_*`, `boat` / `cao_walks` / `end_cargo_*`, `storm_back` → `last_carrier` → `five_seconds` → `end_weather_home` / `end_weather_stay`
4. **Voiced `.ogg` Sync Lock:** Do **NOT** alter `voice`, `says`, `lead`, or `time` on any voiced shot in `storm`, `found`, `wake`, `last_carrier`, `five_seconds`, `end_weather_home`, or `end_weather_stay` unless replacing both the `.ogg` asset AND its `performances.json` lip-sync track in lockstep.

---

## 2. Act-Finale Cutscene Catalog & Direction Notes

### Act I Finale — Stone Ford → Lingzhou (2-Part Finale, ~105s combined)

**Emotional & Story Spine:** Resolves Kou's raid, establishes the "Ghost of Cloud Mountain" mythos, explicitly connects Shen's broken prefecture seal + Zhou's three red stitches sketched by an insider, pays off Eli's **Refusal → Crossing the Threshold** turn (doing right by the Tians & Danny Owens while hunting Vega, Pike, and Dolan's signal), and sends Eli & Old Tian onto the Lingzhou road as "Zhou's nephew."

| Scene ID | File | Trigger (`ends` / `when` / `next`) | Place & Hour | Cast | Shots / Dur |
|---|---|---|---|---|---|
| `end_ford_alive` | `game/story/endings.json` | `thunder` / `ford.compared, levy.spared` → `end_thunder_road` | `farm_yard` (`7.72`) | `me`, `lan`, `tian` | 8 / `57.8s` |
| `end_ford_dead` | `game/story/endings.json` | `thunder` / `ford.compared, levy.captain.dead` → `end_thunder_road` | `farm_yard` (`7.72`) | `me`, `lan`, `tian` | 8 / `57.4s` |
| `end_thunder_spared` | `game/story/endings.json` | `thunder` / `levy.spared` → `end_thunder_road` | `farm_yard` (`9.0`) | `me`, `lan`, `tian`, `v`, `w` | 9 / `55.4s` |
| `end_thunder_dead` | `game/story/endings.json` | `thunder` / `levy.captain.dead` → `end_thunder_road` | `farm_yard` (`9.0`) | `me`, `lan`, `tian`, `v`, `w` | 9 / `54.8s` |
| `end_thunder_fought` | `game/story/endings.json` | `thunder` / `levy.clear` → `end_thunder_road` | `farm_yard` (`9.0`) | `me`, `lan`, `tian`, `v`, `w` | 9 / `53.3s` |
| `end_thunder_paid` | `game/story/endings.json` | `thunder` / `levy.paid` → `end_thunder_road` | `farm_yard` (`9.0`) | `me`, `lan`, `tian`, `v`, `w` | 9 / `51.6s` |
| `end_thunder_left` | `game/story/endings.json` | `thunder` / `levy.left` → `end_thunder_road` | `farm_yard` (`9.0`) | `me`, `lan`, `tian`, `v`, `w` | 9 / `53.0s` |
| `end_thunder` | `game/story/endings.json` | `thunder` / fallback → `end_thunder_road` | `farm_yard` (`9.0`) | `me` | 3 / `27.8s` |
| `end_thunder_road` | `game/story/endings.json` | chained from Act I (`next`) | `farm_gate` (`7.1`) | `me`, `tian`, `lan`, `zhou` | 7 / `50.1s` |

**Director's Notes for Opus 5.6:**
- **Lighting & Mood:** Crisp golden-cold early winter sun (`hour 7.1–7.72`), long diagonal farmhouse shadows, breath mist if available. Contrast the warm domestic hearth-memory of `end_thunder_road` (Zhou handing over flat loaves, Lan at the unlatched gate) against the vast, misty valley opening toward Lingzhou in shot 6.
- **Key Props / Inserts:**
  - In `end_ford_*` shot 3 (`tian`): optional close insert on Kou's crumpled warrant with the chipped prefecture seal & three red-stitch sketch.
  - In `end_thunder_road` shot 1 (`zhou`): cloth-wrapped food bundle; shot 5: Eli adjusting his borrowed farmer's coat and walking with a slight deliberate limp beside Old Tian as Lan & Zhou linger small in the gate behind them.
- **Final Image:** Sweeping crane-up over the mountain road (`end_thunder_road` shot 6) holding cleanly on the **Act II · Lingzhou** title card.

---

### Act II Finale — Lingzhou → Last Well (2-Part Finale + Roadblock Bridge, ~107s + 34s)

**Emotional & Story Spine:**
- **Part 1 (`end_only_door_beds` / `end_only_door_receipt`):** Eli and Vega connect every Act II clue (Shen's double books, Jin's lime-cut salt, Zhou's red-stitched grain receipt stamped with General Wu's border seal that Wu's fort never received) — proving someone above the magistrate is starving both city and army. Vega delivers the massive **Chalk Two breakthrough**: a burned boy sketched **Pike's exact fuse rig**, and western caravan drivers whisper about a foreign craftsman seized near the desert pass where the yellow storm swallowed Chalk Two.
- **Part 2 (`end_act_2` / `end_act_2_shot`):** Prestige-TV villain-side escalation! A cold palace clerk reacts to Lingzhou's tax and salt streams shutting down and rumors of the "Cloud Mountain Ghost," dispatching an **unsigned** sealed order west to Inspector Pei at Last Well to starve General Wu into marching on Lingzhou and move the foreign powder-maker out of the pass. Launches **Act III · Last Well**.
- **Roadblock Bridge (`end_act_2_road` / `_free`):** Visually pays off that unsigned dispatch as border/palace troops lock down Lingzhou's east highway.

| Scene ID | File | Trigger (`ends` / `when` / `next`) | Place & Hour | Cast | Shots / Dur |
|---|---|---|---|---|---|
| `end_only_door_beds` | `game/story/endings.json` | `only_door` / `vega.met, fate qiao any` | `hermitage` (`15.5`) | `vega`, `me` | 7 / `56.7s` |
| `end_only_door_receipt` | `game/story/endings.json` | `only_door` / fallback | `hermitage` (`15.5`) | `me` | 5 / `38.9s` |
| `end_act_2_shot` | `game/story/endings.json` | `act 2` / `cracked` | `palace_side_002` (`16.0`) | `clerk`, `rider`, `g` | 7 / `50.5s` |
| `end_act_2` | `game/story/endings.json` | `act 2` / fallback | `palace_side_002` (`16.0`) | `clerk`, `rider`, `g` | 7 / `49.3s` |
| `end_act_2_road` | `game/story/endings.json` | `roadblock` / `!fate wu any` | `east_gate` (`7.9`) | `me`, `a`, `b`, `s0–s5` | 5 / `34.0s` |
| `end_act_2_road_free` | `game/story/endings.json` | `roadblock` / `fate wu any` | `east_gate` (`7.9`) | `me`, `a`, `b`, `s0–s5` | 5 / `30.1s` |

**Director's Notes for Opus 5.6:**
- **Visual Contrast Between Parts 1 & 2:**
  - `end_only_door_beds`: Open-air sunlit mountain shrine (`hour 15.5`), warm afternoon gold across the weathered stone and Lingzhou far below; handheld intimacy between two surviving squadmates finding hope for the first time since the crash.
  - `end_act_2` / `end_act_2_shot`: Hard architectural geometry (`palace_side_002`, `hour 16.0`), cool stone shadow, locked-off creeping push-ins (`fov 29 → 26.5`) on the clerk's expressionless face. When the clerk says *"There is no name on this order—he'll know the seal,"* stage a crisp cutaway/insert on the wax-sealed dispatch packet passing into the rider's gauntlet.
- **Final Image:** Rider sprinting into the corridor shadow beneath the **Act III · Last Well** title card.

---

### Act III Finale — Last Well → Yunjing (2-Part Finale, ~95–103s combined)

**Emotional & Story Spine:**
- **Part 1 (`end_nine_letters_*`):** Resolves General Wu's fate across all 4 outcomes (`persuaded`, `beaten`, `arrested`, `dead`), exposing Inspector Pei's hidden nine letters, forged seal, and stolen silver pay chests before two thousand garrison soldiers.
- **Part 2 (`end_act_3` / `end_act_3_broken` / `end_act_3_alone`):** Dramatic foreground/background tableau at Last Well's toll gate as the frontier army streams east—not as invaders, but as sons going home. Eli and Roshan review the physical evidence: Pei's **unsigned palace order**, the **transport warrant** shipping Pike east to Yunjing, the **spent 5.56 brass casings** recovered in the pass, AND the **desert caravan logs** revealing the copper-yellow storm cycles east-to-west on a repeating seasonal track. Launches **Act IV · Yunjing**.

| Scene ID | File | Trigger (`ends` / `when` / `next`) | Place & Hour | Cast | Shots / Dur |
|---|---|---|---|---|---|
| `end_nine_letters_persuaded` | `places/border/story/cutscenes.json` | `nine_letters` / `fate wu persuaded` → `end_act_3`, `_alone` | `camp` (`11.0`) | `wu`, `m`, `s2–s4` | 8 / `50.7s` |
| `end_nine_letters_beaten` | `places/border/story/cutscenes.json` | `nine_letters` / `fate wu beaten` → `end_act_3`, `_alone` | `camp` (`11.0`) | `wu`, `m`, `s2–s4` | 7 / `40.7s` |
| `end_nine_letters_arrested` | `places/border/story/cutscenes.json` | `nine_letters` / `fate wu arrested` → `end_act_3`, `_alone` | `camp` (`11.0`) | `m`, `s1–s4` | 8 / `44.3s` |
| `end_nine_letters_dead` | `places/border/story/cutscenes.json` | `nine_letters` / `fate wu dead` → `end_act_3_broken`, `_alone` | `camp` (`11.0`) | `m`, `s1–s4` | 8 / `41.7s` |
| `end_act_3` | `places/border/story/cutscenes.json` | chained / `!roshan.dead` | `toll` (`8.6`) | `me`, `roshan`, `s0–s5` | 7 / `52.6s` |
| `end_act_3_broken` | `places/border/story/cutscenes.json` | chained / `!roshan.dead` (Wu dead) | `toll` (`8.6`) | `me`, `roshan`, `s0–s2` | 7 / `56.3s` |
| `end_act_3_alone` | `places/border/story/cutscenes.json` | chained / `roshan.dead` | `toll` (`8.6`) | `me`, `s0–s2` | 4 / `32.2s` |

**Director's Notes for Opus 5.6:**
- **Lighting & Mood:** High desert glare (`hour 11.0` in `camp` — dusty wind, banner silhouettes, stark clarity) transitioning to crisp amber morning light (`hour 8.6` at `toll`) as the road opens east.
- **Visual Storytelling:**
  - Contrast `end_act_3` (orderly, relieved two-abreast column marching east in sunlight with warm drumbeat) against `end_act_3_broken` (quiet wind, no drums, three ragged deserters straggling in uneven gaps).
  - In `end_act_3` shots 2–3: great spot for tight prop inserts (Pei's unsigned palace warrant + gleaming 5.56 brass casing in Eli's weathered palm).
- **Final Image:** Rising crane shot over the toll arch watching Eli, Roshan, and the returning soldiers stretch toward the eastern horizon under **Act IV · Yunjing**.

---

### Act IV Finale — Yunjing → Lingzhou Winter Court (3-to-4-Part Finale, ~140–195s combined!)

**Emotional & Story Spine:**
- **Part 1 (`end_steward_*`):** Grand Steward Cao's downfall across all 4 outcomes (`beaten` onstage with Sai Feng before 300 spectators; `dead` at the steward's gate as the people reclaim the granary keys; `exposed` by 400 handbills; `taken` reading his crimes in Palace Square).
- **Part 2 (`end_act_4` / `_wen` / `_alone` on `set: "accounts"`):** Unmasks the **full 5-Act conspiracy** in crystal-clear dialogue. Cao wasn't a rogue minister — every desk from Kou, Shen, Jin, and Pei to Cao led straight up to the **crimson hooked brush stroke** on every original order: **Emperor Zhao himself** approved every grain diversion while the Great Clans waited to carve up the granaries!
- **Part 3 (`end_act_4_gate`):** The iconic **Empty Palace Twist**. Yunjing's palace gate opens for the first time in 71 years... and the palace is empty. Emperor Zhao moved his Winter Court to **Lingzhou** before the first frost—sitting ten miles from Stone Ford the entire winter!
- **Part 4 (`end_act_4_pike`, plays when `pike.with` & `!pike.dead`):** The powerhouse **Pike + Eli Reunion** on Yunjing's dusk harbour! Connects the tactical and sci-fi halves: Pike's spinning compass and weather notes prove the copper storm front is cycling back toward **Cloud Mountain's ridge**, meaning Captain Dolan's carrier wave will reopen above Stone Ford. One voyage west to reunite with Vega, open Zhao's winter granaries, and face the choice home. Launches **Act V · The Winter Court**.

| Scene ID | File | Trigger (`ends` / `when` / `next`) | Place & Hour | Cast | Shots / Dur |
|---|---|---|---|---|---|
| `end_steward_beaten` | `places/capital/story/cutscenes.json` | `steward` / `fate cao beaten` → `end_act_4*`, `_gate`, `_pike` | `opera_stage` (`21.5`) | `cao`, `feng`, `me`, `p`, `w`, `o` | 6 / `41.7s` |
| `end_steward_dead` | `places/capital/story/cutscenes.json` | `steward` / `fate cao dead` → `end_act_4*`, `_gate`, `_pike` | `steward_gate` (`11.5`) | `rong`, `p`, `w`, `o` | 6 / `36.9s` |
| `end_steward_exposed` | `places/capital/story/cutscenes.json` | `steward` / `fate cao exposed` → `end_act_4*`, `_gate`, `_pike` | `steward_gate` (`7.3`) | `cao`, `rong`, `p`, `w`, `o` | 7 / `43.0s` |
| `end_steward_taken` | `places/capital/story/cutscenes.json` | `steward` / `fate cao taken` → `end_act_4*`, `_gate`, `_pike` | `palace_square` (`8.0`) | `cao`, `me`, `p`, `w`, `o` | 5 / `29.1s` |
| `end_act_4` | `places/capital/story/cutscenes.json` | chained / `!wen.dead, !yan.dead` | `hideout` / `set: accounts` (`17.0`) | `me`, `wen`, `yan` | 8 / `51.9s` |
| `end_act_4_wen` | `places/capital/story/cutscenes.json` | chained / `!wen.dead, yan.dead` | `hideout` / `set: accounts` (`17.0`) | `me`, `wen` | 7 / `44.9s` |
| `end_act_4_alone` | `places/capital/story/cutscenes.json` | chained / `wen.dead` | `hideout` / `set: accounts` (`17.0`) | `me` | 5 / `32.5s` |
| `end_act_4_gate` | `places/capital/story/cutscenes.json` | chained | `palace_square` (`9.0`) | `me`, `p`, `w`, `o`, `g`, `e0–e7` | 6 / `50.7s` |
| `end_act_4_pike` | `places/capital/story/cutscenes.json` | chained / `pike.with, !pike.dead` | `harbour` (`18.0`) | `me`, `pike` | 7 / `56.6s` |

**Director's Notes for Opus 5.6:**
- **4-Movement Rhythm (The Show's Mid-Series Peak!):**
  1. **Theatrical / Public Climax (`end_steward_*`):** Warm theatrical footlights & drum accents on `opera_stage` (`21.5`) or crisp public morning light in `steward_gate` / `palace_square`.
  2. **Whispered Lamp-Lit Conspiracy Reveal (`end_act_4*`, `set: accounts`):** Intimate chiaroscuro tabletop cinematography echoing `compare_seals` in Act I! Tight macro push-ins on the vermilion hooked stroke (`imperial_pay.svg` vs `same_seal.svg`) — visually connecting Stone Ford's kitchen table in Act I to Lu's back room in Act IV.
  3. **Monumental Scale & Twist (`end_act_4_gate`):** Wide low-angle `fov 50` towering palace walls, crowd surging forward (`e0–e7`) into an eerie, echoing emptiness, tightening onto Eli's face (`fov 28 → 26.5`) as the penny drops about Lingzhou.
  4. **Dusk Brotherhood & Sci-Fi Horizon (`end_act_4_pike`):** Rich golden-violet dusk (`hour 18.0`) on Yunjing's harbour pier, river reflections behind Pike & Eli, subtle insert opportunity on Pike's wavering compass needle, pulling up over the westbound grain ships into the **Act V · The Winter Court** card.

---

### Act V Finale — Winter Court, Six Chests & The Last Call (Climax & Endings)

**Emotional & Story Spine:** Brings BOTH halves of the story to a sweeping, deeply human convergence:
1. **Winter Court Climax (`court_opens`, `court_falls`, `end_chair_open`, `end_chair_drum`, `end_chair`, `end_chair_grain`):** Either Emperor Zhao steps out in a hemp coat to open twelve thousand bushels and stand in the cold with his people (and Auntie Zhou's red-stitched sacks load onto the first cart home to Stone Ford), OR war drums hammer as the Four Great Clans race to carve up the granaries.
2. **Six Chests Ferry Climax (`boat`, `cao_walks`, `end_cargo_taken`, `end_cargo_dead`, `end_cargo_gone`):** Daylight river showdown against Cao's paymaster ("the Ghost sees in the dark with green eyes"), recovering the true grain ledgers and burning the arrest lists.
3. **The Returning Storm & Final Choice (`storm_back` → [VOICED] `last_carrier` → [VOICED] `five_seconds` → [VOICED] `end_weather_home` / `end_weather_stay` → `tales.json` epilogue cards):**
   - `storm_back` (`51.3s`) bridges the entire 5-Act journey at Stone Ford's yard as the rust-colored copper wind rolls over Cloud Mountain — honoring the saved valley, Danny Owens's ridge grave, Vega & Pike watching from the shrine, and Lan's unlatched-door goodbye — before cutting directly into the voiced radio masterpieces `last_carrier` and `five_seconds` ("Eli, you asked me five seconds ago") and the irreversible choice to walk home to 2026 or stay.

| Scene ID | File | Voiced? | Place & Hour | Cast | Shots / Dur |
|---|---|---|---|---|---|
| `court_opens` | `game/story/cutscenes.json` | No | `palace_gate` | `zhao`, `p`, `w`, `x`, `g` | 5 / `35.4s` |
| `court_falls` | `game/story/cutscenes.json` | No | `palace_gate` | `cao`, `g`, `h` | 4 / `26.4s` |
| `boat` | `game/story/cutscenes.json` | No | `ferry` | `cao`, `p`, `g` | 5 / `32.6s` |
| `cao_walks` | `game/story/cutscenes.json` | No | `palace_gate` | `cao`, `w`, `x`, `p` | 4 / `28.4s` |
| `storm_back` | `game/story/cutscenes.json` | No | `farm_yard` | `me`, `tian`, `lan` | 6 / `51.3s` |
| `last_carrier` | `game/story/cutscenes.json` | **LOCKED (4 `.ogg`)** | `set: field_radio` | `me`, `dolan` | 5 / `18.2s` |
| `five_seconds` | `game/story/cutscenes.json` | **LOCKED (9 `.ogg`)** | `farm_gate` (`7.42`) | `me`, `dolan` | 9 / `33.7s` |
| `end_chair_open` | `game/story/endings.json` | No | `palace_gate` | `zhao` (farmer), `p`, `w`, `x`, `g` | 5 / `33.8s` |
| `end_chair_drum` | `game/story/endings.json` | No | `palace_gate` | `cao`, `g`, `h` | 4 / `25.2s` |
| `end_chair` | `game/story/endings.json` | No | `palace_gate` | `a`, `b`, `c` | 5 / `30.2s` |
| `end_chair_grain` | `game/story/endings.json` | No | `palace_gate` (`9.0`) | `w`, `x`, `p`, `xu`, `e0–e8` | 6 / `38.8s` |
| `end_cargo_taken` | `game/story/endings.json` | No | `ferry` (`7.1`) | `cao`, `b`, `me` | 5 / `30.6s` |
| `end_cargo_dead` | `game/story/endings.json` | No | `ferry` (`7.1`) | `a`, `b`, `me` | 5 / `29.9s` |
| `end_cargo_gone` | `game/story/endings.json` | No | `ferry` (`7.2`) | `me` | 3 / `21.7s` |
| `end_supper` | `game/story/endings.json` | No | `farm_house` / `set: ford_table` | `me`, `lan`, `tian`, `zhou` | 13 / `56.1s` |
| `end_weather_home` | `game/story/endings.json` | **LOCKED (8 `.ogg`)** | `set: storm` (`17.0`) | `me`, `dolan` | 10 / `38.4s` |
| `end_weather_stay` | `game/story/endings.json` | **LOCKED (4 `.ogg`)** | `hermitage` (`7.45`) | `me` | 6 / `24.7s` |

**Director's Notes for Opus 5.6:**
- **Visual Callback Symmetry:** `storm_back` should mirror the copper-amber palette of `storm` (Act I opening) encroaching over Stone Ford's familiar cold blue winter ridge; `end_chair_open` should stage Emperor Zhao physically dwarfed by his own colossal palace gate in a rough hemp coat so the humbling lands instantly without a word.
- **Radio Climax Transition:** Let `storm_back` end with wind-blown dust and the green LED blinking on Eli's hip/hand before hard-cutting into `last_carrier`'s macro radio lens (`set: field_radio`).

---

## 3. Opening Cutscene (`storm`, `found`, `wake`) Shot-by-Shot Audio/Visual Audit

All three opening cutscenes run through `game/sets/first_light.gd` and are strictly validated by `tests/game_first_light.gd` (`54` shots, `43` voiced `.ogg` clips in `game/sets/lines/`, `10` SFX/bed `.ogg` files, `189.87s` total runtime). **Zero lines or timings were altered in Stage 2A.**

### Ambient Beds & Non-Voice SFX (`game/sets/lines/`)
- **Looping Beds:** `hum.ogg` (armored truck interior during `storm` and `end_weather_home`), `field.ogg` (winter farm wind during `found`, `wake`, `five_seconds`, `end_weather_stay`).
- **One-Shot SFX:** `diesel.ogg`, `buckle.ogg`, `radio.ogg`, `halt.ogg`, `toll.ogg` (temple bell!), `keys.ogg` (two long, one short radio clicks), `crossing.ogg` (time-tear), `fall.ogg`, `rustle.ogg`, `bowl.ogg`.

### Part A — `storm` (33 shots, `109.32s`, `set: storm`, `hour: 17.0`)

| # | Beat | Time | Lead | Voice `.ogg` (Dur) | Speaker | Spoken Line | Insert | SFX Cues |
|---|---|---|---|---|---|---|---|---|
| 00 | `road` | 6.000s | — | — | — | *(Title: 17 October 2026 / 17:12 · Western desert / Delta Force returning to base)* | No | `0.0s diesel` |
| 01 | `wheel` | 1.730s | — | — | — | *(Truck tire/suspension on highway)* | No | `0.0s diesel` |
| 02 | `ears` | 3.682s | 0.760s | `ears.ogg` (2.812s) | `vega` | "Danny, is that you with the big ears?" | Yes (`2.23s`) | — |
| 03 | `chopper` | 4.186s | 0.140s | `chopper.ogg` (3.816s) | `owens` | "That's a helicopter, Doc. I'm the little guy underneath." | No | — |
| 04 | `call` | 2.629s | 0.140s | `call.ogg` (2.259s) | `me` | "Did Grace pick up when you called?" | No | — |
| 05 | `fridge` | 3.748s | 0.140s | `fridge.ogg` (3.378s) | `owens` | "Yeah. She put the phone in the fridge." | No | — |
| 06 | `why` | 1.416s | 0.140s | `why.ogg` (1.046s) | `vega` | "Why?" | No | — |
| 07 | `cake` | 3.413s | 0.140s | `cake.ogg` (2.823s) | `owens` | "To show me my piece of cake." | Yes (`1.68s`) | — |
| 08 | `four` | 2.417s | 0.140s | `four.ogg` (2.147s) | `me` | "Four already." | No | — |
| 09 | `candles` | 4.426s | 0.140s | `candles.ogg` (3.806s) | `owens` | "I promised we'd blow out the candles together." | No | — |
| 10 | `knife` | 3.347s | 0.140s | `knife.ogg` (2.977s) | `pike` | "Hey, Tang. Can I borrow your knife?" | No | `0.08s buckle` |
| 11 | `belt` | 2.181s | 0.140s | `belt.ogg` (1.811s) | `me` | "Caught your belt again?" | No | — |
| 12 | `thread` | 4.378s | 0.140s | `thread.ogg` (4.008s) | `pike` | "Just cut the orange thread. I'll sew it back on." | Yes (`2.49s`) | `0.25s buckle` |
| 13 | `clock` | 3.401s | 0.140s | `clock.ogg` (3.031s) | `dolan` | "Tang. Ten o'clock. What do you see?" | No | — |
| 14 | `wall` | 3.390s | 0.610s | `wall.ogg` (2.310s) | `me` | "A wall. There are people up there." | No | — |
| 15 | `gate` | 4.480s | — | — | — | *(Ancient city wall & gatekeepers looming in dust)* | Yes (`2.49s`) | — |
| 16 | `desert` | 4.332s | 0.140s | `desert.ogg` (3.962s) | `owens` | "We came through here this morning. That was open desert." | Yes (`2.30s`) | — |
| 17 | `third` | 3.369s | 0.180s | `third.ogg` (2.869s) | `pike` | "Where's the truck behind us?" | Yes (`1.06s`) | — |
| 18 | `two` | 2.943s | 0.140s | `two.ogg` (2.573s) | `dolan` | "Chalk Three, this is Two. Come in." | No | `0.0s, 2.42s radio` |
| 19 | `gps` | 3.023s | 0.420s | `gps.ogg` (2.373s) | `vega` | "I've lost the signal too." | Yes (`1.20s`) | — |
| 20 | `line` | 2.656s | 0.140s | `line.ogg` (2.286s) | `dolan` | "Danny, stay on the white line." | No | — |
| 21 | `ends` | 3.301s | 0.140s | `ends.ogg` (3.061s) | `owens` | "It stops. The road just ends!" | Yes (`1.798s`) | — |
| 22 | `brake` | 1.330s | 0.140s | `brake.ogg` (0.960s) | `dolan` | "Brake!" | No | `0.0s halt` |
| 23 | `stop` | 3.110s | — | — | — | *(Truck skids to a dead stop inside copper storm)* | No | — |
| 24 | `bell` | 4.960s | — | — | — | *(Distant bronze temple bell cuts through engine silence)* | No | `0.31s toll` |
| 25 | `net` | 4.058s | 0.140s | `net.ogg` (3.688s) | `dolan` | "Anyone on this net, key your radio three times." | No | `0.0s radio` |
| 26 | `signal` | 2.658s | 0.140s | `signal.ogg` (2.248s) | `dolan` | "Two long. One short." | No | — |
| 27 | `keys` | 3.830s | — | — | — | *(Close-up on radio LEDs keying two long, one short)* | No | `0.64s keys` |
| 28 | `eli` | 2.909s | 0.140s | `eli.ogg` (2.539s) | `vega` | "Eli. Look at your hand." | No | `1.26s crossing` |
| 29 | `vanish` | 3.120s | — | — | — | *(Blue-white optical shear consumes Eli's left hand)* | No | — |
| 30 | `danny` | 3.270s | 0.630s | `danny.ogg` (2.061s) | `me` | "Danny? Danny!" *(Truck & squad gone; Eli suspended in dust)* | No | — |
| 31 | `empty` | 1.330s | — | — | — | *(Eli drops onto empty earth; fade out)* | No | `0.69s fall` |
| 32 | `title` | 4.300s | — | — | — | *(Title card on black: VEIL OF THE MANDATE)* | No | — |

### Part B — `found` (8 shots, `28.78s`, `place: storm_field`, `hour: 8.39`)

| # | Beat | Time | Lead | Voice `.ogg` (Dur) | Speaker | Spoken Line | Insert | SFX Cues |
|---|---|---|---|---|---|---|---|---|
| 00 | `stalk` | 4.880s | — | — | — | *(Caption: Stone Ford / First light — stubble & frost)* | No | `2.749s rustle` |
| 01 | `father` | 2.795s | 0.093s | `father.ogg` (2.572s) | `lan` | "Father! Over here!" | No | — |
| 02 | `feel` | 3.613s | 0.739s | `feel.ogg` (2.644s) | `lan` | "He's breathing. Here, feel." | Yes (`1.72s`) | `0.0s rustle` |
| 03 | `boots` | 4.725s | 0.350s | `boots.ogg` (4.235s) | `tian` | "Army boots. If the watch finds a deserter in our house..." | No | — |
| 04 | `brother` | 2.806s | 0.018s | `brother.ogg` (2.368s) | `lan` | "What if it was my brother?" | No | — |
| 05 | `lift` | 2.826s | 0.540s | `lift.ogg` (2.056s) | `tian` | "Can you lift him?" | No | — |
| 06 | `no` | 1.803s | 0.140s | `no.ogg` (1.163s) | `lan` | "No." | No | — |
| 07 | `door` | 5.334s | 0.320s | `door.ogg` (4.054s) | `tian` | "Then get me the hammer. We'll carry him on the door." | No | — |

### Part C — `wake` (13 shots, `51.77s`, `place: farm_house`, `hour: 6.56`)

| # | Beat | Time | Lead | Voice `.ogg` (Dur) | Speaker | Spoken Line | Insert | SFX Cues |
|---|---|---|---|---|---|---|---|---|
| 00 | `bowl` | 4.600s | — | — | — | *(Caption: The Tian farmhouse / Two days later — soup bowl)* | No | `0.29s bowl` |
| 01 | `easy` | 3.800s | 0.140s | `easy.ogg` (3.430s) | `zhou` | "Easy. You'll pull the stitches out." | Yes (`1.934s`) | — |
| 02 | `home` | 3.198s | 0.140s | `home.ogg` (2.828s) | `lan` | "You're safe. You're in our house." | No | — |
| 03 | `understand` | 2.585s | 0.140s | `understand.ogg` (2.215s) | `tian` | "Do you understand us?" | No | — |
| 04 | `mother` | 4.237s | 0.470s | `mother.ogg` (3.257s) | `me` | "Most of it. My mother spoke Chinese at home." | No | — |
| 05 | `five` | 4.083s | 0.120s | `five.ogg` (3.573s) | `me` | "There were five of us. Four men and a woman." | No | — |
| 06 | `found` | 3.557s | 0.749s | `found.ogg` (2.258s) | `tian` | "We found two men." | No | — |
| 07 | `other` | 2.914s | 0.386s | `other.ogg` (2.188s) | `me` | "Where's the other one?" | No | — |
| 08 | `walk` | 4.826s | 0.623s | `walk.ogg` (3.553s) | `lan` | "When you can walk, I'll take you to him." | No | — |
| 09 | `watch` | 5.738s | 0.492s | `watch.ogg` (4.968s) | `tian` | "If the watch comes, you're my wife's nephew. Let me do the talking." | Yes (`3.112s`) | — |
| 10 | `name` | 3.295s | 0.278s | `name.ogg` (2.650s) | `zhou` | "What's your name, nephew?" | No | — |
| 11 | `name2` | 3.624s | 0.630s | `name2.ogg` (2.742s) | `me` | "Tang. Eli Tang." | No | — |
| 12 | `breakfast` | 5.312s | 0.310s | `breakfast.ogg` (3.760s) | `zhou` | "Well, Eli Tang. Can you manage a little breakfast?" | Yes (`2.105s`) | — |

---

## 4. Optional Gemini Web-App Audio / SFX / Video Upgrade Slots

If the user chooses to generate higher-production voiceover, cinema SFX, or Veo establishing/transition clips in the Gemini web app, these exact drop-in slots keep `first_light.gd` and all automated tests 100% intact:

### A. Drop-In SFX & Ambience Upgrades (Zero Code/Timing Changes!)
Replace any `.ogg` in `game/sets/lines/` at the exact same duration (or longer for looping beds):
1. `hum.ogg` (loop) — Deep armored MRAP/Humvee cabin rumble + subtle desert wind pressure.
2. `diesel.ogg` — Heavy turbo-diesel pass-by for `storm` shots `00–01`.
3. `halt.ogg` — Hard ABS tire skid on asphalt + loose desert gravel (`storm` shot `22`).
4. `toll.ogg` — Haunting low bronze Tang-era temple bell reverberating across empty desert air (`storm` shot `24`).
5. `crossing.ogg` — Sub-bass atmospheric pressure drop + electromagnetic static tear (`storm` shot `28`).
6. `field.ogg` (loop) — Crisp winter wheat-stubble breeze + distant crow for `found`, `wake`, `five_seconds`, `end_weather_stay`.

### B. Optional Veo Video / High-Impact Establishing Inserts (Non-Voiced Shots Only)
These unvoiced shots have zero lip-sync bindings and are ideal for optional pre-rendered cinematic inserts or Opus 5.6 hero-shader sequences:
- `storm` shots `00` (`road`, 6.0s), `15` (`gate`, 4.48s — ancient walled city emerging from desert haze), `23` (`stop`, 3.11s), `29` (`vanish`, 3.12s — time-tear), `32` (`title`, 4.30s).
- `end_thunder_road` shot `06` (5.5s — aerial sweep down the snowy valley toward Lingzhou's walls).
- `end_act_2` / `end_act_2_shot` shot `06` (4.8s — dispatch rider bolting out the palace gate at dusk).
- `end_act_3` / `end_act_3_broken` shot `06` (5.8s — frontier soldiers streaming east down the desert road).
- `end_act_4_gate` shot `00` & `05` (4.4s / 4.6s — Yunjing's colossal palace gates swinging open onto emptiness).
- `end_act_4_pike` shot `06` (4.8s — dusk harbour cranes & westbound grain ships departing Yunjing).
- `storm_back` shot `00` (4.2s — bruised copper storm front rolling over Cloud Mountain above Stone Ford).

### C. Optional Full Voiceover Upgrade Path (Act I–V Finales)
- All 43 opening clips + 25 Act V radio/ending clips (`68` total in `performances.json`) already have 30 Hz jaw/round lip-sync tracks. Replacing any of those `.ogg` files requires keeping `lead + clip_length <= shot.time` and updating `performances.json[key]` (`[duration, jaw_30fps[], round_30fps[]]`).
- The **new/upgraded Act I–IV finale scenes** (`end_ford_*`, `end_thunder_road`, `end_only_door_beds`, `end_act_2*`, `end_nine_letters_*`, `end_act_3*`, `end_steward_*`, `end_act_4*`, `end_act_4_pike`, `storm_back`) currently use Cinema's dynamic `murmur` + subtitle reading clock — so Gemini TTS voice stems can be attached cleanly in a future audio pass without breaking any existing performance tracks.

## As built: `mood`

Each directed scene has a `mood` in its JSON row, read by `game/sets/film.gd`.
It is the name of a row of `MOODS` (`morning`, `farewell`, `vigil`, `shadow`,
`desert`, `court`, `empty`, `harbour`, `river`, `lantern`, `copper`, and
`field` / `hearth` for the opening), or an object with what is different:

```json
"mood": {"of": "copper", "bearing": 90, "print": {"gain": 1.3}}
```

`print` holds uniforms of `glass.gdshader`; `key` and `rim` are light on the
cast alone; `haze` is density, colour and how much of the sun stands in it.
Haze thins by itself on wide and high shots, because it ends some way out and
would cut the hills in two. A shot can say otherwise with `"haze": 0` (none) to
`1` (all of the mood's).
Look at a scene with `tests/scene_views.gd` (always pass `world`).
