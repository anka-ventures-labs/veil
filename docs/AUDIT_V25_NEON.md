# Veil of the Mandate V25 Freeflow — Round-3 Narrative, Mystery, Time-Travel & Pacing Audit

- **Auditor:** Neon (Story, Mystery, Time-Travel & Narrative Pacing)
- **Target Build:** `/Users/NM/Projects/Veil` — branch `v25-freeflow`, commit `dda275f` (*Freeflow 17 + recovered Act V WIP + radio performances + frontier fixes + V25 characters + WebGL 2/perf*)
- **Scope:** Cold human playthrough audit of all story JSONs (`game/story/*.json`, `places/border/story/*.json`, `places/capital/story/*.json`), narrative systems (`game/legend.gd`, `game/fieldbook.gd`, `game/winter.gd`, `game/missions.gd`, `game/acts.gd`, `game/stone_ford.gd`, `game/river_lessons.gd`, `game/frontier.gd`, `game/yunjing.gd`, `game/people/*.gd`, `game/player/*.gd`, `people/v25/repertoire.gd`, `game/sets/convoy.gd`, `game/sets/field_radio.gd`), and design docs (`docs/STORY.md`, `docs/STORY_AND_COMBAT_REVIEW.md`).
- **Baseline Metrics:** 95 missions (85 main, 10 side) across 5 Acts; 26 story-gated relationships (14 romanceable); 64+ combat beats in `people/v25/repertoire.gd` across 11 unlockable martial techniques; voiced opening & closing radio performances with lip-sync envelopes (`game/story/performances.json`, `game/sets/lines/*.ogg`).
- **Legend:**
  - **Priority:** `P0` (Blocker / Contradiction / Premature Spoiler), `P1` (High-Leverage Upgrade), `Keep/Leave Alone` (Protect List — do not overwrite or break)
  - **Boundary:** `[Neon]` (non-visual story/copy/JSON/logic), `[Opus/Fable/Astra]` (visual/UI/camera/shader/cutscene-staging/audio work)

---

## Executive Verdict

Commit `dda275f` is **already a remarkably well-crafted game** — far stronger than earlier drafts. Its "dry, short, kind" voice, voiced Chalk Two opening/closing radio arc, eerie un-overexplained temporal scatter, 26 monotonic story-gated relationships, and dead-NPC fallback scenes are genuine highlights that **must be protected**.

