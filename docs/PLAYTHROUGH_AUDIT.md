# Veil of the Mandate — Human Playthrough & Game Design Audit

**Branch:** `claude/gifted-johnson-78beq0`  
**Scope:** Full human-player walkthrough from the Act 1 opening storm through Acts 2, 3, 4, and 5 (including side missions, all mechanics/items/people/concepts/skills, and all cutscenes/endings/tales across Lingzhou, Last Well, and Yunjing).  
**File ownership note:** Audit-only deliverable. No code, UI, or story JSON files were edited in this phase. All visual/UI/HUD/camera/lighting/nav-visual items are isolated in Section 6 for Opus / Fable / Astra.

---

## 1. Executive Summary — Top 10 Human-Play Problems

### Live Headless Test Observations (`sh tests/check.sh guide campaign acts act3 act4 endings revision`)
*All 7 suites ran serially via `tools/godot.sh` (total duration: 17m 58s, exit code 0, **639 held / 0 did not**, with 12–24 ObjectDB leaks and 4 resources in use at exit per run):*
- **`guide`**: **PASS — 56 held, 0 did not**. Notably, `The path up the mountain -> following them leads to the shrine` passed with `(10 m of 363 left, stuck 19 times)` — proving the mountain trail snags even an automated straight-line walker 19 times — and inventory printout confirmed `"Farmer's coat"` is duplicated twice in the bag.
- **`campaign`**: **PASS — 118 held, 0 did not**. Verifies data referential integrity, all 221 scenes (3,789 s), and the 25-mission main path through both endings (`went.home` and `stayed`).
- **`acts`**: **PASS — 113 held, 0 did not**. Confirmed exact Act 1 summary card assertions (`["begun A Maker's Hands", "won Captain Kou ..."]`, `["end_thunder_*", "end_thunder_road", "act_1_closed", "act_2"]`) and Act 2 -> Act 3 transitions.
- **`act3`**: **PASS — 63 held, 0 did not**.
- **`act4`**: **PASS — 130 held, 0 did not**.
- **`endings`**: **PASS — 9 held, 0 did not**.
- **`revision`**: **PASS — 150 held, 0 did not**. Explicitly asserts `end_cargo_taken` / `end_cargo_dead` / `end_cargo_gone` for `six_chests` and `["end_legacy_steward_taken", "end_legacy_steward_grain"]` for v6 save migration.

*Why CI passes while human-play breaks:* The automated suites teleport/set facts directly, bypass live `lessons.gd` `LEAST := 1.6` timing windows, do not test dead-ally cutscene casts or human play order (e.g., `fen_tools` before `mountain_kept`, `cao/guards` at 21:30, `six_chests` `cao_walks` -> `end_cargo_taken` sequence, or `chair` `end_chair_grain` vs `court_opens` playback order).

### Top 10 Ranked Findings

