# Veil of the Mandate — Story & Copywriting Rewrite Bible

**Author:** Lead Game Story Writer & Mystery Screenwriter  
**Target Branch:** `claude/gifted-johnson-78beq0`  
**Scope:** Complete narrative clarity, conspiracy cohesion, character voice, and copywriting overhaul across all 5 Acts (29 main missions, 41 side missions, 26 relationships, all papers, dossiers, cutscenes, street talk, and epilogues).  
**Hard Rule:** **NEVER call the targets "the six"** anywhere in player-facing copy (including avoiding incidental phrases like *"peace between the six"*).

---

## Executive Diagnosis: Why the Story Currently Loses Players

The underlying premise of *Veil of the Mandate* is genuinely strong — a modern Delta Force sergeant stranded in ancient China who gets pulled into a *Chinatown*-style grain-and-salt conspiracy because a farm family dragged him out of a storm on their kitchen door.

However, the current copywriting frequently obscures the story instead of illuminating it:

1. **Cryptic Riddles Replace Concrete Detective Beats.** Key evidence speaks in riddles (*"A wheel marks the other payments"*, *"In the last column, a small red mark: signed. It is not his"*, *"whether he counts both columns"*, *"He fixed the truck"*). Players finish a mission without knowing what fact they just proved.
2. **Act 2 Feels Like Three Unrelated Detours.** After dealing with Magistrate Shen, the game abruptly pivots to a bandaged porter → Vega → Abbess Qiao's arrest list → Jin Luo's lime-cut salt. The current copy never clearly states *how* Shen's debt, Vega's hospice, Qiao's deserters, the palace's hunt for Vega/Pike, and Jin's poisoned salt are all links in **one single racket**.
3. **The Act 4 → Act 5 Seam Feels Like a Retcon.** Throughout Act 4 in Yunjing, NPCs talk as if Emperor Zhao is up the avenue inside Yunjing's palace. Then after Grand Steward Cao falls, a random guard casually announces *"His Majesty has been in Lingzhou since the autumn."* Meanwhile, back in Lingzhou, Cao's paymaster flees in *Six Chests* without clear framing tying him to Cao's downfall in Yunjing.
4. **Leftover Pre-Yunjing Continuity Bugs.** Ma Kuan lists Lin Yue (Yunjing) and General Wu (Last Well) as who runs *Lingzhou*; `bed_counters` claims *Qiao* keeps the arrest list in the archive library; `p_powder` claims Pike is still in Lingzhou's west hall while `kitchen_tray` says he was shipped to Yunjing; `end_steward_taken` says *rice* where `granary_count` and `cao_walks` say *millet*; `su.news` says Cao sends a servant for tea in Lingzhou; `an.abbess` hands over Qiao's secret confession while talking about rich donors.
5. **Act 4 Dialogue Reads Stiffly.** Much of `places/capital/story/talks.json` and `cutscenes.json` uses stilted, over-literal phrasing (*"Nobody has even fallen off behind me and got up again"*, *"I liked the second one, he took longer"*, *"I want it to be written down that I never signed"*), flattening Yunjing's strongest characters.
6. **Abrupt Choice Labels & Dry Mission Summaries.** Too many dialogue options are 1–2 word riddles (`"Thunder"`, `"Him"`, `"One part in five"`, `"Drink it"`), and mission `why` blurbs often describe mechanics instead of emotional stakes and the open mystery question.

---

## Part 1: The Crystal-Clear 5-Act Conspiracy Architecture

### The Single Unified Mystery: *The Artificial Famine Racket*

Every major villain, crisis, and clue across all 5 Acts is part of **one intelligible criminal machine** — and it all begins with a single concrete question the player cares about from hour one:

> **Who stole Stone Ford's red-stitched seed grain — and why are they starving an entire province while the granaries are full?**

#### How the Machine Works (Shared Canon Facts — MUST Agree Everywhere)

