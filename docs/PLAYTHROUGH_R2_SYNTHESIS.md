# Veil of the Mandate — Round 2 Playthrough Synthesis & Final Adjudication

**Adjudicator:** Neon (Coordinator) · **Base Revision:** `122185b` (`claude/gifted-johnson-78beq0`)  
**Inputs:** [PLAYTHROUGH_R2_NEON.md](PLAYTHROUGH_R2_NEON.md) · [PLAYTHROUGH_R2_FABLE.md](PLAYTHROUGH_R2_FABLE.md) · [PLAYTHROUGH_R2_ASTRA.md](PLAYTHROUGH_R2_ASTRA.md)

---

## 1. Cross-Family Convergence (What All Three Audits Agreed On)

1. **Mystery Spoilers & Continuity Cracks (Neon + Fable):**
   - `end_act_2_shot` / `end_act_2` and Act 2 dialogue name and show Grand Steward Cao one act too early, spoiling Act 3's handwriting mystery and breaking Pike's 1-month Yunjing ship timeline.
   - All five Act title cards (`acts[].line`) spoil their own act's reveals (and Acts 4–5 clip horizontally at 1280 px).
   - Lin Yue's ending (`end_reader_warned`) spoils Emperor Zhao's vermilion mark before `end_act_4`; `end_act_4` + `end_act_4_gate` repeat the same Lingzhou reveal back-to-back.
   - Act 5's arrival detonates `seed_return` and `receipts` before `empty_granary`/`chair`, spoiling the granary and celebrating returned seed even if Zhao is killed.
   - Three-way Act 4→5 contradiction: `cao_ledger` puts Zhao's red ink on explicit treason lines, `granary_count` says Cao fooled Zhao with *"Stores empty"* reports, yet `clan_letters` on Zhao's desk beg him to keep the full reserve shut.
2. **Flagship Set-Pieces (`lights_out` & `kill_box`) Need Real Tension & Staging (Fable + Astra + Neon):**
   - `lights_out` unlocked too early (before Jin is tied to grain), spawned guards only *after* the yard went dark, allowed grabbing the tally through the rear brick wall, lacked `!fate jin any`, and had a brightly fill-lit `end_lights_out` where Eli taunted guards aloud.
   - `kill_box` lacked a quest tipster, collided with Lin's 84h timer, aggroed through solid masonry from the public road (`guard.gd:113`), fired ambush barks at mission start while Eli was across town, and had `end_kill_box` say *"Fresh magazine seated"* even on bare-handed clears.
3. **Hard Gameplay & Softlock Bugs (Astra + Neon):**
   - **P0:** Killing Sai Feng before getting her silk robe permanently softlocks Act 4 (`curtain/seat`).
   - **P0:** Warning shot on Captain Kou sets `levy.ran`, playing `after_shot` (*"His chest just burst!"*) while Kou is alive.
   - **P1:** Waiting 1 minute for a mission (`19:59 → 20:00`) skips 24 hours; sleeping past 05:00 fails to expire `lantern_pass`.
   - **P1:** Confiscated firearms become selectable again via cross-city travel; defeat wake fallback mislabels non-Lingzhou cities as `"the Tians' farm"`.
   - **P1:** Killing a persuaded noble (especially Zhao) leaves living-ruler curfew/epilogue active.
   - **P1:** Dead Novice An / downed porter can stall `knot`; Pike can clone across Lingzhou and Yunjing; `hu_lessons/straw` sits inside `pay_caravan/raid`'s 48m ambush trigger; skipping `run`/`map` or drawing early on the mountain orphans later lesson chains; `ui/trouble.gd` claims `"No guard can see you"` while isolated ambush guards attack.
4. **Voice Restoration, Anachronisms & Era Consistency (Neon + Fable + Astra):**
   - Purge modern anachronisms in 11th-century mouths/papers (`"Sergeant"`, `"rifleman"`, `"ballistic report"`, `"wind-drift math"`, reading `'5.56'` aloud, `"foreign combat knot"`, `"chemical burns"`, `"stunt actors"`, `"Standing ovation"`, `"three clean reps"`).
   - Restore Veil's dry, short, kind prestige voice: cut trailer blurbs (`"bombshell"`), cut Eli bragging about his own future edge, deduplicate `"No power lines"` (6×→1×), `"moulded black-soled boots"` (7×→1×), `"empires rot"` (3 bosses→distinct readings), and eyewitness `"giant"` calls (Eli's 3D model is 1.78 m).
   - Standardize era math to **"eleventh century" / "a thousand years from home"** (removing `"eleven centuries"`), fix `salt_sample` to **1 part lime to 4 parts salt** (40→50 sacks), fix `end_empty_granary` to `3,040` wheat, fix Stone Ford→Lingzhou to `"an hour's walk west"`, fix `field_note` so a 2026 notebook doesn't know Lingzhou's gate hours, fix red-stitched sack chronology, add Act 5 `doing weather` goodbyes + 8 missing epilogue romance lines.

---

## 2. Final Adjudication — Shipped in Round 2 vs. Deferred to Next Milestone

### Shipped Now (4 Disjoint Parallel Workers, Strict Opus vs. Neon Boundaries)
- **Worker R2-A (Neon — 8 non-visual `.gd` files):** `game/lessons.gd`, `game/main.gd`, `game/story.gd`, `game/player/rifle.gd`, `game/watch/guard.gd`, `game/watch/watch.gd`, `game/scenes.gd`, `game/people/court.gd`.
- **Worker R2-B (Neon — 9 core story/data `.json` files):** `game/story/{missions,options,papers,court,tales,epilogue,folk,goods,lessons}.json`.
- **Worker R2-C (Neon — 11 dialogue/world `.json` files):** `game/story/{talks,confidences,gossip,banter,remarks,calls}.json`, `places/border/story/{talks,gossip}.json`, `places/capital/story/{talks,gossip,folk}.json`.
- **Worker R2-D (Claude Opus 5.6 — 13 visual/UI/shader/cutscene-staging/mission-staging files):** `game/{cinema,goggles}.gd`, `game/goggles.gdshader`, `ui/{hud,trouble,act_card,book,bag}.gd`, `game/story/{cutscenes,endings,scenes}.json`, `places/{border,capital}/story/cutscenes.json`.
- **Verification & Cross-Family Gate:** Full headless test suite + **Codex Astra** single-pass cross-family review-and-fix before push.

### Explicitly Deferred to Future Art / Act-5-in-Yunjing Milestone (Out of Scope for This Polish Pass)
1. **3D asset & rig rebuilds (Fable #4, #7):** Custom 2026 tactical team rigs/Humvee meshes for `storm`, taller undisguised player mesh/cropped-hair head model, and 3D insert-shot prop system (red-stitched sack, 5.56 casing, vermilion seal).
2. **Prologue restructuring & 20-cutscene motion-capture overhaul (Fable #3, #8):** Playable driving crash and compressing `warm_room` + `two_of_you` + `mountain_kept` into one mission (high blast radius on `tests/game_campaign.gd`, `tests/game_guide.gd`, `tests/game_acts.gd`).
3. **Minimap radar hiding all unseen guards (Fable #9):** Kept for now because `tests/game_street.gd` and existing stealth playtest expectations rely on guard visibility; revisit as a difficulty/HUD preset option alongside Astra's stage-clock save persistence (`F10`).