| Rank | Severity | Problem | Where | Player Impact |
|---|---|---|---|---|
| **1** | **P0** | **`counter` lesson is mathematically uncompletable (`LEAST := 1.6`s > parry window `~0.6`s) + `reach.coming()` ignores red attacks** | `game/lessons.gd:11,96,101`, `game/story/lessons.json:41`, `game/player/reach.gd:381` | The card teaching counter/gold-parry/red-dodge flashes during an enemy swing and is cancelled by `while: true` after ~0.6s, before `age >= 1.6` can ever mark it learned. |
| **2** | **P0** | **Outdated `{aim}` control hint in General Wu's Act 3 duel + zero safe melee/stealth/horse practice before live boss pressure** | `game/story/options.json:6` (`wu/duel`), `game/story/lessons.json:9,37-41,50`, `game/story/missions.json:263` | `wu/duel` tells players `"block with {aim}"` instead of `{counter}`. Meanwhile, melee, stealth grab, counter, finishers, and saddle combat are ONLY taught mid-crisis, and `first_horse` (Lan's riding lesson) is an optional side mission so main-path players enter Act 3's mounted raid (`pay_caravan`) never having ridden a horse. |
| **3** | **P0** | **Act 5 `chair` ending plays BACKWARDS (`end_chair_grain` before `court_opens`) + dead `end_chair` cutscene** | `game/main.gd:505-507`, `game/story/missions.json:83` (`chair`), `game/story/endings.json:35,67` | When Emperor Zhao is persuaded, `endings` is prepended in front of `tales`, so the granary is ALREADY open with crowds celebrating (`end_chair_grain`) *before* Zhao steps out of the palace gate for the first time (`court_opens`). Also `end_chair` has `when: ["!fate zhao dead", "!fate zhao persuaded"]` (impossible). |
| **4** | **P0** | **Act 5 `six_chests` duplicates Act 4 Cao's confession verbatim and plays `cao_walks` -> `end_cargo_taken` backwards** | `game/story/cutscenes.json:91-97`, `game/story/endings.json:70`, `places/capital/story/cutscenes.json:3058` | Arresting Cao's paymaster plays `cao_walks` at Lingzhou's palace gate reading the exact same `9,100` bushel numbers Cao already read in Yunjing (`end_steward_taken`), then immediately cuts back to the ferry in `end_cargo_taken` where the paymaster promises he *will* walk to the gate to check the books. |
| **5** | **P0** | **Act 4 `cao/guards` opening hours contradiction (`open: [23, 5]` vs dialogue/help/schedule `21:00–05:00`)** | `game/story/options.json:8` (`cao/guards`), `places/capital/story/talks.json` (`rong/gate`, `cao/house`), `game/story/court.json` (`cao`) | Captain Rong tells the player the gate opens at `21:00`, `cao` is home from `21:30`, `cao/house` checks `hour 21-5`, and the mission help says `21:00 to 5:00`, yet `options.json` locks the step with `open: [23, 5]`, hiding the marker and telling the player to wait until 23:00. |
| **6** | **P1** | **`lessons.gd` `_did.clear()` race + broken `goggles`, `ways`, `bag`, `crouch`, `whistle`, `holster`, `clothes` triggers** | `game/lessons.gd:109-113`, `game/story/lessons.json:20,26,27,30-32,35-36,44,48-49` | `_next()` clears `_did` before checking if the player already did the action; `goggles` gates on `has flash 1` instead of `has.goggles`; `ways` fires at `farm_ledge` *before* `thunder/stop` (when the 4 ways don't exist in `J` yet) and requires `after: glass`; `bag` fires when the bag is empty before opening the case; `fen_tools` tells Act 1 players to crouch/whistle before either lesson unlocks. |
| **7** | **P1** | **Act 4 -> Act 5 pacing whiplash: 5 unplayable cards/scenes in a row, then "Emperor is in Lingzhou" deflation + Cao/Zhao amnesia** | `places/capital/story/cutscenes.json` (`end_steward_*`, `end_act_4*`, `end_act_4_gate`), `game/story/talks.json` (`cao/granary`, `zhao/granary`, `lan/far`) | Finishing `steward` chains 5 consecutive cutscenes/title cards (`end_steward_*` -> `end_act_4*` -> `end_act_4_gate` -> `act_4_closed` -> `act_5`), opens Yunjing's palace gate only to say the Emperor isn't there; back in Lingzhou, Zhao never reacts to Cao's fall; meanwhile in Act 4 `cao/granary` lets Tang ask about Lingzhou's empty granary *before* Act 5 discovers it. |
| **8** | **P1** | **Massive onboarding desert: ~25 core mechanics, weapons, gadgets, crafting, trading, safehouses, and combat systems have ZERO lessons** | `game/story/lessons.json`, `game/main.gd:1605` | Suppressed pistol, knife/thrown knife, crossbow, flash/smoke/firecrackers/thunder charge, arm trap, directional target-switching, crafting (`B` — even has an unused `lessons.did("craft")`!), armor/repair, trading, hideout upgrades, safehouse chests, qigong, notice boards, alarm drums, hay hiding, fast travel, dossiers, bribing, and street brawls have no lesson at all. |
| **9** | **P1** | **Cross-city lore, NPC, and system leaks ("Ma Kuan" in Last Well/Yunjing, Lingzhou street encounters & ward trust in other cities, unreachable Vega/Pike nodes)** | `game/healing.gd:52`, `game/player/bow.gd:59`, `ui/pages.gd:35`, `game/people/encounters.gd:26`, `game/story/talks.json` (`vega/pike`, `pike/first`, `pike/home`, `su/news`), `game/story/gossip.json:45,49-50` | Shop/out-of-ammo/healing prompts cite "Ma Kuan" in Last Well and Yunjing; Lingzhou encounters fire in other cities; `gossip.json` says Abbess Qiao keeps the palace arrest list and simultaneously puts Pike in Lingzhou AND on a ship to Yunjing in Act 3; `vega/pike` requires leaving Yunjing mid-mission; `pike/home` references Vega at Yunjing's hideout where Vega isn't; `pike/first` mentions `brass_case` even if never found. |
| **10** | **P2** | **Act 1 `end_thunder_*` -> `end_thunder_road` -> `barrow/road` time/walk duplication & missing dead-ally cutscene fallbacks** | `game/story/endings.json:5-11`, `places/border/story/cutscenes.json` (`end_act_3*`), `places/capital/story/cutscenes.json` (`end_roof_runner`, `end_ears`, `end_steward_beaten`) | After sleeping in `thunder/sleep`, `end_thunder_*` has Tian say "Come to market tomorrow", then `end_thunder_road` immediately walks them out the gate at 9:30, then `barrow/road` puts you back at the farm to walk out with Tian again. In Acts 3–4, killing Roshan/Yan/Wen/Feng silently drops critical mission/act transition cutscenes with no solo fallback. |

---

## 2. Act-by-Act Human Playthrough Walkthrough (Acts 1–5 + Side Missions)

### Opening Sequence & Act 1 — *Stone Ford* (`game/story/missions.json` Act 1)

1. **Opening (`storm` -> `act_1` -> `found` -> `wake`, ~140s)**:
   - Strong tone-setter. Protected against accidental single-press skips (`game_guide.gd` confirms).
   - **Friction:** Immediately on gaining control in `warm_room/soup`, `look` -> `walk` -> `marker` -> `use` fire cleanly, *except* `game/lessons.gd:109` calls `_did.clear()` inside `_next()`, so if a player already looked around or moved before `look`/`walk` appears, they have to do it again for `LEAST := 1.6`s.
2. **`warm_room` (Eat soup, talk to Zhou)**:
   - Smooth first 2 minutes.
   - **Minor redundancy:** `zhou/good` (`game/story/talks.json`) tells the player `"Lan's waiting by the gate. She was with you when you first woke up."`, and immediately `end_warm_room` (`game/story/endings.json:2`) plays with Zhou saying `"Lan's waiting at the gate. She found another soldier in the field."` — slightly jarring jump from `wake` (where Lan kept the second soldier quiet) and doubles the "go to the gate" beat.
3. **SIDE MISSION PREMATURE POPUP — `fen_tools` (`missions.json:100`)**:
   - **Major Act 1 pacing break:** `fen_tools` has `needs: ["mission warm_room"]`, so right after breakfast it announces itself alongside `two_of_you` (Lan waiting at the gate to visit Owens's grave).
   - If the player follows `fen_tools` first:
     - Fen (`talks.json` `fen/ask`) says `"Kou's men took my tools back to their post"` — the player has not met Captain Kou yet (only optionally heard the name if they picked one dialogue branch with Zhou).
     - `fen_tools/basket` (`missions.json:103`) tells the player: `"Crouch and come from behind, or press {whistle} to lure them away"` — **NEITHER `crouch` (gated on `mission mountain_kept`) NOR `whistle` (gated on `act 2`) has been taught yet**, and the player doesn't even have their knife/pistol/rifle yet!
   - **Chain-reaction bug (`zhen_herbs`, `missions.json:106`)**: Completing `fen_tools` immediately unlocks `zhen_herbs` — which spawns Zhen on `farm_ledge` (`off: [-2.4, 0, 2.0]`) BEFORE `thunder`! When `thunder/ledge` runs, Zhen is sitting right beside Tang on the sniper ledge during Kou's raid, and her banter (`banter.json:3`, `zhen_2`) checks `levy.ran` ("I was up here when the soldiers left the farm"), clearly assuming `zhen_herbs` happens *after* `thunder`.
4. **`two_of_you` (Lan -> Owens's grave -> straighten post)**:
   - **Step order bump (`talks.json` `lan/grave` -> `lan/owens`)**: Step `ask` (`lan.shrine`) finishes inside dialogue where Lan says `"Your case is at the ruined shrine. Take the path behind the threshing floor."`, *before* step `stone` (`grave.set`) asks the player to straighten the grave post. Saying "go up the path" while the gold marker is still at the grave post slightly confuses players.
5. **`mountain_kept` (Climb mountain -> open equipment case -> zero rifle -> test radio)**:
   - **Navigation friction (`tests/game_guide.gd`):** Even an automated straight-line walker following the trail up the mountain gets `"stuck 19 times"` (`10 m of 363 left`). Humans easily snag on switchback boulders/slopes.
   - **Premature `bag` lesson (`lessons.json:20`):** `bag` triggers on `when: ["mission two_of_you"]` — while climbing up the mountain *before* opening the case, when the player's bag contains almost nothing! Then after opening the case, `tales.json` `kit` says `"Check your inventory before you leave"`, by which time the `bag` lesson has already timed out (`secs: 12`).
   - **Zeroing only teaches rifle (`mountain_kept/zero`):** The case gives the player a **suppressed pistol** (60 rounds), **combat knife**, **flashbangs**, **smoke**, **firecrackers**, **thunder charge**, **night vision goggles**, **body armor**, and **binoculars** — yet `mountain_kept` ONLY has them practice `draw` -> `aim` -> `breath` -> `fire` on the rifle! Pistol, knife, grenades/gadgets, zoom levels/zeroing, and armor are never practiced safely at the shrine.
   - **`holster` lesson timing (`lessons.json:30`):** Fires as soon as `mountain_kept` ends (`!doing mountain_kept`) while the player is walking directly to `farm_ledge` for `thunder/ledge`, nagging them to put the rifle away right before they need it to snipe Kou.
6. **`thunder` (Captain Kou's levy at the farm)**:
   - **`ways` lesson timing bug (`lessons.json:26`):** `ways` requires `when: ["doing thunder", "near farm_ledge 9"], after: "glass"`.
     - If the player reaches `farm_ledge` during `thunder/ledge` or `thunder/scout` and opens `J` when `ways` pops up, **the 4-way options (`options.json` `kou`) are not even active yet** until `thunder/stop` (after marking Kou with binoculars)!
     - Conversely, if the player ignores `glass` (timed out at `secs: 12` without pressing `V`? No, timeout still marks `lesson.glass` done in `lessons.gd:99`, good — EXCEPT if they walk straight down to the yard instead of `farm_ledge`, `ways` never appears and they never learn `J` -> `1-4` dossier ways!).
   - **No safe melee practice before Kou:** If a player chooses Way 3 ("Fight Kou in the yard"), Kou is a 250-grit armored captain with 2 guards, and the player has **never practiced a single punch, block, counter, or dodge** — `fight`, `block`, `counter`, and `finish` pop up mid-brawl (and `counter` breaks due to the `1.6`s `LEAST` bug).
   - **`after_shot` mismatch (`game/story/cutscenes.json:25`, `game/scenes.gd:496`):** If the player sneaks into the yard unseen (`!levy.seen`) and kills Kou silently with a knife/choke, `levy.ran` is set and `after_shot` plays with a loud rifle `"crack"` sound cue and guards shouting `"Where did that come from? ... keep your eyes off the ridge"`!
   - **`short_iron` popup (`missions.json:95`):** Fires on `tian.after` simultaneously with `thunder/sleep` ("Go to sleep"), slightly muddying the bedtime beat (thankfully it doesn't hijack the active objective).
   - **Pacing/continuity bug at end of Act 1 (`endings.json:5-11`):** `thunder/sleep` sleeps until 6:20 and plays `first_night`. Then `end_thunder_*` plays at `hour: 9.0` with Tian saying `"Come to market with me tomorrow."` Immediately chained is `end_thunder_road` (`hour: 9.3`) showing Tang and Tian ALREADY walking out the gate to Lingzhou ("an hour's walk down the road"). Then `barrow/road` spawns you back at the farm to walk down the road with Tian *a second time*.

---

### Act 2 — *Lingzhou* (`game/story/missions.json` Act 2)

1. **`barrow` (Walk to Lingzhou -> blend in crowd -> Ma Kuan)**:
   - **Good:** `barrow/crowd` explicitly tests `did.blended`, giving a clear first stealth-blend beat.
   - **Bad (`clothes` lesson, `lessons.json:32`):** Fires immediately on `doing barrow`, while Tang is walking beside Tian wearing `townsman` (Farmer's coat) — the only other outfit in his bag is `field` (tactical gear), so pressing `X` (`dress`) right then *ruins* his disguise! `clothes` should fire when acquiring a disguise (servant/monk/watchman) or entering a zone that forbids the current outfit, paired with an explanation of the Trouble panel.
   - **Confusing duplicate coat in bag (`tests/game_guide.gd`):** Even the automated test prints `["Farmer's coat", "Farmer's coat", "Servant's clothes"]` — two identical Farmer's coats appear in inventory!
   - **Act 2 title card promise (`act_2`):** Mentions `"the crossbow"` — yet no mission or lesson introduces where to get or how to load/aim/recover bolts for the crossbow.
2. **`teahouse` -> `second_column` -> `magistrate` (Magistrate Shen Wei)**:
   - **`teahouse` cutscene order (`game/story/cutscenes.json:33`, `talks.json` `su/first`):** `su/first` runs `tell teahouse` on open, playing a cutscene where Su says `"There's a seat by the back door"` and then drops back into `su/first` (`"Tea's a coin..."`). Minor bump.
   - **`ma/first` -> `ma/six` lore bleed (`talks.json`):** Ma Kuan tells Tang `"Shen collects the grain. Jin controls the salt. Qiao runs the hospital, Wu commands the army and Lin keeps files on all of us"` — talking as though all five (including Lin Yue, now in Yunjing) are local Lingzhou bosses.
   - **`su/news` premature/stale line (`talks.json`):** Su says `"General Wu's daughter was here with her measuring string"` even *before* `measure` unlocks (when Wu Qing isn't spawned), AND still says it in Act 5 or after Wu Qing is dead!
   - **`magistrate` (`shen`):** Well-structured 3-way dossier (`kill`, `expose`, `persuade`). `shen/persuade` `open: [14, 17]` aligns cleanly with `court.json` (`11.5–17.2`).
3. **`knot` -> `names` (Doctor Vega & Abbess Qiao)**:
   - **`reunion` (`cutscenes.json:47`):** Vega says `"Forty-one days, Tang"` even if Tang is on Day 2–3 (cool if intentional time-offset arrival, but never explained to the player, which reads like a continuity error unless Tang reacts to it).
   - **Gossip contradiction (`gossip.json:49`, `bed_counters`):** Guards outside `archive_gate` say `"Nine. Qiao keeps the list beside the brazier in the library."` — Nonsense! Qiao is the Abbess at Bell Temple (and is *on* the arrest list); she does NOT keep the arrest list in the archive library! Also `qiao`, `vega`, and `abbess_letter` refer to `"the censor"` as if Lin Yue is in Lingzhou, not days away in Yunjing.
   - **Missing dead-Vega fallback (`endings.json` `end_names_*`):** All four `end_names_*` cutscenes cast `vega` via `"who": "vega"`. If Vega is dead/down, `names` ends with zero cutscene.
4. **`one_part` -> `only_door` (Salt monopolist Jin Luo)**:
   - **Base step `open: [9, 12]` trap (`missions.json` `only_door/decide`):** The base step `"Stop Jin selling contaminated salt"` sets `open: [9, 12]` (matching only the Kiln Knoll sniper shot!). If a player does NOT select a specific way in `J` and tries to infiltrate Jin's mansion at night (`jin/expose` or `jin/ransom`), the HUD tells them `"Not open until 9:00"` and hides Jin's marker!
   - **`end_only_door_*` -> `ghost` -> `only_door/driver` -> `end_only_door_beds` -> `end_act_2*`:** Good narrative payoff, *except* `end_act_2_shot` / `end_act_2` (`endings.json:29`) jumps to `palace_side_002` with Grand Steward Cao and Pike without a location caption or establishing line explaining *where* they are (and Pike is later moved to Yunjing).
5. **Act 2 Side Missions — Key Friction Points**:
   - **`first_horse` ("Cloud", `missions.json:263`):** **CRITICAL DESIGN FLAW.** Marked `"side": true`, requires `mission barrow`. Teaches mounting, riding, trotting, galloping, dismounting, and calling with `H` — AND gates Lan's entire romance chain (`haws` -> `ledge` -> `new_year`). Players following the main quest miss both riding onboarding and Lan's arc!
   - **`ledge` (`missions.json:126`):** `ledge/walk` help says `"Go in daylight"`, but has `open: None`, and `ledge` cutscene has no `hour` field — so players arriving at 02:00 AM watch Tang & Lan admiring Mother taking in washing in pitch darkness.
   - **`old_master` (Master Hong, Bell Temple):** Great introduction to Mantis Elbow and qigong — *except* qigong itself has no lesson/prompt, and players who skip `old_master` never learn about the 3-master martial-arts progression.
   - **Petitions under the stone (`roadside_shrine`):** Requires overhearing `s_shrine` gossip OR asking Su Yin `"Any news?"` (`shrine.told`), then physically walking within 6m of `roadside_shrine` with zero map marker (`shrine.found`). Most humans will never discover `pass_seller`, `false_scale`, or `press_gang`.
   - **Romance / Weddings (`game/people/regard.gd:67,231`):** `regard` lesson (`lessons.json:49`) waits for `bond lan 2` + `after: wait` (Act 2), even though `bond lan 2` happens in Act 1 (`two_of_you`). Worse, `regard.gd:231` checks `game.state.tier < 2` where `tier` is per-place (`state.LOCAL`), so building a tier-2 workshop in Lingzhou does NOT allow marrying partners in Last Well or Yunjing!

---

### Act 3 — *Last Well (Border)* (`game/story/missions.json` Act 3)

1. **`border_road` -> `last_well` (Travel to Last Well)**:
   - **No fast-travel lesson:** `border_road/go` tells the player `"Travel to Last Well"` without ever having taught the Travel stop or `M` -> `T` fast travel.
   - **Act 3 Lingzhou gossip contradiction (`gossip.json:45` vs `50`):** In Lingzhou during Act 3, `p_powder` says Pike is *currently* in the west hall of Lingzhou's palace asking for roast duck, while `kitchen_tray` says he is *gone*, put on a ship to Yunjing.
   - **Act 3 `lan/far` leak (`talks.json`):** Lan says `"A clerk told me Cao pays for a boat below the mountain"` starting in Act 3 — a leftover from pre-Yunjing Act 4 that remains active even in Act 5 after Cao is dead/arrested in Yunjing!
2. **`pay_caravan` (Sergeant Hu -> Ride Sand -> Robber Ambush -> Roshan)**:
   - **Reversed learning curve (P0):**
     - If the player skipped optional side mission `first_horse` in Act 2, `pay_caravan/mount` hands them a war horse (`Sand`) and throws them straight into a 4-robber mounted ambush (`pay_caravan/raid`) where `saddle_fight` (`lessons.json:9`) fires *only while already riding AND hunted*!
     - Meanwhile, `hu_lessons` (where Hu safely teaches saddle combat on a straw man!) has `needs: ["mission pay_caravan"]` — unlocking *after* the live mounted raid is already over!
   - **Cutscene continuity (`places/border/story/cutscenes.json`):**
     - `raid_begins` (`meets: "raid_begins"`): Hu rode all the way to the ambush with Tang, yet Hu is completely absent from `raid_begins`.
     - `end_pay_caravan`: Hu tells Tang `"Take Sand. You'll need a horse that knows the way back."` — even though Hu *already* lent Tang Sand in `hu/go` and Tang literally just rode Sand there!
3. **`held_letters` -> `the_cells` -> `nine_letters` (General Wu)**:
   - **P0 Outdated Combat Hint (`options.json:6` `wu/duel`):** Tells the player `"block with {aim}, dodge with {jump}"`! Since `{aim}` is Right Mouse (gun aim) and `{counter}` (`C`) is guard/counter, players who follow the hint in a bare-handed duel against General Wu cannot block or counter!
   - **Cross-city UI/system leaks in Last Well:**
     - Trading with Davud opens the trade page titled `"Ma Kuan's caravan"` (`ui/pages.gd:35`).
     - Running out of healing or crossbow bolts tells the player `"Buy some from Ma Kuan"` (`game/healing.gd:52`, `game/player/bow.gd:59`, `ui/bag.gd:74`).
     - Lingzhou street encounters (`game/people/encounters.gd:26`, `encounters.json`) have no `land` filter and trigger in Last Well, awarding `trust Archive Ward 1` (a Lingzhou ward!) and mentioning Lingzhou's magistrate.
   - **Missing dead-Roshan fallback (`places/border/story/cutscenes.json` `end_act_3` / `end_act_3_broken`):** Both require `!roshan.dead` and cast `roshan`. If Roshan is dead, Act 3 ends with NO cutscene bridging to Yunjing or telling the player Su Yin knows the handwriting on Pei's orders.
   - **Missing optional paper setup (`brass_case`):** Pike's Act 4 dialogue (`talks.json` `pike/first`) assumes Tang found `brass_case` in Last Well's command hall, yet `brass_case` is completely optional and un-signposted.

---

### Act 4 — *Yunjing (Capital)* (`game/story/missions.json` Act 4)

1. **`green_flag` -> `roof_runner` -> `ears` (Ferryman Lu -> Yan -> Wen)**:
   - **No rooftop/hook tutorial prior to `roof_runner`:** `rope` lesson (`lessons.json:46`) only appears once standing on a climb prompt; `guide.gd:211` drops the ground arrow trail completely if the target is >12m from the navmesh end (common for rooftops and ships), leaving players searching blind.
   - **Missing dead-ally fallbacks (`places/capital/story/cutscenes.json`):** `end_roof_runner` (`!yan.dead`) and `end_ears` (`!wen.dead`) have no solo fallback if Yan or Wen died.
2. **`reader` (Grand Censor Lin Yue)**:
   - 84-hour arrest timer (`in 84 fate lin taken`) is well-paced.
   - `options.json` `lin/shoot` `open: [12, 14]` matches `court.json` (`12–14` in `archive_yard`).
3. **`thunder_master` (Pike on the powder ship)**:
   - **Unreachable dialogue node (`talks.json` `vega/pike`):** Requires `doing thunder_master` — impossible in normal play because `thunder_master` is in Yunjing while Vega is in Lingzhou!
   - **Double-take cutscene (`places/capital/story/cutscenes.json` `pike_found` + `talks.json` `pike/first`):** `pike/first` runs `tell pike_found` (Pike says `"Not on the barrels... Hey, Pike."`) and then immediately returns to `pike/first` (`"Put it by the barrel. Wait. Tang?..."`) — Pike gets startled twice in a row.
   - **Ungated `brass_case` line (`talks.json` `pike/first`):** Choice `"It's Tang, Pike. I found your cartridge case"` lacks `when: ["paper brass_case"]`.
   - **Unexplained Lingzhou palace key (`talks.json` `pike/yes`):** Grants `fact key.palace` silently in Yunjing with no dialogue explaining what key it is or that it opens Lingzhou's palace.
   - **Vega teleportation contradiction (`talks.json` `pike/home`):** Right after `thunder_master`, `places/capital/story/folk.json` puts Pike in Yunjing's `hideout` (Ferryman Lu's store), where Vega is NOT present — yet talking to Pike plays `pike/home`: `"Vega says that I can stay if I don't build anything."`
4. **`curtain` -> `steward` (Sai Feng & Grand Steward Cao)**:
   - **P0 Schedule mismatch (`options.json:8` `cao/guards`):** Rong says `21:00`, help text says `"From 21:00 to 5:00"`, `cao/house` checks `hour 21-5`, `court.json` puts Cao in `steward_house` from `21.5–7.0`, **yet `options.json` sets `open: [23, 5]`!** Between 21:00 and 23:00 the marker disappears and tells the player to wait until 23:00.
   - **P1 Act 5 spoiler inside Act 4 (`talks.json` `cao/office` -> `cao/granary`):** Lets Tang ask Cao `"Why did you tell Zhao the granary was empty?"` during Act 4 — *before* Tang has ever visited Lingzhou's granary or learned that Cao lied to Zhao (which is the Act 5 reveal in `empty_granary`!).
   - **P1 `end_act_4` ledger assumption (`places/capital/story/cutscenes.json`):** Wen says `"I've read all of it. Every order in eleven years..."` even if Tang assassinated or beat Cao on stage without ever stealing `cao_ledger` from his library.
   - **P1 Act 4 -> Act 5 Transition Whiplash & 5-Card Pileup:** Completing `steward` chains **five** non-interactive scenes/cards in a row (`end_steward_*` -> `end_act_4*` -> `end_act_4_gate` -> `act_4_closed` -> `act_5`). Worse, `end_act_4_gate` dramatically opens Yunjing's palace gate (`place.palace.open`), only for a guard to casually announce `"There's nobody to come out. His Majesty has been in Lingzhou since the autumn."` — abruptly deflating 8 missions of capital buildup and sending the player back to Lingzhou.
   - **Visual/gameplay note (see Section 6):** During the theatre boss fight (`cao_stage`), HUD target markers expose the real Cao through his smoke-swap doubles trick.
   - **Cross-city leaks in Yunjing:** Same `"Ma Kuan's caravan"` shop title (`ui/pages.gd:35`) when trading with Mrs. Qian, same `"Ma Kuan"` out-of-meds/bolts prompts, same un-filtered Lingzhou street encounters, and `bai` (Bai Ruo) confidence #1 contradicts `green_flag/inn` (claiming she wrote Tang down as a silk merchant after explicitly refusing to write his name in the book).

---

### Act 5 — *Lingzhou Finale* (`game/story/missions.json` Act 5)

1. **`empty_granary` (Count the granary -> trace the four clans -> copy the count)**:
   - No `options.json` dossier ways (linear stealth/investigation mission — acceptable, though after 3 acts of multi-way dossiers it feels abrupt).
   - **Continuity break (`talks.json` `zhao/granary`):** Emperor Zhao says `"Every month Cao sent me an empty inventory"` with zero acknowledgement that Cao is ALREADY dead/exposed/beaten/arrested in Yunjing!
2. **`chair` (Confront or kill Emperor Zhao)**:
   - **P0 Backwards Cutscene Order (`game/main.gd:505-507`, `missions.json:83`, `endings.json:67`, `cutscenes.json:60`):**
     - `chair.then` runs `once court: do court` -> appends `court_opens` to `tales`.
     - `_mission_ended` appends `end_chair_grain` to `endings`.
     - `main.gd:506` pushes `endings` to the **FRONT** of `tales`!
     - Result: `end_chair_grain` (granary ALREADY open, crowd pouring in, Tian & Lan loading carts) plays **BEFORE** `court_opens` (Emperor Zhao stepping outside the palace gate for the first time, shivering in a coat)!
   - **P0 Dead Cutscene (`endings.json:35` `end_chair`):** `when: ["!fate zhao dead", "!fate zhao persuaded"]` can NEVER match because `zhao` only has two fates (`dead`, `persuaded`). Also if `fate zhao persuaded` AND Tian or Lan died, `_all_there` skips `end_chair_grain` with no fallback.
3. **`six_chests` (Post-`chair` side/optional mission: Cao's paymaster at the ferry)**:
   - **P0 Verbatim Duplication & Backwards Continuity (`cutscenes.json:91-97`, `endings.json:70`):**
     - `boat` plays immediately on `six_chests/check` with no `hour` set, even if it's already nighttime while the paymaster says `"Why risk the crossing in daylight?"`.
     - Arresting the paymaster triggers `cao_walks` (tag `cao`, `"Cao's paymaster"`) at Lingzhou's palace gate reading `"Millet in reserve, nine thousand one hundred bushels. I reported the store empty."` — **word-for-word duplicate** of Grand Steward Cao's Yunjing confession (`end_steward_taken`, `places/capital/story/cutscenes.json:3058`).
     - Then `end_cargo_taken` (`endings.json:70`) plays IMMEDIATELY AFTER `cao_walks` and teleports the paymaster **back to the ferry** saying `"I'll bring the books. They can check his figures at the gate."` — undoing the walk to the gate that just happened!
4. **`weather` (Wait 10 hours -> radio -> Go Home or Stay -> Epilogue)**:
   - **Wait timer (`in 10 fact storm.back`):** 10 real minutes if not waiting with `Z`; `state.LOCAL` freezes `"later"` if player travels away to Last Well/Yunjing (safe, though uncommunicated).
   - Both `end_weather_home` -> `home` and `end_weather_stay` -> `stay` trigger epilogue cleanly (`epilogue.json`).

---

## 3. Complete Mechanics / Items / People / Concepts / Skills Onboarding Matrix

| Category | System / Mechanic | Current Lesson / Trigger (exact id or `NONE`) | Practiced Safely Before Pressure? | Exact Bug / Gap | Recommended Non-Visual Fix |
|---|---|---|---|---|---|
| **Controls & Nav** | Look around | `look` (`lessons.json:11`) | **Yes** | `_did.clear()` in `lessons.gd:109` forces repeat if player already moved mouse before card shows. | Track lifetime `_seen_did` or check `done` before assigning `row` in `_next()`. |
| **Controls & Nav** | Walk | `walk` (`lessons.json:12`) | **Yes** | Same `_did.clear()` issue. | Same fix in `lessons.gd`. |
| **Controls & Nav** | Run | `run` (`lessons.json:15`) | **Yes** | Clean after `use`. | Keep as-is. |
| **Controls & Nav** | Jump / Mantle | `jump` (`lessons.json:19`, `doing mountain_kept`) | **Yes** | Fires on mountain path; good timing. | Keep; optionally add a clear low ledge prompt on the mountain trail. |
| **Controls & Nav** | Crouch | `crouch` (`lessons.json:31`, `mission mountain_kept`) | **Partial** | `fen_tools` (Act 1 side mission unlocked after `warm_room`) asks player to crouch *before* `mountain_kept` finishes! | Gate `fen_tools` on `mission mountain_kept` (or `mission thunder`), and trigger `crouch` right after opening the case or entering `fen_tools`. |
| **Controls & Nav** | Objective markers | `marker` (`lessons.json:13`) | **Yes** | Good timing in `warm_room`. | Keep as-is. |
| **Controls & Nav** | Ground arrows (trail) | `trail` (`lessons.json:17`) | **Yes** | `guide.gd:211` drops entire route when target is >12m off navmesh (rooftops/ships); mountain trail snags 19 times. | In `guide.gd`, draw partial route to closest reachable nav point (with a fallback threshold) instead of returning empty. |
| **Controls & Nav** | Minimap | `marker` (`lessons.json:13` mentions gold line) | **Yes** | Adequate text; visual clarity items in Section 6. | Keep text; visual polish in Section 6. |
| **Controls & Nav** | Map & custom pins | `map` (`lessons.json:16`), `pin` (`lessons.json:48`, `act 2` + `after: wait`) | **Yes** | `pin` is delayed until after `barrow` + `clothes` + `wait`. | Trigger `pin` earlier in Act 2 (e.g., right after `barrow`) without gating behind `wait`. |
| **Controls & Nav** | Waiting / Passing time (`Z`) | `wait` (`lessons.json:44`, `act 2` + `after: clothes`) | **Yes** | Never mentions waiting while hidden during a hunt or that shops/targets have schedules (`open`). | Update `wait` text to mention schedules/hiding; unchain from `clothes` or trigger on first closed-hours mission prompt. |
| **Controls & Nav** | Curfew | `curfew` (`lessons.json:43`, `act 2` + `now: curfew`) | **Partial** | Only fires once already out past 19:00 in Act 2; never mentions disguises/lanterns/hiding. | Mention watchman uniform exemption / staying out of guard cones. |
| **Controls & Nav** | Opening hours | **NONE** (implicit in `missions.shut()` text) | **No** | `only_door/decide` has `open: [9,12]` hiding night options; `cao/guards` has wrong `[23,5]`; `ledge/walk` missing `open`. | Fix `options.json`/`missions.json` hours; add brief line in `wait` lesson when first hitting a closed-hours step. |
| **Controls & Nav** | Fast travel (`T` / Travel stops) | **NONE** | **No** | Act 3 `border_road/go` tells player to travel to Last Well without ever explaining map `T` or travel stops. | Add `travel` lesson in `lessons.json` when `doing border_road` (or entering a travel stop). |
| **Weapons & Tools** | Rifle (draw/aim/fire) | `draw`, `aim`, `breath`, `fire` (`lessons.json:21-24`) | **Yes** | Good safe practice in `mountain_kept/zero`. | Keep; ensure `holster` doesn't nag during `thunder/ledge`. |
| **Weapons & Tools** | Scope 3 zoom levels + zeroing + leaning + rested | `aim` (`lessons.json:22` briefly mentions pressing again) | **Partial** | Never teaches scope zeroing (`,`/`.`), leaning (`Q`/`E` while scoped), or rested-rifle bonus. | Add brief `scope_detail` / append zeroing & lean tip to `aim` or `breath` after first scope shot. |
| **Weapons & Tools** | Breath hold (`Shift`) | `breath` (`lessons.json:23`) | **Yes** | Practiced safely at shrine. | Keep as-is. |
| **Weapons & Tools** | Reload (`R`) | `reload` (`lessons.json:28`, `now: empty`) | **Partial** | Fires only when down to `<= 2` rounds in mag (often mid-firefight). | Keep trigger; optionally fire during `mountain_kept/zero` after 3rd shot. |
| **Weapons & Tools** | Suppressed pistol (`3` / `` ` ``) | **NONE** | **No** | Given in `mountain_kept/case` with 60 rounds, never introduced or practiced! | Add `pistol` lesson after `mountain_kept/zero` (or when `slot3` first equipped) noting suppressor & short range. |
| **Weapons & Tools** | Knife (`2` / quick cut `Q`) | **NONE** | **No** | Given at shrine; quick cut (`Q`) in melee only hinted as `{kill} to draw blood` in `fight`. | Add knife note to `wheel` / `pistol` or new `knife` lesson when first equipping knife. |
| **Weapons & Tools** | Thrown knife (`G` with knife) | **NONE** | **No** | Completely undocumented outside controls page. | Add `throw_knife` tip when holding knife near an enemy or in `knife` lesson. |
| **Weapons & Tools** | Crossbow (`6`, wind `R`, 2x `Enter`, bolt recovery) | **NONE** | **No** | Act 2 card promises crossbow, but zero lesson teaches where to get it, winding with `R`, 2x zoom, or recovering bolts. | Add `crossbow` lesson triggered by `when: ["has crossbow 1"]` explaining `R` to wind, `Enter` to zoom, and silent bolt recovery. |
| **Weapons & Tools** | Looted spear / sword (`5`, guard blend, Two Swords) | **NONE** | **No** | Never explained that carrying a spear in guard clothes helps blend or how `5` cycles sword/spear. | Add `blade` lesson triggered on first acquiring `sword` or `spear`. |
| **Weapons & Tools** | Weapon wheel (`Tab` / `1-8`) | `wheel` (`lessons.json:29`) | **Yes** | Never explains pressing same slot key (`5`/`7`/`8`) or mouse wheel to cycle sub-items! | Expand `wheel` text to mention cycling items in a slot with scroll wheel or repeating the slot key. |
| **Weapons & Tools** | Holstering (`X`/`draw`) | `holster` (`lessons.json:30`) | **Partial** | Fires right as player goes to `farm_ledge` to shoot Kou in `thunder`! | Add `"!doing thunder"` or `"!near farm_ledge 15"` to `holster`'s `when` / `now`. |
| **Weapons & Tools** | Binoculars marking (`V`) | `glass` (`lessons.json:25`) | **Yes** | Visually hidden while looking through binoculars (`ui/hud.gd:337`, Section 6). | Trigger `glass` on `doing thunder` (at `farm_ledge` step) instead of immediately on `mission mountain_kept` before Kou arrives. |
| **Weapons & Tools** | Night vision goggles (`N`) | `goggles` (`lessons.json:27`) | **No (Buggy)** | **BUG:** `when: ["has flash 1"]` instead of `when: ["has.goggles"]` (or `has.rifle`)! Lost if flashbangs used/confiscated. | Change `when` to `["has.rifle"]` (or `["has.goggles"]` if fact added). |
| **Weapons & Tools** | Flashbang / Smoke / Firecrackers / Thunder charge (`7`/`8`) | **NONE** (`throw` only mentions stones!) | **No** | `throw` (`lessons.json:36`) never tells player how to select flashbang/smoke/firecrackers/thunder charge (`7`/`8` + scroll), and `throwing.kind` defaults to `"stone"`. | Add `gadgets` lesson (`when: ["has.rifle", "act 2"]` or on equipping slot 7/8) explaining `{slot7}` (flash/smoke/charge) and `{slot8}` (stone/firecrackers). |
| **Weapons & Tools** | Stones (`G` / `8`) | `throw` (`lessons.json:36`, `act 2` + `after: whistle`) | **No** | Only fires crouched near a live guard in Act 2 after whistling. | Allow firing earlier (e.g., `fen_tools` or `act 2` without requiring `after: whistle`). |
| **Weapons & Tools** | Climbing hook (`E` at rope) | `rope` (`lessons.json:46`, `now: rope`) | **Partial** | Only fires when already standing on a rope prompt; player isn't told where to look for hook points (walls/ledges/towers). | Add brief hook reminder when first entering a climbable mission (`second_column` / `roof_runner`). |
| **Weapons & Tools** | Confiscated weapons recovery | `taken_back` mission text | **Yes** | Mission text explains clearly once arrested. | Keep as-is. |
| **Stealth & Social** | Disguises / Clothes (`dress`) | `clothes` (`lessons.json:32`, `doing barrow`) | **No** | Fires on `barrow` when player only has Farmer's coat + tactical gear (changing *breaks* cover!). | Change trigger to `when: ["has.disguise"]` (when obtaining servant/monk/watchman/silk clothes) or entering a forbidden zone while owning another outfit. |
| **Stealth & Social** | Crowd blending & stealth poses (sit/pray/sweep) | `barrow/crowd` step (crowd only) | **Partial** | Crowd blending is practiced in `barrow`; sitting/praying/sweeping stealth poses have zero lesson. | Add a brief stealth-pose tip on first `watched` or `barrow/crowd`. |
| **Stealth & Social** | Listening / Eavesdropping | **NONE** (implicit in `names/ear`) | **Partial** | Never explained that standing/sitting quietly near talking NPCs yields intel/gossip. | Add `listen` tip on first `teahouse` or `names/ear`. |
| **Stealth & Social** | Whistling / Luring (`whistle`) | `whistle` (`lessons.json:35`, `act 2` + `guard` + `crouched`) | **No** | `fen_tools` in Act 1 tells player to press `{whistle}` before Act 2! | Lower `whistle` gate to `when: ["mission mountain_kept"]` (matching `crouch`). |
| **Stealth & Social** | Silent grab from behind + choke/kill/interrogate/drag/throw | `behind` (`lessons.json:37`), `grab` (`lessons.json:39`) | **No** | Fires ONLY once already behind a live guard; never practiced safely. `grab` packs 6 bindings into 16s while player is panicked holding a guard. | Add safe stealth-grab training option or trigger a concise preview card in `fen_tools`/`barrow`; split `grab` or keep active while `holding` without timing out (`remove secs: 16` while `holding`!). |
| **Stealth & Social** | Hiding bodies (hay/chests/barrels/canal) & carrying | `body` (`lessons.json:42`), `grab` (`lessons.json:39`) | **No** | Hiding *yourself* in hay/barrels/trunks, pulling guards into hay, and ledge-drop takedowns have ZERO lessons. | Add `hide_spot` lesson when near hay/barrel while `watched`/`hunted`. |
| **Stealth & Social** | Lockpicking (`E`, 4s) | `lock` (`lessons.json:47`, `now: lock`) | **Partial** | Fires at first locked door; clear, though under stealth pressure. | Keep; optionally mention crouch/watch sightlines. |
| **Stealth & Social** | Alarm drums & cutting drums | **NONE** | **No** | Players only discover cutting drums by reading optional paper `order_of_day` or interrogating a guard. | Add `drum` lesson when near an alarm drum (`now: drum`). |
| **Stealth & Social** | Wanted stars & cooling down | `hunted` (`lessons.json:34`), `watched` (`lessons.json:33`) | **No** | Doesn't explain blinking stars, hidden 3x / home 4x cooling, or pressing `Z` while hidden to wait out a hunt. | Update `hunted` text to mention staying hidden (or waiting with `{wait}` once out of sight). |
| **Stealth & Social** | Trouble panel | **NONE** | **No** | Players don't know what the disguise/zone/armed/wanted lines mean. | Reference Trouble panel in `clothes` and `watched` lessons (visual improvements in Section 6). |
| **Stealth & Social** | Dossiers & multiple ways (`options.json`) | `ways` (`lessons.json:26`) | **No (Buggy)** | Fires during `thunder/ledge`/`scout` BEFORE `thunder/stop` (no ways in `J` yet!), gated on `after: glass` + `near farm_ledge 9`. Never mentions Targets/Papers tabs in `M`/`J`. | Trigger `ways` specifically on `doing thunder` + `levy.captain.marked` (when `thunder/stop` begins!) and drop `after: glass` requirement; also re-hint on `magistrate` if missed. |
| **Stealth & Social** | Trust / Bonds / Gifts / Courting / Confidences / Weddings | `regard` (`lessons.json:49`, `bond lan 2` + `after: wait`) | **Yes** | Delayed from Act 1 (`two_of_you`) to Act 2; never mentions gift items or workshop Tier 2 marriage requirement (and `tier` is per-city!). | Trigger `regard` on `bond lan 2` + `mission thunder` (no `after: wait` needed); make marriage workshop check global across places (`state.gd` or `regard.gd`). |
| **Stealth & Social** | Notice boards | **NONE** | **No** | Only learned if player picks an `expose` option in `options.json`. | Keep tied to dossier steps, plus add a brief `board` tip when first near a notice board with incriminating papers. |
| **Stealth & Social** | Petitions under the stone | **NONE** | **No** | Requires hearing `s_shrine` or asking Su Yin `"Any news?"` (`shrine.told`), then walking within 6m of `roadside_shrine` with NO marker! | Add map marker or mission lead once `shrine.told` is learned. |
| **Stealth & Social** | Street encounters | **NONE** | **No** | `encounters.gd` lacks a `land` filter, leaking Lingzhou encounters into Last Well & Yunjing. | Add `land` filtering in `game/people/encounters.gd` and `encounters.json`. |
| **Stealth & Social** | Bribing challenging guard (`E`, 3 coins) | **NONE** | **No** | Players panic and run/fight when stopped instead of knowing they can bribe. | Add short bribe note or prompt tip on first guard challenge. |
| **Stealth & Social** | Looting bodies & noble pockets (`papers`) | **NONE** | **No** | Search (`E`) vs Carry (`Hold E`) isn't taught; players miss key noble papers (`debt_receipt`, `abbess_letter`, `jin_keys`, `wu_tally`). | Add `search` lesson when standing over first knocked-out/dead enemy (`now: down_near`). |
| **Survival & Economy** | Healing (food / meds / rest / sleep / doctors) | `hurt` (`lessons.json:45`) | **Partial** | Doesn't mention passive regen to 2/3 health after 5s, sitting to heal, or doctors (Vega / Ning). `healing.gd:52` hardcodes "Ma Kuan" in all cities. | Fix "Ma Kuan" string to be place-aware (`Ma Kuan` / `Davud` / `Mrs. Qian`); note passive 2/3 recovery in `hurt`. |
| **Survival & Economy** | Body armor & armor repair | **NONE** | **No** | Given in `mountain_kept/case`, degrades in combat, repaired via `B` Crafting — never explained! | Add `armor` note in `craft` lesson or when armor breaks. |
| **Survival & Economy** | Inventory / Bag (`I`) | `bag` (`lessons.json:20`, `mission two_of_you`) | **No (Mistimed)** | Fires while climbing mountain with empty bag, BEFORE opening equipment case! Duplicate "Farmer's coat" in bag. | Change `bag` trigger to `when: ["has.rifle"]` (immediately after opening case, matching `tales.json` `kit`); fix duplicate coat grant. |
| **Survival & Economy** | Trading & selling looted weapons | **NONE** (`barrow/ma` introduces Ma Kuan) | **Partial** | Never explains selling looted spears/swords or dynamic ward prices. `ui/pages.gd:35` hardcodes `"Ma Kuan's caravan"` for Davud & Mrs. Qian. | Add `trade` tip on first trader talk; make trade title/prompts dynamic (UI part in Section 6). |
| **Survival & Economy** | Crafting (`B`) | **NONE** (`lessons.did("craft")` exists in `main.gd:1605` but unused!) | **No** | Dead hook! Players never know `B` exists unless they read `?` controls. | Add `craft` lesson in `lessons.json` (`when: ["act 2", "has salvage 1"]` or `when: ["mission barrow"]`, `done: ["craft"]`). |
| **Survival & Economy** | Hideout / Safehouse building & upgrades | **NONE** (`camp` side mission teaches Tier 1 shelter only) | **No** | Carrying chests (`Hold E`), making new safehouses (`4 timber + 2 salvage`), Tier 2/3 upgrades, half-price crafting at hideout, and stashing uniforms are completely untaught! | Add `safehouse` lesson when picking up/interacting with an empty chest or finishing `camp`; mention Tier 2 workshop in `camp` end / `regard`. |
| **Hand-to-Hand** | Light / heavy strikes (`LMB` / `R`) | `fight` (`lessons.json:38`, `now: melee`) | **No** | Fires only in live combat (`Kou` or guards!). No safe Act 1 sparring practice. | Add safe melee practice (e.g., Tian or Hong early, or enable in-game market sparring NPC without `--spar` flag). |
| **Hand-to-Hand** | Directional target switching & beat timing | **NONE** | **No** | `fight` briefly says `"Aim with movement... Tap again as each strike lands"` but never explains flow meter / multi-opponent switching. | Clarify beat timing & flow in safe sparring / `old_master`. |
| **Hand-to-Hand** | Arm trap (`F` mid-combo -> L/R/Q/F) | **NONE** | **No** | Entirely invisible mechanic; zero lesson or master hint. | Add `trap` lesson after `fight` (or teach it in `old_master` alongside Mantis Elbow). |
| **Hand-to-Hand** | Block / Guard (`Hold C`) | `block` (`lessons.json:40`, `after: fight`, `now: melee`) | **No** | Only fires in live melee; `wu/duel` erroneously tells player `{aim}`! | Fix `wu/duel` to `{counter}`; practice in safe sparring. |
| **Hand-to-Hand** | Counter & Gold perfect counter (`Tap C`) | `counter` (`lessons.json:41`, `now: coming`, `while: true`) | **No (Broken)** | **P0 BUG:** `LEAST := 1.6`s > parry window (`~0.6`s), and `while: true` cancels the card immediately when `coming` flips false. Never completes! | Remove `while: true` (or use `secs: 14`, `now: ["melee"]`, `after: "block"`) and allow `done: ["counter"]` to complete immediately (`age >= 0.25` for combat lessons) instead of waiting `1.6`s. |
| **Hand-to-Hand** | Red unblockable dodge (`Space`) + riposte (`LMB`) | Mentioned in `counter` (`lessons.json:41`) | **No (Broken)** | `reach.coming()` (`game/player/reach.gd:381`) returns `false` for `g.red` attacks! So the card teaching red-attack dodging literally cannot appear on a red attack! | Split or fix `coming()` / add `"red_coming"` condition in `lessons.gd`, and remove `while: true` timeout trap. |
| **Hand-to-Hand** | Finishers (`E` on staggered / 8 flow bars) | `finish` (`lessons.json:50`, `now: open`, `while: true`) | **No (Buggy)** | Same `LEAST := 1.6`s vs `while: true` race: if player presses `E` immediately on stagger or enemy recovers before 1.6s, lesson cancels instead of completing! | Allow immediate `done` registration (no `1.6`s lock on `done` checks when `learnt` is true!). |
| **Hand-to-Hand** | 3 Masters (Hong / Hu / Sai Feng), 7 moves & Qigong | Side missions `old_master`, `hu_lessons`, `stage_lessons` | **Yes (moves) / No (qigong)** | All 3 are optional side missions; Qigong breathing minigame has zero lesson; `moves.json` doesn't mention Hong's Act 4 fallback for `Tiger's Palm` / `Iron Shoulder`. | Add brief `qigong` hint after `old_master`; update `moves.json` descriptions for Hong Act 4 fallback. |
| **Hand-to-Hand** | Market sparring & Street brawls (`C` + L/R) | **NONE** | **No** | Market sparring only exists via `--spar` CLI flag! Street brawls have no lesson, yet `ui/hud.gd:1004` overwrites the Crouch hint with `[C, Left mouse] Pick a fight` near any civilian (Section 6). | Add an opt-in sparring partner NPC in Lingzhou market (or Stone Ford) for safe practice; document street brawl rules cleanly. |
| **Horses & Carts** | Mounting / Riding / Trotting / Galloping / Dismounting | `mount`, `ride`, `gallop`, `dismount` (`lessons.json:1-4`) | **Partial** | `first_horse` is a **SIDE MISSION** (`missions.json:263`), so main-path players skip it and hit Act 3 mounted ambush cold! | Make `first_horse` a main beat (or mandatory prep step before `border_road` / `pay_caravan/raid`), and move `hu_lessons/straw` BEFORE `pay_caravan/raid`. |
| **Horses & Carts** | Calling horse (`H`) | `call` (`lessons.json:5`, `after: dismount`) | **Yes (if `first_horse` done)** | Blocked until `dismount` completes. | Fixed automatically when `first_horse` is promoted / practiced before Act 3. |
| **Horses & Carts** | Stealing horse & clearing brand | `steal` (`lessons.json:6`, `now: steal`) | **Partial** | Brand clearing at smith/stable is never taught! | Mention clearing stolen brand at a stable/smith in `steal` or when mounting a stolen horse. |
| **Horses & Carts** | Dragging riders off horseback | `drag` (`lessons.json:7`, `now: saddle_rider`) | **No** | Only fires when right next to a live mounted rider. | Keep trigger; optionally mention in `hu_lessons`. |
| **Horses & Carts** | Stables (4 horses, buy/feed/travel) | `yard` (`lessons.json:8`, `now: yard`) | **Yes** | Good timing when entering a stable yard. | Keep as-is. |
| **Horses & Carts** | Saddle combat | `saddle_fight` (`lessons.json:9`, `now: riding + hunted`) | **No (Reversed!)** | Fires ONLY during live mounted ambush (`pay_caravan/raid`), while safe straw-man training (`hu_lessons`) only unlocks *after* `pay_caravan`! | Unlock/insert Hu's straw-man practice step *before* `pay_caravan/raid`, and trigger `saddle_fight` on `riding + armed` or during straw practice. |
| **Horses & Carts** | Horse feeding (`Hold E`), fright/trust, carrying bodies on horse | **NONE** | **No** | Completely untaught. | Add brief `horse_care` tip on `first_horse` or stable visit. |
| **Horses & Carts** | Carts / Carriages & hiding bodies in carts | `drive` (`lessons.json:10`, `now: driving`) | **Partial** | Clear text once driving, never practiced in a mission. | Keep as-is (adequate contextual card). |

---

## 4. Cutscene-by-Cutscene Sense & Continuity Audit

Audited across: `game/story/cutscenes.json` (24 scenes), `game/story/endings.json` (77 scenes), `places/border/story/cutscenes.json` (19 scenes), `places/capital/story/cutscenes.json` (30 scenes), `game/story/tales.json` (8 tales), `game/cinema.gd`, and dynamic `confidences.json` / wedding scenes (`game/people/regard.gd`).

### A. `game/story/cutscenes.json`

| ID | Trigger | What Breaks | Exact Non-Visual Fix |
|---|---|---|---|
| `after_shot` (L25) | `thunder/down` (`do levy_told` when `levy.ran`) | Plays a rifle `"crack"` cue and dialogue `"Where did that come from? ... keep your eyes off the ridge"` even if Tang snuck into the yard unseen (`!levy.seen`) and killed Kou silently with a knife/choke! | In `game/scenes.gd:496`, only set `levy.ran` on rifle/ranged shot or warning shot (check distance `> 20m` or `rifle` hit), OR add a separate `levy.silent` flag so `after_shot` only plays for ranged sniper kills/scares. |
| `teahouse` (L33) | `su/first` (`tell teahouse`) | Plays mid-opening of `su/first`, showing Su inviting Tang to the back seat, then immediately drops back into `su/first`'s greeting `"Tea's a coin..."`. | Move `tell teahouse` from `su/first`'s `do` to the choice transition (or after `"Tea's a coin"`), so the greeting precedes the back-room invitation. |
| `reunion` (L47) | `vega/first` -> `"Hey, Doc"` | Vega says `"Forty-one days, Tang"` even if Tang is on Day 2–3, with zero acknowledgement from Tang of the time discrepancy (feels like a bug rather than a sci-fi mystery). | Add one short beat/line from Tang (e.g., `"Forty-one? I woke up two days ago."`) or adjust to make the time-offset arrival explicitly legible. |
| `court_opens` (L60) | `chair.then` (`once court: do court`) | **P0 ORDER BUG:** Appended to `tales` while `end_chair_grain` is prepended via `endings` (`main.gd:506`), so the granary is ALREADY open and celebrated *before* Emperor Zhao steps out of the palace gate for the first time! | Queue `court_opens` as the primary `ends: "chair"` cutscene with `next: ["end_chair_grain"]` (when `fate zhao persuaded`), removing the race between `tales` and `endings`. |
| `ledge` (L67) | `ledge/talk` (`tell ledge`) | No `hour` field on cutscene and no `open` window on `ledge/walk` (`missions.json`), so arriving at 2:00 AM shows Tang and Lan watching Mother take in washing in pitch darkness. | Set `"hour": 16.0` on `ledge` in `cutscenes.json` and `"open": [7, 18]` on `ledge/walk` in `missions.json`. |
| `boat` (L91) | `six_chests/stop` (`tell boat`) | No `hour` field, so if triggered at night the paymaster says `"Why risk the crossing in daylight?"` while it is already dark. | Add `"hour": 14.5` to `boat` in `cutscenes.json`. |
| `cao_walks` (L94) | `purser` dialogue (`tell cao_walks`) | **P0 CONTINUITY & DUPLICATION BUG:** Cast tag `cao` (`"Cao's paymaster"`) reads `"Millet in reserve, nine thousand one hundred bushels. I reported the store empty"` — verbatim duplicate of Cao's Act 4 Yunjing confession (`end_steward_taken`) — and plays at the palace gate *before* `end_cargo_taken` teleports him back to the ferry promising to go to the gate! | Rewrite `cao_walks` to focus on the *ferry's six stolen chests / paymaster's shipping books* (not Cao's 9,100-bushel confession), and have `end_cargo_taken` follow *chronologically* after the gate confession (or replace `cao_walks` with `end_cargo_taken` chained cleanly). |

### B. `game/story/endings.json`

| ID | Trigger | What Breaks | Exact Non-Visual Fix |
|---|---|---|---|
| `end_warm_room` (L2) | `ends: "warm_room"` | Repeats `zhou/good` ("Lan's waiting at the gate") and reveals "another soldier in the field" right after `wake` kept it quiet. | Trim duplicate "waiting at the gate" line in `zhou/good` or `end_warm_room`. |
| `end_thunder_*` -> `end_thunder_road` (L5-11) | `ends: "thunder"` | **P1 CONTINUITY/PACING BUG:** Plays *after* `thunder/sleep` (already slept the night!), yet Tian says `"Come to market with me tomorrow"` (`hour: 9.0`), then `end_thunder_road` immediately shows them walking out the gate at `hour: 9.3`, and then `barrow/road` resets you to the farm to walk out with Tian *again*! | Change Tian's line in `end_thunder_*` from `"tomorrow"` to `"this morning"` / `"after breakfast"`, and either remove the duplicate walk-out in `end_thunder_road` or start `barrow/road` at the farm gate already walking. |
| `end_names_*` (L19-22) | `ends: "names"` | All 4 variants cast `vega` via `"who": "vega"`. If Vega is dead/down, `_all_there` fails and zero ending plays. | Add a solo fallback `end_names_alone` (`cast: {"me": {"me": true}}`) at the end of the `names` endings block. |
| `end_act_2_shot` / `end_act_2` (L29-30) | `ends: "act 2"` (`acts.gd:122`) | Cuts to `palace_side_002` with Cao & Pike without establishing *where* they are (and by Act 3 `kitchen_tray` / Act 4 `thunder_master`, Pike has been moved to Yunjing). | Add one brief opening line / location cue grounding it in Lingzhou's palace west hall before the kitchen fire moves Pike to Yunjing. |
| `end_chair` (L35) | `ends: "chair"` | **P0 DEAD CUTSCENE:** `when: ["!fate zhao dead", "!fate zhao persuaded"]` is logically impossible (`zhao` only has `dead` and `persuaded`). Also no fallback if `fate zhao persuaded` and Tian/Lan died! | Replace `end_chair` with a `fate zhao persuaded` solo fallback (`when: ["fate zhao persuaded"]`, no `tian`/`lan` required) placed after `end_chair_grain`, and ensure `court_falls` / `court_opens` chain cleanly. |
| `end_chair_grain` (L67) | `ends: "chair"` | Plays **before** `court_opens` (see `cutscenes.json` `court_opens` above). | Chain `court_opens` -> `end_chair_grain` (not parallel `tales` + `endings`). |
| `end_cargo_taken` (L70) | `ends: "six_chests"` | **P0 BACKWARDS CONTINUITY:** Plays at the ferry *after* `cao_walks` already marched the paymaster to Lingzhou's palace gate! | Either have `end_cargo_taken` take place at the gate/docks *after* the arrest (showing the chests unloaded for Stone Ford), or let `end_cargo_taken` replace the `tell cao_walks` trigger in `purser` talk. |
| `end_legacy_*` (L71-77) | Legacy v6 migration | Orphaned (`ends` omitted or legacy); harmless for save migration, confirmed tested by `game_revision.gd`. | Keep untouched for v6 save compatibility. |

### C. `places/border/story/cutscenes.json` (Act 3 — Last Well)

| ID | Trigger | What Breaks | Exact Non-Visual Fix |
|---|---|---|---|
| `raid_begins` | `pay_caravan/raid` (`meets`) | Sergeant Hu rode with Tang to the ambush site, yet Hu is completely missing from `raid_begins`. | Add `hu` (`{"who": "hu"}`) to `raid_begins` cast (with fallback or safe positioning) or have Hu give a brief warning line. |
| `end_pay_caravan` | `ends: "pay_caravan"` | Hu says `"Take Sand. You'll need a horse that knows the way back."` even though Hu already gave Tang Sand in `hu/go` and Tang rode Sand here! Also casts `roshan` & `hu` via `who` with no fallback if either died. | Change Hu's line to `"Keep Sand. He knows the road back better than you do."` and add a solo fallback if `roshan` or `hu` is down. |
| `end_act_3` / `end_act_3_broken` | Chained from `end_nine_letters_*` | Both require `when: ["!roshan.dead"]` and cast `roshan`. If Roshan died, **no Act 3 transition cutscene plays** — player never hears that Su Yin knows the handwriting on Pei's orders! | Add `end_act_3_alone` (`when: ["roshan.dead"]`, `cast: {"me": {"me": true}}`) conveying the handwriting clue via Tang inspecting Pei's orders. |
| `end_tax_wagon` | `ends: "tax_wagon"` | Requires `!nara.dead`; no fallback if Nara died. | Minor (side mission), optional solo fallback. |

### D. `places/capital/story/cutscenes.json` (Act 4 — Yunjing)

| ID | Trigger | What Breaks | Exact Non-Visual Fix |
|---|---|---|---|
| `pike_found` | `pike/first` (`tell pike_found`) | **Redundant double-take:** Plays 2 lines (`"Not on the barrels... Hey, Pike."`) then drops straight back into `pike/first` (`"Put it by the barrel. Wait. Tang?..."`), startling Pike twice! | Remove the repeated `"Put it by the barrel. Wait. Tang?"` opening from `pike/first` (or skip `tell pike_found` and let `pike_found` transition straight into a post-recognition node `pike/recognized`). |
| `end_roof_runner`, `end_ears` | `ends: "roof_runner"`, `ends: "ears"` | Require `!yan.dead` / `!wen.dead` with no solo fallback. | Add `end_roof_runner_alone` / `end_ears_alone` fallbacks. |
| `end_steward_beaten` | `ends: "steward"` | Casts `feng` via `"who": "feng"`; if Sai Feng died, entire `end_steward_beaten` + `end_act_4*` + `end_act_4_gate` chain is silently skipped! | Add a fallback without `feng` (or use `role` copy if `feng` is down). |
| `end_act_4` / `end_act_4_wen` | Chained from `end_steward_*` | Wen says `"I've read all of it. Every order in eleven years..."` even if Tang assassinated or beat Cao on stage without ever taking `cao_ledger`! | Gate the `"Every order in eleven years"` line on `has.cao_ledger` (or have Wen say Rong / clerks opened the library after Cao fell). |
| `end_act_4_gate` | Chained from `end_steward_*` | **P1 PACING WHIPLASH:** 5 unplayable beats in a row (`end_steward_*` -> `end_act_4*` -> `end_act_4_gate` -> `act_4_closed` -> `act_5`), and opens Yunjing's palace gate only to immediately deflate it ("His Majesty has been in Lingzhou since the autumn"). | Trim/combine `end_act_4` + `end_act_4_gate` (or delay `end_act_4_gate` to trigger when the player walks up to the opened palace gate themselves instead of auto-chaining 5 cutscenes!). |

### E. `game/story/tales.json`, `game/cinema.gd`, and Dynamic Scenes (`confidences.json` / Weddings)

| Source / ID | What Breaks | Exact Non-Visual Fix |
|---|---|---|
| `tales.json` `kit` | Tells player `"Check your inventory before you leave"`, *after* `bag` lesson already timed out during the mountain climb. | Sync `bag` lesson to trigger on `has.rifle` right after `kit` closes! |
| `game/cinema.gd:94-99` (`_chain`) | Appends every matching `next` entry, which works for mutually exclusive `end_act_4*` + `end_act_4_gate`, *except* `main.gd:506` prepends `endings` ahead of `tales`, causing `chair`'s `end_chair_grain` to preempt `court_opens`. | Fix `chair` chaining so `court_opens` is in `endings` before `end_chair_grain`, or make `do court` insert before `endings` rather than after. |
| `confidences.json` `bai` #1 | Says `"I've had to put you down as a silk merchant"` even though in `green_flag/inn` Bai explicitly refused to put Tang's name in the guest book! | Change line to match `green_flag/inn` (e.g., `"I left a blank line in the book for you"`). |
| `confidences.json` `tian` #3 | Says `"You can drop the nephew story when we're alone"` — odd in Act 1 before `barrow` invents the nephew cover, or after marrying Lan. | Gate or reword so it fits any point after Act 1. |
| `confidences.json` `ning` #1, #4 | Mentions `"a medic who'd like to meet you"` / `"When your medic comes"` even if Vega is dead (`vega.dead`). | Check `!vega.dead` or reword neutrally when Vega is dead. |
| `confidences.json` `pike` #3, #4 | Talks about drawing a pump for the farm & a boy asking to be taught — makes sense in Lingzhou hermitage, jarring if triggered in Yunjing hideout right after `thunder_master`. | Gate `pike` #3/#4 on Lingzhou or reword as plans for `"when we get back to Lingzhou"`. |
| `game/people/regard.gd:231` (Weddings) | Requires `game.state.tier >= 2`, which is stored per-place (`state.LOCAL`), blocking marriages in Last Well / Yunjing even if the player already built a Tier 2 workshop in Lingzhou. (Also hardcoded `temple_gate` offsets need visual verification in Section 6.) | Check if ANY place has `tier >= 2` (or track `has.workshop` globally in `state.facts`). |

---

## 5. Actionable Non-Visual Fix Spec (for Neon Phase 2)

Every item below is strictly non-visual (logic, triggers, schedules, text/continuity, quest ordering). **Do NOT touch `ui/` layout/rendering, shaders, lighting, or camera framing here** (those live in Section 6).

### 5.1 Onboarding & Lesson Engine
1. **`game/lessons.gd`**
   - **Fix `_did.clear()` & already-done skip (L109-119):** Maintain a persistent `_ever := {}` (or check `r.get("done", []).any(_now)` before clearing `_did`) so actions completed immediately before a lesson card opens either skip the card (as the comment on L113 intended!) or don't get wiped.
   - **Fix `LEAST := 1.6` combat-card lock (L11, L96-103):** Allow `learnt` (`row.get("done", []).any(_now)`) to register as soon as `age >= 0.25` (keeping `LEAST := 1.6` ONLY for `secs` auto-dismiss or minimum display before `past` cancels a `while` card!). That immediately unbreaks `counter`, `finish`, `block`, and `behind`.
   - **Add `_now()` predicates (L40-75):** Add `"red_coming"` (from `reach.red_coming()`), `"has_disguise"` (player owns any outfit beyond `townsman`/`field`), `"drum"` (near an uncut alarm drum), `"down_near"` (near an unsearched KO/dead body), `"hide_spot"` (near hay/barrel/chest while `watched`/`hunted`), `"has_gadget"` (holding slot 7/8 item).
   - **Fix priority order:** Place `look`..`keys` core movement lessons *above* horse lessons (`mount`..`drive`) or ensure Act 1 core cards aren't preempted.
2. **`game/player/reach.gd`**
   - **Fix `coming()` (L381):** Return true for incoming non-red attacks AND expose `red_coming()` (or include `g.red` in `coming()`) so the counter/dodge lesson actually detects red attacks.
3. **`game/story/lessons.json`**
   - **`counter` (L41):** Change `now: ["coming"]` + `while: true` -> `now: ["melee"]`, `after: "block"`, `secs: 14`, remove `while: true` (or split `dodge_red` on `red_coming` without `while: true`).
   - **`finish` (L50):** Remove `while: true` (or add `secs: 10`) so a quick finisher press completes cleanly.
   - **`goggles` (L27):** Change `when: ["has flash 1"]` -> `when: ["has.rifle"]`.
   - **`bag` (L20):** Change `when: ["mission two_of_you"]` -> `when: ["has.rifle"]` (fires right after `kit` at the shrine case).
   - **`glass` (L25):** Change `when: ["mission mountain_kept"]` -> `when: ["doing thunder", "near farm_ledge 15"]` (fires when looking down at Kou's men).
   - **`ways` (L26):** Change `when: ["doing thunder", "near farm_ledge 9"], after: "glass"` -> `when: ["doing thunder", "levy.captain.marked"]` (drop `after: "glass"`, fires exactly when `thunder/stop` activates the 4 ways in `J`!).
   - **`holster` (L30):** Change `when: ["!doing mountain_kept"]` -> `when: ["!doing mountain_kept", "!doing thunder"]` (or `mission thunder`).
   - **`clothes` (L32):** Change `when: ["doing barrow"]` -> `now: ["has_disguise"]` (fires once player actually acquires a disguise, mentioning the Trouble panel).
   - **`whistle` (L35) & `throw` (L36):** Lower `when: ["act 2"]` -> `when: ["mission mountain_kept"]` and drop `after: "whistle"` on `throw`.
   - **`grab` (L39):** Keep card visible while `holding` without premature 16s timeout, or split into concise text.
   - **`saddle_fight` (L9):** Allow triggering during `hu_lessons` straw practice (`doing hu_lessons`) as well as `riding + hunted`.
   - **`pin` (L48) & `regard` (L49):** Unchain `pin` from `after: "wait"`; trigger `regard` on `when: ["bond lan 2", "mission thunder"]` (drop `after: "wait"`).
   - **Add missing core lessons (keep concise & contextual):** `pistol` (`when: ["has.rifle"]`, after `fire`), `crossbow` (`when: ["has crossbow 1"]`), `gadgets` (`when: ["has.rifle", "act 2"]` or `now: ["has_gadget"]`), `craft` (`when: ["mission barrow"]`, `done: ["craft"]` — wires up existing `main.gd:1605`!), `travel` (`when: ["doing border_road"]`), `drum` (`now: ["drum"]`), `search` (`now: ["down_near"]`), `trap` (`after: "counter"`, `now: ["melee"]`), `safehouse` (`when: ["mission camp"]`).
4. **`game/main.gd`**
   - Fix duplicate `"Farmer's coat"` in starting/case inventory (observed in `tests/game_guide.gd` inventory printout).
   - Add `"craft"` / `"dress"` / `"swap"` if needed for `done` tracking.

### 5.2 Campaign Pacing, Schedules, Mechanics & Cross-City Logic
5. **`game/story/options.json`**
   - **`wu/duel` (L6):** Fix `"block with {aim}, dodge with {jump}"` -> `"block and counter with {counter}, dodge with {jump}"`.
   - **`cao/guards` (L8):** Fix `open: [23, 5]` -> `open: [21.5, 5]` (matching Rong's 21:00 dialogue, help text, `cao/house` `hour 21-5`, and `court.json` `cao` at `steward_house` from `21.5`).
6. **`game/story/missions.json`**
   - **`fen_tools` (L100):** Change `needs: ["mission warm_room"]` -> `needs: ["mission thunder"]` (prevents Act 1 Kou/crouch/whistle paradox and stops `zhen_herbs` from placing Zhen on `farm_ledge` during Kou's raid!).
   - **`only_door/decide` (L68 area):** Remove `open: [9, 12]` from the *base* step (keep `open: [9, 12]` ONLY on `jin/kill` in `options.json`) so players infiltrating Jin's mansion at night aren't told "Not open until 9:00".
   - **`ledge/walk` (L126):** Add `"open": [7, 18]` to match `"Go in daylight"`.
   - **`first_horse` (L263) & `hu_lessons` (Act 3):** Promote `first_horse` (or add a safe mount/trot/gallop step at the start of `pay_caravan` before riding out) and allow `hu_lessons/straw` to unlock on `hu.met` (BEFORE `pay_caravan/raid`) so players practice saddle combat safely before the 4-robber mounted raid!
   - **`chair` (L83):** Remove `once court: do court` race with `endings`, and let `endings.json` chain `court_opens` -> `end_chair_grain` (or `court_falls` on `fate zhao dead`) cleanly.
   - **Petitions under the stone (`shrine.told`):** Add a subtle journal note or map pin hint once `shrine.told` is learned so players can actually find `roadside_shrine`.
7. **`game/guide.gd`**
   - **Fix `> 12.0` route drop (L211):** Instead of returning blank arrows when `way[-1].distance_to(end) > 12.0` (rooftops, ships), still render the ground route to `way[-1]` when `way.size() >= 2` and `way[-1]` gets closer to `end` than the player currently is.
8. **`game/scenes.gd`**
   - **Fix `levy.ran` on silent yard kill (L496):** Only set `levy.ran` (triggering `after_shot` rifle-crack cutscene) if the kill/shot was ranged (e.g., player > 18m away or rifle/pistol), otherwise set `levy.clear`.
9. **`game/people/encounters.gd` & `game/story/encounters.json`**
   - Add `land` filtering (`"lingzhou"` default) in `encounters.gd:26` so Lingzhou encounters (`thief`, `poet` granting `trust Archive Ward 1`, etc.) don't fire in Last Well or Yunjing.
10. **`game/people/regard.gd`**
    - **Marriage workshop check (L231):** Check `game.state.tier >= 2 or game.state.know("has.workshop")` (setting `has.workshop` when upgrading any hideout to Tier 2) so players aren't blocked from marrying Last Well / Yunjing partners after building their Tier 2 workshop in Lingzhou.
11. **`game/healing.gd` (L52) & `game/player/bow.gd` (L59)**
    - Replace hardcoded `"Ma Kuan"` with place-aware trader name (`Ma Kuan` in Lingzhou, `Davud` in Last Well, `Mrs. Qian` in Yunjing). (UI counterpart `ui/pages.gd:35` and `ui/bag.gd:74` go to Section 6.)

### 5.3 Story, Dialogue & Cutscene Continuity Fixes
12. **`game/story/talks.json` & `places/capital/story/talks.json`**
    - **`lan/far`:** Gate with `["act 3", "!fate cao any"]` (or reword for Act 5 paymaster's boat so it doesn't say dead Cao pays for a boat in Lingzhou).
    - **`su/news`:** Gate `"General Wu's daughter was here..."` on `["mission magistrate", "!mission string", "!qing.dead"]`.
    - **`vega/pike`:** Gate or adjust so it makes sense when revisiting Lingzhou after `thunder_master`, rather than expecting a mid-mission trip from Yunjing.
    - **`pike/first`:** Gate `"I found your cartridge case"` on `["paper brass_case"]` (keep a non-paper greeting choice alongside it), and remove the double-take duplicate `"Put it by the barrel. Wait. Tang?"` after `pike_found`.
    - **`pike/yes`:** Add one sentence explaining that he's giving Tang the key to **Lingzhou's palace**.
    - **`pike/home`:** Gate `"Vega says that I can stay..."` on `place == lingzhou` (or add a Yunjing-specific node referencing Ferryman Lu's store!).
    - **`cao/office` -> `cao/granary`:** Gate `granary` choice on `["zhao.granary"]` (or remove Act 5 spoiler from Act 4 Cao office dialogue).
    - **`zhao/granary`:** Add a conditional line acknowledging Cao's fate (`fate cao dead/beaten/exposed/taken`) instead of speaking as if Cao is still in office.
    - **`ma/first` -> `ma/six`:** Clarify that Lin Yue reports to the capital (Yunjing), not Lingzhou's local yard.
13. **`game/story/gossip.json`**
    - **`bed_counters` (L49):** Fix `"Qiao keeps the list beside the brazier in the library"` -> `"The archive clerk keeps the list beside the brazier in the library"`.
    - **`p_powder` (L45) vs `kitchen_tray` (L50):** Gate `p_powder` on `["act 2"]` (while Pike is in Lingzhou's palace) and `kitchen_tray` on `["act 3"]` (after the kitchen fire moves him to Yunjing) so they stop contradicting each other in Act 3!
14. **`game/story/cutscenes.json`, `game/story/endings.json`, `places/border/story/cutscenes.json`, `places/capital/story/cutscenes.json`, `game/story/confidences.json`**
    - Apply the exact cutscene/ending/confidence fixes enumerated in Section 4 tables (`end_thunder_*` "tomorrow" -> "this morning", `court_opens` -> `end_chair_grain` order, dead `end_chair` -> fallback, `cao_walks` + `end_cargo_taken` de-duplication & chronological fix, `boat` & `ledge` `hour` fields, `raid_begins` Hu presence, `end_pay_caravan` Sand phrasing, solo fallbacks for `end_names`, `end_act_3`, `end_roof_runner`, `end_ears`, `end_steward_beaten`, `end_act_4` ledger line, `end_act_4_gate` pacing trim, and `bai`/`tian`/`ning`/`pike` confidence continuity).

### 5.4 Test Compatibility Notes (`tests/game_*.gd`)
- **`tests/game_guide.gd`:**
  - Checks `first to look`, `having looked, to walk`, `having walked, on`, `every key that is taught exists`, `no key does two things at once`, `and every one is on the page of controls`. Any new `{action}` tags added to `lessons.json` MUST exist in `controls.gd` and appear on the Controls page!
  - Checks `13 things in it` in inventory (`"Farmer's coat"` currently appears twice!). If fixing the duplicate coat, update that count assertion (`12 things`) in `tests/game_guide.gd`.
- **`tests/game_acts.gd`:**
  - Explicitly asserts `["begun A Maker's Hands", "won Captain Kou ..."]` during Act 1, `open: ["Owens's Pack", "A Maker's Hands"]` on the Act 1 summary card, `at: { "fen_tools": 0, ... }` across saves, and `["end_thunder_*", "end_thunder_road", "act_1_closed", "act_2"]`. Moving `fen_tools` from `needs: ["mission warm_room"]` to `needs: ["mission thunder"]` will require updating those Act 1 `fen_tools` presence assertions in `tests/game_acts.gd`! Keep `end_thunder_road` ID intact when fixing the "tomorrow" / walk-out continuity.
- **`tests/game_act3.gd` & `tests/game_act4.gd`:**
  - Check Act 3 (`pay_caravan`, `nine_letters`, `end_act_3`) and Act 4 (`reader`, `thunder_master`, `steward`, `end_steward_*`, `end_act_4_gate`). If refactoring `cao/guards` `open: [21.5, 5]` or `hu_lessons` unlock timing, verify `game_act3.gd` / `game_act4.gd` don't assert the old `[23, 5]` or post-`pay_caravan` gate.
- **`tests/game_endings.gd` & `tests/game_revision.gd`:**
  - `game_endings.gd` checks ending cutscene coverage for missions/acts — adding solo fallbacks (`end_names_alone`, `end_act_3_alone`, `end_chair` fallback) and chaining `court_opens` -> `end_chair_grain` should strengthen coverage; verify `game_endings.gd` doesn't assert `end_chair`'s old impossible `when` or exact queue order of `court_opens`.
  - `game_revision.gd` checks v6 save migration (`["end_legacy_steward_taken", "end_legacy_steward_grain"]`) AND explicitly asserts `["end_cargo_taken"]`, `["end_cargo_dead"]`, and `["end_cargo_gone"]` for `six_chests` — keep those exact ending IDs (`end_cargo_taken`, `end_legacy_*`) intact while fixing the `cao_walks` vs `end_cargo_taken` dialogue/chronology bug.
- **`tests/game_campaign.gd`:**
  - Walks the full 5-act campaign; if moving `fen_tools` to `mission thunder` or removing `open: [9, 12]` on `only_door/decide`, verify `game_campaign.gd` doesn't expect `fen_tools` before `thunder`.

---

## 6. Visual Handoff List (STRICTLY for Opus / Fable / Astra — NO Neon Work)

The following issues require UI layout, HUD drawing, marker/indicator rendering, cutscene camera/lighting/blocking, or world/navmesh geometry polish and are **strictly handed off** to Opus / Fable / Astra:

1. **HUD & Binoculars Overlay (`ui/hud.gd`)**:
   - **Binoculars hide active lessons & objective (`ui/hud.gd:337,916`):** `_binoculars(mid)` returns early before calling `_lesson()` and `_objective()`, so the `glass` / `ways` lesson card vanishes the moment the player presses `V` to look through binoculars!
   - **Bottom strip overwrites Crouch hint with "Pick a fight" (`ui/hud.gd:1004`):** Whenever standing near any civilian, `_strip()` replaces `[Option] Crouch` with `[C, Left mouse] Pick a fight`, visually burying Crouch in town and encouraging accidental street brawls.
   - **HUD element overlap risk (`ui/hud.gd:74,360-380,631,853`):** Top-left `_ward_name()` `(46, 72)`, `_lesson()` `(40, 118)`, `_objective()`, Trouble panel (`ui/trouble.gd`), and boss bar (`ActCard.strength`) need layout spacing verification at 1280x720 and large-text accessibility settings.
2. **Boss Identity Leak in Act 4 Theatre Fight (`ui/hud.gd`, `ui/trouble.gd`, `ui/act_card.gd`)**:
   - Target/objective markers and `ActCard.strength` always track the *real* Grand Steward Cao during `cao_stage`, visually spoiling his smoke-swap doubles trick. Suppress or mirror markers across all 3 robed fighters during the doubles phase.
3. **Hardcoded UI Strings in UI Layer (`ui/pages.gd`, `ui/bag.gd`)**:
   - `ui/pages.gd:35`: `"trade": return "Ma Kuan's caravan"` — displays Ma Kuan's name when trading with Davud in Last Well or Mrs. Qian in Yunjing. Make dynamic by active trader/place.
   - `ui/bag.gd:74-78`: Empty-supply hint cites `"Ma Kuan in the market"` regardless of city. Make place-aware.
4. **Cutscene Camera, Lighting & Cast Blocking (`game/cinema.gd`, `game/people/regard.gd`)**:
   - **Dark evening cutscenes in Act 4:** Several Yunjing evening/night cutscenes (`end_ears`, `end_curtain`, `end_steward_beaten`, `end_teachers_box`, `end_stage_part`) are under-lit; add/tune cutscene fill lamp (`_lamp`) or local scene lighting.
   - **Dynamic `confidences.json` camera framing (`game/people/regard.gd:291`):** Uses `place: ""` (current player location) with `from: [side*2.2, 1.6, 1.2]`; in narrow doorways/interiors, wall raycasts can push the camera into NPC faces or clip props.
   - **Wedding cutscene staging in Last Well & Yunjing (`game/people/regard.gd:342`):** `wed_<id>` uses hardcoded Lingzhou `temple_gate` offsets (`[-0.55, 5.4]`, `[0.55, 5.4]`, `[0, 3.4]`); visually verify cast placement, ground elevation, and camera framing at `border` and `capital` `temple_gate` landmarks.
   - **Shared NPC faces in Acts 3–4:** Act 3 and Act 4 women reuse faces due to the 8-face kit cap (noted in `docs/HANDOVER.md`); expand face variation or silhouette/costume distinction.
5. **World Geometry & Navigation Signifiers (`game/beacon.gd`, mountain trail)**:
   - **Mountain trail snagging (`tests/game_guide.gd`):** Walking the trail from Stone Ford to the ruined shrine gets stuck **19 times** on slopes/rocks. Smooth trail terrain/collision and improve visual path readability.
   - **Vertical / ship / rooftop target markers (`game/beacon.gd`):** When targets are above ground (Yunjing rooftops in `roof_runner`, fire tower in `steward`, ships in `thunder_master`), add clearer vertical height/climb-point visual signifiers once ground trail arrows reach the base of the building/quay.