1. **The Winter Court Arrangement (Fixes Act 4 → Act 5 From Day One):**
   - **Emperor Zhao** suffers from chronic insomnia and winter lung sickness. Every autumn he moves south to his **Winter Palace (the Jade Palace in Lingzhou)** where the air is milder, locking himself behind the walls out of paranoia.
   - **Grand Steward Cao** stays in the northern capital **Yunjing**, running the **Imperial Secretariat** (the bureaucracy, Censor's Archive, guild network, and couriers). Cao drafts every imperial order in Yunjing and sends couriers south to Lingzhou for the **Emperor's vermilion (red) approval mark** — the only ink that turns paper into law.
   - *Result:* When the player reaches Yunjing in Act 4, nobody pretends the Emperor is sitting down the avenue. Everyone knows Zhao winters in Lingzhou while Cao rules the empire from Yunjing — and when Cao falls and Wen discovers **Zhao's own vermilion approval mark on every famine order**, returning to Lingzhou for Act 5 is an earned, explosive payoff, not a surprise retcon.

2. **The Money Engine (Why Everyone Is Starving):**
   - In Yunjing, the **Merchant Guild** pays Cao **400 silver a month** to keep the imperial grain reserves locked shut so rice stays pinned at **9 coins** (triple the normal 3-coin price).
   - In Lingzhou, **four Great Clans** run the local arm of the same scheme, lobbying Emperor Zhao on identical expensive stationery to keep the **Lingzhou Palace Granary** sealed until grain prices double, while Cao files forged monthly inventories telling Zhao the stores are **"empty."**
   - In truth, the Lingzhou Palace Granary holds **9,100 bushels of millet and 3,040 bushels of wheat** — enough to feed the whole city through **May** — including **Stone Ford's red-stitched seed sacks from last month's harvest**.

3. **The Chain of Links (Act 1 → Act 5):**
   - **Act 1 — Stone Ford (Captain Kou):** Last month Stone Ford paid its winter tax in full, including seed sacks marked with Auntie Zhou's **three red corner stitches**. Those sacks were supposed to feed the border garrison — instead, **palace guards diverted them into Lingzhou's sealed palace granary** and forged a border delivery receipt. Now **Captain Kou** rides back **a month early** with orders carrying **Magistrate Shen Wei's seal** and an exact sketch of Zhou's red stitches to strip the family's remaining planting seed.
   - **Act 2 — Lingzhou (Shen Wei → Vega/Qiao → Jin Luo):**
     - **Magistrate Shen Wei** is trapped in a vise: the palace cut funding for the **south road patrol** two years ago, so Shen skims **40 bushels every ten days** (marked with a cart-wheel stamp in his private ledger) to keep bandits off the road. Worse, Shen owes **400 strings of cash** to salt monopolist **Jin Luo** (starting with a 60-string loan for his father's funeral). Out of 1,100 bushels collected from South Ward, only 110 officially reach the palace receipt; the rest is split between the road patrol and grain held against Jin's debt — which is why Shen's office sent Kou back to squeeze Stone Ford a second time.
     - **The Bridge to Vega & Qiao (NO MORE DETOUR):** When Tang deals with Shen, word spreads that the **canal porter** who tried to protest Stone Ford's double levy was slashed with a cargo hook — and patched up using a **distinctive combat-medic knot** only **Vega** (Tang's missing Delta Force medic) ties. Tracing the knot leads Tang to **Bell Temple Hospice**, where **Vega ("Sister Eleven")** is alive!
     - **Why the Palace Is Raiding Qiao's Hospice:** Abbess Qiao shelters **11 starving deserters from the border army** (our first direct clue that something is rotten at the frontier!) plus Vega. Qiao had been selling temple silver to pay **Jin Luo's extortionate medicine prices** and trading informer names to keep inspectors away. Now Cao's palace agents have counted the beds twice — not just to grab Qiao and the deserters, **but to haul Vega to the "Thunder Master" (Pike!)**, whom Cao has locked up making black powder!
     - **How Jin Luo Ties Everything Together:** Jin owns Shen's debt, bleeds Qiao's hospice dry, and stretches his South Ward salt by mixing **one part caustic lime in every five** (40 sacks in, 50 sacks out) — burning the mouths of poor families and filling Vega's ward with sick children. One of those children (the little girl in bed six) is the daughter of a **grain carter**. When Tang breaks Jin's monopoly and saves the child, that carter leaves a parcel at the ruined shrine: a scrap of Zhou's red-stitched sack and the **forged border receipt** with General Wu's seal, marked on the back: *"We never reached Last Well. Palace guards took the carts on the road."*
     - **Act 2 Cliffhanger (`end_act_2`):** Visiting Lingzhou's Winter Palace, **Grand Steward Cao** tells **Pike** (still working in the west hall before the kitchen fire moves him to Yunjing) that Shen and Jin — two of his best local income streams — are ruined by the "Lightning Ghost." Cao orders the border garrison to cut off Lingzhou's road, setting his trap in motion.
   - **Act 3 — Last Well (Inspector Pei & General Wu):**
     - Tang rides east to learn why **General Wu's** 2,000-man border army is shutting the road and preparing to march on Lingzhou.
     - The truth is diabolical: **Inspector Pei** (Cao's envoy from Yunjing) has been **stealing the army's silver pay caravans** (using garrison troops in disguise), **turning back grain carts**, **intercepting all nine of General Wu's desperate letters** to the throne, locking up **Captain Meng** and 11 captains who petitioned to go home, and posting wanted notices blaming **Lingzhou** for hoarding army grain to feed the "Lightning Ghost."
     - Why? **Because Cao wants a hungry army to sack Lingzhou and crush the resistance so he doesn't have to lift a finger!**
     - Tang exposes Pei, recovers the nine letters and Pei's **unsigned palace-sealed orders** (plus Pike's **5.56 brass casing** proving Pike is alive and refusing to let Cao's boys test live ammo), frees Meng, and stops Wu's march. Back in Lingzhou, **Su Yin** instantly recognizes the distinctive calligraphy on Pei's orders: **Grand Steward Cao, in Yunjing.**
   - **Act 4 — Yunjing (The Informer Network, Lin Yue, Pike, Sai Feng, Grand Steward Cao):**
     - In Yunjing, Cao rules through **fear and paper**: every inn submits a nightly guest register to his office. Ferryman Lu (whose son was disappeared for calling out Cao's grain skimming on the docks) hides Tang in the Reeds.
     - Tang catches **Yan** (Cao's roof-running courier) and intercepts Cao's note mentioning **the Merchant Guild meetings at the Moon Garden Theatre** and **a dark powder ship at the farthest east pier**.
     - Yan introduces three allies Cao underestimated: **Blind Qi** (street intelligence), **Ping** (Cao's cook, whose husband just came home from the border army thanks to Act 3!), and **Wen** (a copyist forced to write the arrest order for her mentor, **Grand Censor Lin Yue**).
     - Tang reaches **Lin Yue** (who has been secretly burning 90% of Cao's petty informer reports in her brazier) and finds **Cao's signed memo** admitting he sets the arrest dates himself and moved *"the foreigner who makes the powder"* onto a harbour ship after he burned down the Lingzhou palace kitchen.
     - Tang boards the powder ship, confronts **Pike** (who built black-powder charges under threat to the kitchen boy who brings his meals), ruins the powder, and gets Pike out through Lu's boat. Pike tips Tang that Cao collects silver at the theatre every week.
     - Dressed in a stage silk robe from **Sai Feng** (Cao's former opera troupe partner), Tang infiltrates the theatre, overhears the **400-silver/month granary-lockout bribe**, steals the guild account book, and learns Cao's vanity weakness (he can't resist a stage challenge) and his unpaid house guards under **Captain Rong**.
     - Tang brings Cao down (sniper shot, theatre stage duel, public ledger exposure, or buying Captain Rong to arrest him).
     - **The Act 4 Climax Twist:** Reading Cao's eleven-year private ledger, Wen (or Tang) discovers the bombshell: Cao drafted every order — Stone Ford's double tax, Wu's starved garrison, Lin's arrest, the sealed granaries — **but every single line carries Emperor Zhao's vermilion approval mark, sent back from Lingzhou!**
   - **Act 5 — Lingzhou & Stone Ford (Emperor Zhao, Six Chests, The Storm):**
     - Tang returns to Lingzhou's Winter Palace to answer the final conspiracy question: **Did Emperor Zhao knowingly starve his people, or has he been blind behind his walls?**
     - In the palace granary (`granary_count`), Tang finds **9,100 bushels of millet and 3,040 of wheat** — including **Zhou's red-stitched Stone Ford seed sacks** — paired with Cao's forged `"Stores empty"` report. In Zhao's rooms (`clan_letters`), Tang finds four identical letters from the Great Clans begging Zhao to keep the granary shut until prices double. Tang leaves a public copy at Su Yin's teahouse so the truth can never be buried again.
     - Confronting **Emperor Zhao** reveals the poignant truth: a sleepless, terrified ruler who hasn't stepped outside in three years and signed whatever Cao put in front of him because he believed the stores were bare. Tang decides whether to kill Zhao (sparking a four-clan succession war) or force him to see the truth and open the granary doors himself.
     - **Optional Coda — *Six Chests*:** With Cao fallen in Yunjing and Zhao's hearing complete, **Cao's Lingzhou paymaster** panics and tries to flee downriver with **six chests of the original Lingzhou grain ledgers and arrest lists** (naming every bribed clerk and local conspirator). Reading the sailing notice outside Su Yin's teahouse starts a 14-hour race to stop the boat at the ferry landing.
     - **The Personal Climax — *The Last Call*:** The same desert storm returns. **Captain Dolan's** voice finally breaks through on the radio — for Dolan, only **nineteen minutes** have passed since the crash; for Tang, an entire winter and a new life. Tang must decide: walk into the storm to go home (and knock on the door of Daniel Owens's four-year-old daughter) or let the signal fade and stay in Stone Ford with the people who saved him.

### How Tang's Personal Arc (The Delta Force Squad) Weaves Through All 5 Acts

| Squad Member | Role in Opening (`storm`) | Arc Across Acts 1–5 | Emotional Payoff |
| --- | --- | --- | --- |
| **Sgt. Eli Tang** (Player) | Spotter/marksman watching a town appear under the ridge before the storm hits. | Wakes up stripped of gear; earns a place at the Tians' table; becomes the "Lightning Ghost" to protect people who took him in; must choose between duty to home and the life he built here. | Home (tells Dolan everything, hands Owens's daughter the truth) vs. Stay (turns off the radio, walks down to help Old Tian fix the barrow). |
| **Daniel Owens** (Driver) | Father talking about his daughter turning four on Tuesday and saving him a slice of birthday cake. | Dies in the crash; Lan buries him and nails his name upside down on a post (Act 1). His dog tag becomes Tang's moral anchor — used to reach Pike in Act 4 and copied into a letter/rubbing in Act 5 (*For His Daughter*). | Tang carries the weight of knocking on a 4-year-old's door — or making sure Owens is remembered every spring in Stone Ford. |
| **Vega** (Medic, "Doc") | Calm trauma medic; calls out GPS going blank in the storm. | Found alive in Act 2 (*A Medic's Knot*) via her field-dressing knot at Bell Temple Hospice, called "Sister Eleven." Chooses to stay and train local nurses because Lingzhou needs a doctor. | Proves someone from the truck can choose to build a life here — and asks Tang to tell her mother in El Paso she's still practicing medicine. |
| **Pike** (Explosives) | Engineer; spots the second convoy truck vanishing in the sandstorm. | Foreshadowed in Act 2 (burned palace boy drew Pike's rig; palace agents hunt Vega to bring her to the "Thunder Master") and Act 3 (5.56 casing note in Wu's fort). Found in Act 4 on Cao's powder ship in Yunjing, wracked with guilt. | Redeemed if Tang brings him back via Owens's tag — builds water pumps for Stone Ford and boils instruments for Vega. |
| **Capt. Dolan** (Team Lead) | Orders `"key your radio three times"` right before the whiteout. | Three clicks on the mountain shrine (Act 1) give Tang hope he's not trapped forever. Returns in Act 5 (*The Last Call*) — only 19 minutes later on his end. | Represents the life waiting back home: nineteen minutes away, or eleven centuries away. |

---

## Part 2: Exhaustive Audit of Cryptic Riddles, Continuity Bugs & Weak Copy

Every item below cites exact file + key, explains what confuses players today, and mandates the exact rewrite fix.

### A. Critical Continuity & Logic Bugs (MUST FIX)

| # | File & Key | Current Text / Bug | Exact Fix |
| --- | --- | --- | --- |
| 1 | `game/story/talks.json` → `trader.six` | `"Shen collects the grain. Jin controls the salt. Qiao runs the hospital, Wu commands the army and Lin keeps files on all of us."` Lists Lin (Yunjing) & Wu (Last Well) as answering `"Who runs this city?"` in Lingzhou. | Ground geographically: Shen & Jin run Lingzhou's grain and salt; Qiao runs Bell Temple's hospice; Wu commands the border fort east at Last Well; Emperor Zhao winters inside Lingzhou's Jade Palace while Grand Steward Cao runs the capital in Yunjing. |
| 2 | `game/story/gossip.json` → `bed_counters` | `"Nine. Qiao keeps the list beside the brazier in the library."` **Factual bug:** Qiao does not keep her own arrest list in the archive library! | Rewrite: `"Nine names, Abbess Qiao sixth on the sheet. The palace clerk left the arrest list beside the brazier in the archive library."` Keep the next beat crystal clear: `"Where do we take the foreigner?"` / `"Straight to the Thunder Master in the west hall. He wants someone who speaks his tongue."` |
| 3 | `game/story/gossip.json` → `p_powder` vs `kitchen_tray` | Both trigger in `act 3`, but `p_powder` says Pike is *currently* in Lingzhou's west hall while `kitchen_tray` says he was already shipped to Yunjing after burning the small kitchen. | Rewrite `p_powder` in past tense (`"Before they moved him out of the west hall, that foreigner asked for roast duck and cried all through dinner."`) so both lines reinforce Pike's transfer from Lingzhou to Yunjing! |
| 4 | `game/story/talks.json` → `pike.owens` | `"Give him Owens's tag. \"He fixed the truck\""` — Nonsensical; Owens never fixed a truck anywhere in the script. | Rewrite (preserving test prefix `"Give him Owens"`): `"Give him Owens's tag. \"He didn't make it, Pike. You still can.\""` |
| 5 | `places/capital/story/cutscenes.json` → `end_steward_taken` | `"Rice, nine thousand one hundred bushels."` Contradicts `granary_count` and `cao_walks`, which both specify **millet** (9,100 bushels) and **wheat** (3,040 bushels). | Change `"Rice"` to `"Millet"` so the exact inventory numbers match across Yunjing and Lingzhou. |
| 6 | `game/story/talks.json` → `an.abbess` | Grants `paper abbess_letter` (Qiao's secret confession about informing to the censor) while An only talks about Qiao writing to rich families and selling temple silver. | Have An explain she found an unsent confession tucked under Qiao's desk while sweeping, alongside Qiao selling temple silver to pay Jin's medicine prices. |
| 7 | `game/story/talks.json` → `su.news` | `"Cao sends a servant for his tea. He even has the boy taste it first."` Leftover from pre-Yunjing build (Cao lives in Yunjing, not Lingzhou). | Clarify: `"Word from Yunjing says Grand Steward Cao makes a servant taste his tea before he touches it — same trick Jin Luo uses here."` |
| 8 | `game/story/talks.json` → `lan.far` | `"Cao pays for a boat below the mountain."` Implies Cao himself is in Lingzhou during Act 3. | Clarify: `"A clerk told me Grand Steward Cao's local paymaster keeps a boat stocked with fresh water at the ferry landing — ready to run at an hour's notice."` (Sets up *Six Chests*!) |
| 9 | `places/capital/story/talks.json` → `bai.cao` & `places/capital/story/cutscenes.json` → `end_act_4_gate` | `bai.cao` implies Emperor Zhao is up the avenue in Yunjing; then `end_act_4_gate` abruptly says he's been wintering in Lingzhou. | Establish in `bai.cao` (and Act 2 Lingzhou talk) that Emperor Zhao winters in Lingzhou's warmer Jade Palace while Cao runs the Secretariat in Yunjing and sends orders south for Zhao's red approval mark. Then `end_act_4_gate` lands cleanly as Tang realizing he must return to Lingzhou's Jade Palace! |
| 10 | `game/story/court.json` → `jin.fates.dead.city` | `"except peace between the six."` Accidental trigger of the banned phrase `"the six"`. | Rewrite: `"except peace between his six cousins."` |

### B. Cryptic Riddles & Opaque Clues (MUST MAKE CRYSTAL CLEAR)

| # | File & Key | Current Cryptic Line | Screenwriter Fix |
| --- | --- | --- | --- |
| 1 | `papers.json` `second_ledger`, `court.json` `shen`, `talks.json` `su.wheel` | `"A wheel marks the other payments. The same entry appears every ten days. 'Eight men. Forty bushels.'"` (Leaves 870 of 990 missing bushels unexplained and makes "a wheel" sound mystical.) | Make it concrete: `"South Ward collected 1,100 bushels. Official palace receipt: 110. Beside a cart-wheel stamp, every ten days: 'Eight men, forty bushels' — south road patrol wages. The rest is marked 'Held against debt to Salt Exchange.' Under Stone Ford, someone sketched Zhou's three red stitches, dated a month early."` |
| 2 | `papers.json` `cao_ledger`, `places/capital/story/talks.json` `cao.yes`, `end_reader_warned` | `"In the last column, in every line, a small red mark: signed. The same hand, every time. It is not his."` | Name what the red mark is! `"In the final column of every line sits a vermilion brush-mark — the imperial sign of approval. Cao drafted eleven years of orders, but every single page went south to Lingzhou and came back ratified in the Emperor's own red ink."` |
| 3 | `game/story/endings.json` `end_magistrate_*` → `missions.json` `knot` | Abrupt pivot from Shen's tax office to `"the porter with the bandaged arm"`. Player has no idea why they care about a porter or how it links to the conspiracy. | In all 4 `end_magistrate_*` scenes, clarify TWO beats: (1) Shen was buried in debt to salt merchant Jin Luo, and (2) the canal porter who tried to testify about Stone Ford's stolen grain was slashed on the docks and bandaged with a strange foreign knot. In `knot.why`, explicitly name Vega as Tang's missing squad medic! |
| 4 | `game/story/endings.json` `end_names_*` → `missions.json` `one_part` | Vega pivots from Qiao's raid to `"Help me with something I can fix today. Every child with burns ate salt from Jin's warehouse"` — feels disconnected from Qiao & Shen. | Tie the knot tight: Vega explains Jin Luo is the same man squeezing Shen's taxes AND bleeding Qiao's hospice dry on medicine prices — and now his lime-cut salt is poisoning children across South Ward, including a grain carter's little girl in bed six. |
| 5 | `game/story/talks.json` `su.who`, `vega.fled`, `jin.jin`, `su.no`, `wu.wu`, `zhao.zhao` | Vague 1–2 word choice buttons: `"Thunder"`, `"Him"`, `"One part in five"`, `"Drink it"`, `"Say nothing"`, `"Back away"`. | Make every choice label clearly signal what Tang is about to say or do (while preserving every test-locked prefix in Part 4!). E.g., `"Him"` → `"I'll find who signed that arrest order"`; `"One part in five"` → `"One part lime in five — I found your salt sample"`; `"Drink it"` → `"Thank you, Su Yin. I'll see you soon."` |
| 6 | `places/capital/story/talks.json` & `cutscenes.json` (Overall Tone) | Stiff/stilted English across Act 4 (`"Nobody has even fallen off behind me and got up again"`, `"I liked the second one, he took longer"`, `"It will be warm for once"`, `"He has never been able to say no to a stage"`). | Rewrite all Act 4 prose into the same sharp, dry, grounded dramatic voice as the best lines of Acts 1–3, without losing a single character trait or test-locked prefix. |
| 7 | `game/story/talks.json` `qing.first`, `qing.carpenter`, `qing.some` | Jumps into `"Hold this end of the string"` without immediately telling the player *what* she's measuring (a bullet hole from Tang's rifle). | Make `measure` + `qing.first` immediately legible: she's threading string through a high-velocity bullet hole punched clean through solid timber to prove the "Lightning Ghost" is a sniper shooting from outside the walls. |
| 8 | `game/story/cutscenes.json` `storm` | Squadmates Pike, Vega, and Dolan are only briefly named; players forget who Pike and Vega are by Act 2/4. | Keep exact pacing/shot structure, sharpen 2–3 lines so **Dolan** (captain), **Owens** (driver with 4-year-old daughter), **Vega** ("Doc"), and **Pike** (explosives/gear) are clearly anchored by name and role in the opening minute. |

---

## Part 3: Mission-by-Mission Beat Sheet

### Act I — The Seed Grain (Stone Ford)

1. **`warm_room` — A Place at the Table**
   - *Current Problem:* Clear opening, but Tang's immediate disorientation (11 centuries from home, missing 4 teammates) can land with sharper focus.
   - *Player Knows Entering:* Survived a desert storm crash with 4 squadmates (Dolan, Owens, Vega, Pike); woke up in a rural Chinese farmhouse two days later.
   - *Dramatic Stakes:* The Tians risked prison by sheltering a foreign soldier as their "nephew." Tang owes them honesty and a pair of hands.
   - *Clue/Truth Revealed:* Auntie Zhou's youngest son was conscripted to the northern wall for calling out rigged tax scales; Lan found another soldier from Tang's truck in the field.
   - *Clear Bridge to Next:* Zhou tells Tang Lan is waiting at the farm gate to show him who else came out of the storm.

2. **`two_of_you` — The Driver**
   - *Current Problem:* Strong emotional scene; make sure Lan explicitly confirms the *other three* from the truck weren't found (keeping Vega, Pike, and Dolan's fates open).
   - *Player Knows Entering:* Lan found one of Tang's squadmates in the field.
   - *Dramatic Stakes:* Daniel Owens — who just wanted a slice of his 4-year-old daughter's birthday cake — is dead. Straightening his upside-down nameplate is the first small mercy Tang can offer.
   - *Clue/Truth Revealed:* Owens is buried here; Old Tian hid Tang's locked equipment case up at the ruined mountain shrine to keep soldiers from finding it.
   - *Clear Bridge to Next:* Lan points Tang up the path behind the farm to recover his gear and see if the radio survived.

3. **`mountain_kept` — Three Clicks**
   - *Current Problem:* Clean mechanical onboarding; `radio` tale should make Dolan's 3-click signal feel thrilling and urgent right before Zhou's scream interrupts it.
   - *Player Knows Entering:* Gear case is at the ruined shrine; Dolan ordered "three clicks" before the crash.
   - *Dramatic Stakes:* The radio still works — someone on the other side of the storm answered with three clicks! A way home might exist — until a scream erupts from the farm below.
   - *Clue/Truth Revealed:* Rifle, pistol, optics, and radio survived. Three clicks come back through the static. Then soldiers raid the Tians' yard below.
   - *Clear Bridge to Next:* Tang hears Zhou scream and sprints to the ledge overlooking the farm.

4. **`thunder` — The Early Levy**
   - *Current Problem:* Great climax! Make sure `end_thunder_*` and `first_night` hammer home the *mystery hook*: Kou wasn't just greedy — his written orders carried Magistrate Shen's seal AND a hand-drawn sketch of Zhou's three red stitches, specifically targeting the family's spring seed a month early.
   - *Player Knows Entering:* Captain Kou and two tax soldiers are seizing the Tians' seed grain a month ahead of schedule.
   - *Dramatic Stakes:* Lose the red-stitched seed sacks and the Tians starve next spring.
   - *Clue/Truth Revealed:* Kou's dropped orders (`levy_order`) carry Magistrate Shen Wei's Lingzhou seal, a drawing of Zhou's red stitches, and instructions to haul the sacks "to the border garrison."
   - *Clear Bridge to Next:* Old Tian offers to smuggle Tang through Lingzhou's east gate as his nephew pushing the millet barrow, straight to grain trader Ma Kuan.

### Act II — The Price of a Bowl (Lingzhou)

5. **`barrow` — A Farmer's Nephew**
   - *Current Problem:* `ma.six` dumps Yunjing/border characters as Lingzhou bosses. Fix `ma.six` and sharpen `end_barrow`.
   - *Player Knows Entering:* Magistrate Shen's office knew Zhou's red-stitch seed mark and ordered Kou back early.
   - *Dramatic Stakes:* Getting through the heavily guarded city gate without blowing the Tians' cover.
   - *Clue/Truth Revealed:* Ma Kuan recognizes the red-stitched sacks — he just paid for a cartload of them last week from a tax clerk who eats daily at Su Yin's teahouse!
   - *Clear Bridge to Next:* Ma Kuan sends Tang to Su Yin's teahouse to find out which clerk is selling Stone Ford's grain on the side.

6. **`teahouse` — The Clerk's Table**
   - *Current Problem:* `su.who` choice `"Thunder"` is cryptic; sharpen the reveal that the public tax roll says Stone Ford ALREADY paid in full last month.
   - *Player Knows Entering:* A tax clerk selling red-stitched grain eats at Su Yin's teahouse.
   - *Dramatic Stakes:* Su Yin knows Tang is the man from Stone Ford; earning her trust gives Tang eyes and ears across Lingzhou (plus her late husband's climbing hook).
   - *Clue/Truth Revealed:* Su Yin copied a page of the clerk's public roll: **Stone Ford already paid its full tax last month.** Kou had no legal right to come back.
   - *Clear Bridge to Next:* If the public roll says Stone Ford paid, the real scam is in Magistrate Shen's **private second ledger** inside the yamen hall.

7. **`second_column` — Two Sets of Books**
   - *Current Problem:* The "wheel" symbol feels like a cryptic riddle, and the grain math doesn't explain where the bulk of the stolen grain went.
   - *Player Knows Entering:* The public roll says Stone Ford paid last month; Shen must keep a second set of books.
   - *Dramatic Stakes:* Breaking into the magistrate's hall reveals the scam isn't simple greed — Shen is tangled in something much bigger.
   - *Clue/Truth Revealed:* Out of 1,100 bushels collected from South Ward, only 110 reached the palace receipt. Part (40 bushels every 10 days, stamped with a cart-wheel) pays the **south road patrol** after the palace cut their funding — keeping drivers like Su Yin's nephew safe from bandits. The rest is marked **"Held against debt to Salt Exchange"** — Shen owes a fortune to salt monopolist **Jin Luo**, which is why his office stripped Stone Ford twice!
   - *Clear Bridge to Next:* Tang must stop Shen's double tax without leaving the south road's drivers defenseless — and Su Yin warns him Jin Luo's debt note in Jin's mansion is the leverage to force Shen clean.

8. **`magistrate` — The Cost of a Safe Road**
   - *Current Problem:* `end_magistrate_*` pivots abruptly to a random bandaged porter with zero narrative connective tissue.
   - *Player Knows Entering:* Shen skims grain to pay the road patrol AND to service a crushing debt to Jin Luo.
   - *Dramatic Stakes:* Killing Shen ends the levy but abandons the south road to bandits; exposing or persuading him reshapes the city's trust.
   - *Clue/Truth Revealed:* Dealing with Shen shakes loose two leads in `end_magistrate_*`: (1) Shen's real creditor is **Jin Luo**, and (2) a canal porter who tried to speak up about Stone Ford's double-taxed grain was slashed with a dock hook — and bandaged with a strange knot nobody in Lingzhou has ever seen.
   - *Clear Bridge to Next:* Tang recognizes the description of that bandage knot — it's **Vega's** combat-medic tie. Go to the canal and question the porter immediately!

9. **`knot` — A Medic's Knot**
   - *Current Problem:* `knot.why` doesn't remind the player who Vega is; `reunion` needs to connect Pike clearly to the palace.
   - *Player Knows Entering:* A canal porter who witnessed Shen's grain theft was patched up using Vega's signature knot.
   - *Dramatic Stakes:* Proof that at least one other member of Tang's Delta Force squad survived the crash.
   - *Clue/Truth Revealed:* Novice An leads Tang to **"Sister Eleven"** — **Vega** is alive and running Bell Temple's night ward! Vega reveals two bombshells: (1) a palace kitchen boy came in with powder burns and drew **Pike's exact explosive mixing rig** — **Pike is alive inside Lingzhou's Jade Palace**, and (2) palace agents have counted the hospice beds twice to raid Abbess Qiao's ward — where 11 border army deserters and Vega sleep.
   - *Clear Bridge to Next:* `beds` cutscene shows palace agents putting Qiao and `"the foreigner in bed eleven"` on the arrest list for the Grand Steward, starting a 60-hour clock.

10. **`names` — Bed Eleven**
    - *Current Problem:* `bed_counters` gossip has the factual bug saying Qiao keeps the arrest list in the library; `end_names_*` needs a stronger bridge to Jin Luo.
    - *Player Knows Entering:* Palace agents are coming in 60 hours to arrest Abbess Qiao, 11 border deserters, and Vega — intending to drag Vega to the "Thunder Master" (Pike).
    - *Dramatic Stakes:* Nine patients can't walk; Qiao has been selling temple silver to pay Jin Luo's medicine prices and trading informer names to keep the ward open.
    - *Clue/Truth Revealed:* The arrest list in the archive library carries an unsigned palace seal ("Beds counted twice"); Qiao's hospice is overflowing with both **starving border deserters** (foreshadowing Act 3) and **children with caustic mouth burns** from Jin Luo's salt.
    - *Clear Bridge to Next:* Once Qiao's crisis resolves, Vega focuses Tang on the man squeezing *everyone* in Lingzhou — Shen's creditor, Qiao's medicine gouger, and the poisoner filling her ward: **Jin Luo**.

11. **`one_part` — One Part in Five**
    - *Current Problem:* Already clear and tactile (taking the poisoned broth off Su Yin's stove!), just strengthen the connection to the sick little girl in Vega's bed six.
    - *Player Knows Entering:* Children across South Ward — including a grain carter's little girl in Vega's ward — have chemical mouth burns from Jin Luo's salt.
    - *Dramatic Stakes:* Every kitchen in the poor wards, including Su Yin's teahouse, is serving poisoned broth right now.
    - *Clue/Truth Revealed:* Jin's clerks mix **one part caustic lime into every five parts salt** (turning 40 sacks into 50) and sell the tainted batch specifically to the South Ward.
    - *Clear Bridge to Next:* Su Yin dumps her broth pots; Tang must break Jin Luo's total monopoly so Lingzhou can buy clean salt again.

12. **`only_door` — The Last Salt Shop**
    - *Current Problem:* Make sure the carter's parcel step (`driver`) clearly pays off the sick little girl from `one_part` AND ties directly back to Stone Ford's stolen grain from Act 1!
    - *Player Knows Entering:* Jin Luo owns every salt shop, cut South Ward's salt with lime, and held Shen Wei's debt.
    - *Dramatic Stakes:* Ending Jin's monopoly drops salt prices across the city, saves children's lives, and cuts off one of Grand Steward Cao's main Lingzhou revenue streams.
    - *Clue/Truth Revealed:* After the market celebrates (`end_only_door_*`), the father of the little girl in bed six — a grain carter — leaves a thank-you parcel at the ruined shrine: a strip of **Zhou's red-stitched Stone Ford sack** and a **delivery receipt stamped with General Wu's seal**, with his note on the back: *"We never reached the fort."* Meanwhile (`end_act_2`), **Grand Steward Cao** (visiting Lingzhou's Winter Palace with Pike) responds to losing Shen and Jin by ordering the border army to choke off Lingzhou's east road.
    - *Clear Bridge to Next:* Stone Ford's first grain payment never reached General Wu — yet Wu's name is on the receipt, and his troops just shut the east road. Ask Ma Kuan how to get to Last Well.

### Act III — Nine Unanswered Letters (Last Well)

13. **`border_road` — The Missing Cargo**
    - *Current Problem:* Slight whiplash between `end_act_2_road` ("If the army's eating our grain") and `end_border_road` ("Palace guard took the lot — army never saw it"). Make it an intentional, crisp twist!
    - *Player Knows Entering:* The carter's receipt says Stone Ford's grain went to General Wu, yet the carter wrote they never reached Last Well — and Wu's soldiers just shut the east road.
    - *Dramatic Stakes:* If Lingzhou is cut off from the east road, food prices will spike and Wu's army looks ready to march.
    - *Clue/Truth Revealed:* Ma Kuan points Tang to a driver on the south road; that driver drops the twist: **palace guards intercepted the grain carts halfway to Last Well — General Wu's army never saw a single sack!**
    - *Clear Bridge to Next:* If the army never got the grain, why are Wu's men shutting the road? Ride to Last Well and find out.

14. **`last_well` — Under the Army's Seal**
    - *Current Problem:* Good mission; sharpen Bao Lin's ending recap so the contradiction between the poster and the freight register hits like a lightning bolt.
    - *Player Knows Entering:* Palace guards hijacked Lingzhou's grain before it reached Last Well.
    - *Dramatic Stakes:* Two thousand starving soldiers are about to march on their own families in Lingzhou.
    - *Clue/Truth Revealed:* Soldiers haven't been paid in months or eaten in two days; the official poster blames **Lingzhou** for stealing army grain to shelter the "Lightning Ghost." Yet Bao Lin's freight register proves **every grain cart was turned back while three silver pay caravans DID enter Last Well** — and vanished before reaching the troops!
    - *Clear Bridge to Next:* Bao Lin says **Sergeant Hu** at the stables saw the silver chests leave the yard — and a fourth pay caravan is due today.

15. **`pay_caravan` — Payday**
    - *Current Problem:* Great action mission; keep the clue sharp (garrison boots + Last Well smith's swords + only Inspector Pei knew the arrival date).
    - *Player Knows Entering:* Three silver pay shipments vanished inside Last Well; a fourth is arriving now.
    - *Dramatic Stakes:* If this caravan is robbed too, the garrison stays desperate enough to sack Lingzhou.
    - *Clue/Truth Revealed:* The "bandits" attacking Roshan's pay caravan are **garrison soldiers in disguise** carrying blades forged by Last Well's own smith — and only **Inspector Pei** (the palace envoy) knew when Roshan would arrive!
    - *Clear Bridge to Next:* Sergeant Hu says scout **Nara** has been tracking Pei and his twenty palace-fed guards; Hu lends Tang his warhorse, Sand.

16. **`held_letters` — The Inspector's Tent**
    - *Current Problem:* Very clear; ensure `end_held_letters` and `pei_order` explicitly spotlight the **unsigned palace seal** (setting up Act 4) and `brass_case` (if found) confirms Pike's handwriting.
    - *Player Knows Entering:* Inspector Pei sent disguised soldiers to steal the army's own pay caravan.
    - *Dramatic Stakes:* Catching Pei red-handed proves who manufactured the garrison's famine.
    - *Clue/Truth Revealed:* Pei hid **all nine of General Wu's unanswered letters** to the throne (begging for pay, food, and leave to go home) and wrote his stolen silver tallies on the back! Running Pei down yields **Pei's secret orders** under the palace seal (signature blank): *"Hold the pay chests. Intercept every letter. Tell Wu that Lingzhou stole his grain to feed the Ghost. He'll believe the march was his idea."*
    - *Clear Bridge to Next:* Nara warns that Wu won't trust a stranger with Pei's papers — Tang needs a witness Wu respects: **Captain Meng**, locked in the fort prison for petitioning to go home.

17. **`the_cells` — A Captain in Irons**
    - *Current Problem:* Clean jailbreak + ride; sharpen Meng's explanation of how the 11 captains' petition fits with the 9 letters.
    - *Player Knows Entering:* Pei framed Lingzhou and starved Wu's army on unsigned palace orders.
    - *Dramatic Stakes:* Wu's companies are already forming up to march; Meng is the only officer who can corroborate the truth or rally the garrison.
    - *Clue/Truth Revealed:* Eleven captains signed a peaceful petition asking to go home rather than rob their own families in Lingzhou; Pei reported them as traitors and threw Meng in irons.
    - *Clear Bridge to Next:* Meng is safe at the old fort, ready to bring Roshan's silver chest into camp or hand over the captains' petition. Nara sends Tang to Red Bluff to scout General Wu before the march begins.

18. **`nine_letters` — The Order to March**
    - *Current Problem:* Strong boss finale; sharpen `end_act_3` / `end_act_3_broken` so the transition back to Lingzhou → Yunjing feels urgent and unbroken.
    - *Player Knows Entering:* Wu thinks the palace abandoned him and Lingzhou stole his food; Tang holds all 9 letters, Pei's orders, and Meng's petition.
    - *Dramatic Stakes:* Stop 2,000 desperate men from marching on Lingzhou (4 routes: sniper shot, honor duel, exposing the stolen pay chest to the troops, or handing Wu the letters and orders).
    - *Clue/Truth Revealed:* The march is stopped and the east road reopens. One burning question remains: **who inside the palace wrote Pei's unsigned orders?**
    - *Clear Bridge to Next:* Roshan reminds Tang that **Su Yin** in Lingzhou knows every official's handwriting on sight — take Pei's orders back to her teahouse.

### Act IV — The Capital (Yunjing)

19. **`river_road` — The Ship to Yunjing**
    - *Current Problem:* Clarify the Winter Court geography right here!
    - *Player Knows Entering:* Someone with the palace seal ordered Pei to starve the border army and destroy Lingzhou.
    - *Dramatic Stakes:* Stopping local agents like Kou, Shen, Jin, and Pei isn't enough — the architect is still issuing orders.
    - *Clue/Truth Revealed:* Su Yin instantly recognizes the calligraphy on Pei's orders: **Grand Steward Cao**, who runs the Imperial Secretariat up in **Yunjing** while Emperor Zhao winters in Lingzhou.
    - *Clear Bridge to Next:* Su Yin warns Yunjing is a city of informers; ferrywoman **Yun** arranges passage upriver on a grain boat whose captain owes her a favour.

20. **`green_flag` — A Stranger in Yunjing**
    - *Current Problem:* `bai.cao` currently muddies where the Emperor is; dialogue reads slightly stiff.
    - *Player Knows Entering:* Grand Steward Cao runs the empire's orders from Yunjing.
    - *Dramatic Stakes:* Every inn in Yunjing submits a nightly guest register to Cao's office — one wrong word gets Tang arrested.
    - *Clue/Truth Revealed:* Innkeeper **Bai Ruo** warns Tang off the register (and clarifies Zhao winters south in Lingzhou while Cao rules Yunjing). **Ferryman Lu** — who cannot write and whose son was disappeared for exposing Cao's harbour grain skimming — gives Tang a safe room in the Reeds marked by a **green flag**.
    - *Clear Bridge to Next:* Tang asks how Cao moves secret orders without street couriers. Lu points upward: **a runner crosses the Reeds' rooftops every morning.**

21. **`roof_runner` — The Runner on the Roofs**
    - *Current Problem:* Smooth out Yan's stiff English while keeping her sharp, playful cockiness (and test prefixes!).
    - *Player Knows Entering:* Cao sends secret dispatches across the rooftops of the Reeds.
    - *Dramatic Stakes:* Intercepting a live courier gives Tang Cao's current operations without alerting the Secretariat.
    - *Clue/Truth Revealed:* Tang catches **Yan** (forced to run for Cao because her brother is on Cao's arrest list). Cao's note (`cao_letter`) exposes **two active schemes**: (1) Cao meets the **Merchant Guild** in the east gallery of the **Moon Garden Theatre**, and (2) a **dark ship at the farthest east pier** needs two more weeks with strict orders *"no lamps"* — which Tang instantly suspects is **Pike**!
    - *Clear Bridge to Next:* Yan warns Yunjing's guards are everywhere; she introduces **three insiders** Cao takes for granted who will work for Tang if he helps them first.

22. **`ears` — The City Has Ears**
    - *Current Problem:* Polish stiff phrasing in Qi, Ping, and Wen's dialogues; make Ping's border-husband letter feel like an awesome payoff to Act 3!
    - *Player Knows Entering:* Cao meets the guild at the theatre and keeps a secret powder ship at the east pier, but his compound and the Secretariat are locked tight.
    - *Dramatic Stakes:* Building a grassroots counter-network inside Cao's police state.
    - *Clue/Truth Revealed:*
      - **Blind Qi** (after Tang beats his extortionists) sets his street boys to misdirect watch patrols.
      - **Ping** (Cao's cook, overjoyed when Tang reads the letter saying her soldier husband is finally marching home from Last Well!) leaves **Cao's kitchen side gate unlocked every night from 21:00 to 05:00**.
      - **Wen** (archive copyist) reveals Cao forced her to write a secret **arrest order for her mentor, Grand Censor Lin Yue** — only the date is blank. Tang steals the order from the Secretariat.
    - *Clear Bridge to Next:* Wen begs Tang to take the arrest order to **Lin Yue** before Cao's watch grabs her in the archive at night.

23. **`reader` — The Censor's Desk**
    - *Current Problem:* Sharpen Lin's reveal about the vermilion approval marks and Cao's memo moving Pike from Lingzhou to the Yunjing ship.
    - *Player Knows Entering:* Cao ordered Grand Censor Lin Yue's secret arrest; Tang holds the undated warrant in Wen's handwriting.
    - *Dramatic Stakes:* 84-hour clock before Cao's watch arrests Lin Yue — the one official secretly burning 90% of the city's petty informer denunciations.
    - *Clue/Truth Revealed:* Warning (or dealing with) Lin Yue and reading **Cao's signed memo** (`steward_note`) on her desk proves two things: (1) Cao admits he fills in arrest dates himself because *"His Majesty has not read a list in three years"*, AND (2) Cao explicitly confirms he moved **Pike ("the foreigner who makes the powder")** onto the harbour ship after Pike burned down the Lingzhou palace kitchen. Lin also drops a chilling warning: **Cao writes the orders, but someone else's red approval mark ratifies them.**
    - *Clear Bridge to Next:* Now Tang knows for sure **Pike is on the dark ship at the farthest east pier.** Ask Ferryman Lu how to get aboard and get Pike out alive.

24. **`thunder_master` — The Powder Ship**
    - *Current Problem:* Fix Pike's nonsensical `"He fixed the truck"` choice; clarify why Cao wanted Pike's gunpowder (blowing gates / crushing famine riots) and make Pike's tip lead cleanly to the theatre.
    - *Player Knows Entering:* Pike is alive under palace guard on the unlit ship at the farthest east pier, forced to manufacture gunpowder for Cao.
    - *Dramatic Stakes:* Confronting a squadmate who built weapons for the enemy out of fear — and ruining enough black powder to level a city wall.
    - *Clue/Truth Revealed:* Tang reaches Pike, breaks the news about Owens and Vega, and (optionally) hands him Owens's dog tag. Tang floods the powder barrels with water and escapes. Pike (if saved via Lu's boat) reveals Cao visits the **Moon Garden Theatre every week** and walks out with merchant silver.
    - *Clear Bridge to Next:* Tang has the theatre lead from both Yan's letter and Pike — go backstage at the Moon Garden Theatre and talk to **Sai Feng**.

25. **`curtain` — An Evening at the Theatre**
    - *Current Problem:* Polish Sai Feng's dialogue so her history with Cao feels sharp and theatrical, not wooden.
    - *Player Knows Entering:* The Merchant Guild pays Cao in the east gallery of the Moon Garden Theatre.
    - *Dramatic Stakes:* Getting hard proof of the bribery ring keeping grain prices sky-high.
    - *Clue/Truth Revealed:* Sai Feng lends Tang a stage merchant's silk robe. Up in the east gallery, Tang overhears the guild masters (`guild_talk`) and steals their **account book** (`guild_book`): **400 silver a month to Cao** to keep the state granaries shut, leave the border army unpaid, and hold rice at 9 coins — AND it reveals **Cao hasn't paid his own house guards since autumn!** Sai Feng reveals Cao's secret past: he used to be her troupe's greatest stage swordsman and **can never refuse a challenge on a stage**.
    - *Clear Bridge to Next:* Tang now has **four clear angles** on Grand Steward Cao (fire tower sniper shot, Sai Feng's stage duel challenge, stealing his private ledger via Ping's kitchen gate for Yan & Wen to post on every door, or bribing unpaid Captain Rong to arrest him). First, scout Cao from the fire tower.

26. **`steward` — The Grand Steward**
    - *Current Problem:* Fix `cao_ledger` ("It is not his"), `cao.yes`, `end_steward_taken` ("Rice" → "Millet"), and `end_act_4_gate` so the transition to Act 5 hits like a master-class thriller twist!
    - *Player Knows Entering:* Cao engineered the grain hoarding, border starvation, arrest lists, and Pike's powder ship for 400 silver a month.
    - *Dramatic Stakes:* Taking down the man who has ruled the empire by fear and arithmetic for eleven years.
    - *Clue/Truth Revealed:* Cao falls (shot, beaten on stage, exposed on 400 doors, or forced to read his books aloud). In `end_act_4`, Wen (or Tang) examines Cao's eleven-year ledger and reveals the final twist: **Cao drafted every order, but every single line bears Emperor Zhao's own vermilion approval mark, sent back from his winter court in Lingzhou!** In `end_act_4_gate`, Yunjing's palace gate stands open — because **Zhao is still wintering in Lingzhou's Jade Palace.**
    - *Clear Bridge to Next:* Did Emperor Zhao knowingly approve eleven years of starvation — or did he sign blind while Cao lied to him? Return to Lingzhou and get the truth from the palace granary and Zhao's own desk.

### Act V — The Long Way Home (Lingzhou & Stone Ford)

27. **`empty_granary` — The Winter Reserve**
    - *Current Problem:* `why` text should explicitly reference the Act 4 vermilion-mark reveal so the player feels the direct momentum from Yunjing.
    - *Player Knows Entering:* Every famine order in Cao's ledger carries Emperor Zhao's vermilion approval mark; Zhao is wintering inside Lingzhou's Jade Palace.
    - *Dramatic Stakes:* Proving once and for all whether the granary is truly empty — and protecting that proof from being buried if Tang fails inside the palace.
    - *Clue/Truth Revealed:*
      - `granary_count`: The palace west hall holds **9,100 bushels of millet and 3,040 bushels of wheat** (enough through May), including **Zhou's red-stitched Stone Ford seed sacks** — yet Cao's report to Zhao reads **"Stores empty."**
      - `clan_letters`: Four Lingzhou Great Clans wrote to Zhao on identical expensive stationery begging him to keep the granary sealed until prices double.
      - Tang leaves a public copy at Su Yin's teahouse so nobody can erase the numbers again.
    - *Clear Bridge to Next:* Zhao signed the lockout believing the stores were empty — now Tang carries the real count and the four clans' letters into the palace to decide Zhao's fate.

28. **`chair` — A Signature**
    - *Current Problem:* Great climax! Make sure Zhao's dialogue clearly acknowledges Cao's lies ("Every month Cao sent me an empty inventory from Yunjing") and the emotional weight of a lonely, paranoid man finally stepping outside his walls.
    - *Player Knows Entering:* Cao falsified the granary inventory and the four clans conspired to keep it shut; Zhao signed off in the dark.
    - *Dramatic Stakes:* Kill Zhao (igniting a bloody four-clan succession war and martial law) or confront him at night with the proof so he opens the granary doors himself and ends curfew.
    - *Clue/Truth Revealed:* If persuaded, Emperor Zhao steps out to the palace gate in a borrowed coat and opens the winter reserve — Old Tian and Lan spot **Auntie Zhou's red-stitched seed sacks** coming back out into the daylight (`end_chair_grain`), completing the Act 1 mystery in full circle!
    - *Clear Bridge to Next:* The province can breathe again — and the western sky is turning the colour of the road the day Tang's truck vanished. (Plus, if the player left the public copy at the teahouse, **Six Chests** opens right outside Su Yin's door!)

29. **`weather` — The Last Call**
    - *Current Problem:* Emotionally resonant finale; keep every line crystal clear and intimate.
    - *Player Knows Entering:* The conspiracy is broken, Stone Ford has its seed back, and Tang has time to say goodbye (or finish *Six Chests* / *Spring Planting* / *For His Daughter*).
    - *Dramatic Stakes:* Captain Dolan's voice breaks through the static — nineteen minutes have passed for Dolan, an entire winter for Tang. Going home means answering for Daniel Owens to a four-year-old girl; staying means letting the radio go silent forever.
    - *Clue/Truth Revealed:* The storm opens the door home one last time.
    - *Clear Bridge to Next:* Final choice (`home` vs `stay`), closing film, final tale, and conditional epilogue reflecting every major choice across all 5 Acts.

### Key Side Missions That Reinforce the Main Mystery (Rewrite Priorities)

- **`six_chests` (Act 5 — Cao's Paymaster):** Frame explicitly as the fallout of Cao's defeat in Yunjing + Zhao's hearing in Lingzhou. Cao's local Lingzhou paymaster tries to bolt downriver with **six chests of the original Lingzhou bribery ledgers and arrest lists** (naming every corrupt clerk and officer). Fourteen-hour clock starts when Tang reads the sailing notice outside Su Yin's teahouse.
- **`witnesses` (Act 4 — The Spare Register):** Explicitly connect back to Act 2's Bell Temple Hospice raid: the watch seized Qiao's register, and Novice An hid a spare copy with patients' home addresses. Burn the addresses (keeps Little Fish's sister safe at home) vs. hide the full register at the market tower (proves the officers' crimes at court, but forces families to relocate).
- **`receipts` (Act 4 — What a Sack Is Worth) & `seed_return` (Act 5 — Spring Planting):** Explicitly connect to Stone Ford's red-stitched seed sacks so posting the east-gate cart tally lets every robbed village claim its exact sacks once Zhao opens the granary!
- **`owens_letter` (Act 5 — For His Daughter):** Keep the deeply moving emotional core (charcoal rubbing of Owens's marker + letter sealed with red thread naming the family who buried him).
- **`measure` / `butts` / `string` (Acts 2–3 — Wu Qing's Arc):** Make Wu Qing's ballistic investigation crystal clear — she's tracing Tang's sniper bullet angles with knotted string, catches him reading the wind at the archery range, finds a spent 5.56 brass case on the hill, and forces Tang to answer the central moral question of a GTA-style vigilante story: *when you bring down corrupt powerful men, who looks after the ordinary people caught in the fallout?*
- **`short_iron`, `first_horse`, `haws`, `ledge`, `new_year` (Lan's Arc) & `strings`, `canal_walk`, `last_table` (Su Yin's Arc):** Already strong emotionally — polish any stiff phrasing while preserving every test-locked choice prefix!
- **`fen_tools`, `zhen_herbs`, `mei_debt`, `hua_pin`, `stamp`, `little_fish`, `third_spear`, `wolf_well`, `toll_post`, `ning_chest`, `tax_wagon`, `grain_ship`, `swallow_race`, `teachers_box`, `stage_lessons`, `stage_part`:** Tighten mission `why` blurbs so every side mission immediately tells the player *who needs help, what was taken from them, and why it matters*.

---

## Part 4: Character Voice & Copywriting Bible

### Screenwriting Rules (Non-Negotiable for Phase 2 Writers)

1. **Clarity Over Poetry — Always.** Never hide a plot fact behind a riddle or metaphor. If a ledger shows grain diverted to pay off a salt merchant, *say that*. Metaphor is for *emotion* (Zhou's red thread, Su Yin's extra cup, Owens's birthday cake), NEVER for hiding basic plot mechanics.
2. **Every Scene Answers Three Questions:**
   - What concrete fact did the player just learn?
   - Who gets hurt or saved because of it?
   - Where are we going next and why?
3. **Dry, Grounded, Human — Zero Lectures.** People talk about food, aching feet, missing wages, cold rooms, and family while carrying real grief or courage underneath. No villain monologues, no "chosen one" rhetoric, no archaic "thee/thou" melodrama.
4. **Cutscene Subtitle Economy (Speed & 60-Second Budget).**
   - Aim for **1–2 crisp sentences per subtitle line (40–95 characters)**.
   - Remember `game/cinema.gd`: each line stays on screen for `1.3 + length * 0.056` seconds, and `tests/game_endings.gd` FAILS any ending/border/capital cutscene over **60.0 seconds total**! Keep every cutscene tight, punchy, and well under 45 seconds.
   - Exception: Opening trio `storm` + `found` + `wake` MUST stay `> 75.0s` combined and `>= 18` spoken lines (`tests/game_guide.gd` L55).
5. **Readable Dialogue Choices.** Every player choice (`choices[].say`) must tell the player *what Tang is actually going to say or do* — no cryptic one-word guesses. **ALWAYS check the Test-Locked Prefixes table below before editing any choice label!**
6. **Consistent Numbers & Terms Everywhere:**
   - South Ward levy: **1,100 bushels collected**, **110 bushels on official palace receipt**, **40 bushels every ten days** to **8 south road patrolmen**, remainder pledged against Shen's **400 strings of cash** debt to Jin Luo (first loan: **60 strings** for his father's funeral).
   - Jin Luo's salt: **1 part lime in 5** (**40 sacks in, 50 sacks out**); price **9–11 coins** under monopoly, drops to **6 coins** clean after Jin falls.
   - Qiao's hospice: **22 beds**, **11 healthy border deserters** (beds 12–22), **Vega in bed 11 ("Sister Eleven")**, sick little girl (carter's daughter) in **bed 6**, **Qiao is 6th on the arrest list** of **9 names**, **60-hour clock**.
   - Border army (Last Well): **2,000 soldiers**, unpaid since the **7th month**, **9 unanswered letters** from Wu, **11 captains** signed Meng's petition (Meng locked up **5 weeks**), **3 stolen pay caravans** before Roshan's **4th** (carrying **6 months of pay**).
   - Yunjing / Cao: **11 years** as Grand Steward under two emperors, **400 silver a month** from the Merchant Guild to hold rice at **9 coins** (normal price: **3 coins**), Cao's house guards (**18 men** under Captain Rong) unpaid since autumn (bribe: **8 coins**).
   - Lingzhou Winter Palace Granary: **9,100 bushels of millet**, **3,040 bushels of wheat**, enough to feed the city through **May**, stamped with **Zhou's three red stitches**, reported by Cao as **"Stores empty."**
   - Radio / Storm: **19 minutes** elapsed for Dolan; **three clicks** signal; Owens's daughter turned **four on Tuesday**.
   - **NEVER use the phrase "the six"** in any player-facing text.

### Voice Profiles for Key Cast

- **Eli Tang:** Economical, observant, tactical, quietly dry humor. Listens more than he talks. Carries guilt over Owens without wallowing; shows care by fixing latches, bringing food, and standing watch.
- **Tian Lan (26):** Direct, practical, fiercely protective of her parents, sharp wit masking grief for her late husband and conscripted brother. Never coy — says what she wants plainly.
- **Old Tian & Auntie Zhou:** Stoic farm warmth. Tian speaks in short, dry observations about work, hats, and mud; Zhou measures love in hot bowls, warm brick beds, and keeping people alive.
- **Su Yin (34):** Lingzhou's sharpest listener. Warm, wry, unflappable, reads rooms and handwriting like an intelligence officer — quietly lonely after closing time.
- **Wu Qing (28):** Empirical, precise, unsentimental, dryly funny. Thinks in angles, wind, and accountability; deeply respects competence and hates sloppy excuses.
- **Vega ("Doc" / Sister Eleven):** Brisk, grounded trauma medic. Uses clinical focus to hold grief at bay; chose to stay because the people in her ward need her *now*.
- **Pike:** Nervous, self-deprecating engineer with a guilty conscience. Rambling when stressed, loyal to the bone once forgiven, hides shame behind fixing things.
- **Ma Kuan:** Savvy, jovial caravan trader who loves a bargain, remembers favours, and respects anyone who surprises the guilds.
- **Shen Wei:** Exhausted, cornered bureaucrat. Knows he's compromised, defends the one decent thing he did (paying the road patrol), practical enough to deal when cornered.
- **Abbess Qiao:** Tired, unsentimental caretaker hardened by impossible choices. Not a saint — compromised her own conscience to keep 200 people fed, hates herself for it.
- **Jin Luo:** Smooth, icy, transactional. Justifies cruelty as survival ("My father sold clean salt; we had to borrow to bury him"). Respects leverage, nothing else.
- **General Wu:** Weary frontier commander who remembers every lost company by name. Rigid honor, fierce love for his soldiers, devastated when he learns Pei tricked him into marching on their own families.
- **Sergeant Hu:** Gruff, affectionate cavalry veteran. Judges people by how they treat horses; dry, blunt loyalty to Wu.
- **Roshan (31):** Poised, worldly caravan leader who bargains in five languages, counts her drivers before her cargo, and carries quiet steel.
- **Nara (28):** Terse, alert steppe scout. Speaks in distances, hoofprints, and weather; wary of city talk, fiercely loyal once earned.
- **Yan (26):** Fast, cheeky, street-smart roof runner. Proud of her speed, hides real fear for her brother behind banter.
- **Wen (29):** Careful, self-deprecating archive copyist with an eagle eye for handwriting and truth. Deeply devoted to Lin Yue; learning to claim her own voice.
- **Sai Feng (35):** Commanding, sharp-tongued opera veteran. Sees straight through masks and bad acting; theatrical without ever being fake.
- **Lin Yue:** Dry, cool-headed Grand Censor with quiet moral defiance. Burns petty denunciations to stay warm and protect ordinary people; accepts danger with calm poise.
- **Grand Steward Cao:** Cultured, chilly, former stage actor who treats statecraft as lethal arithmetic and theater. Justifies famine as "keeping the city quiet." Vain about his handwriting and his old stage skill.
- **Emperor Zhao:** Soft-spoken, sleepless, haunted prisoner of his own palace. Not a cartoon tyrant — a frightened man insulated by flatterers who finally wakes up if shown the unvarnished truth.

---

### Mandatory Test Compatibility Constraints (DO NOT BREAK!)

Phase 2 writers **MUST** verify every single rule below before finishing. Breaking any one will fail `tests/check.sh`:

#### 1. Structural & Length Invariants
- **NEVER alter** any JSON key names or scripting tokens (`id`, `act`, `land`, `when`, `done`, `any`, `on`, `then`, `do`, `gives`, `mark`, `open`, `use[].place/off/reach/pose/seconds/do`, `cast` keys, `ends`, `next`, `only`, `nodes` keys, `to`, `fates` keys, `death` non-`note` commands, `knockout`, `group`).
- **`missions.json`:** Every mission `why` MUST be **`>= 30` characters** (`tests/game_guide.gd` L110). Keep `[evidence]` verbatim in `taken_back` (`tests/game_fight.gd` L624). Keep `acts[0].name == "Act One"` and `acts[0].boss.ends[2].head` containing `"beaten"` (`tests/game_acts.gd` L143). Keep `barrow` `then` note containing `"9 coins"` (`tests/game_endings.gd` L57). Keep `thunder_master` step `wet` `use[0].label` containing `"water"` (`tests/game_act4.gd` L315). Keep horse name `"Cloud"` in `first_horse` (`tests/game_riding.gd` L762).
- **`options.json`:** `jin` → `kill` → step 2 `text` MUST stay EXACTLY `"Shoot Jin Luo."` (`tests/game_street.gd` L366).
- **`scenes.json`:** `levy.leaves` MUST begin with `"They leave with the grain in"` (`tests/game_acts.gd` L77, `tests/game_campaign.gd` L364). `ku` actor `title` MUST begin with `"Sergeant Ku"` (`tests/game_campaign.gd` L650).
- **`papers.json`:** `clan_letters.title` MUST begin with `"Four letters"` (`tests/game_breakin.gd` L192). `cao_ledger.title` MUST contain lowercase `"ledger"` (`tests/game_act4.gd` L240).
- **`court.json`:** Every noble MUST start with 1 `lines` entry having `"when": []` (`tests/game_story.gd` L72). Every fate of every noble MUST have non-empty `note` AND `city` (`tests/game_story.gd` L151). Never change noble/folk `name` fields (`Shen Wei`, `Ma Kuan`, `Mei`, etc.).
- **`confidences.json`:** Every one of the 26 people MUST have **exactly 4** `[npc, tang]` pairs (`tests/game_revision.gd` L309).
- **`goods.json`:** Every item/clothes `line` MUST have `length() > 10` (`tests/game_guide.gd` L264). Keep names `"Medicine"`, `"Servant's clothes"`, `"Sword"` (`tests/game_guide.gd` L263, `tests/game_street.gd` L169).
- **`lessons.json` & `missions.json` `{action}` tokens:** Only use valid `Controls.ACTIONS` names inside `{...}` (`tests/game_guide.gd` L71–78). Never put curly braces around anything else!
- **Cutscene timings & cast:**
  - `storm` + `found` + `wake` combined MUST be `> 75.0s` and `>= 18` spoken lines (`tests/game_guide.gd` L55).
  - EVERY cutscene in `endings.json`, `places/border/story/cutscenes.json`, and `places/capital/story/cutscenes.json` MUST have total duration `<= 60.0s` (`tests/game_endings.gd` L95), calculated as `sum(max(shot.time, 0.5 + sum(1.3 + len(line) * 0.056)))`.
  - Every speaker tag in `says` MUST exist in that scene's `cast` (`tests/game_endings.gd` L82).

#### 2. Exact Choice Prefix Table (Tested via `begins_with` / `contains`)

Phase 2 writers may expand or polish text *after* these required prefixes, or keep them exact, so every automated playthrough script clicks the right choice:

| File | Talk / Node | Required Substring / Prefix | Test Reference |
| --- | --- | --- | --- |
| `game/story/talks.json` | `board.board` | contains `"ledger"` | `game_story.gd:82` |
| `game/story/talks.json` | `su.first` | begins with `"Both"` | `game_campaign.gd:432` |
| `game/story/talks.json` | `su.tea` | begins with `"I'm looking"` | `game_campaign.gd:432` |
| `game/story/talks.json` | `su.who` | begins with `"Someone who's tired"` | `game_campaign.gd:432` |
| `game/story/talks.json` | `su.hand` | begins with `"The orders"` | `game_campaign.gd:472` |
| `game/story/talks.json` | `su.seal` | begins with `"How do I get"` | `game_campaign.gd:472` |
| `game/story/talks.json` | `yun.ship` | begins with `"Would he"` | `game_campaign.gd:473` |
| `game/story/talks.json` | `yun.take` | begins with `"Thank you"` | `game_campaign.gd:473` |
| `game/story/talks.json` | `vega.first` | begins with `"Hey, Doc"` | `game_campaign.gd:448` |
| `game/story/talks.json` | `qiao.qiao` | begins with `"Your name"` | `game_campaign.gd:450` |
| `game/story/talks.json` | `qiao.listed` | begins with `"There is a boat"` | `game_campaign.gd:450` |
| `game/story/talks.json` | `wu.wu` | begins with `"Your nine letters"` | `game_campaign.gd:471` |
| `game/story/talks.json` | `wu.letters` | begins with `"Read his orders"` | `game_campaign.gd:471` |
| `game/story/talks.json` | `wu.order` | begins with `"Your captains"` | `game_campaign.gd:471` |
| `game/story/talks.json` | `wu.petition` | begins with `"Take the army home"` | `game_campaign.gd:471` |
| `game/story/talks.json` | `zhao.zhao` & `zhao.held` | begins with `"Your granary"` | `game_campaign.gd:512` |
| `game/story/talks.json` | `zhao.granary` | begins with `"All of them"` | `game_campaign.gd:512` |
| `game/story/talks.json` | `pike.first/case/cao/settle` | begins with `"Owens is dead"` | `game_campaign.gd:495`, `game_act4.gd:310` |
| `game/story/talks.json` | `pike.owens` (tag choice) | begins with `"Give him Owens"` | `game_campaign.gd:495`, `game_act4.gd:310` |
| `game/story/talks.json` | `pike.yes` | begins with `"Yes. Go"` | `game_campaign.gd:495`, `game_act4.gd:310` |
| `game/story/talks.json` | `lan.haws` | begins with `"There's sugar"` | `game_campaign.gd:626` |
| `game/story/talks.json` | `lan.ledge` | begins with `"Your father's arm"` | `game_campaign.gd:634` |
| `game/story/talks.json` | `lan.arm` | begins with `"Sit closer"` | `game_campaign.gd:634` |
| `game/story/talks.json` | `lan.love_ask` | begins with `"Kiss her"` | `game_campaign.gd:638` |
| `game/story/talks.json` | `mei.first` | begins with `"Can you fix it?"` | `game_regard.gd:91` |
| `game/story/talks.json` | `purser.boat` | keep `"to": "go"` on release deal | `game_revision.gd:289` |
| `game/story/regards.json` | `yun.boat[0][0]` | begins with `"Take me to the teahouse"` | `game_regard.gd:153` |
| `game/story/regards.json` | `mei.perk.say` | begins with `"Can you change"` | `game_regard.gd:157` |
| `places/border/story/talks.json` | `hu.duel` & `hu.again` | begins with `"Teach me"` | `game_act3.gd:328` |
| `places/border/story/talks.json` | `hu.list` | begin with `"Tiger"` and `"Iron"` | `game_act3.gd:328` |
| `places/capital/story/talks.json` | `bai.list` & `bai.wrong` | begins with `"Then I was never"` | `game_campaign.gd:474`, `game_act4.gd:107` |
| `places/capital/story/talks.json` | `bai.never` | begins with `"Thank you"` | `game_campaign.gd:474`, `game_act4.gd:107` |
| `places/capital/story/talks.json` | `ferryman.bed` | begins with `"That's it"` | `game_campaign.gd:475`, `game_act4.gd:107` |
| `places/capital/story/talks.json` | `ferryman.flag` (choice 2) | begins with `"Thank you"` | `game_campaign.gd:475`, `game_act4.gd:107` |
| `places/capital/story/talks.json` | `ferryman.ship` | begins with `"That's Pike"` | `game_campaign.gd:494` |
| `places/capital/story/talks.json` | `ferryman.pike` | begins with `"Thank you"` | `game_campaign.gd:494` |
| `places/capital/story/talks.json` | `yan_caught.caught/well` | begins with `"Whose"` | `game_campaign.gd:483`, `game_act4.gd:171` |
| `places/capital/story/talks.json` | `yan_caught.whose` | begins with `"I'm here"` | `game_campaign.gd:483`, `game_act4.gd:171` |
| `places/capital/story/talks.json` | `yan_caught.give` | begins with `"It isn't"` | `game_campaign.gd:483`, `game_act4.gd:171` |
| `places/capital/story/talks.json` | `yan_caught.rain` | begins with `"Read the"` | `game_campaign.gd:483`, `game_act4.gd:171` |
| `places/capital/story/talks.json` | `yan_race.won` / `lost` | begin with `"You let"` / `"Next time"` | `game_act4.gd:205` |
| `places/capital/story/talks.json` | `yan_race.let` / `next` | begin with `"I will"` | `game_act4.gd:205` |
| `places/capital/story/talks.json` | `qi.asked` / `hear` / `won` | `"I want to know"` / `"I'll talk"` / `"Thank you"` | `game_campaign.gd:486-488` |
| `places/capital/story/talks.json` | `ping.asked` / `read` / `home` | `"I'll read"` / `"\""` (both) / `"Thank you"` | `game_campaign.gd:489` |
| `places/capital/story/talks.json` | `wen.asked` / `who` / `where` / `won` | `"Who is"` / `"Where is"` / `"I'll get"` / `"Thank you"` | `game_campaign.gd:491-493` |
| `places/capital/story/talks.json` | `lin.lin` & `lin.why` | begins with `"There is an order"` | `game_campaign.gd:455` |
| `places/capital/story/talks.json` | `lin.order` | begins with `"Yes. There is a ship"` | `game_campaign.gd:455` |
| `places/capital/story/talks.json` | `feng.first` / `gallery` / `robe` | `"I want"` / `"They pay"` / `"Thank you"` | `game_campaign.gd:500` |
| `places/capital/story/talks.json` | `feng.told` / `what` | `"What happened"` / `"I'll remember"` | `game_campaign.gd:506` |
| `places/capital/story/talks.json` | `feng.stage/part/again` & `list` | `"Teach me"`, `"Hip"`, `"Dragon"`, `"Two Swords"` | `game_act4.gd:465` |
| `places/capital/story/talks.json` | `rong.pay` / `much` / `gate` | `"How much"` / `"Here are"` / `"Go and"` | `game_campaign.gd:512` |
| `places/capital/story/talks.json` | `cao.house/little/book/gate/yes` | `"8 coins"` / `"What the guild"` / `"Now you'll"` / `"Then your"` / `"Take him"` | `game_campaign.gd:514`, `game_act4.gd:448` |

---

## Part 5: Phase 2 Parallel Rewrite Split (Disjoint File Ownership)

Split Phase 2 across **3 Neon Writers** with **zero overlapping files** so all three can work simultaneously and merge cleanly. Every writer must read this bible first, follow the Canon Facts & Voice Profiles in Parts 1–4, validate JSON syntax (`python3 -m json.tool`), and preserve 100% of the Test Compatibility Constraints above.

### Work Package A — Core Plot Spine, Evidence, Dossiers & Acts 1/2/5 Cinematics
**Owned Files (9 files):**
- `game/story/missions.json`
- `game/story/options.json`
- `game/story/court.json`
- `game/story/papers.json`
- `game/story/tales.json`
- `game/story/cutscenes.json`
- `game/story/endings.json`
- `game/story/epilogue.json`
- `game/story/scenes.json`

**Key Deliverables for Writer A:**
1. Rewrite all 29 main + 41 side mission `why` blurbs and step `text`/`help` in `missions.json` so every single objective clearly states **what was uncovered, what's at stake emotionally, and why the next step matters** (keeping `why.length() >= 30`, valid `{action}` tokens, and all exact test strings).
2. Overhaul `papers.json` and `court.json` (`lines`, `ways`, `fates`) to eliminate EVERY riddle: fix `second_ledger` (explain cart-wheel road patrol + Jin Luo Exchange debt + Stone Ford red stitches), fix `cao_ledger` (name Emperor Zhao's vermilion approval mark), fix `jin.fates.dead.city` (remove `"the six"`), and make every dossier read like a razor-sharp detective's caseboard.
3. Rewrite `cutscenes.json`, `endings.json`, and `tales.json` to:
   - Anchor all 4 squadmates clearly in `storm`.
   - Repair the Act 2 chain (`end_magistrate_*` bridges directly to Jin's debt + the slashed porter's Vega knot; `reunion` links Pike to the palace; `end_names_*` links Jin to Shen + Qiao + bed six; `end_only_door_beds/receipt` ties the carter's receipt back to Stone Ford's stolen grain; `end_act_2` clarifies Cao is visiting Lingzhou's Winter Palace with Pike before ordering Wu's blockade; `end_border_road` lands the "palace guards hijacked the grain" twist cleanly).
   - Frame `six_chests` (`boat`, `cao_walks`, `end_cargo_*`) clearly as Cao's Lingzhou paymaster fleeing after Cao's downfall in Yunjing and Zhao's hearing.
   - Keep `storm` + `found` + `wake` `> 75.0s` / `>= 18` lines, and EVERY ending cutscene `<= 60.0s`.
4. Polish `options.json`, `scenes.json` (in-world stage dialogue), and `epilogue.json` for vivid clarity and emotional payoff.

### Work Package B — Lingzhou & Stone Ford Dialogue, Street World & Relationships
**Owned Files (12 files):**
- `game/story/talks.json`
- `game/story/gossip.json`
- `game/story/banter.json`
- `game/story/remarks.json`
- `game/story/questions.json`
- `game/story/encounters.json`
- `game/story/calls.json`
- `game/story/confidences.json`
- `game/story/regards.json`
- `game/story/folk.json`
- `game/story/lessons.json`
- `game/story/moves.json`

**Key Deliverables for Writer B:**
1. Overhaul `game/story/talks.json`:
   - Fix `trader.six` (accurate geography — Winter Palace in Lingzhou, Cao in Yunjing, Wu at Last Well).
   - Fix `pike.owens` (`"Give him Owens's tag. \"He didn't make it, Pike. You still can.\""`).
   - Fix `an.abbess` (explicitly reference Qiao's unsent confession letter so `paper abbess_letter` makes sense).
   - Fix `su.news` (Cao in Yunjing, not Lingzhou) and `lan.far` (Cao's local paymaster's escape boat).
   - Clarify `su.wheel` (road patrol + Jin Luo's debt), `qing.first` (bullet-hole trajectory), `zhao` (Cao sending false empty inventories from Yunjing), and replace every cryptic 1–2 word choice label while preserving **100% of exact test prefixes** from Part 4.
2. Fix `game/story/gossip.json` bugs:
   - Fix `bed_counters` (palace clerk left the arrest list in the archive library, NOT Qiao; emphasize taking Vega to the Thunder Master).
   - Fix `p_powder` (past tense — before Pike burned the kitchen and was shipped to Yunjing — so it agrees with `kitchen_tray`).
   - Tighten ambient gossip so street rumors actively reinforce the conspiracy clues (Winter Court in Lingzhou, Cao in Yunjing, Jin's lime salt, unpaid border army).
3. Polish `banter.json`, `remarks.json`, `questions.json`, `encounters.json`, `calls.json`, `confidences.json` (strictly keeping **4 pairs per character** for all 26 characters!), `regards.json`, `folk.json` (death notes only), `lessons.json` (valid `{action}` tokens only!), and `moves.json`.

### Work Package C — Act 3 (Last Well / Border) & Act 4 (Yunjing / Capital) Scripts
**Owned Files (8 files):**
- `places/border/story/talks.json`
- `places/border/story/cutscenes.json`
- `places/border/story/gossip.json`
- `places/border/story/folk.json`
- `places/capital/story/talks.json`
- `places/capital/story/cutscenes.json`
- `places/capital/story/gossip.json`
- `places/capital/story/folk.json`

**Key Deliverables for Writer C:**
1. **Act 3 (`places/border/story/*`):**
   - Sharpen `end_last_well` (crystal-clear contradiction: grain carts turned back, yet 3 silver pay caravans arrived and vanished inside Last Well).
   - Sharpen `end_pay_caravan`, `end_held_letters`, `end_the_cells`, and `end_act_3` / `end_act_3_broken` so every step builds one tight chain: Pei stole the pay & hid Wu's 9 letters under unsigned palace-sealed orders to trick Wu into sacking Lingzhou → take Pei's orders to Su Yin in Lingzhou to identify the handwriting.
   - Polish `talks.json` and `gossip.json` for natural, crisp frontier voices (preserving `hu` prefixes `"Teach me"`, `"Tiger"`, `"Iron"`).
2. **Act 4 (`places/capital/story/*`):**
   - **Full prose de-stiffening pass** across ALL of `places/capital/story/talks.json`, `cutscenes.json`, and `gossip.json` — make Yan, Blind Qi, Ping, Wen, Lin Yue, Sai Feng, Captain Rong, Ferryman Lu, Bai Ruo, and Grand Steward Cao sound vivid, sharp, and natural instead of over-literal.
   - **Fix the Act 4 → Act 5 Seam:**
     - In `bai.cao`, explicitly establish that **Emperor Zhao winters south in Lingzhou's Jade Palace** while **Cao rules Yunjing from the Secretariat** and sends orders south for Zhao's red approval mark.
     - In `end_steward_taken`, change `"Rice, nine thousand one hundred bushels"` → `"Millet, nine thousand one hundred bushels"` to match `granary_count`.
     - In `cao.yes`, `end_reader_warned`, and `end_act_4` / `end_act_4_wen` / `end_act_4_alone`, eliminate the vague *"It is not his"* riddle — clearly name **Emperor Zhao's vermilion approval mark** on every famine order!
     - In `end_act_4_gate`, land the return to Lingzhou with dramatic purpose: *"The Jade Palace in Lingzhou. Cao drafted every order here and sent it south — and Zhao put his red mark on every page behind those walls. Time to go back and ask him if he ever read one."*
   - Preserve **100% of exact test prefixes** from Part 4 and keep every cutscene `<= 60.0s`!

### Post-Merge Verification Checklist (After Phase 2 Writers Finish)
1. Validate every modified JSON parses cleanly (`python3 -m json.tool`).
2. Grep all `game/story/*.json` and `places/*/story/*.json` for `"the six"` (case-insensitive) — must return **zero** hits.
3. Run the full story & campaign test suite:
   ```sh
   sh tests/check.sh campaign acts act3 act4 endings story regard guide saves places revision
   ```