However, consolidating the 5-Act campaign and recovering the Act V WIP left **9 P0 narrative/mystery breaks** (most urgently: `end_act_2` spoiling Grand Steward Cao, Pike's survival, and the border blockade an entire Act early; `acts[2].line` spoiling Last Well before arrival; a direct 3-red-stitch timeline contradiction between Act I `compare_seals` and Acts II/V; Cao calling Eli *"Sergeant"* and leaking the Act V granary twist in Act IV; `end_chair_grain` teleporting Tian & Lan to Lingzhou right before `letter_west`) plus **4 high-leverage P1 structural opportunities**:
1. **Two-sided time-travel shock** is currently too muted in Act I (`found`, `wake`, `first_watch`) and nearly absent in Acts II–V guard/NPC reactions (`calls.json` has zero disbelief barks for NVG, flashbangs, or suppressed firearms).
2. **Legacy "Thunder" / "Lightning Ghost" phrasing** still leaks across 12 player-facing files even though 90% of the script already organically calls Tang *"the Ghost"*.
3. **Act V WIP** has unfinished emotional seams (8 of 14 romance partners have zero epilogue cards; 8 core Lingzhou allies have zero Act V goodbye reactions; `pike`'s epilogue still references the retired Lingzhou west hall lathe; zero scripted Act V combat set-pieces).
4. **Move acquisition & surrounded brawls are severely back-loaded:** Flying Kick (`move.flight`), Hip Throw (`move.throw`), Dragon's Tail (`move.spin`), and Two Swords (`move.twin`) unlock at **Missions #70–#71 (83% into the campaign)** right before a **0-brawl Act V**, leaving players almost nowhere in the main story to enjoy the late martial repertoire.

---

## 1. What Freeflow 17 + Act V WIP Already Gets Right (Protect List)

Before changing a single line, the following achievements in `dda275f` MUST be treated as load-bearing craft:

| Priority | Boundary | Asset / Location | Why It Works & Must Be Protected |
| :--- | :--- | :--- | :--- |
| **Keep/Leave Alone** | `[Neon]` + `[Opus/Fable/Astra]` | `game/story/cutscenes.json:2-4,41-42`, `game/story/endings.json:74-75`, `game/story/performances.json`, `game/sets/lines/*.ogg`, `game/sets/convoy.gd`, `game/sets/field_radio.gd` | **The Chalk Two Radio Spine** is the emotional masterpiece of the game. Opening with Grace's drawing of the helicopter + *"She put the phone in the fridge"* -> Act I `end_mountain_kept` (*"Who put the phone in the fridge?"*) -> Act V voiced `last_carrier` + `five_seconds` (*"Grace... Eli, you asked me five seconds ago"* / *"There's a farmhouse in the middle of the road"*) -> `end_weather_home` (*"Nineteen minutes"*) & `end_weather_stay` (*"Tell his little girl we look after him here. I'm staying, sir. Tang out."*). **Do not alter voiced text, shot durations, or lip-sync timings.** |
| **Keep/Leave Alone** | `[Neon]` | `game/story/cutscenes.json:12` (`reunion`), `game/story/papers.json:46,49-50`, `game/story/talks.json:354-356`, `game/story/endings.json:49` (`end_short_iron`) | **Temporal Scatter & Anomaly Craft:** Eli wakes 2 days later (`team_list`), Danny's watch card reads `14:12` (3 hours *before* Eli saw the wall), Vega arrived 41 days early and heard Eli's mountain radio call *inside the truck* before the blue light, Pike saw himself in the back seat from the wall and tried to wave them off, and Pike's uncut belt has a grain stalk growing straight through unbroken webbing. Uncanny, restrained, never turns into technobabble. |
| **Keep/Leave Alone** | `[Neon]` | `game/story/court.json`, `game/story/talks.json`, `places/border/story/talks.json`, `places/capital/story/talks.json` | **Humanized Antagonists & "Dry, Short, Kind" Voice:** Every major figure has a real defense (Shen funds south-road patrols; Jin's father died broke selling clean salt; Qiao trades names to shelter 11 deserters; Wu's 9 letters were intercepted; Lin burns 90% of informant lists; Cao kept a city quiet on fear and arithmetic; Zhao signs 100 sheets before breakfast without reading them). Protect this restraint — do not make villains cartoonish. |
| **Keep/Leave Alone** | `[Neon]` | `game/story/visits.json`, `game/story/confidences.json`, `game/story/regards.json`, `game/people/visits.gd`, `game/people/regard.gd` | **26 Story-Gated Relationships:** All 26 NPCs have monotonic 4-chapter arcs gated by both mission progress and days (`_beyond` prevents grinding), with Chapter 2 choice callbacks in Chapter 4 (`visits.gd:109-127`) and dignified friendship vs romance paths (Roshan adding Owens to her driver roll, Qing's knot geometry, Su's cracked cups, Hong's bridge pupils, Zhou's family book). |
| **Keep/Leave Alone** | `[Neon]` | `game/story/endings.json:66-73,113,115`, `places/capital/story/cutscenes.json:11,16,23-24`, `game/story/winter.gd` | **Dead-NPC & Solo Fallback Architecture:** `end_cold_tea_alone`, `end_empty_granary_alone`, `end_last_cup_alone`, `end_owens_alone`, `end_seed_alone`, `end_supper_after`, `end_act_4_wen`, `end_act_4_alone`, `end_only_door_receipt`, `end_witnesses_after`. Players who lose allies never hit softlocks or talking corpses. |
| **Keep/Leave Alone** | `[Neon]` | `game/story/missions.json` (Act I Stone Ford flow), `game/story/banter.json`, `game/fieldbook.gd`, `game/story/fieldbook.json` | **Stone Ford Intimacy & Diegetic Fieldbook:** The opening domestic rhythm (`warm_room` -> `roll_call` -> `two_of_you` -> `first_horse` -> `bread_money` -> `four_bowls` -> `the_threshold` -> `thunder`), road banter, and `fieldbook.gd` make the Tian farm feel like a real home worth leaving or staying for. |

---

## 2. End-to-End Conspiracy & Mystery Credibility (Acts I–V)

### Clue Chain Verification (Stone Ford → Lingzhou → Last Well → Yunjing → Palace)

The intended investigative spine is genuinely clever:
1. **Act I (Stone Ford):** Tax receipt (chipped seal) vs Kou's second levy order (same chipped seal + drawing of Zhou's 3 red stitches) -> points to **Magistrate Shen's** office in Lingzhou (`compare_seals`).
2. **Act II (Lingzhou):** Missing clerk's torn sleeve -> Hong -> roof box -> Shen's two-column books (funding south-road patrols) -> Vega at hospice -> Qiao's fake patient list -> Jin's limed salt -> carter's parcel with Zhou's red stitches & General Wu's receipt (*"We never reached the fort"*) -> roadblock -> points to **Last Well** (`only_door` -> `end_act_2_road`).
3. **Act III (Last Well):** Qing's string triangulation -> Pike's 12 spent 5.56 cases (*"Stop sending boys to test them"*) -> Bao's freight register -> Pei's unsigned palace orders + Wu's 9 held letters -> points back to Lingzhou to identify the **handwriting** (`nine_letters`).
4. **Act IV (Lingzhou → Yunjing):** Su Yin matches Pei's unsigned order to an unpaid tea bill -> **Grand Steward Cao** (`river_road`) -> Yunjing -> Ferryman Lu & Lu Sheng -> Yan -> Blind Qi, Ping, Wen -> Censor Lin (reveals Cao *writes* orders, *somebody else signs them*) -> Pike on grain ship -> Cao's ledger & guild book -> `end_act_4` reveals the **Emperor's hooked red stroke** on the originals, and `end_act_4_gate` reveals **Emperor Zhao has been in Lingzhou since autumn**.
5. **Act V (Lingzhou → Stone Ford):** Madam Xu's missing brother (Cart 17) -> east gate tally -> An's spare hospice register -> night tea infiltration -> `granary_count` + `clan_letters` -> confrontation with **Emperor Zhao** (`chair`) -> seed return -> Danny's rubbing & letter -> `weather` (Chalk Two radio return).

**Where this chain currently breaks (exact P0/P1 defects):**

### P0 Blockers, Contradictions & Premature Spoilers

1. **P0 `[Neon]` — Massive Premature Spoiler in `end_act_2` and `end_act_2_shot`**
   - **Files:** `game/story/endings.json:35-36` (`end_act_2_shot`, `end_act_2`)
   - **Bug:** At the end of Act II (`"ends": "act 2"`), this cutscene cuts to `palace_side_002` showing **Grand Steward Cao** and **Pike** together by name, exposing: (a) Cao is behind Shen and Jin, (b) Pike is alive and working for Cao, (c) Cao orders General Wu to blockade the east road, and (d) Cao calls Tang *"the Lightning Ghost"*.
   - **Damage:** Completely detonates Act III's mystery (who sent Pei's unsigned orders?), Act IV `string`/`twelve_cases` (*"Pike. God, I know that handwriting"*), and Act IV `river_road` (Su Yin revealing Grand Steward Cao's name from the tea bill).
   - **Fix:** Replace `end_act_2` / `end_act_2_shot` with a shadowed/nameless palace dispatch beat (e.g., an unnamed clerk sealing an order to the border with a wax seal and handing it to a courier, or a terse dispatch officer remarking that Lingzhou's revenue stopped and ordering the east road closed) — NO Cao name, NO Pike cameo, NO "Lightning Ghost".

2. **P0 `[Neon]` — Act III Title Card Spoils Last Well Before Arrival**
   - **File:** `game/story/missions.json:5` (`acts[2].line`)
   - **Bug:** `"Three pay chests arrived in Last Well and the soldiers are still hungry. General Wu is ready to march on the people he once defended."` This card fires when Act III begins in Lingzhou (`butts`), *before* Tang travels to Last Well, hears `march_talk`, or discovers the three missing pay chests via Bao's register and Pei!
   - **Fix:** Change `acts[2].line` to reflect what Tang actually knows leaving Lingzhou: e.g., `"The grain carts never reached the border. Follow the receipts west to Last Well before the road closes for good."`

3. **P0 `[Neon]` — Stone Ford 3-Red-Stitch Seed Sack Contradiction (Acts I, II, V)**
   - **Files:** `game/story/cutscenes.json:31` (`compare_seals`), `game/story/endings.json:33-34,77` (`end_only_door_beds`, `end_only_door_receipt`, `end_chair_grain`), `game/story/papers.json:34,62` (`granary_count`, `letter_west`), `game/story/missions.json:567,578` (`first_cart/seam`, `seed_return`), `game/stone_ford.gd:293`
   - **Bug:**
     - In Act I `compare_seals` (`cutscenes.json:31`), Lan explicitly says: *"See the three red stitches? **Mother started doing that after we paid.**"* (meaning ONLY the 6 spring seed sacks kept at home have red stitches, NOT last month's levy!).
     - Furthermore, in modern Stone Ford (`stone_ford.gd:293`), `thunder` retries if the timer expires, so Kou **never takes those 6 seed sacks**!
     - Yet in Act II `end_only_door_beds` & `end_only_door_receipt` (`endings.json:33-34`), Tang identifies *"Zhou's stitching. **This is last month's levy**, before Kou came back"* — impossible if she only started sewing red stitches *after* they paid last month's levy!
     - And in Act V (`papers.json:34`, `missions.json:567,578`, `endings.json:77`), Zhou's red-stitched sacks are sitting inside the Lingzhou palace granary (*"Last year's crop is still here"*) and returned to Stone Ford!
   - **Fix:** Align `compare_seals` (`cutscenes.json:31`) and `acts[0].dossier.lines` (`missions.json:3`) with `docs/STORY.md`: Zhou **always** mends the Tian sacks with three red stitches (every harvest, including last month's levy AND the 6 seed sacks set aside for spring). Then:
     - Kou's order drawing the 3 red stitches *still* proves someone who checked/handled the Tians' sacks (or entered their shed) briefed Shen's office.
     - Last month's diverted levy sacks in Act II (`only_door`) and inside the Lingzhou palace granary in Act V (`granary_count` / `first_cart` / `seed_return`) *genuinely* have Zhou's 3 red stitches!
     - Also tweak `end_seed_return` / `seed_return` copy slightly so it's clear the returned sacks are **Stone Ford's stolen autumn levy grain** (enough to feed and plant across every neighbour farm, including those whose seed Kou *did* take), not specifically the 6 sacks Tang already saved in the yard.

4. **P0 `[Neon]` — Act IV Cao Office Dialogue Leaks Act V Granary Twist & Calls Eli "Sergeant"**
   - **File:** `places/capital/story/talks.json:16` (`cao.nodes.office`, `granary`, `count`)
   - **Bug:** During Act IV in Yunjing, Tang can walk up to Cao in the Secretariat and ask *"Why did you tell Zhao the granary was empty?"* — **a whole Act before** Tang learns in Act V `empty_granary` that Zhao was told the Lingzhou granary was empty! Cao then spoils Act V's exact reveal (*"You have enough until May"*) AND says: **`"Will you still be here in May, Sergeant?"`** — an 11th-century Grand Steward using a 21st-century US Army rank breaks the entire setting!
   - **Fix:** Gate the `granary` choice (or rewrite it for Act IV Yunjing to ask *"Why are you keeping Yunjing's granary shut?"* after `paper guild_book`), and replace `"Sergeant"` with `"stranger"` / `"soldier"` (and `"April"` / `"May"` with `"spring"` / `"the fourth month"`).

5. **P0 `[Neon]` — Act III Lan Dialogue Leaks Cao's Name & Retired Lingzhou-Ferry Plot**
   - **File:** `game/story/talks.json:197` (`lan.nodes.far`)
   - **Bug:** Gated on `["act 3"]` (`bond lan 4, legend 1`), Tang can ask Lan *"What do people say about the steward?"* and she replies: *"A clerk told me **Cao** pays for a boat below the mountain..."* — spoiling Cao's name in Act III (before `river_road`) and referring to the retired pre-Yunjing plot where Cao fled Lingzhou by boat!
   - **Fix:** Gate `lan.nodes.far` on `["act 5", "mission cold_tea"]` (or `["fate cao any"]`) and update her line to talk about **Cao's paymaster** (setting up `six_chests`) or the winter court in Lingzhou.

6. **P0 `[Neon]` — Act V `end_chair_grain` Teleports Tian & Lan to Lingzhou Gate Right Before `letter_west`**
   - **Files:** `game/story/endings.json:77` (`end_chair_grain`), `game/story/missions.json:566-575` (`first_cart`, `last_cup`)
   - **Bug:** Completing `first_cart/seam` fires `milestone: "drivers"` -> `end_chair_grain` (recycled from `end_legacy_steward_grain`), showing Tian and Lan standing outside **Lingzhou's palace gate** spotting *"Last year's crop"* with Zhou's red thread. Immediately after, `last_cup` sends Tang to Su's teahouse to read `letter_west` *sent from Stone Ford*, and `seed_return` sends Tang back to Stone Ford as if he hasn't seen Tian or Lan yet!
   - **Secondary bug (`missions.json:566`):** `first_cart.why` statically reads *"The guards still hold the store keys"* even on the `fate zhao persuaded` branch where Zhao literally opened the granary himself in `end_chair_open`!
   - **Fix:** Remove Tian & Lan from `end_chair_grain` (have **Madam Xu** / a Stone Ford carter & Old Man Fu spot the red-stitched sacks and load the first cart headed up to Stone Ford, so Tang sees them off and then rides home to meet the Tians in `owens_letter` / `seed_return`). Rewrite `first_cart.why` neutrally (`"The granary doors are open, or the porters are ready to force them. Take your tally of Stone Ford's wagons to the drivers."`).

7. **P0 `[Neon]` — Duplicate Granary Totals (9,100 / 3,040) & Rice vs Millet Clash Across Yunjing & Lingzhou**
   - **Files:** `places/capital/story/cutscenes.json:21` (`end_steward_taken`), `game/story/papers.json:34` (`granary_count`), `game/story/cutscenes.json:25` (`cao_walks`), `game/story/endings.json:40` (`end_empty_granary`)
   - **Bug:** In Act IV Yunjing (`end_steward_taken`), Cao reads aloud: *"Rice, **nine thousand one hundred** bushels... Wheat, **three thousand and forty**."* In Act V Lingzhou (`granary_count`, `end_empty_granary`, `cao_walks`), the Lingzhou west hall has the exact same recycled numbers but calls the first grain **Millet** (*"Millet, **9,100** bushels. Wheat, **3,040**"*).
   - **Fix:** Differentiate Yunjing's imperial reserve numbers in `end_steward_taken` (e.g., *"Rice, fourteen thousand two hundred bushels... Wheat, six thousand eight hundred"*) so Lingzhou's `9,100 millet / 3,040 wheat` reads as a distinct provincial winter-court storehouse.

8. **P0 `[Neon]` — Hospice Bed Count Contradiction (22 vs 40)**
   - **Files:** `game/story/endings.json:28` (`end_names_dead`) vs `game/story/papers.json:11` (`hospice_book`), `game/story/cutscenes.json:13` (`beds`)
   - **Bug:** `hospice_book` and `beds` establish **22 beds** (11 fit to march). In `end_names_dead`, Vega angrily says: *"I have **forty beds** and nobody to pay the staff."*
   - **Fix:** Change `"forty beds"` to `"twenty-two beds"` in `endings.json:28`.

9. **P0 `[Neon]` — `end_thunder_master_with` Teleports Lu Sheng & Fires Without `lu.found`**
   - **Files:** `places/capital/story/cutscenes.json:13` (`end_thunder_master_with`) vs `places/capital/story/talks.json:6` (`ferryman.ship`, `ferryman.tide`, `ferryman.son_home`)
   - **Bug:** When Pike is rescued (`pike.with`), Ferryman Lu says *"He sank twice... **My boy had to get in after him.**"* Two contradictions: (a) in `ferryman.ship`/`tide`, Lu Sheng is still locked in a customs storehouse for the night and `lu.home` isn't set until *after* `thunder_master`, and (b) `end_thunder_master_with` only checks `["pike.with", "!pike.dead"]` — it never checks `lu.found`! If Tang boarded the ship without telling Lu about Sheng first, Lu still references his rescued boy.
   - **Fix:** Either gate the *"My boy had to get in after him"* line on `lu.found` (split or swap with *"Had to haul him over the gunwale by his belt"*) or have Lu confirm he already broke Sheng out of the storehouse before rowing out to the east pier.

### P1 Continuity & Polish Defects in the Mystery Chain

- **P1 `[Neon]` — Stone Ford `end_ford_dead` / `end_ford_alive` Amnesia & Missing `levy.clear` Variant (`game/story/endings.json:6-7,12`, `game/story/missions.json:1`):**
  - **Stone Ford Continuity Check:** Overall, `dda275f` *mostly* fixed Stone Ford cleanly — `compare_seals` -> `end_ford_dead`/`end_ford_alive` turns cleanly on the ridge shot (kill vs warning shot), and `only_door` exposes Zhou's stitching on both `end_only_door_beds` (Vega) and `end_only_door_receipt` (solo).
  - **Two remaining snags:** (1) In `end_ford_dead` & `end_ford_alive` (`endings.json:6-7`), Tian says *"Come on, nephew"* and Eli asks *"Nephew?"* as if hearing it for the first time — even though Tian **already established the nephew cover** in the voiced `wake` cutscene (`cutscenes.json:3`, `beat: "watch"`) and Zhou called him `"nephew"` immediately after! Change Eli's line to a dry callback (*"Still Zhou's side?"* / *"Thought we retired that story"*). (2) `acts[0].boss.ends` (`missions.json:1`) still allows `levy.clear`, which has no `end_ford_clear` entry and falls back to legacy `end_thunder_fought` (repeating Kou's dropped orders after `compare_seals` already analyzed them). Add `end_ford_clear` (when `["ford.compared", "levy.clear"]`) or remove `levy.clear` from modern `thunder` resolution.
- **P1 `[Neon]` — `end_empty_granary` Repeats the Act IV Royal-Stroke Reveal (`game/story/endings.json:40` vs `places/capital/story/cutscenes.json:22-24`):**
  - In `end_act_4`, Wen/Tang ALREADY discovered the Emperor's hooked red stroke on the Stone Ford and Pei originals. Yet in Act V `end_empty_granary`, Tang says *"I thought the Emperor never saw the count"* and Su has to point out *"That's his seal. Look at the stroke next to it"* as if he's seeing it for the first time. Tighten Tang's line to sharpen the twist instead of repeating it: *"In Yunjing he signed what Cao put in front of him. Here, he signed both halves of the same page."*
- **P1 `[Neon]` — Autumn vs Winter Court Timing Clash (`game/story/missions.json:7` vs `places/capital/story/cutscenes.json:25`):**
  - `end_act_4_gate` says *"His Majesty has been in Lingzhou **since the autumn**."* Act V's title card (`missions.json:7`) says *"The winter court **has come** to Lingzhou"* (sounding like it just arrived). Change to *"The winter court sits behind Lingzhou's walls."*
- **P1 `[Neon]` — Anachronistic Modern Calendar & Language Leaks:**
  - `game/story/endings.json:108` (`end_string_signed`): Wu Qing says *"You wrote your name in **English**."* An 11th-century Song-era military engineer would not know the word "English"! Change to *"in those foreign letters"* or *"in your own script"*.
  - `game/story/endings.json:112` (`end_cold_tea`): Madam Xu says *"On **Monday** he brought thirty wagons..."* Change to *"Three days ago"*.
  - `game/story/endings.json:101` (`old_end_zhen_herbs`): Zhen says *"on **Friday**."* Change to *"at the next market day"*.
  - `places/capital/story/talks.json:11` (`ping.nodes.work`): Ping says *"nineteen **miles** a day"* while `banter.json:4` correctly uses ***li***. Change to *"sixty li a day"* (or *"half a day's march"*).
  - `game/story/epilogue.json:29` (`zhao`): *"until the ninth of **May**"* -> *"until the fourth month, when the first new barley arrived"* (matches `end_empty_granary` if `May` -> `the spring harvest`).
- **P1 `[Neon]` — Stale Lesson & Act Feature Copy:**
  - `game/story/lessons.json:28`: Tells player *"Select a route with 1 to 4"* for `thunder/stop`, which now only has 2 routes in `options.json:9`.
  - `game/story/missions.json:6` (`acts[3].new`): Lists *"the servant's coat"* as new in Act IV Yunjing, even though Hua already awards `clothes servant` in Act II `hua_pin` (`game/story/talks.json:411`). Replace with *"the silk robe"* (given by Sai Feng in `curtain`).

---

## 3. Time-Travel Shock, Cognitive Dissonance & Recurring Delta-Through-Time Spine

### Honest Assessment of `dda275f`

What works: **Eli's internal grief and temporal disorientation** are genuinely strong. `roll_call` -> `end_roll_call` (*"My mother took me to see it. You had to buy a ticket"*) -> `no_tracks` (*"Six tons of truck. Not a single tyre mark"*) -> `end_short_iron` (`14:12` watch discrepancy) -> `reunion` (Vega heard his mountain call in the truck) -> `pike` (grain stalk growing through unbroken webbing) -> `five_seconds` (*"Eli, you asked me five seconds ago"*).

What is **noticeably missing or undercooked**:

1. **P1 `[Neon]` — Two-Sided Act I Disbelief Is Too Casual (`found`, `wake`, `no_tracks`, `first_watch`)**
   - **Files:** `game/story/cutscenes.json:2-3,27,34` (`found`, `wake`, `no_tracks`, `first_watch`), `game/story/talks.json` (Tian/Zhou/Lan early nodes)
   - **Diagnosis:**
     - In `found` (`cutscenes.json:2`), Tian sees a man in 2026 Delta Force Multicam, synthetic weave, Kevlar plates, and Vibram-soled tactical boots lying in the millet and casually says *"Army boots. If the watch finds a deserter in our house..."* — ZERO reaction to impossible fabric, plastic buckles, rubber soles, or metal fasteners. (Note: `found` and `wake` are voiced! **Keep/Leave Alone** the voiced audio beats in `found` and `wake` — inject the tactile disbelief into **unvoiced** Act I follow-ups instead!)
     - In `no_tracks` (`cutscenes.json:27`), Lan casually drops *"I saw you fall. Just you. You were sitting down in the air"* — a jaw-dropping supernatural image that gets zero follow-up beat of fear or awe, and Eli responds calmly *"I think I've fallen back through time. Hundreds of years."* and Lan immediately pivots to *"Then who's going to tell Grace about her father?"* It's beautifully dry, **but skips the gut-check** of an 11th-century farm girl processing a man who fell sitting out of thin air!
     - In `first_watch` (`cutscenes.json:34`), Eli pulls out military night-vision goggles and simply says *"Those green lenses you put in my bag. Give me a second."* Lan shows zero curiosity or shock at glowing electronic optics that let a man see in pitch darkness.
   - **Clean `[Neon]` Fix (Protecting Voiced `found`/`wake`):**
     - Add 1–2 short, grounded, unvoiced inspection lines in `warm_room` / `roll_call` / `first_watch` and `tian`/`zhou`/`lan` early talk nodes: Zhou noting his shirt has *no weave she recognizes and melts near the stove*; Tian turning over a synthetic buckle or rubber boot heel (*"What animal has hide like this?"*); Lan in `no_tracks` admitting her hands shook for an hour after watching a man drop seated from an empty sky; Lan in `first_watch` flinching when the faint green glow lights Eli's eyes (*"Your eyes just turned green. Don't look at Father with those on."*). Keep Freeflow 17's "dry, short, kind" cadence — 1–2 sharp concrete observations beat a paragraph of sci-fi speechifying.

2. **P1 `[Neon]` — Zero Guard/Combat Disbelief Callouts for Future Tech (`calls.json`, `remarks.json`, `throwing.gd`, `rifle.gd`)**
   - **Files:** `game/story/calls.json`, `game/story/remarks.json:2-3`, `game/player/throwing.gd`, `game/player/rifle.gd`, `game/watch/senses.gd`
   - **Diagnosis:** An 11th-century patrolman has **no mental framework** for a flashbang, a suppressed 9mm/5.56 shot, night-vision stalking in total blackout, or modern CQC disarms. Yet `game/story/calls.json` has 23 callout buckets and **ZERO** buckets for:
     - **Flashbang detonation (`_flash` in `throwing.gd`):** Guards get stunned silently instead of panicking at blinding white fire + deafening concussion (*"My eyes! White fire!"*, *"Who threw the sun?!"*, *"I can't hear! Where is he?!"*).
     - **Suppressed pistol / silent distant hit (`rifle.gd`):** Guards use generic `heard`/`found` barks instead of disbelief at a lethal wound with no arrow and no bowstring (*"No shaft! What hit him?!"*, *"He dropped—I didn't hear a bow!"*, *"Look at the hole—there's nothing in it!"*).
     - **Pitch-dark / NVG stealth (`goggles.gd` active at night):** Guards never express dread that someone is moving effortlessly in total darkness (*"Bring a torch—he sees in the dark!"*, *"Lanterns up! Don't stand in the shadow!"*).
     - **Tactical gear / modern uniform (`remarks.json:2-3`):** Only 3 mild street lines (`"Is there a play in town?"`, `"Lost your horse?"`). Add 4–5 subtle, dry Act II–IV town remarks noticing his strange gear when wearing `player` clothes (*"No seam on those boots..."*, *"Look at the glass on his belt. Foreign merchant?"*, *"Walks like an officer, dressed like nobody's army."*).

3. **P1 `[Neon]` + `[Opus/Fable/Astra]` — Recurring Delta-Through-Time Spine Across Acts II–V**
   - **What `[Neon]` can wire cleanly:**
     - **Scholarly / Tactical Disbelief Beats (1 subtle beat per Act):**
       - *Act II (Vega / Su / Hong):* Hong already notices Eli fights differently (*"You're fast"*); add 1 sharp line where Hong notes Eli's tight modern boxing guard (*"You keep your elbows in like a man fighting in a hallway"*).
       - *Act III (Wu Qing):* Qing's geometric triangulation of Eli's rifle shot (`string`) is already brilliant — add 1 beat where she examines the brass 5.56 casing from `twelve_cases` (*"No smith in Lingzhou can draw brass this thin. And there's no seam."*) to bridge Eli's world and hers through craft.
       - *Act IV (Censor Lin / Cao):* Lin's line *"In one of them you are nine feet tall"* is gold; add 1 line in `cao` (`house`) noting reports of a man who walks through dark courtyards without a lamp and strikes without an arrow (*"My guards think you're a mountain spirit. I think you're just better armed."*).
       - *Act V (Zhao / `weather`):* Already nails the contrast through `five_seconds` and `end_weather_home` (*"Nineteen minutes"*).
     - **Asymmetric Blackout / NVG Opportunities:**
       - `[Neon]` Add optional night-blackout tips in `options.json` / `fieldbook.json` for `night_tea` / `empty_granary` / `six_chests` (putting out courtyard lanterns or approaching after curfew with NVG).
       - `[Opus/Fable/Astra]` Visual/audio polish for NVG green eye-glint reaction in cutscenes, lantern-snuff darkness contrast, and flashbang ring/glare feedback on guards.

---

## 4. Organic Ghost / Demon Legend (Drop "Thunder" / "Lightning Ghost")

### Audit Summary

90% of `dda275f`'s best dialogue **already calls Tang `"the Ghost"`** (`yan_caught`, `street_capital`, `boat`, `end_ford_dead`, `end_ford_alive`, `end_pass_seller`, `end_reader_dead`, `stage_begins`, `epilogue.json`). Only a handful of legacy holdover lines still say `"Thunder"`, `"Dry Thunder"`, `"Lightning Ghost"`, or `"Thunder Master"`.

**Check on `"the six"`:** Already clean in `dda275f`! All player-facing uses of `"six"` refer to literal concrete things (`court.json:4` Jin's six cousins' salt shops; `epilogue.json:34` Ma's six salt loads; `talks.json:317-318` Qing's six men hunting the shooter; six seed sacks; six chests). The only `"one of the six"` reference is a non-player-facing code comment in `game/people/figure.gd:2`.

### A. Internal IDs — MUST KEEP STABLE (Save & Test Compatibility)

| Priority | Boundary | File(s) & Keys | Rule |
| :--- | :--- | :--- | :--- |
| **Keep/Leave Alone** | `[Neon]` | Mission IDs `thunder`, `thunder_master` (`game/story/missions.json`, `game/story/visits.json`, `game/story/talks.json`, `game/story/fieldbook.json`, `game/stone_ford.gd`, `game/yunjing.gd`) | **DO NOT RENAME** internal mission IDs (breaks saves and scripts). |
| **Keep/Leave Alone** | `[Neon]` | Item ID `thunder` (`game/story/goods.json`, `game/player/throwing.gd`, `game/main.gd`, `ui/`) | **DO NOT RENAME** internal inventory key `thunder`. |
| **Keep/Leave Alone** | `[Neon]` | Perch ID `thunder_rock` (`game/story/options.json`, `game/story/missions.json`, `places/lingzhou/`) | **DO NOT RENAME** internal perch ID `thunder_rock`. |
| **Keep/Leave Alone** | `[Neon]` | Cutscene keys `end_thunder_*`, `end_thunder_master*`, `end_legacy_thunder_master*` | **DO NOT RENAME** cutscene keys. |

### B. Complete Catalog of Player-Facing `"Thunder"` / `"Lightning"` Occurrences to Replace

| # | Priority | Boundary | File & Line / Key | Current Player-Facing Prose | Proposed Organic Replacement |
| :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **P1** | `[Neon]` | `game/legend.gd:7` (`NAMES`) | `["Nobody", "Dry Thunder", "The Lightning Ghost", "The Lightning Ghost of Cloud Mountain"]` | `["Nobody", "The Ridge Demon", "The Ghost", "The Ghost of Cloud Mountain"]` |
| 2 | **P1** | `[Neon]` | `game/legend.gd:8-9` (`SAID`) | `"In the market they have a word for it now: dry thunder."` / `"Nobody says \"thunder\" any more. They say \"the Lightning Ghost\", and look at the mountain."` | `"At the mill they whisper of a mountain demon on the ridge."` / `"Nobody whispers 'demon' any more. They say 'the Ghost', and look at the mountain."` |
| 3 | **P1** | `[Neon]` | `game/story/scenes.json:4` (`levy.cry`) | `"Thunder! Thunder, and not a cloud!"` | `"Witchcraft! Something cracked the air—run!"` |
| 4 | **P1** | `[Neon]` | `game/story/cutscenes.json:7` (`after_shot`) | `"Where did that come from? There's not a cloud up there!"` / `"Thunder! Run!"` | `"What broke that jar?! There's nobody there!"` / `"A demon on the ridge! Run!"` |
| 5 | **P1** | `[Neon]` | `game/story/endings.json:7` (`end_ford_alive`) | `"Kou went to the mill. Told his mother a bolt of lightning missed him by a foot."` | `"Kou went to the mill. Told his mother a mountain devil spat iron past his boot."` |
| 6 | **P1** | `[Neon]` | `game/story/endings.json:11` (`end_thunder_dead`) | `"...calling it lightning."` / `"...where the lightning struck."` | `"...calling it witchcraft."` / `"...where the demon struck."` |
| 7 | **P0/P1** | `[Neon]` | `game/story/endings.json:35-36` (`end_act_2_shot`, `end_act_2`) | `"Put the Lightning Ghost on the list."` | *(Cut/rewritten per P0 #1 anyway — if any line remains, use `"the Ghost"`.)* |
| 8 | **P1** | `[Neon]` | `game/story/tales.json:4` (`ghost`) | `"The Lightning Ghost gets away."` | `"The Ghost gets away."` |
| 9 | **P1** | `[Neon]` | `game/story/papers.json:26` (`ghost_poster`) | `"The Lightning Ghost, dead or alive."` | `"The Ghost of Cloud Mountain, dead or alive."` |
| 10 | **P1** | `[Neon]` | `game/story/gossip.json:29` (`s_shot`) | `"Thunder, maybe?"` | `"A mountain spirit, maybe?"` / `"Witchcraft, they said."` |
| 11 | **P1** | `[Neon]` | `game/story/gossip.json:50` (`levy_post_dirt`) | `"...where the lightning hit."` | `"...where the devil struck."` |
| 12 | **P1** | `[Neon]` | `game/story/gossip.json:52` (`bed_counters`) | `"Straight to the Thunder Master. Don't tell anyone I told you."` | `"Straight to the foreign powder-maker. Don't tell anyone I told you."` |
| 13 | **P1** | `[Neon]` | `game/story/remarks.json:18` (`legend 1`) | `"Thunder in a clear sky. Right over Stone Ford."` | `"A crack out of nowhere, right over Stone Ford. Not an arrow in sight."` |
| 14 | **P1** | `[Neon]` | `game/story/talks.json:244` (`su.nodes.who`) | `"Your customers call it thunder."` | `"Your customers call it witchcraft."` |
| 15 | **P1** | `[Neon]` | `game/story/talks.json:298-299` (`qing.nodes.carpenter`, `qing.nodes.simple`) | `"They say that was lightning."` / `"...where the soldiers heard thunder."` | `"They say a mountain ghost did that."` / `"...where the soldiers heard that crack."` |
| 16 | **P1** | `[Neon]` | `places/capital/story/cutscenes.json:4` (`theatre_play`) | `"The Lightning Ghost\nA play in three acts"` | `"The Cloud Mountain Ghost\nA play in three acts"` |
| 17 | **P1** | `[Neon]` | `game/story/epilogue.json:72` (`end`, `legend 2`) | `"...only had to ask if the sky looked clear."` | `"...only had to glance up at the ridge."` |
| 18 | **P1** | `[Neon]` | `game/story/goods.json:2,6`, `game/player/throwing.gd:6`, `ui/hud.gd:1207` *(optional UI polish)* | `"Thunder charge"` / `"Make a thunder charge"` | `"Powder charge"` / `"Make a powder charge"` (keep item ID `thunder` unchanged!) |
| 19 | **P1** | `[Neon]` | `game/story/missions.json:563,600`, `game/story/options.json:7,12`, `game/story/fieldbook.json:1290` *(optional)* | `"Thunder Rock"` (display name of perch `thunder_rock`) | `"Cloud Crag"` or `"Watchman's Crag"` (keep internal perch ID `thunder_rock` unchanged!) |

### Proposed 4-Stage Organic Progression
- **Stage 0 (`0.00`):** `Nobody` — Just Tian's strange "nephew".
- **Stage 1 (`0.10`, Act I → early Act II):** `The Ridge Demon` — Superstition and panic at Stone Ford; soldiers can't explain an invisible crack that shattered a wine jar or felled Kou with no bowstring.
- **Stage 2 (`0.34`, mid Act II → Act III):** `The Ghost` — Hushed teahouse and market whispers; guards check eaves; wanted posters draw horns on a face nobody has clearly seen.
- **Stage 3 (`0.72`, Acts IV–V):** `The Ghost of Cloud Mountain` — Folklore, Sai Feng's three-act opera in Yunjing, mothers getting children indoors, officials straightening their ledgers.

---

## 5. Act V WIP Completeness & Emotional Payoff

### Mission-by-Mission Audit (All 12 Main Missions + `six_chests`)

| # | Mission ID | Title | Verdict | Findings & Exact Locations |
| :--- | :--- | :--- | :--- | :--- |
| 74 | `cold_tea` | A Table for Three | **P1 `[Neon]`** | Great re-entry scene with Su & Madam Xu + dead-Su solo fallback (`end_cold_tea_alone`). Fix `"On Monday"` (`endings.json:112`). |
| 75 | `receipts` | What a Sack Is Worth | **Keep** | Clean, grounded investigative beat (`cart_seventeen` cutscene + market tower posting + `end_receipts`). |
| 76 | `witnesses` | The Spare Register | **P1 `[Neon]`** | Good moral dilemma (burn addresses vs expose clerk), **BUT** `end_witnesses` / `end_witnesses_hidden` (`endings.json:66-69`) and `epilogue.json:68-69` abruptly hinge the emotional weight on **Little Fish's previously unmentioned sister** (*"Take my sister too. She put the bundle under the arch for Madam Xu"* / *"two sisters"*). Add 1 mention of Little Fish's kitchen-maid sister in Act II `little_fish` or `end_cold_tea` so she doesn't materialize out of nowhere. |
| 77 | `night_tea` | His Cup Comes Back Full | **Keep** | Wonderful stealth-disguise infiltration and dry guard banter (`end_night_tea`: *"No. That's where I sleep."*). Consider adding an optional dark-courtyard NVG route note in `options.json` (`P1`). |
| 78 | `empty_granary` | The Winter Reserve | **P1 `[Neon]`** | Strong twin-ledger discovery + `clan_letters`, **BUT** `end_empty_granary` (`endings.json:40`) repeats the Act IV hooked-stroke reveal as if new (see §2) and clashes with Yunjing's `9,100 / 3,040` numbers (P0 #7). |
| 79 | `chair` | A Signature | **P1 `[Neon]`** | Good quiet confrontation with Emperor Zhao (`persuaded` vs `dead` from perch). However, there is **no combat climax option** (unlike Acts I–IV) — if Tang confronts Zhao in person and refuses a deal or guards burst in, a desperate palace-courtyard brawl escape would give Act V kinetic weight (see §6). |
| 80 | `first_cart` | The First Cart | **P0 `[Neon]`** | **Two P0/P1 defects:** (1) `end_chair_grain` (`endings.json:77`) teleports Tian & Lan to Lingzhou right before `letter_west` (P0 #6); (2) `first_cart.why` (`missions.json:566`) says *"The guards still hold the store keys"* even when Zhao opened the granary himself. |
| 81 | `last_cup` | A Cup on the House | **Keep** | Tender farewell with Su Yin (`end_last_cup_love` / `friend` / `guest` / `alone`) and `letter_west`. |
| 82 | `owens_letter` | For His Daughter | **Keep** | Deeply moving quiet mission — charcoal rubbing on Danny's grave post + Zhou copying the letter into the family book (`end_owens_letter`). |
| 83 | `seed_return` | Spring Planting | **P0 `[Neon]`** | Emotionally lovely (`end_seed_return` / `end_seed_short`), **BUT** depends on resolving P0 #3 (the 3-red-stitch Stone Ford levy vs seed sack contradiction) so returning Zhou's stitched sacks makes 100% factual sense. |
| 84 | `supper` | One More Bowl | **Keep** | Pitch-perfect domestic payoff mirroring Act I `four_bowls`. |
| 85 | `weather` | The Last Call | **Keep (core)** / **P1 (goodbyes)** | The voiced `last_carrier` + `five_seconds` + `end_weather_home` / `end_weather_stay` sequence is unforgettable. **Gap:** Goodbyes before crossing only exist for Tian, Lan, Zhou, Vega, Pike, and Su — see below. |
| Side | `six_chests` | Six Chests | **Keep** | Solid timed Act V side mission (`boat` + `landing` 4-guard ambush + `end_cargo_*`), **BUT** note it is the *only* fight in all of Act V, and optional! |

### Act V Emotional Payoff Gaps (`epilogue.json` & Goodbyes)

1. **P1 `[Neon]` — 8 of 14 Romanceable/Marriable Partners Have ZERO Epilogue Cards (`game/story/epilogue.json`):**
   - `epilogue.json` includes romance cards for `lan`, `su`, `qing`, `yan`, `wen`, and `feng` — **zero cards** for **`fen`, `zhen`, `mei`, `hua`, `yun`, `roshan`, `nara`, or `ning`**! A player who completes all 4 visits, romances, and proposes to Fen, Mei, Yun, Roshan, Nara, etc. gets complete silence in the ending slides.
   - **Fix:** Add compact 1-slide epilogue groups (with `went.home` vs `stayed` variants) for the remaining 8 romanceable NPCs.
2. **P1 `[Neon]` — `love_qing` Missing Stay Card & `capital` Romance Cards Ignore `went.home` vs `stayed` (`game/story/epilogue.json:47-49,53,64`):**
   - `love_qing` (`epilogue.json:64`) only has `when: ["love.qing", "went.home"]` — if Eli *stays* with Qing, no `love_qing` stay card fires (only `qing` line 53 about her winning the autumn shoot).
   - `capital` (`epilogue.json:47-49`) runs the same `love.yan` / `love.wen` / `love.feng` text whether Eli stayed in 11th-century China or vanished back to 2026! (e.g., `love.feng` says *"He falls asleep in the second act, and she forgives him"* even when `went.home` is true!). Split `went.home` vs `stayed` for `yan`, `wen`, `feng`, and add a `stayed` card for `love_qing`.
3. **P0/P1 `[Neon]` — `pike` Epilogue Still References Retired Lingzhou Palace Lathe (`game/story/epilogue.json:44,46`):**
   - `pike.dead` says *"Pike's lathe stood silent in the **west hall**"* and `pike.met` says *"Pike gave you ninety-eight seconds before he shouted for the guard. The kitchen boy survived."* Both are leftovers from the pre-Yunjing build where Pike worked in Lingzhou's palace west hall instead of on a grain ship in Yunjing harbour!
   - **Fix:** Update `pike.dead` to *"the east pier"* / *"the grain ship's hold"* and `pike.met` to reflect `pike.against` on the Yunjing ship (*"The grain ship sailed before dawn. Nobody in Yunjing ever found out who built the charges"*).
4. **P1 `[Neon]` — Missing Act V `radio.reached` Goodbye Nodes (`game/story/talks.json`):**
   - Once `radio.reached` fires in `weather`, players are explicitly told *"Finish any goodbyes first."* Currently only Tian (`winter_wheel`), Lan (`winter_love`/`winter_grace`), Zhou (`winter_soup`), Vega (`end`), and Pike (`winter_remember`) have `radio.reached` goodbye dialogue. **Qing, Hong, Ma, Geng, An, Fen, Zhen, Mei, Hua, and Yun** have zero Act V farewell lines and revert to generic mid-game chatter! Add 1 brief 2-line `winter_bye` node (`when: ["radio.reached"]`) for at least Qing, Hong, Fen, Zhen, and Yun/Mei/Hua/An.

---

## 6. Relationships, Move Acquisition & Mission Pacing

### A. 26 Story-Gated Relationships (`visits.json`, `confidences.json`, `regards.json`)

- **Structural Health (`Keep/Leave Alone`):** All 26 NPCs pass strict monotonicity checks (`visits.json` chapters 1→4 align cleanly with mission order), anti-grind day pacing (`_beyond`), and Chapter 2→4 callback flags (`visits.gd:109-127`).
- **Two Pacing Friction Points (P1 `[Neon]`):**
  1. **Feng's Act V Backtracking Trap (`game/story/visits.json`, `feng` chapter 4):** Feng lives in **Yunjing**, yet her 4th visit is gated on Act V `empty_granary` (which happens back in **Lingzhou**). Unless a player sails all the way back to Yunjing during Act V's Lingzhou climax just to talk to Feng, they will miss her Chapter 4 confidence and romance conclusion. Move Feng's Chapter 4 gate to `mission steward` (end of Act IV Yunjing, matching Yan & Wen's Act IV cadence).
  2. **Act III Border Visit 4 Squeeze (`roshan`, `nara`, `ning`, `hu`):** All four gate Visit 4 on `mission nine_letters` (the final mission of Act III). Players who immediately ride back to Lingzhou for Act IV (`river_road`) miss Visit 4 unless they sleep an extra day in Last Well first. Consider unlocking Visit 4 one mission earlier (`mission petition` / `mission nine_letters` started) or adding a subtle journal nudge before leaving Last Well.

### B. 64-Move Repertoire & Technique Acquisition Pacing (Major P1 Finding)

`people/v25/repertoire.gd` contains **64+ distinct martial beats** (`BEATS`), and `game/player/fight.gd` gates the richest crowd-control, aerial, disarm, and weapon-mastery forms behind 11 progression flags (`missions.json:9` `earned`). Auditing exact unlock mission indices out of 85 main missions exposes **severe late-game back-loading**:

| Campaign Point | Main Mission # (% of Campaign) | Mission ID | Moves / Combat Tools Unlocked | Scripted Melee Brawls in Act |
| :--- | :--- | :--- | :--- | :--- |
| **Act I** (16 main) | #9 (11%) | `open_hand` | Basic punches/kicks/dodge/block (sparring Wei) | **1 brawl** (`the_threshold`: 2 guards + Kou 1v1) |
| **Act II** (24 main) | #21 (25%) | `old_master` | `move.elbow` (Mantis Elbow) | **3 brawls** (`raid` 4 thugs, `wagon` 4 guards, `gang` 4 thugs; plus side `press_gang` 3) |
| **Act II** | #22 (26%) | `turning_gate` | `move.counter` (Counter) + `move.sweep` (Sweeping Leg) | *(No new moves for next 25 main missions!)* |
| **Act III** (16 main) | #47 (55%) | `borrowed_steel` | `move.palm` (Tiger's Palm) + `school.caught` (Weapon Disarm) | **2–3 brawls** (`border_camp` ambush, optional `wu` duel) |
| **Act III** | #49 (58%) | `hu_lessons` | `move.shoulder` (Iron Shoulder) | |
| **Act III** | #53 (62%) | `first_step` | `move.reed` (Reed Step) | |
| **Act IV** (17 main) | **#70 (82%)** | `long_step` | **`move.flight`** (Flying Kick, Tornado, Flying Side, Switch Knee) | **1–2 brawls** (`stage_part` 4 actors; optional `cao_stage` Cao + 2 shades; `collectors` 2 thugs) |
| **Act IV** | **#71 (84%)** | `stage_lessons` | **`move.throw`** (Hip Throw/Reap), **`move.spin`** (Dragon's Tail crowd-clearer), **`move.twin`** (Two Swords) | |
| **Act V** (12 main) | #74–#85 (87–100%) | *(none)* | **ZERO moves unlocked** | **ZERO scripted main brawls** (only optional side `six_chests` 4-guard `landing`) |

**Key P1 Findings on Combat & Move Pacing:**

1. **P1 `[Neon]` — Flagship Martial Moves Unlock at 83% Right Before a 0-Brawl Act V:**
   - A player waits through **70 main missions** to learn Flying Kick, Hip Throw, Dragon's Tail (the signature 360° surrounded crowd-clearer!), and Two Swords — and then has only **one** scripted 4-man brawl (`stage_part`, #72) left in the entire main campaign (unless they pick the theatre duel route against Cao)!
   - **Recommended Re-Pacing (`[Neon]`):**
     - **Move `move.throw` (Hip Throw) & `move.spin` (Dragon's Tail) into Act II / early Act III:** Teach Hip Throw via Hong in Act II (after `turning_gate` or `still_water`, ~30% mark) and Dragon's Tail via Hu / Nara in Act III (~55% mark) so players actually have crowd-clearing throws & spinning sweeps during Last Well ambushes and Yunjing rooftops!
     - **Move `move.flight` (Flying Kick) into early Act IV** (e.g., Yan teaches the leap-kick after `roof_runner`, ~68% mark, or Sai Feng teaches it right after `curtain` instead of Mission #70), leaving `move.twin` (Two Swords) + theatrical sword flourishes as Sai Feng's Act IV mastery reward before `stage_part` & `steward`.
2. **P1 `[Neon]` — Stale Paid Trainer Menus Sell Already-Free Moves:**
   - `game/story/talks.json:384` (Hong's `list` node): Offers `Sweeping Leg` for 8 coins after `turning_gate`, even though `turning_gate` ALREADY grants `move.sweep` for free!
   - `places/border/story/talks.json:9` (Hu's `list` node): Offers `Tiger's Palm` & `Iron Shoulder` for coin after `hu_lessons`, even though `borrowed_steel` & `hu_lessons` ALREADY grant both for free!
   - **Fix:** Replace those dead paid slots with optional **early-unlock** or **bonus mastery/sparring** options (e.g., Hong offers `Hip Throw` early for 8 coins, or free pressure-sparring rounds with Bo/soldiers).
3. **P1 `[Neon]` + `[Opus/Fable/Astra]` — Surrounded Kung-Fu Brawl Escalation Flatlines at 4 Enemies:**
   - The combat engine (`game/people/brawls.gd` + `--spar --pressure`) shines brightest when Tang is surrounded by 6–12 enemies and chains counters, Dragon's Tail sweeps, weapon disarms, and flying kicks across a courtyard.
   - Yet across all 95 missions, the **largest scripted brawl is 4 enemies** (`raid`, `wagon`, `gang`, `play`, `landing`), and **Act V has ZERO scripted main brawls**.
   - **Recommended Escalation (`[Neon]` staging in `scenes.json`/`missions.json`, `[Opus/Fable/Astra]` camera/arena tuning if needed):**
     - *Act III (`nine_letters` / border road):* Add a 6-soldier surrounded camp-breakout or pay-chest ambush option where Tiger's Palm, Weapon Disarm, and Iron Shoulder shine.
     - *Act IV (`steward` / Yunjing):* Escalate Cao's stage/courtyard climax (or a harbor rescue wave in `thunder_master` when pulling Pike off the ship) to a 6–8-man escalating wave so Flying Kick and Two Swords get a true showcase.
     - *Act V (`chair` / `first_cart`):* Add an optional or triggered **6–8-man palace-gate / granary-courtyard stand** (e.g., clan retainers trying to lock the granary gates after `chair` or intercepting the first seed cart in `first_cart`) — giving players who want a climactic late-game martial arts brawl an unforgettable endgame payoff while keeping stealth/talk routes intact for pacifist runs.

---

## Master Priority Action Matrix

| Priority | Boundary | Category | Exact File(s) & Key(s) / Line(s) | Summary of Fix |
| :--- | :--- | :--- | :--- | :--- |
| **P0** | `[Neon]` | Premature Spoiler | `game/story/endings.json:35-36` (`end_act_2`, `end_act_2_shot`) | Remove Cao's name, Pike cameo, and "Lightning Ghost" from Act II ending; keep palace dispatch anonymous. |
| **P0** | `[Neon]` | Premature Spoiler | `game/story/missions.json:5` (`acts[2].line`) | Rewrite Act III title card so it doesn't spoil the 3 pay chests & Wu's march before arriving in Last Well. |
| **P0** | `[Neon]` | Core Contradiction | `game/story/cutscenes.json:31` (`compare_seals`), `game/story/missions.json:3` (`acts[0].dossier`), `game/story/endings.json:33-34,77`, `game/story/missions.json:567,578` | Establish Zhou *always* sews 3 red stitches on Tian sacks (both last month's levy and spring seed), unifying Acts I, II, and V cleanly. |
| **P0** | `[Neon]` | Spoiler + Anachronism | `places/capital/story/talks.json:16` (`cao.nodes.office`/`granary`/`count`) | Remove Act V granary leak from Act IV Cao office talk; replace `"Sergeant"` with `"stranger"`/`"soldier"`. |
| **P0** | `[Neon]` | Premature Spoiler | `game/story/talks.json:197` (`lan.nodes.far`) | Re-gate Lan's Cao-boat line out of Act III (into Act V) and update to reference Cao's paymaster / winter court. |
| **P0** | `[Neon]` | Act V Continuity | `game/story/endings.json:77` (`end_chair_grain`), `game/story/missions.json:566` (`first_cart.why`) | Remove Tian & Lan from Lingzhou gate in `end_chair_grain` (replace with Madam Xu / Stone Ford carter); make `first_cart.why` valid for `fate zhao persuaded`. |
| **P0** | `[Neon]` | Number Clash | `places/capital/story/cutscenes.json:21` (`end_steward_taken`) vs `game/story/papers.json:34` (`granary_count`) | Change Yunjing's `9,100 / 3,040` rice/wheat numbers so they don't duplicate Lingzhou's `9,100 / 3,040` millet/wheat. |
| **P0** | `[Neon]` | Number Clash | `game/story/endings.json:28` (`end_names_dead`) | Change Vega's `"forty beds"` to `"twenty-two beds"` to match `hospice_book` & `beds`. |
| **P0** | `[Neon]` | Act IV Continuity | `places/capital/story/cutscenes.json:13` (`end_thunder_master_with`) | Fix Lu Sheng rescue timing/gating (`lu.found` check) so Sheng doesn't teleport out of the locked storehouse. |
| **P0/P1** | `[Neon]` | Stale Epilogue | `game/story/epilogue.json:44,46` (`pike`) | Replace retired Lingzhou `"west hall"` lathe & `"ninety-eight seconds"` references with Yunjing grain-ship aftermath. |
| **P1** | `[Neon]` | Mystery Polish | `game/story/endings.json:6-7,12,40,101,108,112`, `places/capital/story/talks.json:11`, `game/story/missions.json:6-7`, `game/story/lessons.json:28` | Fix `end_ford_*` "Nephew?" amnesia & add `end_ford_clear`; tighten `end_empty_granary` stroke reveal; fix `"English"`, `"Monday"`, `"Friday"`, `"nineteen miles"`, `"winter court has come"`, `"1 to 4"` routes, and `"servant's coat"` in `acts[3].new`. |
| **P1** | `[Neon]` | Time-Travel Disbelief | `game/story/cutscenes.json:27,34` (`no_tracks`, `first_watch`), `game/story/calls.json`, `game/story/remarks.json:2-3`, `game/player/throwing.gd`, `game/player/rifle.gd` | Add grounded unvoiced Act I tactile shock (boots/fabric/falling from sky/green NVG eyes), add guard disbelief callout buckets for flashbangs/suppressed shots/NVG blackout, and add 1 subtle Delta-vs-11th-century beat per Act II–IV. |
| **P1** | `[Neon]` | Organic Legend | `game/legend.gd:7-9` + 16 player-facing prose spots in §4B | Replace `"Dry Thunder"` / `"Lightning Ghost"` / `"Thunder Master"` with organic `"Ridge Demon"` -> `"The Ghost"` -> `"The Ghost of Cloud Mountain"` while keeping all internal IDs (`thunder`, `thunder_master`, `thunder_rock`) untouched. |
| **P1** | `[Neon]` | Act V Payoff | `game/story/epilogue.json`, `game/story/talks.json`, `game/story/endings.json:66-69` | Add epilogue cards for the 8 missing romance partners (`fen`, `zhen`, `mei`, `hua`, `yun`, `roshan`, `nara`, `ning`), add `stayed` card for `love_qing`, split `went.home`/`stayed` for `yan`/`wen`/`feng`, add Act V `radio.reached` goodbyes, and foreshadow Little Fish's sister. |
| **P1** | `[Neon]` | Relationships & Move Pacing | `game/story/missions.json`, `game/story/visits.json`, `game/story/talks.json:384`, `places/border/story/talks.json:9`, `game/story/scenes.json` | Pull `move.throw`/`move.spin`/`move.flight` earlier (Acts II–early IV), fix stale Hong/Hu paid move lists, move Feng Visit 4 to `mission steward`, and add 6–8-enemy surrounded kung-fu brawls in Acts III–V. |
| **P1** | `[Opus/Fable/Astra]` | Visual / Audio Future-Tech Polish | `game/goggles.gd`, `game/player/throwing.gd`, night-lighting & cutscene staging | Optional visual polish for NVG eye-glint beat in `first_watch`, lantern-snuff blackout stealth contrast, and flashbang visual/audio guard stagger feedback. |
| **Keep/Leave Alone** | `[Neon]` + `[Opus/Fable/Astra]` | Core Craft (Protect List) | `game/story/cutscenes.json:2-4,12,41-42`, `game/story/endings.json:74-75`, `game/story/performances.json`, `game/sets/lines/*.ogg`, `game/story/visits.json`, `game/story/court.json`, `game/fieldbook.gd` | Preserve Chalk Two voiced radio arc & lip-sync, temporal scatter anomalies, morally grounded antagonists, 26 story-gated relationship chains, Stone Ford domestic warmth, and dead-NPC solo fallbacks. |
