# Voice Sheet — Story Cutscenes, Act Openings & Act Closes

This sheet lists every spoken line for the campaign's staged scenes—covering the 12 core dramatic scenes, all four Act II–V openings (`city`, `arrive_border`, `arrive_capital`, `arrive_winter`), and the Act I–IV closes plus their choice-dependent alternate versions. (The opening scenes `storm`, `found`, `wake` and the Act V radio finale `last_carrier`, `five_seconds`, `end_weather_home`, `end_weather_stay` are already recorded and live in [OPENING_VOICE_SHEET.md](OPENING_VOICE_SHEET.md).)

## Recording & Installation Workflow

- **Priority order:** Record all **`Usual Route`** lines first; record **`Other Version`** lines second. Where an alternate version shares the exact same speaker and words as the usual route, the JSON reuses the exact same `ID` (marked *(reused)* below) so no line is recorded twice.
- **File naming & specs:** Same as the opening—one dry mono file per unique `ID` (`<id>.wav`, `<id>.mp3`, or `<id>.m4a`), 44.1 kHz or 48 kHz, clean room, ~0.1–0.2 s room tone before and after, no hard clipping on shouts.
- **Target lengths** are reading-time estimates (`lead + 1.3 + 0.056 * chars`). Final shot timings are cut to the recorded performance once installed via `tools/install_opening_voices.py`.

## Cast Guide

### Returning Cast (Keep Exact Same Voices as Opening & Act V)

| Tag | Character | Age | Accent / Voice | Character Note |
|---|---|---|---|---|
| `me` | Sgt. Eli Tang | Early 30s | General American (Chinese-American, grew up hearing Chinese at home) | Calm, observant, dry; rarely wastes words. Starts guarded and trying to stay out of a strange century's fight; steadily takes on the weight of the people who saved him. |
| `vega` | Cpl. Maya Vega | Late 20s / early 30s | American (El Paso / Southwest) | Squad medic; sharp, understated warmth, quick under pressure. Forty-one days alone in Lingzhou made her fiercely protective of her ward. |
| `pike` | Spc. R. Pike | Late 20s | American (working-class / slightly raspy) | Demolitions; dry humour, restless hands. Forty days chained on a powder boat left guilt under the jokes, and deep loyalty to Eli and Vega. |
| `lan` | Tian Lan | 26 | Natural English (slight warmth, rural northern poise — never caricatured) | Practical, stubborn, tender underneath; misses her brother at the northern wall. |
| `tian` | Old Tian | 72 (voice) | Weathered, grounded English (low, plainspoken farmer's cadence) | Cautious, tired back, deeply protective of his wife and daughter; dry humour when the pressure lifts. |
| `zhou` | Auntie Zhou | 70 (voice) | Warm, brisk, no-nonsense English | Runs the hearth; heals first, asks questions second, tart motherly humour. |

### New Cast

| Tag | Character | Age | Accent / Voice | Temper & Character Note |
|---|---|---|---|---|
| `wu` | General Wu | 56 | Deep, resonant, gravelled northern poise (measured baritone) | Twenty-six years on the desert frontier. Proud, blunt, honourable—even in defeat or public apology his spine never bends. |
| `roshan` | Roshan | 31 | Warm, crisp, worldly English (slight western Silk Road cadence — subtle, never caricatured) | Sharp caravan leader; practical, dry humour, reads roads and people fast, zero patience for fools or thieves. |
| `wen` | Wen | 29 | Clear, quiet, precise English (slight scholar's clip) | Archive copyist in Yunjing; observant, controlled, quietly brave—knows every official hand in the empire by sight. |
| `yan` | Yan | 26 | Quick, bright, street-smart English (light, athletic pace) | Rooftop messenger in Yunjing; restless, sharp-tongued, fast to spot hypocrisy. |
| `clerk` | Palace Clerk (`end_act_2*`) | Late 40s | Smooth, dry, clipped English (cool, bureaucratic) | High-ranking palace secretary in a shadowed hall; unruffled, quietly ruthless, treats ruined cities like ledger errors. |
| `rider` | Dispatch Rider (`end_act_2*`) | Mid 20s | Crisp, taut, deferential English | Fast courier who doesn't ask twice; all business, eager to clear the gate before dark. |
| `m` | Camp Captain (`end_nine_letters_*`) | Late 30s | Firm, gravelly soldier's baritone | Senior border officer; steady under pressure, fiercely loyal to his men, ready to step up if Wu falls. |
| `s3` | Old Border Soldier (`end_nine_letters_*`) | Early 50s | Raspy, weathered, blunt | Veteran of too many unpaid winters; bitter, plainspoken, speaks up to a general when nobody else will. |
| `s2` | Young Border Soldier (`end_nine_letters_*`) | Early 20s | Lighter, earnest, quick | Homesick kid from Lingzhou; quick to hope when he hears they're going home paid. |
| `s1` | Border Soldier (`end_nine_letters_dead`) | Mid 30s | Tight, strained tenor | Rattled ranker shouting news of Wu's death over the camp drums. |
| `cao` | Captain of the Palace Guard (`court_falls`) | Mid 40s | Hard, commanding bark (iron baritone) | Battle-hardened palace guard captain (not Grand Steward Cao); snaps instant martial order onto panic. |
| `g` / `h` | Two Palace Guards (`court_falls`) | Late 20s / mid 30s | Urgent, breathless (`g`: younger, rattled; `h`: rougher, tense) | Guards sprinting up to the gate captain as Emperor Zhao dies and clan soldiers mass on the avenue. |
| `o` | Old Man at the Empty Gate (`end_act_4_gate`) | 71 | Thin, gently quavering, clear elder voice | Seventy-one years in Yunjing; hushed awe stepping up to a palace gate he never dreamed would open. |
| `w` | Woman with a Basket (`end_act_4_gate`) | Early 40s | Plain, earnest, tired townswoman | Hungry citizen hoping the Emperor will finally face the city now that Cao is gone. |
| `g` | Palace Guard at the Empty Gate (`end_act_4_gate`) | Mid 30s | Flat, weary, matter-of-fact | Left guarding an empty shell of a palace since autumn; zero pomp left in him. |
| `g` / `w` | East Gate Guard & Village Woman (`city`) | Mid 30s / late 30s | Guard: bored, rough barracks swagger; Woman: frayed, indignant rural mother | Conflict at Lingzhou's checkpoint—petty extortion met with exhausted fury. |
| `c` / `s` / `p` | Cart Driver, Border Soldier & Pei's Clerk (`arrive_border`) | Late 40s / late 20s / late 30s | Driver: dry, calm frontier rasp; Soldier: hollow, bitter anger; Clerk: sharp, smug palace voice | Three sides of Last Well's standoff right at the caravan yard. |
| `c` / `k` / `g` | Captain Lu, Harbour Clerk & Cao's Guard (`arrive_capital`) | 55 / late 30s / mid 30s | Lu: gravelly, warm, sly river-captain; Clerk: nasal, rehearsed arrogance; Guard: cold, flat threat | Yunjing's harbour shake-down and Lu's streetwise warning. |
| `w` / `g` | Lingzhou Townswoman & Palace Guard (`arrive_winter*`) | Late 30s / mid 30s | Woman: raw, desperate mother; Guard: curt, indifferent spearman | Hungry Lingzhou facing locked winter grain stores at the ferry landing. |
| `w` / `v` | Fen & Village Elder (`end_thunder_*` alternates) | 30 / 65+ | Fen: brisk, vivid village potter; Elder: dry, weathered Stone Ford neighbour | Stone Ford neighbours reacting to the aftermath of Captain Kou's raid. |

---

## Act I — Stone Ford

### `no_tracks` — Story beat (Mission: *Cloud*) (Usual Route · 13 shots, 11 lines, ~66.6 s)

Eli and Lan stand in the frosted rice field where she found him. No tracks, no road—just the morning footprints from hauling him in. First time Eli tells Lan he came from a thousand years away.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 001 | `tracks_rain` | `me` (Eli) | Did it rain after you found me? | 3.4 s | Usual Route | Early 30s, General American, quiet and clinical, checking a hunch. To Lan, kneeling/standing in the rice field where she found him. Conversational outdoor level. |
| 002 | `tracks_prints` | `lan` (Lan) | Nine days without a drop. Those prints are mine, from the morning we hauled you in. | 6.3 s | Usual Route | 26, natural northern English, practical, pointing down at the dry earth. To Eli, right after his question about rain. Conversational outdoor level. |
| 003 | `tracks_tires` | `me` (Eli) | Six tons of truck. Not a single tire mark. | 4.0 s | Usual Route | Early 30s, General American, flat disbelief, half to himself. Looking over the unbroken stalks after hearing it hasn't rained. Low-medium volume. |
| 004 | `tracks_air` | `lan` (Lan) | I saw you fall, Eli. Just you. Sitting down in the air. | 4.7 s | Usual Route | 26, hushed and haunted, lowering her voice as the memory hits her again. To Eli, after he mentions the missing truck tracks. Soft outdoor voice. |
| 005 | `tracks_highway` | `me` (Eli) | Two days ago I was on a desert highway. Now I’m in a rice field, a thousand years from home. | 6.8 s | Usual Route | Early 30s, General American, steady on the surface, hollow underneath. After a silent look around the empty rice field. To Lan, quiet conversational level. |
| 006 | `tracks_knock` | `lan` (Lan) | A thousand years? People fall off horses, Eli. Out of trees. You took a hard knock to the head. | 7.0 s | Usual Route | 26, dry, skeptical, trying to bring a strange man back to earth. To Eli, right after 'a thousand years'. Medium volume, faint wry edge. |
| 007 | `tracks_dirt` | `me` (Eli) | I know how it sounds. Look at the dirt. No road, no truck. You saw me drop out of thin air. | 6.8 s | Usual Route | Early 30s, General American, earnest, not arguing—just laying out the impossible facts. To Lan, gesturing at the empty dirt. Medium-quiet. |
| 008 | `tracks_shook` | `lan` (Lan) | My hands shook till supper after I saw you fall. | 4.3 s | Usual Route | 26, guarded armour dropping—quiet honesty, a little vulnerable. To Eli, after he reminds her what she saw. Soft outdoor voice. |
| 009 | `tracks_grace` | `lan` (Lan) | If you can’t get back, who’s going to tell Grace about her father? | 5.7 s | Usual Route | 26, after a beat of silence; gentle, piercing, looking straight at him. To Eli, thinking of Danny's four-year-old daughter. Quiet. |
| 010 | `tracks_promise` | `me` (Eli) | I will. Whatever threw me here, I’m going to find it. | 4.6 s | Usual Route | Early 30s, General American, plain, rock-solid resolve. To Lan, answering her question about Grace without hesitation. Quiet, firm. |
| 011 | `tracks_cloud` | `lan` (Lan) | Then we’d better find your friends first. Come on. Walk out a few paces and call Cloud. | 6.5 s | Usual Route | 26, brisk and warm again, shaking off the chill and turning back toward the horse. To Eli, moving off a few steps. Conversational outdoor level. |

### `four_places` — Story beat (Mission: *A Fourth Bowl*) (Usual Route · 15 shots, 13 lines, ~68.9 s)

Evening supper at the Tian table. Warm family banter turning quiet when Eli remembers his mother—and then Eli's refusal of the call: raise his squad on the ridge and stay out of their fight.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 012 | `table_bowl` | `zhou` (Auntie Zhou) | Put the bowl back, Eli. | 2.9 s | Usual Route | 70, warm, brisk, no-nonsense motherly command. To Eli across the supper table as he tries to push his rice bowl back. Indoor conversational volume. |
| 013 | `table_buns` | `me` (Eli) | I had two of those buns on the road. You can split mine. | 4.8 s | Usual Route | Early 30s, General American, polite, gently deflecting—trying not to take their food. To Auntie Zhou at the table. Quiet indoor level. |
| 014 | `table_grit` | `zhou` (Auntie Zhou) | I spent the afternoon picking grit out of that rice. Eat it while it’s hot. | 5.8 s | Usual Route | 70, tart, affectionate firmness, mildly affronted on behalf of her cooking. To Eli. Indoor conversational volume. |
| 015 | `table_once` | `tian` (Old Tian) | I tried to send a bowl back once. | 3.5 s | Usual Route | 72, dry, weathered deadpan, glancing sidelong at Eli from across the table. Warning a younger man. Low indoor voice. |
| 016 | `table_seventeen` | `lan` (Lan) | He was seventeen. She still brings it up. | 4.0 s | Usual Route | 26, quick, teasing smile in the voice, sharing a family joke. To Eli, gesturing toward her father. Light indoor conversational volume. |
| 017 | `table_chair` | `me` (Eli) | My mother used to put the pot on a chair. The table was too small. | 5.3 s | Usual Route | Early 30s, General American, warm, unguarded memory slipping out. To the table, softening after Lan's joke. Quiet indoor level. |
| 018 | `table_many` | `zhou` (Auntie Zhou) | How many of you? | 2.5 s | Usual Route | 70, gentle curiosity, leaning in slightly. To Eli, right after he mentions his mother. Soft indoor voice. |
| 019 | `table_two` | `me` (Eli) | Just the two of us. She’d bring all her school papers home. | 5.3 s | Usual Route | Early 30s, General American, quiet, fond, lingering on a small memory of home. To Auntie Zhou. Low volume. |
| 020 | `table_shirt` | `zhou` (Auntie Zhou) | Lan, find him a dry shirt for the morning. | 4.0 s | Usual Route | 70, after a silent beat of taking that in; practical tenderness disguised as an errand. To Lan across the table. Conversational indoor volume. |
| 021 | `table_mountain` | `me` (Eli) | I should be on the mountain by morning. I need to get my radio working. | 5.6 s | Usual Route | Early 30s, General American, matter-of-fact, pulling back to duty. To the family, answering Zhou's mention of morning. Quiet conversational level. |
| 022 | `table_fourth` | `tian` (Old Tian) | If Kou’s men come back up the lane before you leave, stay inside. They don’t need to know you’re here. | 7.9 s | Usual Route | 72, low, protective caution—thinking of Captain Kou's men. To Eli, eyes steady on him. Quiet indoor level. |
| 023 | `table_plan` | `me` (Eli) | That’s the plan. This isn’t my fight. I’ll call my team from the ridge and get out of your way. | 7.2 s | Usual Route | Early 30s, General American, clipped, rehearsing his own rule to stay detached. To Old Tian, trying to convince himself too. Low-medium volume. |
| 024 | `table_dry` | `zhou` (Auntie Zhou) | You can go looking for your friends in a dry shirt. | 4.7 s | Usual Route | 70, dry, warm finality—she heard him and isn't arguing, just mothering him anyway. To Eli. Conversational indoor volume. |

### `end_ford_alive` — Act I Close (Part 1, after warning shot) (Usual Route · 9 shots, 9 lines, ~51.5 s)

Morning in the farm yard after Eli's warning shot scared Captain Kou off. Kou dropped Shen's warrant sketched with Zhou's three red stitches; Eli decides to go to Lingzhou.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 025 | `yard_jar` | `lan` (Lan) | Kou ran past the mill swearing a mountain spirit blew the wine jar apart right beside his boot. | 7.3 s | Usual Route | 26, breathless relief with a flash of dry amusement. To Eli and Tian in the morning yard, after Kou fled the rifle shot. Conversational outdoor volume. |
| 026 | `yard_closer` | `me` (Eli) | It was closer than that. | 3.1 s | Usual Route | Early 30s, General American, dry understatement, deadpan. To Lan, right after 'beside his boot'. Quiet. |
| 027 | `yard_ghost` | `lan` (Lan) | Half Stone Ford’s calling it the Ghost of Cloud Mountain. And Kou dropped his order in the dirt. | 7.0 s | Usual Route | 26, half-impressed, half-wary, holding up the dropped paper. To Eli and Tian. Medium outdoor volume. |
| 028 | `yard_stitches` | `tian` (Old Tian) | Shen’s broken seal, right beside a drawing of Zhou’s three red stitches. Somebody in Lingzhou sent him back. | 7.7 s | Usual Route | 72, weathered, grimly focused on the paper in his hands. To Eli and Lan, piecing together the betrayal. Low-medium volume. |
| 029 | `yard_debt` | `me` (Eli) | Two days ago I told myself to stay out of your fight. Then you saved me and buried Danny. | 6.6 s | Usual Route | Early 30s, General American, quiet, honest—dropping the wall he put up at supper. To Lan and Tian. Quiet outdoor voice. |
| 030 | `yard_trail` | `me` (Eli) | Lingzhou’s where Shen sits. It’s also my trail to Vega, Pike, and Dolan’s signal. | 6.2 s | Usual Route | Early 30s, General American, steady, focused, eyes already on the road ahead. To Tian and Lan. Medium-quiet. |
| 031 | `yard_carts` | `tian` (Old Tian) | Then we beat the carts to the east gate. Ma Kuan knows who keeps Shen’s books. | 6.0 s | Usual Route | 72, brisk, decisive farmer's grit—already planning the walk into Lingzhou. To Eli. Medium volume. |
| 032 | `yard_side` | `me` (Eli) | Still Zhou’s side? | 2.7 s | Usual Route | Early 30s, General American, dry, affectionate humour—checking their cover story. To Old Tian. Conversational. |
| 033 | `yard_stubborn` | `tian` (Old Tian) | Zhou’s side. Too tall and too stubborn to be one of mine. | 4.8 s | Usual Route | 72, gruff warmth with a dry chuckle buried under it. To Eli, looking him up and down. Medium outdoor volume. |

### `end_ford_dead` — Act I Close (Part 1, if Kou was killed) (Other Version · 9 shots, 9 lines, ~55.2 s)

Alternate morning in the yard when Eli shot Kou. Lan walked down to tell Kou's mother; Eli refuses to leave the Tians to answer for his shot.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 034 | `yard_mill` | `lan` (Lan) | Kou’s mother lives by the mill. I walked down at dawn and told her about her son. | 6.5 s | Other Version | 26, quiet, heavy with decency—no accusation, just the weight of what she did at dawn. To Eli in the yard. Low volume. |
| 035 | `yard_walk` | `me` (Eli) | I’ll walk with you next time, Lan. | 3.6 s | Other Version | Early 30s, General American, hushed, owning what he did. To Lan, meeting her eyes. Quiet. |
| 036 | `yard_asking` | `lan` (Lan) | Half Stone Ford heard sky-thunder in the yard. They’re calling it a ghost, and the guards will come asking. | 7.6 s | Other Version | 26, tense, practical worry about the county guards coming next. To Eli and Tian. Medium-quiet. |
| — | `yard_stitches` | `tian` (Old Tian) | Shen’s broken seal, right beside a drawing of Zhou’s three red stitches. Somebody in Lingzhou sent him back. | 7.7 s | Reused (`end_ford_alive`) | Identical recording to `yard_stitches` in `end_ford_alive`. |
| 037 | `yard_kill` | `me` (Eli) | I didn’t cross a thousand years to kill a tax captain. I just wanted to find my squad and stay clear. | 7.3 s | Other Version | Early 30s, General American, flat, grim honesty—no excuses. To Lan and Tian. Low volume. |
| 038 | `yard_answer` | `me` (Eli) | You saved me and buried Danny. I’m not letting you take the blame for my shot. And my friends may be in Lingzhou. Vega, Pike and Dolan. | 8.5 s | Other Version | Early 30s, General American, firm resolve taking hold after the weight of the shot. To Tian and Lan. Medium-quiet. |
| — | `yard_carts` | `tian` (Old Tian) | Then we beat the carts to the east gate. Ma Kuan knows who keeps Shen’s books. | 6.0 s | Reused (`end_ford_alive`) | Identical recording to `yard_carts` in `end_ford_alive`. |
| — | `yard_side` | `me` (Eli) | Still Zhou’s side? | 2.7 s | Reused (`end_ford_alive`) | Identical recording to `yard_side` in `end_ford_alive`. |
| 039 | `yard_guards` | `tian` (Old Tian) | Zhou’s side. Keep your head down and let me talk to the guards. | 5.2 s | Other Version | 72, sober, protective, no joke this time. To Eli, setting the rules for the gate. Low-medium volume. |

### `end_thunder_spared` — Act I Close (Legacy/alternate, spared) (Other Version · 9 shots, 7 lines, ~52.7 s)

Village yard variant with Fen and a village elder after Kou fled the warning shot.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 040 | `yard_sp_kiln` | `w` (Fen) | Kou ran past my kiln praying after sky-thunder shattered a jar by his boot. Left his hat in the mud. | 7.2 s | Other Version | 30 (Fen), lively, wide-eyed village gossip with wry delight. To the Tians in the yard after Kou fled. Medium outdoor volume. |
| 041 | `yard_sp_called` | `v` (An old man from the village) | He swore to my son the mountain itself called his name. | 4.7 s | Other Version | 65+ (village elder), dry, amused amazement, shaking his head. To Fen and the Tians. Conversational. |
| 042 | `yard_v_warrant` | `lan` (Lan) | Kou dropped his order in the dirt. Mother’s three red stitches are drawn right on it. | 6.4 s | Other Version | 26, urgent, holding out the paper Kou dropped. To Tian and Eli. Medium volume. |
| 043 | `yard_v_seal` | `tian` (Old Tian) | Magistrate Shen’s broken seal. Nobody at his desk should know how we sew our sacks. | 6.3 s | Other Version | 72, low, grim recognition staring at the stamp. To Lan and Eli. Low-medium volume. |
| 044 | `yard_sp_blame` | `lan` (Lan) | Let him tell it. If the guards blame a ghost on Cloud Mountain, they won’t blame our farm. | 6.7 s | Other Version | 26, quick-witted, practical relief. To her father and Eli. Medium-quiet. |
| 045 | `yard_sp_go` | `me` (Eli) | You saved me and buried Danny, Lan. I’m going into Lingzhou to trace Shen’s seal and find my squad. | 7.2 s | Other Version | Early 30s, General American, quiet resolve. To Lan. Medium-quiet. |
| 046 | `yard_v_dawn` | `tian` (Old Tian) | Walk to market with me at dawn. At the east gate you’re Zhou’s nephew. Let me talk. | 6.3 s | Other Version | 72, steady, protective—setting their cover story for the east gate. To Eli. Medium-quiet. |

### `end_thunder_dead` — Act I Close (Legacy/alternate, killed) (Other Version · 9 shots, 7 lines, ~53.8 s)

Village yard variant with Fen and a village elder after Kou was killed.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 047 | `yard_dd_drop` | `w` (Fen) | Kou dropped dead from sky-thunder. No bow, no arrow. By the mill they’re calling it the Cloud Mountain Ghost. | 7.8 s | Other Version | 30 (Fen), hushed awe mixed with nerves, glancing up at the ridge. To the yard. Medium volume. |
| 048 | `yard_dd_boys` | `v` (An old man from the village) | Half the boys want to climb up and see where the ghost stood. | 5.1 s | Other Version | 65+ (village elder), uneasy, half-worried about local boys poking around. To the group. Conversational. |
| — | `yard_v_warrant` | `lan` (Lan) | Kou dropped his order in the dirt. Mother’s three red stitches are drawn right on it. | 6.4 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_warrant` in `end_thunder_spared`. |
| — | `yard_v_seal` | `tian` (Old Tian) | Magistrate Shen’s broken seal. Nobody at his desk should know how we sew our sacks. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_seal` in `end_thunder_spared`. |
| 049 | `yard_dd_search` | `lan` (Lan) | Keep them away from the house. Once the guards hear about Kou, they’ll search Stone Ford. | 6.6 s | Other Version | 26, sharp, urgent caution. To her father and the neighbours. Medium volume. |
| 050 | `yard_dd_go` | `me` (Eli) | You saved me and buried Danny. I’m going to Lingzhou to trace Shen’s seal and find Vega, Pike, and Dolan. | 7.5 s | Other Version | Early 30s, General American, steady, determined. To Lan and Tian. Medium-quiet. |
| — | `yard_v_dawn` | `tian` (Old Tian) | Walk to market with me at dawn. At the east gate you’re Zhou’s nephew. Let me talk. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_dawn` in `end_thunder_spared`. |

### `end_thunder_fought` — Act I Close (Legacy/alternate, fought) (Other Version · 9 shots, 7 lines, ~52.6 s)

Village yard variant after Eli beat Kou's men bare-handed in the yard.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 051 | `yard_fg_cart` | `w` (Fen) | Three armed tax soldiers walked into your yard and left in a handcart. Not a blade drawn. | 6.6 s | Other Version | 30 (Fen), grinning disbelief, impressed. To the yard after Eli beat Kou's men bare-handed. Medium volume. |
| 052 | `yard_fg_light` | `v` (An old man from the village) | First time in thirty years Kou’s men went home with nothing. | 5.3 s | Other Version | 65+ (village elder), dry chuckle, thirty years of resentment lifting for a second. Conversational. |
| — | `yard_v_warrant` | `lan` (Lan) | Kou dropped his order in the dirt. Mother’s three red stitches are drawn right on it. | 6.4 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_warrant` in `end_thunder_spared`. |
| — | `yard_v_seal` | `tian` (Old Tian) | Magistrate Shen’s broken seal. Nobody at his desk should know how we sew our sacks. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_seal` in `end_thunder_spared`. |
| 053 | `yard_fg_twice` | `lan` (Lan) | Don’t tell anyone who threw them, Father. Shen will send twice as many men. | 5.8 s | Other Version | 26, tight worry cutting through the pride. To Old Tian. Medium-quiet. |
| 054 | `yard_fg_go` | `me` (Eli) | You saved me and buried Danny on that hill. I’m heading to Lingzhou to trace that drawing and find Vega and Pike. | 8.0 s | Other Version | Early 30s, General American, firm, quiet gratitude. To Lan and Tian. Medium-quiet. |
| — | `yard_v_dawn` | `tian` (Old Tian) | Walk to market with me at dawn. At the east gate you’re Zhou’s nephew. Let me talk. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_dawn` in `end_thunder_spared`. |

### `end_thunder_paid` — Act I Close (Legacy/alternate, paid) (Other Version · 9 shots, 7 lines, ~51.4 s)

Village yard variant after Eli traded his wristwatch to buy the farm time.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 055 | `yard_pd_tick` | `w` (Fen) | Kou walked down to the mill holding that little ticking box to his ear like a charm. | 6.3 s | Other Version | 30 (Fen), bewildered amusement, mimicking Kou holding the watch. To the yard. Conversational. |
| 056 | `yard_pd_seed` | `v` (An old man from the village) | He gave up a year’s seed grain just to hear it tick? | 4.6 s | Other Version | 65+ (village elder), baffled, skeptical. To Fen and Tian. Conversational. |
| — | `yard_v_warrant` | `lan` (Lan) | Kou dropped his order in the dirt. Mother’s three red stitches are drawn right on it. | 6.4 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_warrant` in `end_thunder_spared`. |
| — | `yard_v_seal` | `tian` (Old Tian) | Magistrate Shen’s broken seal. Nobody at his desk should know how we sew our sacks. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_seal` in `end_thunder_spared`. |
| 057 | `yard_pd_week` | `lan` (Lan) | It bought us a week, Eli. Now Kou knows this house has things worth taking. | 5.8 s | Other Version | 26, sober, clear-eyed—seeing the danger ahead. To Eli. Medium-quiet. |
| 058 | `yard_pd_go` | `me` (Eli) | Then I’ll settle it first. In Lingzhou I’ll trace who gave Shen your mother’s stitching, and look for my squad. | 7.9 s | Other Version | Early 30s, General American, clipped, taking responsibility. To Lan. Medium-quiet. |
| — | `yard_v_dawn` | `tian` (Old Tian) | Walk to market with me at dawn. At the east gate you’re Zhou’s nephew. Let me talk. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_dawn` in `end_thunder_spared`. |

### `end_thunder_left` — Act I Close (Legacy/alternate, seed lost) (Other Version · 9 shots, 7 lines, ~53.1 s)

Village yard variant after Kou took the red-stitched seed sacks.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 059 | `yard_lf_sacks` | `w` (Fen) | Kou took every red-stitched sack. What are our families supposed to plant in spring? | 6.3 s | Other Version | 30 (Fen), bitter, frightened—their spring planting is gone. To the yard. Medium-loud. |
| 060 | `yard_lf_mill` | `v` (An old man from the village) | My daughter kept spare seed at the mill. I’ll ask what she can share. | 5.5 s | Other Version | 65+ (village elder), weary decency, trying to keep the village alive. Soft outdoor voice. |
| — | `yard_v_warrant` | `lan` (Lan) | Kou dropped his order in the dirt. Mother’s three red stitches are drawn right on it. | 6.4 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_warrant` in `end_thunder_spared`. |
| — | `yard_v_seal` | `tian` (Old Tian) | Magistrate Shen’s broken seal. Nobody at his desk should know how we sew our sacks. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_seal` in `end_thunder_spared`. |
| 061 | `yard_lf_wait` | `lan` (Lan) | I waited for you to step in, Eli. Even when they twisted Father’s arm. | 5.6 s | Other Version | 26, hurt, quiet reproach—she isn't shouting, which makes it sting more. Straight to Eli. Low volume. |
| 062 | `yard_lf_go` | `me` (Eli) | I let you down, Lan, and I won’t do it twice. I’m going to Lingzhou to get your seed back, trace Shen’s seal, and find my squad. | 8.8 s | Other Version | Early 30s, General American, heavy remorse turning into a promise. To Lan. Low-medium volume. |
| — | `yard_v_dawn` | `tian` (Old Tian) | Walk to market with me at dawn. At the east gate you’re Zhou’s nephew. Let me talk. | 6.3 s | Reused (`end_thunder_spared`) | Identical recording to `yard_v_dawn` in `end_thunder_spared`. |

### `end_thunder` — Act I Close (Solo fallback) (Other Version · 4 shots, 2 lines, ~25.3 s)

Solo fallback in the yard if the Tians are absent.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 063 | `yard_solo_seal` | `me` (Eli) | Magistrate Shen’s broken seal, right beside a drawing of Auntie Zhou’s three red stitches. Someone in Lingzhou marked this farm on purpose. | 9.4 s | Other Version | Early 30s, General American, quiet, focused, reading Kou's dropped order alone in the yard. Low volume. |
| 064 | `yard_solo_go` | `me` (Eli) | Stone Ford buried Danny and kept me alive. I’m going into Lingzhou to trace this order and find Vega, Pike, and Dolan. | 8.3 s | Other Version | Early 30s, General American, quiet resolve, looking toward the city road. Low volume. |

### `end_thunder_road` — Act I Close (Part 2, Departure) (Usual Route · 8 shots, 5 lines, ~46.3 s)

Farewell at the farm gate as Eli and Old Tian set off for Lingzhou. Warmth from Zhou and Lan, cover story drill from Tian, then the Act II road.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 065 | `road_bundle` | `zhou` (Auntie Zhou) | Two flatbreads and dried pork in your bundle. Don’t give them away, Eli. And make him sit down before noon. | 7.6 s | Usual Route | 70, brisk, loving fussiness hiding real worry as she hands over the food bundle. To Eli at the farm gate; wry jab on 'make him sit down'. Conversational outdoor volume. |
| 066 | `road_coat` | `me` (Eli) | You gave a stranger your son’s coat, Auntie. I’ll find out who sent Kou after your seed. | 6.6 s | Usual Route | Early 30s, General American, deeply sincere, no grand speech—just a debt owed. To Auntie Zhou. Quiet outdoor volume. |
| 067 | `road_hill` | `lan` (Lan) | If you find your friends out there, bring them up the hill. Danny’s marker’s straight. The door stays unlatched. | 7.9 s | Usual Route | 26, warm, steady, holding back how much she wants him to come back. To Eli at the gate; softest on 'The door stays unlatched'. Medium-quiet. |
| 068 | `road_limp` | `tian` (Old Tian) | At the east gate, nephew. Limp a little. Eyes on the road. Let me do the talking. | 6.2 s | Usual Route | 72, dry, grounded, breaking the emotion with practical drill. To Eli before they step onto the road. Conversational. |
| 069 | `road_lingzhou` | `me` (Eli) | Somebody in Lingzhou sent Kou. And three of my people are still out there. Let’s go. | 5.8 s | Usual Route | Early 30s, General American, quiet determination as they walk down the lane away from the farm. Half to Tian, half to himself. Low-medium volume. |

## Act II — Lingzhou

### `city` — Act II Opening (Usual Route · 13 shots, 11 lines, ~68.5 s)

Lingzhou's East Gate at morning market crush. A gate guard shakes down a village woman for Magistrate Shen's double toll right in front of Eli and Tian; Tian warns what failure costs the farm, then talks Eli past the guards as Zhou's nephew.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 070 | `city_toll` | `w` (A village woman) | I paid the autumn tax already! You’re taking half my cart just to walk through the gate. | 6.6 s | Usual Route | Late 30s (village woman), exhausted anger, pleading at the checkpoint as a guard blocks her cart. To the gate guard. Medium-loud outdoor volume. |
| 071 | `city_shen` | `g` (A gate guard) | Magistrate Shen raised the gate tax this morning. Pay again, or leave your rice in the ditch. | 6.5 s | Usual Route | Mid 30s (gate guard), bored, bullying authority—he does this twenty times every morning. To the village woman. Medium-loud. |
| 072 | `city_order` | `tian` (Old Tian) | Keep Kou’s order tucked inside your coat. Shen’s seal is on it, and he owns this gate. | 6.5 s | Usual Route | 72, low, urgent undertone as they step up toward the checkpoint behind the woman. To Eli, barely moving his lips. Quiet. |
| 073 | `city_cost` | `tian` (Old Tian) | If they pull that paper off you, they don’t stop at you. They ride straight back to Zhou and Lan. | 7.1 s | Usual Route | 72, tight, protective gravity—making sure Eli understands what one mistake costs the farm. To Eli. Low volume. |
| 074 | `city_friends` | `me` (Eli) | Then I don’t get caught. We find who sent Kou, and I see if any of my people made it into this city. | 7.2 s | Usual Route | Early 30s, General American, calm, focused, eyes reading the guards' spacing. To Old Tian. Low volume. |
| 075 | `city_limp` | `tian` (Old Tian) | Good. Now limp a little. You walk like an officer. | 4.5 s | Usual Route | 72, quick, dry aside right before they reach the spear-point. To Eli. Quiet. |
| 076 | `city_big` | `g` (A gate guard) | Hold on, old man. Who’s the big one? | 3.7 s | Usual Route | Mid 30s (gate guard), suspicious, stepping forward and sizing up Eli's height and shoulders. To Old Tian. Medium-loud. |
| 077 | `city_nephew` | `tian` (Old Tian) | My wife’s nephew. Come in from Stone Ford to help me sell our rice. | 5.4 s | Usual Route | 72, easy, humble farmer's deference—smooth as silk, playing the harmless uncle. To the gate guard. Medium volume. |
| 078 | `city_wages` | `g` (A gate guard) | He must cost you a fortune to feed. | 4.2 s | Usual Route | Mid 30s (gate guard), dry, rough barracks humour—testing Tian while eyeing Eli's build. To Old Tian. Medium volume. |
| 079 | `city_noon` | `tian` (Old Tian) | Three bowls of rice at every meal. You want him? | 4.9 s | Usual Route | 72, effortless deadpan, landing the joke so the guard laughs and waves them through. To the gate guard. Conversational. |
| 080 | `city_market` | `tian` (Old Tian) | Step inside, nephew. Keep your head down and find Ma Kuan at the market. | 5.7 s | Usual Route | 72, brisk, lowered voice as they pass under the gate arch into Lingzhou's street. To Eli. Medium-quiet. |

### `reunion` — Story beat (Bell Temple Clinic) (Usual Route · 14 shots, 10 lines, ~59.3 s)

Eli finds squad medic Maya Vega alive after forty-one days. They realize the storm dropped them out of order, grieve Danny Owens, and lock onto the trail of Pike.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 081 | `reun_days` | `vega` (Vega) | Forty-one days, Eli. I woke up in an orchard and they handed me a splint. | 5.7 s | Usual Route | Late 20s/early 30s (Vega), stunned, breathless disbelief with a sharp edge of dark humour—she's been alone six weeks. To Eli in the dim clinic. Medium-quiet indoor voice. |
| 082 | `reun_ridge` | `me` (Eli) | Were you on the radio when I called from the ridge? | 4.5 s | Usual Route | Early 30s, General American, urgent, leaning in—trying to solve the radio puzzle. To Vega. Quiet indoor level. |
| 083 | `reun_quote` | `vega` (Vega) | “Five in Truck Two. One dead. Three missing.” | 4.2 s | Usual Route | Late 20s/early 30s (Vega), flat, haunted precision, reciting his exact transmission word for word. To Eli. Low volume. |
| 084 | `reun_clicks` | `me` (Eli) | You heard me. Then Dolan’s clicks were real. | 4.1 s | Usual Route | Early 30s, General American, quiet surge of hope—confirming Dolan is alive on the other side. To Vega. Low-medium volume. |
| 085 | `reun_order` | `vega` (Vega) | I heard you in the truck, right before that blue light took you. We must have landed at different times. | 6.8 s | Usual Route | Late 20s/early 30s (Vega), hushed, uncanny awe—the impossible truth settling between them. To Eli. Soft indoor voice. |
| 086 | `reun_danny` | `vega` (Vega) | Did you find Danny? | 2.7 s | Usual Route | Late 20s/early 30s (Vega), bracing herself, barely above a whisper after the silence. To Eli. Very quiet. |
| 087 | `reun_buried` | `me` (Eli) | Buried him at Stone Ford. I’ve got his tag. | 4.1 s | Usual Route | Early 30s, General American, plain, gentle, steady—giving her the truth clean. To Vega. Low volume. |
| 088 | `reun_cake` | `vega` (Vega) | God. Grace saved him a piece of cake. | 3.4 s | Usual Route | Late 20s/early 30s (Vega), breath catching—grief hitting all at once on a small detail. Half to herself. Quiet, raw. |
| 089 | `reun_pike` | `vega` (Vega) | Pike’s alive. A boy came in with burns and drew me the fuse that did it. It’s one of Pike’s. They took him away at the desert pass. | 7.5 s | Usual Route | Late 20s/early 30s (Vega), after a beat of pulling herself together; medic-sharp, focused, urgent. To Eli. Medium-quiet. |
| 090 | `reun_ward` | `vega` (Vega) | I’ll hold this ward and listen for the radio. Find Pike. Stop whoever’s starving Lingzhou. | 6.7 s | Usual Route | Late 20s/early 30s (Vega), steady, decisive—dividing the mission like a squad again. To Eli. Quiet, firm. |

### `end_only_door_beds` — Act II Close (Part 1, with Vega) (Usual Route · 7 shots, 6 lines, ~50.4 s)

At the ruined shrine after stopping Jin's lime-cut salt. A grain driver's parcel bears Zhou's stitches and General Wu's seal—saying Wu's fort never got a sack—and rumours point to Pike in the western pass.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 091 | `beds_six` | `vega` (Vega) | Jin’s bad salt is off the market. The girl in bed six ate a full bowl today. Her father drives grain west. He left this parcel before he ran. | 9.6 s | Usual Route | Late 20s/early 30s (Vega), warm relief on the child eating, then dropping low and serious as she hands Eli the parcel. To Eli at the shrine. Medium-quiet. |
| 092 | `beds_stitches` | `me` (Eli) | Zhou’s red stitches. Stone Ford’s grain receipt, stamped with General Wu’s border seal. | 6.5 s | Usual Route | Early 30s, General American, sharp recognition as he looks at the parcel's seam and stamp. To Vega. Low-medium volume. |
| 093 | `beds_empty` | `me` (Eli) | Except the driver wrote Wu’s fort never saw a sack. Someone above Shen is starving Lingzhou and the army both. | 7.8 s | Usual Route | Early 30s, General American, cold, clear deduction—the whole conspiracy snapping into focus. To Vega. Medium-quiet. |
| 094 | `beds_fuse` | `vega` (Vega) | There’s more. Drivers from the pass say a palace inspector grabbed a foreign powder-maker after the yellow storm. That’s Pike. | 8.7 s | Usual Route | Late 20s/early 30s (Vega), urgent, certain—connecting the pass rumours straight to Pike. To Eli. Medium-quiet. |
| 095 | `beds_west` | `me` (Eli) | The western pass by Last Well. Same line Dolan’s clicks came from. Both trails go west. | 6.5 s | Usual Route | Early 30s, General American, quiet focus—lining up the map in his head. To Vega. Low-medium volume. |
| 096 | `beds_qing` | `vega` (Vega) | I’ll hold the ward and listen for the radio. Show Wu Qing that seal, ride to Last Well, and bring Pike home. | 7.7 s | Usual Route | Late 20s/early 30s (Vega), steady, trusting him with the road ahead. To Eli, stepping back toward her patients. Quiet, firm. |

### `end_only_door_receipt` — Act II Close (Part 1, solo fallback) (Other Version · 5 shots, 3 lines, ~33.2 s)

Solo fallback at the shrine if Vega has not been met or Qiao's mission is incomplete.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 097 | `beds_solo_seal` | `me` (Eli) | Zhou’s red stitches, stamped with General Wu’s border seal. On the back the driver wrote Wu’s fort never got a sack. | 8.2 s | Other Version | Early 30s, General American, quiet, methodical, reading the driver's note alone at the shrine. Low volume. |
| 098 | `beds_solo_starve` | `me` (Eli) | Shen kept double books, Jin cut the salt with lime, and someone higher up is starving Lingzhou and the border army both. | 8.4 s | Other Version | Early 30s, General American, flat, grim clarity piecing the trail together. Low volume. |
| 099 | `beds_solo_west` | `me` (Eli) | Drivers also talk about a foreign powder-maker grabbed near the desert pass after the yellow storm. I’ll show Wu Qing this seal and ride west to Last Well. | 10.3 s | Other Version | Early 30s, General American, determined, looking west from the ridge. Low-medium volume. |

### `end_act_2` — Act II Close (Part 2, Palace Side Hall) (Usual Route · 7 shots, 6 lines, ~44.9 s)

Shadowed side hall of the palace. A cold palace clerk reacts to losing Shen and Jin's offices to an unnamed stranger and sends an unsigned sealed order west to Inspector Pei at Last Well.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 100 | `clerk_noon` | `clerk` (Palace Clerk) | First we lost Shen’s tax office. Now we’ve lost the salt money from Lingzhou too. | 5.5 s | Usual Route | Late 40s (palace clerk), clipped, icy precision, reading a slip in a shadowed palace side hall. To the dispatch rider. Low-medium indoor voice. |
| 101 | `clerk_stranger` | `clerk` (Palace Clerk) | One man did all of it. A tall stranger. Locked doors don’t stop him. And now he knows we’re sending the grain west. | 9.1 s | Usual Route | Late 40s (palace clerk), tightly controlled irritation—contempt mixed with alarm at an unnamed problem. To the rider. Medium-quiet. |
| 102 | `clerk_where` | `rider` (Dispatch Rider) | Where does this go, sir? | 3.0 s | Usual Route | Mid 20s (dispatch rider), crisp, deferential, ready to mount. To the clerk. Medium indoor volume. |
| 103 | `clerk_pei` | `clerk` (Palace Clerk) | West, to Inspector Pei at Last Well. Turn back every grain cart from Lingzhou. And hold back the army’s pay until General Wu is angry enough to march. | 9.3 s | Usual Route | Late 40s (palace clerk), flat, ruthless calculation, handing over the sealed paper. To the rider. Medium-quiet. |
| 104 | `clerk_move` | `clerk` (Palace Clerk) | And tell Pei to move that foreign craftsman out of the pass before anyone finds him. No name on the order. He’ll know the seal. | 8.8 s | Usual Route | Late 40s (palace clerk), dropping half a notch—quiet menace on 'No name on the order. He'll know the seal.' To the rider. Low, sharp. |
| 105 | `clerk_dark` | `rider` (Dispatch Rider) | I’ll clear the west gate before dark. | 3.7 s | Usual Route | Mid 20s (dispatch rider), brisk, obedient bow. To the clerk. Medium volume. |

### `end_act_2_shot` — Act II Close (Part 2, rifle used) (Other Version · 7 shots, 6 lines, ~46.3 s)

Alternate palace side hall when Eli used the rifle in Lingzhou (reuses 5 of 6 lines from `end_act_2`).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| — | `clerk_noon` | `clerk` (Palace Clerk) | First we lost Shen’s tax office. Now we’ve lost the salt money from Lingzhou too. | 5.5 s | Reused (`end_act_2`) | Identical recording to `clerk_noon` in `end_act_2`. |
| 106 | `clerk_pea` | `clerk` (Palace Clerk) | One man did all of it. He killed somebody from so far away that nobody even heard a bow. People call him the Ghost. And now he knows we’re sending the grain west. | 10.5 s | Other Version | Late 40s (palace clerk), colder and tighter—uneasy at a killing nobody can explain. To the rider. Medium-quiet. |
| — | `clerk_where` | `rider` (Dispatch Rider) | Where does this go, sir? | 3.0 s | Reused (`end_act_2`) | Identical recording to `clerk_where` in `end_act_2`. |
| — | `clerk_pei` | `clerk` (Palace Clerk) | West, to Inspector Pei at Last Well. Turn back every grain cart from Lingzhou. And hold back the army’s pay until General Wu is angry enough to march. | 9.3 s | Reused (`end_act_2`) | Identical recording to `clerk_pei` in `end_act_2`. |
| — | `clerk_move` | `clerk` (Palace Clerk) | And tell Pei to move that foreign craftsman out of the pass before anyone finds him. No name on the order. He’ll know the seal. | 8.8 s | Reused (`end_act_2`) | Identical recording to `clerk_move` in `end_act_2`. |
| — | `clerk_dark` | `rider` (Dispatch Rider) | I’ll clear the west gate before dark. | 3.7 s | Reused (`end_act_2`) | Identical recording to `clerk_dark` in `end_act_2`. |

## Act III — Last Well

### `arrive_border` — Act III Opening (Usual Route · 12 shots, 9 lines, ~72.3 s)

Caravan yard outside Last Well under General Wu's high desert fort. A hungry border soldier confronts Eli's cart driver while Inspector Pei's clerk turns back grain—setting up Wu's threatened march on Lingzhou and Pike's trail out of the pass.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 107 | `bord_sacks` | `s` (A border soldier) | Hold that cart! You carrying grain out of Lingzhou? | 4.5 s | Usual Route | Late 20s (hungry border soldier), rough, edgy, stepping up to the cart with his spear. To the cart driver. Medium-loud outdoor voice over desert wind. |
| 108 | `bord_driver` | `c` (The cart driver) | Salt and axle grease, friend. Palace guards turned every grain wagon back two days east. | 6.6 s | Usual Route | Late 40s (cart driver), weary, calm diplomacy—used to handling tense checkpoints. To the soldier. Medium outdoor volume. |
| 109 | `bord_collect` | `s` (A border soldier) | Six months without pay, one bowl a day. Tell Lingzhou we’re coming to get what we’re owed. | 7.0 s | Usual Route | Late 20s (hungry border soldier), bitter, hollow anger—six months of hunger spilling out. To the driver, glaring east. Medium-loud. |
| 110 | `bord_seal` | `p` (Pei's Clerk) | Back to the drill yard, soldier. And you, driver. Clear this road unless you’ve got Inspector Pei’s seal. | 7.5 s | Usual Route | Late 30s (Pei's clerk), smug, sharp palace authority cutting the soldier off. First to the soldier, then snapping at the driver. Medium-loud. |
| 111 | `bord_fort` | `c` (The cart driver) | That’s Wu’s fort up there. Two thousand starving men, sharpening their spears for the day they have to attack their own hometown. | 7.9 s | Usual Route | Late 40s (cart driver), low, sober warning once the clerk is out of earshot, nodding up at the fort wall. To Eli. Conversational outdoor level. |
| 112 | `bord_forged` | `me` (Eli) | Someone forged Wu’s seal on Lingzhou’s grain. And the man I’m looking for was taken right out of that pass. | 7.6 s | Usual Route | Early 30s, General American, calm, tight focus—laying out why he's here. To the cart driver. Medium-quiet. |
| 113 | `bord_burn` | `c` (The cart driver) | Then hurry. If Wu marches, Lingzhou burns, and you’ll never find your friend. | 7.2 s | Usual Route | Late 40s (cart driver), blunt, urgent realism—no melodrama, just desert math. To Eli. Medium volume. |
| 114 | `bord_wind` | `c` (The cart driver) | Watch for dust storms. When the wind comes up from the pass, get indoors. | 7.2 s | Usual Route | Late 40s (cart driver), dry frontier humour, squinting into the salt-flat haze. To Eli. Conversational. |
| 115 | `bord_inn` | `c` (The cart driver) | Bao Lin’s caravan inn is straight through the east gate on the left. Start with his freight book. | 7.1 s | Usual Route | Late 40s (cart driver), practical, pointing toward the east gate. To Eli, sending him on his way. Medium volume. |

### `duel_begins` — Story beat (Duel Ground) (Usual Route · 7 shots, 4 lines, ~27.6 s)

Dusty yard of the old fort. General Wu sizes up the Ghost of Cloud Mountain face to face and sets honourable bare-handed terms for the army's march.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 116 | `duel_ghost` | `wu` (General Wu) | So you’re the Ghost of Cloud Mountain. Where’s that weapon everybody talks about? | 7.3 s | Usual Route | 56 (General Wu), deep, dry, appraising—sizing up a fighter across dusty ground, skeptical of legends. To Eli. Medium-loud outdoor voice. |
| 117 | `duel_hands` | `me` (Eli) | I don’t need it for this. If I win, you take your men home. | 5.4 s | Usual Route | Early 30s, General American, level, unblinking, zero swagger. To General Wu across the duel yard. Medium volume. |
| 118 | `duel_terms` | `wu` (General Wu) | You have my word. If I win, you step aside and let us march. | 5.0 s | Usual Route | 56 (General Wu), after a beat of weighing him; iron dignity, honouring the terms cleanly. To Eli. Medium-loud. |
| 119 | `duel_agreed` | `me` (Eli) | Agreed. | 2.0 s | Usual Route | Early 30s, General American, one crisp, grounded word before raising his hands. To General Wu. Medium volume. |

### `end_nine_letters_persuaded` — Act III Close (Part 1, Persuaded) (Usual Route · 9 shots, 6 lines, ~50.2 s)

Army camp at Last Well. General Wu faces two thousand angry soldiers, admits Inspector Pei lied to him and hid his nine letters, cancels the march, and opens Roshan's pay chest.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 120 | `nine_letters` | `wu` (General Wu) | Nine letters I sent east asking for your pay. Not one of them left Last Well. | 6.0 s | Usual Route | 56 (General Wu), heavy, controlled gravity—standing in front of his own men with nothing hidden. To the camp. Loud enough for a company to hear. |
| 121 | `nine_starve` | `s3` (Old Soldier) | You told us Lingzhou stole our grain. Left us to starve. | 4.8 s | Usual Route | Early 50s (old soldier), raspy, bitter—twenty years of campaigning earning him the right to speak back. To General Wu. Medium-loud. |
| 122 | `nine_pei` | `wu` (General Wu) | I was lied to. Inspector Pei forged my seal and stole three pay chests. He hid my letters so we’d get angry enough to attack our own hometown. | 10.1 s | Usual Route | 56 (General Wu), owning the shame straight-backed, anger boiling cleanly under iron discipline on 'burn our own families' city'. To the camp. Loud, commanding. |
| 123 | `nine_orders` | `m` (Camp Captain) | Two thousand men are formed up at the gate, General. What are your orders? | 5.8 s | Usual Route | Late 30s (camp captain), crisp, soldierly, cutting through the stunned silence. To General Wu. Medium-loud. |
| 124 | `nine_silver` | `wu` (General Wu) | Call off the march. Open Roshan’s pay chest. I’ll sit at the table myself until every man has his silver and heads home. | 8.4 s | Usual Route | 56 (General Wu), clear, decisive command softening into hard-won decency on 'until every man has his silver'. To the captain and the ranks. Loud, steady. |
| 125 | `nine_sons` | `s2` (Young Soldier) | We’re going home, old man. And nobody has to fight. | 4.3 s | Usual Route | Early 20s (young soldier), sudden bright relief breaking through weeks of dread, turning to the old soldier beside him. Medium volume. |

### `end_nine_letters_beaten` — Act III Close (Part 1, Duel won) (Other Version · 7 shots, 5 lines, ~40.1 s)

Camp variant after Eli beats General Wu bare-handed and Wu honours his word.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 126 | `nine_bt_word` | `wu` (General Wu) | I gave my word on the duel ground. The Ghost beat me bare-handed, and proved Pei stole your silver and hid my nine letters. | 8.5 s | Other Version | 56 (General Wu), bruised pride but unshaken honour—a general keeping his oath in public. To the camp. Loud, firm. |
| 127 | `nine_bt_where` | `m` (Camp Captain) | The march on Lingzhou is off, General? Where do we take the companies? | 5.6 s | Other Version | Late 30s (camp captain), alert, waiting for the order. To General Wu. Medium-loud. |
| 128 | `nine_bt_home` | `wu` (General Wu) | Home. Draw your back pay from Roshan’s chest, march in companies, and pay honest coin for your food. | 7.2 s | Other Version | 56 (General Wu), clear, dignified command—sending them back with discipline. To the camp. Loud. |
| 129 | `nine_bt_paid` | `s3` (Old Soldier) | Did the general just say we’re paid and going home? | 4.5 s | Other Version | Early 50s (old soldier), guarded disbelief, almost afraid to trust good news. Medium volume. |
| 130 | `nine_bt_wake` | `s2` (Young Soldier) | Go wake my brother. He’s been sleeping in his boots for a month. | 5.2 s | Other Version | Early 20s (young soldier), grinning, already turning to run for the tents. Medium-loud. |

### `end_nine_letters_arrested` — Act III Close (Part 1, Arrested) (Other Version · 8 shots, 6 lines, ~43.8 s)

Camp variant after the unpaid soldiers see their silver and arrest General Wu.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 131 | `nine_ar_chest` | `s2` (Young Soldier) | Open that chest! That’s our silver. Six months of garrison pay. | 5.2 s | Other Version | Early 20s (young soldier), startled excitement seeing the silver coin. To the ranks. Medium-loud. |
| 132 | `nine_ar_pei` | `m` (Camp Captain) | Three shipments reached Last Well. Inspector Pei stole every coin under an unsigned seal and hid the general’s nine letters. | 8.6 s | Other Version | Late 30s (camp captain), stern, steady command laying out the facts. To the soldiers. Loud. |
| 133 | `nine_ar_why` | `s3` (Old Soldier) | Then why did General Wu lock up Captain Meng and tell us Lingzhou robbed us? | 5.9 s | Other Version | Early 50s (old soldier), sharp, angry demand for answers. To the captain. Medium-loud. |
| 134 | `nine_ar_hear` | `m` (Camp Captain) | He can answer eleven captains at his hearing. Until then, General Wu is under arrest. | 6.4 s | Other Version | Late 30s (camp captain), crisp, by-the-book authority. To the old soldier and ranks. Loud. |
| 135 | `nine_ar_east` | `s2` (Young Soldier) | And the march east? | 2.7 s | Other Version | Early 20s (young soldier), anxious hope. To the captain. Medium volume. |
| 136 | `nine_ar_home` | `m` (Camp Captain) | Called off. Take your silver, stack your spears, and go home to your families. | 6.0 s | Other Version | Late 30s (camp captain), clean, decisive relief, pointing toward the road home. Loud. |

### `end_nine_letters_dead` — Act III Close (Part 1, Wu killed) (Other Version · 8 shots, 6 lines, ~41.0 s)

Camp variant after General Wu is killed and the unpaid garrison breaks apart.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 137 | `nine_dd_dead` | `s1` (Border Soldier) | General Wu’s dead, and Pei’s tent was full of our nine unmailed letters. Who’s in command? | 6.7 s | Other Version | Mid 30s (border soldier), rattled, urgent, shouting over the drums. To the captain. Loud. |
| 138 | `nine_dd_cmd` | `m` (Camp Captain) | I am. Lower your spears. Nobody is attacking Lingzhou. We were lied to. | 5.6 s | Other Version | Late 30s (camp captain), stepping up into chaos, firm and steady. To the ranks. Loud. |
| 139 | `nine_dd_pay` | `s3` (Old Soldier) | Can you pay our six months’ wages, Captain? | 4.1 s | Other Version | Early 50s (old soldier), blunt, cynical—he's seen armies break before. To the captain. Medium-loud. |
| 140 | `nine_dd_rat` | `m` (Camp Captain) | Without the general’s seal on the stores, I can barely promise you rations tonight. | 6.3 s | Other Version | Late 30s (camp captain), tired honesty—he won't lie to them. Medium volume. |
| 141 | `nine_dd_done` | `s3` (Old Soldier) | Then I’m done freezing in this desert. My village is two days east. | 5.4 s | Other Version | Early 50s (old soldier), flat, final, turning his back on the fort. Medium volume. |
| 142 | `nine_dd_walk` | `s2` (Young Soldier) | Wait for me. I’ll walk the road with you. | 4.0 s | Other Version | Early 20s (young soldier), quick, loyal, falling in beside the older man. Medium volume. |

### `end_act_3` — Act III Close (Part 2, Toll Gate) (Usual Route · 8 shots, 5 lines, ~50.1 s)

Watching Wu's soldiers walk peacefully east and pay for breakfast. Roshan shares the spent brass tubes, Wu Qing's sketch, and the caravan logs showing the copper storm returns east.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 143 | `pass_breakfast` | `roshan` (Roshan) | Two thousand soldiers past this gate. Not one spear raised, and they paid for breakfast. My road’s open again. | 7.8 s | Usual Route | 31 (Roshan), dry, pleased warmth watching the soldiers file peacefully past her gate. To Eli. Conversational outdoor volume. |
| 144 | `pass_order` | `me` (Eli) | Pei didn’t write that order. Whoever sent him after Wu shipped Pike east to Yunjing. | 6.3 s | Usual Route | Early 30s, General American, focused, already looking past Last Well to Yunjing. To Roshan. Medium-quiet. |
| 145 | `pass_brass` | `roshan` (Roshan) | My scouts found little brass tubes where Pei took him. Wu Qing’s waiting outside Lingzhou with a drawing of them. | 8.0 s | Usual Route | 31 (Roshan), sharp, practical caravan-leader efficiency—giving him the exact lead he needs. To Eli. Conversational. |
| 146 | `pass_storm` | `roshan` (Roshan) | And that storm that brought you here. Our old travel books say it comes back east when the season changes. Ride with my carts. | 7.3 s | Usual Route | 31 (Roshan), dropping a little quieter on the strange weather, then gesturing briskly toward her carts. To Eli. Medium-quiet. |
| 147 | `pass_yunjing` | `me` (Eli) | Su Yin will recognise the handwriting. Then I sail to Yunjing, get Pike out, and see if that storm can take us home. | 7.4 s | Usual Route | Early 30s, General American, after a silent beat of taking in that the storm returns; quiet, steady hope under focus. To Roshan. Medium-quiet. |
| 147a | `pass_yunjing_first` | `me` (Eli) | Then I sail to Yunjing, get Pike out, and see if that storm can take us home. | 6.0 s | Other Version | Where Wu Qing and Su Yin are not spoken of. Same direction as `pass_yunjing`. |

### `end_act_3_broken` — Act III Close (Part 2, Wu killed) (Other Version · 7 shots, 5 lines, ~48.7 s)

Toll gate variant when Wu's army broke up without banners (reuses 4 of 5 lines from `end_act_3`).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 148 | `pass_broken` | `roshan` (Roshan) | Wu’s army fell apart. The men are just walking home, hungry. At least the east road is open again. | 8.3 s | Other Version | 31 (Roshan), sober, practical—sad for the scattered soldiers, relieved for the road. To Eli. Conversational. |
| — | `pass_order` | `me` (Eli) | Pei didn’t write that order. Whoever sent him after Wu shipped Pike east to Yunjing. | 6.3 s | Reused (`end_act_3`) | Identical recording to `pass_order` in `end_act_3`. |
| — | `pass_brass` | `roshan` (Roshan) | My scouts found little brass tubes where Pei took him. Wu Qing’s waiting outside Lingzhou with a drawing of them. | 8.0 s | Reused (`end_act_3`) | Identical recording to `pass_brass` in `end_act_3`. |
| — | `pass_storm` | `roshan` (Roshan) | And that storm that brought you here. Our old travel books say it comes back east when the season changes. Ride with my carts. | 7.3 s | Reused (`end_act_3`) | Identical recording to `pass_storm` in `end_act_3`. |
| — | `pass_yunjing` | `me` (Eli) | Su Yin will recognise the handwriting. Then I sail to Yunjing, get Pike out, and see if that storm can take us home. | 7.4 s | Reused (`end_act_3`) | Identical recording to `pass_yunjing` in `end_act_3`. |

### `end_act_3_alone` — Act III Close (Part 2, Roshan dead) (Other Version · 4 shots, 2 lines, ~32.1 s)

Solo toll gate fallback if Roshan is dead.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 149 | `pass_solo_open` | `me` (Eli) | The march is off, and the east road is open. Whoever wrote Pei’s orders forged the seal, hid the nine letters, and had Pike taken to Yunjing. | 10.5 s | Other Version | Early 30s, General American, quiet, taking stock alone at the toll gate. Low volume. |
| 150 | `pass_solo_storm` | `me` (Eli) | The travel books here say that storm comes back east when the season changes. First I find out whose handwriting this is. Then I sail to Yunjing for Pike. | 10.4 s | Other Version | Early 30s, General American, steady resolve, looking down the east road. Low-medium volume. |

## Act IV — Yunjing

### `arrive_capital` — Act IV Opening (Usual Route · 12 shots, 9 lines, ~77.7 s)

Yunjing's harbour pier. A harbour clerk and Cao's guard skim Captain Lu's rice and warn that every guest's name goes on Grand Steward Cao's table; Lu shields Eli and points him to his illiterate brother under the green flag.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 151 | `cap_quarter` | `k` (Harbour Clerk) | A quarter of your rice for the harbour desk, Captain. And every passenger’s name for the Grand Steward’s book. | 7.8 s | Usual Route | Late 30s (harbour clerk), nasal, rehearsed arrogance—skimming grain like it's his birthright. To Captain Lu on the pier. Medium-loud outdoor voice. |
| 152 | `cap_hand` | `c` (Captain Lu) | No passengers. Just a deckhand with a bad back. And your clerk already took a fifth at the river lock. | 7.4 s | Usual Route | 55 (Captain Lu), weathered river-captain rasp, gruffly deflecting while shielding Eli. To the harbour clerk. Medium-loud. |
| 153 | `cap_list` | `g` (Cao’s guard) | Grand Steward Cao wants every stranger logged by sundown. Sleep at an inn, your name goes on his table. | 7.4 s | Usual Route | Mid 30s (Cao's guard), cold, flat menace, staring straight at Eli as he lays down the capital's law. To Lu and Eli. Medium volume. |
| 154 | `cap_names` | `c` (Captain Lu) | Welcome to Yunjing. Be careful with your name here. If it ends up in Cao’s book, you disappear. | 7.5 s | Usual Route | 55 (Captain Lu), low, dry, bitter river-wisdom once the clerk is out of earshot. To Eli. Conversational. |
| 155 | `cap_skyline` | `c` (Captain Lu) | Cao runs the docks, the inns, and the grain stores. Half the city’s hungry while his guild pays him to keep the doors shut. | 8.5 s | Usual Route | 55 (Captain Lu), gesturing toward the vast roofs of Yunjing—tired anger at Cao's grip on the city. To Eli. Medium-quiet. |
| 156 | `cap_pike` | `me` (Eli) | Cao starved the border army and had my friend hauled here in chains. I’m pulling him out, and I’m finishing Cao. | 7.9 s | Usual Route | Early 30s, General American, quiet steel, no wasted heat. To Captain Lu. Medium-quiet. |
| 157 | `cap_cost` | `c` (Captain Lu) | Then don’t let anyone write your name down. If Cao finds out you’re here, he’ll kill your friend. | 7.6 s | Usual Route | 55 (Captain Lu), blunt, protective warning—he's seen good men vanish in Yunjing. To Eli. Low-medium volume. |
| 158 | `cap_bunk` | `c` (Captain Lu) | Ask Bai Ruo at the inn left of the south gate. Or find my brother Ferryman Lu at the pier under the green flag. | 7.9 s | Usual Route | 55 (Captain Lu), practical, brisk directions before Eli steps off the pier. To Eli. Conversational. |
| 159 | `cap_write` | `c` (Captain Lu) | My brother can’t read or write, so he won’t be putting your name in any book. | 5.7 s | Usual Route | 55 (Captain Lu), dry, affectionate chuckle about his brother—warmth cutting through the dread. To Eli. Conversational. |

### `end_act_4` — Act IV Close (Part 1, Cao's Vault) (Usual Route · 9 shots, 6 lines, ~52.5 s)

Lamplit hideout after Cao falls. Wen spreads the vault originals on the table—and shows Eli and Yan that Emperor Zhao's own hooked red stroke approved every starvation order.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 160 | `ink_vault` | `wen` (Wen) | Every original from Cao’s vault is on this table. Stone Ford’s double tax. Jin’s salt. Pei’s border blockade. Yunjing’s sealed grain. | 9.1 s | Usual Route | 29 (Wen), quiet, precise archive-copyist cadence, laying out the damning papers by lamplight. To Eli and Yan. Soft indoor voice. |
| 161 | `ink_stroke` | `wen` (Wen) | Cao wasn’t hiding this from the Emperor. Look at the red mark on every page. | 7.1 s | Usual Route | 29 (Wen), voice tightening—her trained copyist's eye pointing straight at the proof. To Eli. Low indoor volume. |
| 162 | `ink_blank` | `me` (Eli) | Pei’s copy at Last Well had no signature. | 4.4 s | Usual Route | Early 30s, General American, quiet, connecting Last Well to the page in front of him. To Wen. Low indoor voice. |
| 163 | `ink_zhao` | `wen` (Wen) | Pei got an unsigned copy. The signed ones stayed here. Only one man signs with that red mark. Emperor Zhao. | 8.8 s | Usual Route | 29 (Wen), hushed, stunned dread—speaking the Emperor's name barely above a breath. To Eli and Yan. Very quiet. |
| 164 | `ink_clans` | `yan` (Yan) | So the Emperor knew? He approved all of this? | 7.4 s | Usual Route | 26 (Yan), sharp, incredulous anger breaking the silence after staring at the page. To Wen and Eli. Medium-quiet indoor voice. |
| 165 | `ink_dawn` | `me` (Eli) | Kou, Shen, Jin, Pei, Cao. They were all working for the Emperor. At dawn we take these papers to his gate. | 8.2 s | Usual Route | Early 30s, General American, flat, unshakeable resolve, ticking off the whole chain of names. To Wen and Yan. Low-medium indoor voice. |

### `end_act_4_wen` — Act IV Close (Part 1, Yan dead) (Other Version · 7 shots, 5 lines, ~43.3 s)

Hideout variant with Wen alone (reuses all 5 lines from `end_act_4`—no new recordings required).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| — | `ink_vault` | `wen` (Wen) | Every original from Cao’s vault is on this table. Stone Ford’s double tax. Jin’s salt. Pei’s border blockade. Yunjing’s sealed grain. | 9.1 s | Reused (`end_act_4`) | Identical recording to `ink_vault` in `end_act_4`. |
| — | `ink_stroke` | `wen` (Wen) | Cao wasn’t hiding this from the Emperor. Look at the red mark on every page. | 7.1 s | Reused (`end_act_4`) | Identical recording to `ink_stroke` in `end_act_4`. |
| — | `ink_blank` | `me` (Eli) | Pei’s copy at Last Well had no signature. | 4.4 s | Reused (`end_act_4`) | Identical recording to `ink_blank` in `end_act_4`. |
| — | `ink_zhao` | `wen` (Wen) | Pei got an unsigned copy. The signed ones stayed here. Only one man signs with that red mark. Emperor Zhao. | 8.8 s | Reused (`end_act_4`) | Identical recording to `ink_zhao` in `end_act_4`. |
| — | `ink_dawn` | `me` (Eli) | Kou, Shen, Jin, Pei, Cao. They were all working for the Emperor. At dawn we take these papers to his gate. | 8.2 s | Reused (`end_act_4`) | Identical recording to `ink_dawn` in `end_act_4`. |

### `end_act_4_alone` — Act IV Close (Part 1, Wen dead) (Other Version · 5 shots, 3 lines, ~31.2 s)

Solo hideout fallback when Wen is dead.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 166 | `ink_solo_book` | `me` (Eli) | Cao’s master ledger. Stone Ford’s double tax, Jin’s salt, Pei’s border blockade, and the sealed grain stores. All in one book. | 8.7 s | Other Version | Early 30s, General American, quiet, grim focus reading Cao's ledger alone by lamplight. Low voice. |
| 167 | `ink_solo_blank` | `me` (Eli) | Pei’s copy at Last Well had no signature. The signed originals stayed in Cao’s vault. | 6.9 s | Other Version | Early 30s, General American, quiet realization. Low voice. |
| 168 | `ink_solo_zhao` | `me` (Eli) | That red mark is on every grain order. Cao wasn’t acting alone. Emperor Zhao signed them himself. At dawn I take this to the palace gate. | 9.8 s | Other Version | Early 30s, General American, cold, steady resolve staring at the red stroke. Low-medium voice. |

### `end_act_4_gate` — Act IV Close (Part 2, Empty Palace Gate) (Usual Route · 8 shots, 5 lines, ~44.5 s)

Dawn at Yunjing's grand palace square. For the first time in seventy-one years the gate stands open—and a tired guard tells the crowd Emperor Zhao moved his winter court west to Lingzhou before the first frost.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 169 | `gate_years` | `o` (Old Man) | The gate’s wide open. Seventy-one years in Yunjing, and I’ve never once seen inside. | 6.3 s | Usual Route | 71 (old man), thin, awestruck wonder—staring into a palace he never expected to see open in his lifetime. To the crowd around him. Medium outdoor voice. |
| 170 | `gate_majesty` | `w` (A woman with a basket) | Cao’s gone. Is the Emperor finally coming out to face us? | 4.8 s | Usual Route | Early 40s (woman with a basket), anxious hope, clutching her basket as she steps forward. To the old man and the guard. Medium volume. |
| 171 | `gate_empty` | `g` (A palace guard) | Nobody’s in there. Emperor Zhao moved the winter court west to Lingzhou before the first frost. | 7.0 s | Usual Route | Mid 30s (palace guard), flat, tired matter-of-factness—just a soldier stuck guarding an empty shell. To the crowd. Medium-loud. |
| 172 | `gate_lingzhou` | `me` (Eli) | Lingzhou. Ten miles from Stone Ford. He signed every grain order right behind those walls. | 6.7 s | Usual Route | Early 30s, General American, after a silent beat of shock; quiet, stunned disbelief—the whole winter turning upside down. Half to himself. Low volume. |
| 173 | `gate_winter` | `me` (Eli) | He was right there all winter, and we never knew. Let’s sail back, find Vega and finish this. | 6.9 s | Usual Route | Early 30s, General American, dry, grim irony giving way to quiet resolve. Low-medium volume. |
| 173a | `gate_winter_alone` | `me` (Eli) | He was right there all winter, and we never knew. Let’s sail back and finish this. | 6.0 s | Other Version | Where Vega is dead. Same direction as `gate_winter`. |

### `end_act_4_pike` — Act IV Close (Part 3, Harbour Pier) (Usual Route · 8 shots, 5 lines, ~51.6 s)

Yunjing harbour before sailing west. Pike pays off the jammed key clip, reports his spinning compass and the returning copper wind, and commits to standing with Eli and Vega in Lingzhou.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 174 | `pike_clip` | `pike` (Pike) | Forty days on that powder boat, thinking I’d never see another one of us. Then you walk down the pier holding up my jammed key clip. | 9.0 s | Usual Route | Late 20s (Pike), raspy, wry relief—grinning through forty days of fear, genuinely moved under the joke. To Eli on the harbour pier. Conversational outdoor volume. |
| 175 | `pike_second` | `me` (Eli) | We already buried Danny at Stone Ford. I wasn’t leaving a second man behind. | 5.9 s | Usual Route | Early 30s, General American, plain, rock-solid loyalty—no fuss. To Pike. Medium-quiet. |
| 176 | `pike_compass` | `pike` (Pike) | My compass has been spinning since dawn, Eli. Just like before the storm that brought us here. I think it’s coming back to Cloud Mountain. | 8.3 s | Usual Route | Late 20s (Pike), after a quiet nod; leaning in, restless energy returning as he shares the news. To Eli. Conversational. |
| 177 | `pike_signal` | `me` (Eli) | Then Dolan’s signal’s coming back over Stone Ford. And Emperor Zhao is sitting ten miles away in Lingzhou. | 7.6 s | Usual Route | Early 30s, General American, calm, focused—lining up the storm and the Winter Court in one breath. To Pike. Medium-quiet. |
| 178 | `pike_boat` | `pike` (Pike) | Then we take the boat west. We find Vega, open Zhao’s grain stores so people can eat until spring, and we go home together. | 8.7 s | Usual Route | Late 20s (Pike), warm, grounded, all-in—finally back with his team. To Eli, looking west down the river. Conversational. |
| 178a | `pike_boat_two` | `pike` (Pike) | Then we take the boat west. We open Zhao’s grain stores so people can eat until spring, and we go home together. | 8.0 s | Other Version | Where Vega is dead. Same direction as `pike_boat`. |

### `end_act_4_alone_sail` — Act IV Close (Part 3, Pike absent) (Other Version · 4 shots, 2 lines, ~24.7 s)

Solo harbour fallback if Pike did not come with Eli.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 179 | `pike_solo_walls` | `me` (Eli) | Emperor Zhao signed every grain order himself. He’s been in Lingzhou all winter, ten miles from the farm. | 7.3 s | Other Version | Early 30s, General American, quiet, grim focus on the harbour pier alone. Low volume. |
| 180 | `pike_solo_sail` | `me` (Eli) | I’ll take the boat west and get back to Vega. Then we open Zhao’s grain stores, so people can eat until spring. | 8.2 s | Other Version | Early 30s, General American, steady resolve looking west down the river. Low-medium volume. |
| 180a | `pike_solo_last` | `me` (Eli) | I’ll take the boat west and open Zhao’s grain stores, so people can eat until spring. | 6.5 s | Other Version | Where Vega is dead. Same direction as `pike_solo_sail`. |

## Act V — The Winter Court

### `arrive_winter` — Act V Opening (Eli, Vega & Pike) (Usual Route · 12 shots, 9 lines, ~64.2 s)

Back at Lingzhou's cold canal landing under the palace walls they walked past all winter. A palace guard turns away a hungry mother; Vega and Pike reunite with dry warmth, Eli reveals Zhao is behind those walls, and Vega sends him to Su Yin's teahouse.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 181 | `wint_empty` | `w` (A townswoman) | Four copper for half a bowl? My boys haven’t eaten since yesterday. Open the winter store! | 6.7 s | Usual Route | Late 30s (Lingzhou townswoman), raw, desperate exhaustion, holding up an empty bowl at the canal landing. To the palace guard. Medium-loud outdoor voice. |
| 182 | `wint_sealed` | `g` (A palace guard) | Move along! The winter store is empty by imperial seal. Take it up with the Four Great Clans. | 6.9 s | Usual Route | Mid 30s (palace guard), curt, cold, shoving the line along with his spear. To the woman. Loud. |
| 183 | `wint_hair` | `vega` (Vega) | Forty days on a powder boat, and you still didn’t comb your hair. | 5.3 s | Usual Route | Late 20s/early 30s (Vega), bright, dry teasing hiding huge relief at seeing Pike alive on the pier. To Pike. Conversational. |
| 184 | `wint_doc` | `pike` (Pike) | Good to see you too, Doc. | 3.0 s | Usual Route | Late 20s (Pike), raspy, warm grin—happy to be roasted by his medic again. To Vega. Conversational. |
| 185 | `wint_walls` | `me` (Eli) | Cao’s finished. And he wasn’t acting alone. Emperor Zhao signed every order from behind those walls. | 7.2 s | Usual Route | Early 30s, General American, sobering the moment, eyes lifting toward Lingzhou's palace wall. To Vega and Pike. Medium-quiet. |
| 186 | `wint_past` | `vega` (Vega) | He was right here in Lingzhou all winter, and we never knew. Meanwhile the clans doubled the price of rice. | 6.0 s | Usual Route | Late 20s/early 30s (Vega), quiet, stunned anger looking up at the same wall. To Eli. Medium-quiet. |
| 187 | `wint_wind` | `pike` (Pike) | And the storm that brought us here is coming back to Cloud Mountain. It may be our only chance to get home, Eli. | 6.1 s | Usual Route | Late 20s (Pike), serious, low urgency—reminding Eli the clock is running on home. To Eli. Medium-quiet. |
| 188 | `wint_cost` | `me` (Eli) | If we don’t break open that store before the storm hits, Stone Ford doesn’t make it to spring. | 6.9 s | Usual Route | Early 30s, General American, quiet, unyielding resolve—he won't leave Stone Ford to starve. To Vega and Pike. Low-medium volume. |
| 189 | `wint_su` | `vega` (Vega) | Then start at Su Yin’s teahouse. A woman from the palace kitchen has been asking for you. | 6.6 s | Usual Route | Late 20s/early 30s (Vega), practical, brisk—giving him his first move back in Lingzhou. To Eli. Conversational. |

### `arrive_winter_vega` — Act V Opening (Vega only) (Other Version · 12 shots, 9 lines, ~63.3 s)

Canal landing variant if Pike did not return with Eli (reuses 6 lines from `arrive_winter`).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| — | `wint_empty` | `w` (A townswoman) | Four copper for half a bowl? My boys haven’t eaten since yesterday. Open the winter store! | 6.7 s | Reused (`arrive_winter`) | Identical recording to `wint_empty` in `arrive_winter`. |
| — | `wint_sealed` | `g` (A palace guard) | Move along! The winter store is empty by imperial seal. Take it up with the Four Great Clans. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_sealed` in `arrive_winter`. |
| 190 | `wint_nopike` | `vega` (Vega) | Just you off the boat? | 2.9 s | Other Version | Late 20s/early 30s (Vega), quiet, bracing herself as Eli steps off the boat alone. To Eli. Low volume. |
| 191 | `wint_lost` | `me` (Eli) | I couldn’t bring Pike back, Doc. Not this time. | 4.3 s | Other Version | Early 30s, General American, heavy, plain—no excuses. To Vega. Low volume. |
| — | `wint_walls` | `me` (Eli) | Cao’s finished. And he wasn’t acting alone. Emperor Zhao signed every order from behind those walls. | 7.2 s | Reused (`arrive_winter`) | Identical recording to `wint_walls` in `arrive_winter`. |
| — | `wint_past` | `vega` (Vega) | He was right here in Lingzhou all winter, and we never knew. Meanwhile the clans doubled the price of rice. | 6.0 s | Reused (`arrive_winter`) | Identical recording to `wint_past` in `arrive_winter`. |
| 192 | `wint_wind_vega` | `vega` (Vega) | And the storm that brought us here is coming back to Cloud Mountain. It may be our only chance to get home, Eli. | 6.4 s | Other Version | Late 20s/early 30s (Vega), steady, urgent—bringing his focus back to the turning weather. To Eli. Medium-quiet. |
| — | `wint_cost` | `me` (Eli) | If we don’t break open that store before the storm hits, Stone Ford doesn’t make it to spring. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_cost` in `arrive_winter`. |
| — | `wint_su` | `vega` (Vega) | Then start at Su Yin’s teahouse. A woman from the palace kitchen has been asking for you. | 6.6 s | Reused (`arrive_winter`) | Identical recording to `wint_su` in `arrive_winter`. |

### `arrive_winter_pike` — Act V Opening (Pike only) (Other Version · 10 shots, 7 lines, ~53.9 s)

Canal landing variant if Vega is dead (reuses 5 lines from `arrive_winter`).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| — | `wint_empty` | `w` (A townswoman) | Four copper for half a bowl? My boys haven’t eaten since yesterday. Open the winter store! | 6.7 s | Reused (`arrive_winter`) | Identical recording to `wint_empty` in `arrive_winter`. |
| — | `wint_sealed` | `g` (A palace guard) | Move along! The winter store is empty by imperial seal. Take it up with the Four Great Clans. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_sealed` in `arrive_winter`. |
| 193 | `wint_novega` | `pike` (Pike) | The shrine’s dark, Eli. Vega’s gone. | 3.7 s | Other Version | Late 20s (Pike), quiet, hollowed-out—delivering the worst news at the pier. To Eli. Low volume. |
| — | `wint_walls` | `me` (Eli) | Cao’s finished. And he wasn’t acting alone. Emperor Zhao signed every order from behind those walls. | 7.2 s | Reused (`arrive_winter`) | Identical recording to `wint_walls` in `arrive_winter`. |
| — | `wint_wind` | `pike` (Pike) | And the storm that brought us here is coming back to Cloud Mountain. It may be our only chance to get home, Eli. | 6.1 s | Reused (`arrive_winter`) | Identical recording to `wint_wind` in `arrive_winter`. |
| — | `wint_cost` | `me` (Eli) | If we don’t break open that store before the storm hits, Stone Ford doesn’t make it to spring. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_cost` in `arrive_winter`. |
| 194 | `wint_tea_pike` | `pike` (Pike) | The boatman said Su Yin’s been looking for you at her teahouse. Someone from the palace kitchen. | 7.0 s | Other Version | Late 20s (Pike), practical, trying to give them somewhere to start. To Eli. Medium-quiet. |

### `arrive_winter_alone` — Act V Opening (Solo fallback) (Other Version · 8 shots, 5 lines, ~43.0 s)

Canal landing variant if both Vega and Pike are absent (reuses 4 lines from `arrive_winter`).

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| — | `wint_empty` | `w` (A townswoman) | Four copper for half a bowl? My boys haven’t eaten since yesterday. Open the winter store! | 6.7 s | Reused (`arrive_winter`) | Identical recording to `wint_empty` in `arrive_winter`. |
| — | `wint_sealed` | `g` (A palace guard) | Move along! The winter store is empty by imperial seal. Take it up with the Four Great Clans. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_sealed` in `arrive_winter`. |
| — | `wint_walls` | `me` (Eli) | Cao’s finished. And he wasn’t acting alone. Emperor Zhao signed every order from behind those walls. | 7.2 s | Reused (`arrive_winter`) | Identical recording to `wint_walls` in `arrive_winter`. |
| — | `wint_cost` | `me` (Eli) | If we don’t break open that store before the storm hits, Stone Ford doesn’t make it to spring. | 6.9 s | Reused (`arrive_winter`) | Identical recording to `wint_cost` in `arrive_winter`. |
| 195 | `wint_tea_alone` | `me` (Eli) | Su Yin’s teahouse first. Somebody from the palace kitchen left word for me. | 5.8 s | Other Version | Early 30s, General American, flat, steady focus alone on the cold planks. Low volume. |

### `court_falls` — Story beat (If Emperor Zhao is killed) (Other Version · 4 shots, 3 lines, ~25.2 s)

Dawn at Lingzhou's palace gate over pounding war drums. Two guards report Emperor Zhao's death and clan soldiers massing on the avenue; the palace guard captain orders the gates barred and every cart searched.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 196 | `falls_dead` | `g` (A palace guard) | Captain! The Emperor’s dead. The doctors already sent riders to the Four Great Clans. | 6.4 s | Other Version | Late 20s (palace guard 1), panicked, breathless shout running up to the gate captain over war drums. Loud. |
| 197 | `falls_avenue` | `h` (A palace guard) | Their soldiers are on the avenue already. They’re heading for the winter grain stores. | 6.5 s | Other Version | Mid 30s (palace guard 2), tense, urgent alarm, gesturing down the avenue. To the captain. Loud. |
| 198 | `falls_bar` | `cao` (The captain of the palace guard) | Bar the gate. Lock the storehouses. Search every cart before it leaves. | 7.7 s | Other Version | Mid 40s (palace guard captain), hard, barking iron command—snapping order onto chaos over the drums. Very loud. |

### `end_supper` — Story beat (Mission: *One More Bowl*) (Usual Route · 14 shots, 11 lines, ~56.6 s)

Final supper at the Tian table before the copper storm returns. Warmth, dry family teasing over the first morning's soup and the last egg, and Auntie Zhou leaving the door unlatched for whatever Eli chooses at dawn.

| # | ID | Speaker | Exact Words | Target Length | Route | Delivery Note |
|---|---|---|---|---|---|---|
| 199 | `sup_soup` | `zhou` (Auntie Zhou) | I meant to ask you. That first morning, did you like the soup? | 5.1 s | Usual Route | 70, warm, teasing curiosity—she's waited all winter to ask him this. To Eli across the supper table. Indoor conversational volume. |
| 200 | `sup_hungry` | `me` (Eli) | I hadn’t eaten for two days. | 3.2 s | Usual Route | Early 30s, General American, dry, dodging the question with a faint smile. To Auntie Zhou. Quiet indoor level. |
| 201 | `sup_ask` | `zhou` (Auntie Zhou) | I know how hungry you were. Did you like it? | 4.1 s | Usual Route | 70, amused persistence, refusing to let him off the hook. To Eli. Conversational indoor volume. |
| 202 | `sup_thirty` | `tian` (Old Tian) | Careful, son. I’ve been answering that one for thirty years. | 5.0 s | Usual Route | 72, weathered deadpan, warning a younger man with thirty years of marriage behind it. To Eli, glancing at Zhou. Low indoor voice. |
| 203 | `sup_spoon` | `lan` (Lan) | He drank it straight out of the bowl. He’d forgotten what a spoon was for. | 5.8 s | Usual Route | 26, bright, affectionate teasing, laughing softly at the memory. To her mother and father, eyeing Eli. Conversational indoor volume. |
| 204 | `sup_egg` | `me` (Eli) | I thought I’d died. And then you all started arguing about who got the last egg. | 6.1 s | Usual Route | Early 30s, General American, warm, fond dry humour—realizing how much he loves these people. To the table. Quiet indoor level. |
| 205 | `sup_gave` | `zhou` (Auntie Zhou) | I gave it to you. | 2.6 s | Usual Route | 70, soft, matter-of-fact pride—of course she did. To Eli. Quiet indoor voice. |
| 206 | `sup_know` | `me` (Eli) | I know. | 2.4 s | Usual Route | Early 30s, General American, after a brief pause; very quiet, full of gratitude he doesn't dress up. Straight to Auntie Zhou. Softest line of the scene. |
| 207 | `sup_likes` | `tian` (Old Tian) | There. He likes it. | 2.7 s | Usual Route | 72, after a silent beat of Zhou smiling; dry, satisfied relief breaking the lump in everyone's throat. To the table. Warm conversational volume. |
| 208 | `sup_blanket` | `lan` (Lan) | I’ve put the blanket back on your bed. You can sleep here tonight. | 5.3 s | Usual Route | 26, gentle, steady—giving him a place for the night without asking what he'll choose tomorrow. To Eli. Soft indoor voice. |
| 209 | `sup_latch` | `zhou` (Auntie Zhou) | Leave the door unlatched. He’ll hear the drum better in the morning. | 5.5 s | Usual Route | 70, quiet, tender practicality—letting him go freely if he has to in the morning. To Lan, eyes on Eli. Soft indoor voice. |

---

**Summary:** 213 unique new lines to record (140 on the usual route, 73 on choice-dependent alternate versions).
