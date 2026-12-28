# Veil of the Mandate · Round 2 playthrough audit · Astra

**Revision** `122185bf512ed1184f6429f8a3b3fb509d9e9764` · `claude/gifted-johnson-78beq0`

## 1. Executive summary and top 10

**Hold for the robe dependency.** A player can kill Sai Feng before taking the only silk robe, get explicit credit for dealing with her, then lose the ability to finish Act 4. Fix that save path first. The next highest risks are an invisible medic, inconsistent weapon custody across cities, and time skips that can consume an entire mission deadline.

**Evidence boundary.** This is an end-to-end source and data playthrough at the specified revision. I followed the main sequence, skipped optional training, traced alternate outcomes, and checked interactions against city plans, generated building data and decoded baked navigation triangles. I did not launch Godot, execute the test suite, render frames or write saves. Coordinates below are reproducible geometry checks. Timings are calculated from code. NPC pathing during combat, controller feel and shader legibility still need live verification. A scenario in this report describes how to reproduce the logic, without claiming a recorded play session.

P0 means the main route can become impossible in the current save. P1 means a broken route, major exploit, involuntary loss or false outcome. P2 means recoverable friction, misleading feedback or contradictory evidence. The IDs carry through to the fix list.

| Rank | Severity | ID | What a player experiences |
|---:|:---:|---|---|
| 1 | P0 | F01 | Kill Feng before the handoff. The theatre insists on wearing an unobtainable robe. |
| 2 | P1 | F02 | An dies and the hospice remains empty every night. Killing the porter earlier can also stall the live scene. |
| 3 | P1 | F03 | Get captured outside Lingzhou, travel, and the guns become selectable while the recovery marker loses its chest. |
| 4 | P1 | F04 | Wait one minute for an objective to open and lose 24 hours. Active 14-hour cargo and other deadlines can expire. |
| 5 | P1 | F05 | Persuade Zhao, then shoot him. The world retains a living ruler’s outcome and curfew exemption. |
| 6 | P1 | F06 | Activate the salt yard master, walk behind the warehouse and take the tally through the rear wall. |
| 7 | P1 | F07 | Pass the guild on a public road. Eight hostile actors can acquire the player through masonry before entering the trap. |
| 8 | P1 | F08 | Skip sprint or map, or draw early on the mountain. Entire later teaching sequences can disappear. |
| 9 | P1 | F09 | Buy Hu’s pre-raid training and reach the practice targets. The real raid starts in the same area. |
| 10 | P1 | F10 | Reload near the end of Kou’s visit. The stage clock restarts even though individual defeats survive. |

## 2. Pacing, onboarding and future technology

### Main route and the cost of stopping

The table follows `game/story/missions.json` in campaign order. The 29 main missions contain 102 authored steps. A step with an already-true predicate can pass on the next mission check. Journal options can supply finer-grained instructions. `game/missions.gd:151–183,213–249` makes a new main mission the tracked one, defers entry actions in another land and checks **all** local active missions. `game/acts.gd:41–57,88–105` counts mains for act closure. No optional training is required. Unqualified story filenames below refer to `game/story/`. The capital’s additional scenes are in `places/capital/story/cutscenes.json`.

| Act | Mission | Ordered steps |
|---|---|---|
| 1 | `warm_room` | rise → tian → draw → carry → eat |
| 1 | `two_of_you` | lan → walk → tag → ask → stone |
| 1 | `mountain_kept` | climb → case → zero → radio |
| 1 | `thunder` | ledge → scout → stop → down → sleep |
| 2 | `barrow` | road → gate → crowd → listen → ma |
| 2 | `teahouse` | su → deal |
| 2 | `second_column` | ledger → wheel |
| 2 | `magistrate` | decide → clear |
| 2 | `knot` | porter → an → vega |
| 2 | `names` | ear → list → qiao |
| 2 | `one_part` | ear → salt → sample |
| 2 | `only_door` | decide → clear → driver |
| 3 | `border_road` | ma → stop |
| 3 | `last_well` | inn → ear → poster → register |
| 3 | `pay_caravan` | hu → mount → ride → raid → roshan |
| 3 | `held_letters` | nara → ear → letters → chase |
| 3 | `the_cells` | cell → out → ride → told |
| 3 | `nine_letters` | look → wu → clear |
| 4 | `river_road` | su → yun |
| 4 | `green_flag` | inn → lu → store |
| 4 | `roof_runner` | deck → chase → talk |
| 4 | `ears` | qi → men → qi_back → ping → wen → order → wen_back |
| 4 | `reader` | lin → hand |
| 4 | `thunder_master` | where → in → settle → wet → away |
| 4 | `curtain` | feng → seat → ear → book → feng_back |
| 4 | `steward` | look → cao → clear |
| 5 | `empty_granary` | count → clans → witness |
| 5 | `chair` | zhao → clear |
| 5 | `weather` | wait → signal → choose |

**Prologue and Act 1.** The first minute on an unskipped start is still in the convoy sequence. Applying the shot-duration rule in `game/cinema.gd:340–348` to `storm`, `found` and `wake` gives about 86.7 + 38.3 + 59.1 = **184 seconds** before adding the title card and transitions (`game/main.gd:1472`). First control begins at campaign day 1, 06:24. Breakfast ends with another ~40 seconds, the grave scene takes ~33 and the driver ending ~27. Let the player test movement earlier or combine the grave and departure material. The three-click radio beat repeats across `radio`, `end_mountain_kept` and `levy_comes`. Once the answer lands, carry the scream straight into control.

The case grants both firearms, armor, tools, grenades and optics together. The jars test destruction or an empty **reserve**, even with cartridges in the gun. There is no required scoped hit, pistol draw, reload, douse, throw or counter. Reaching the yard, being seen or dropping a soldier can skip scouting. Kou can be shot, scared, fought, paid or allowed to leave. The five-minute visit is the first real melee lesson for someone trying to spare lives. Hong’s free lesson becomes available after `barrow`. A short optional spar and a replaceable practice lantern beside the jars would teach two systems without forcing the lethal route.

**Act 2.** The road leads to proximity, blending and listening checks. Sitting can credit blending and unrelated listening can satisfy the lesson before the intended crowd (`game/main.gd:645–663,1259`, `game/disguise.gd:131–136`). The gate step checks coordinates. Ma then opens several errands while the main line leads to Su. `first_horse` requires returning to Lan. `lights_out` can start immediately after Su even when the player has never seen the night cards. The archive and Jin route hints assume the player can already black out a guarded yard. The side mission is a poor substitute for safe practice for the reasons below.

**Act 3.** Border access opens through Ma. Travel and registration lead to Hu, Sand and the fourth pay caravan. Skipping Lan’s lesson is legal. The mount predicate accepts any credited mount or simply approaching within 60 m, then 48 m starts the raid. Neither checks Sand or even riding at the destination. Hu’s two 8-coin moves precede his practice. `game/story/scenes.json#straw` puts the three targets about 21, 32 and 44 m from `caravan_stop`, inside the raid trigger. Four raiders, two mounted, use 46 m aggression. The practice text recommends a sword that the main quest awards **after** the raid. Shooting the props can also finish practice (`game/scenes.gd:540–551`). Pei’s chase and Meng’s extraction come soon after. Give the rider a quiet circuit by the stables and a loaner or unarmed alternative.

**Acts 4–5.** Returning to Su and Yun unlocks Yunjing. Rooftop pursuit precedes the informants. Finishing `ears` starts both the Lin emergency and access to the ambush. A player can spend the first grenade in this live encounter or arrive with none. After the powder ship and theatre, Cao’s outcome, the Act 4 reveal and the gate scene can run for ~122 seconds together on the dead-Cao, Wen-and-Yan-present branch (31.7 + 51.5 + 38.5, excluding cards). Restore control or offer the return trip between the reveal and gate. The home stretch deliberately slows to evidence, choice, a ten-hour wait and the farm radio. Its two simultaneous clocks deserve separate labels.

### Lesson order and failure modes

This is the exact priority scan of `game/story/lessons.json`, read left to right, top to bottom. It is **not a fixed playback order**. Each idle scan starts at the top and picks the first eligible unknown row. Night, injuries, vehicles, combat, inventory and actions already performed reorder a human run.

| Priority | Card IDs |
|---|---|
| 1–8 | look → walk → marker → use → run → map → trail → keys |
| 9–19 | mount → ride → gallop → dismount → call → steal → drag → yard → saddle_practice → saddle_fight → drive |
| 20–26 | jump → bag → draw → aim → breath → fire → pistol |
| 27–34 | glass → ways → goggles → blackout → reload → wheel → crossbow → holster |
| 35–42 | crouch → clothes → watched → hunted → whistle → throw → gadgets → behind |
| 43–51 | fight → grab → block → counter → dodge_red → trap → finish → body → search |
| 52–59 | drum → hide_spot → curfew → wait → craft → hurt → rope → lock |
| 60–63 | pin → regard → safehouse → travel |

- **Normal start.** Look and walk lead to an eight-second marker tip if there is a target, then Use when an offer exists, run, map, trail and keys. Both map and journal record `map` (`game/main.gd:1630–1634`). Horse cards can interrupt the mountain sequence long before horse ownership. The call action does emit `called` (`game/riding/riding.gd:1087`).
- **Blocking card.** Walk everywhere without sprinting. Once `run` appears it has neither a timeout nor a context exit. Sprint once and decline both map and journal for the same effect on `map`. No combat emergency can interrupt either. The lesson scheduler uses one slot, 0.25 s before acceptance, 0.9 s confirmation, a 0.8 s gap and at least 1.6 s before a contextual disappearance. Timed expiry writes permanent knowledge even if nothing was tried (`game/lessons.gd:97–164`).
- **Lost gun chain.** During `jump` or `bag`, arm yourself before `draw` is chosen. Keep the gun out until the radio interaction or leave the mission while another card is blocking. `draw` requires both an unarmed player and active `mountain_kept`. Once past that window, no later scan can credit it. This strands aim → breath → fire and the pistol, wheel and holster dependents. A player who learns draw but never scopes can also keep the aim card active while armed.
- **False proficiency.** `game/main.gd:60,1657` records raw presses before action success. A press that fails to reload or hits nothing can still pass a card. The scheduler distinguishes unique remembered actions from shared ones such as fire. The riding practice card only needs an active Hu quest and riding, so it can precede both paid moves. Flash, smoke and powder share one informational card. Ordinary fire can complete it.
- **Controls.** Slot 7 selects or cycles grenades. It does not throw the named flashbang. Aim with fire or quick throw, then release. A selected grenade or drawn knife makes the crouched stone instruction unsafe. Teach the selected item and fuse in the prompt. Include a harmless flash demonstration with a spare before the guild.

### Lights Out in the Salt Yard · F06

I decoded the compressed `city/navigation.res` and `places/capital/navigation.res` resources in memory and projected the authored offsets and nearby exterior points onto their 16,903 and 40,166 navigation triangles respectively. The checks below use world XYZ in metres, rounded to a tenth. Projection establishes walkable surfaces and distances. Collision placement comes from the building plans. It does not establish a live patrol’s route.

1. **Arrive at 22:00.** The mission opens from 20:00 to just before 04:00. `city/plan.json:578` places the unrotated warehouse at (111, 0, 73). The master prompt is near (113.4, 0.4, 80.8), with a 4 m radius. Its 1.6 s action sets `yard.dark`. The four special guards arrive only upon entering `take`. Existing watch patrols can still be present.
2. **Try the obvious pistol shot instead.** `art/city/warehouse.json` has a front lantern at local (1.95, 3.74, 5.07) and two interior light points at (±3.8, 3.5, 0). All three are separate non-window lights within the 8 m sphere. The visible front shot leaves two outstanding. `game/main.gd:1027–1037` requires a nonempty set with every member unlit. The alternative master fact bypasses that count. Both paths then run `do blackout` at lines 907–919, which turns off the group and removes pending relight callbacks. **The all-out condition and master do synchronize.** The missing information is which lights count.
3. **Try by hand or late.** Generic Use needs a rise under 3 m and planar distance under 1.6 m (`game/player/reach.gd:536–557`). These heights put all three outside ordinary standing reach from their floors. Interior light points are not equivalent to the modeled hanging front lantern (`city/kit/halls.py:397–458`). After 23:12 or before 05:12, `world/lamps.gd:61–66` can suppress burning by position hash while leaving `lit` true. That is a real distinction in the condition. Which specific lamps dim on a renderer was not measured. Individual douses can be undone before the group completes.
4. **Walk around the outside.** The tally at local (5, 0, −2.5) projects to (116, 0.6, 70.6). Out of active melee and with empty hands, stand on the exterior navigation surface at (116, 0.4, 67.4). The solid rear wall crosses z ≈ 68.55 here. Planar separation is **3.2 m**, vertical difference **0.2 m**, both within the 6 m / 3 m test. `game/main.gd:755–775,1143–1163` supplies the offer at the player’s own location with no room or sight check. `game/player/reach.gd:108–119` does not test the real desk. The hour is the only additional use condition. No entry, infiltration, unobserved state or NVG is needed.
5. **Stay past dawn or fight.** At 04:00 the prompt closes. The stage is declared in `on` but the marker only names a place, so `game/main.gd:585–592` never reaches the usual stage dismissal for this step. The guards can remain by day. The ending always supplies four fresh guard roles and claims nobody went past the gate, even after a witnessed assault. The mission can be completed after Jin dies. It never needs Jin’s body, and `jin_scales` has an outcome guard. The issue is stale ownership and a predetermined account of the theft.

**Shot mechanics.** A gun tests a straight segment up to 700 m from the initial velocity, clipped against mask 19 for the pistol and world mask 1 for the rifle. The first eligible array record within 0.28 m wins, even if a different lamp is nearer on the segment. This occurs independently of subsequent projectile travel and drop. A world impact can also douse within 0.85 m, a stone at impact within 0.7 m or in flight within 0.4 m. The break routine rejects daylight below 0.05 night strength. See `game/player/rifle.gd:370–389`, `game/watch/watch.gd:350–370,398–405`, `game/player/reach.gd:373–378`. Existing `tests/game_arms.gd:311–321` isolates a lamp and `tests/game_hours.gd:66–90` exercises the group and master logic directly. Neither establishes that a player can identify and shoot each real fixture from the yard or that the rear interaction is blocked.

**Visibility.** At light 0.05 the base 52 m sight formula gives ~9.52 m for ordinary movement and ~4.72 m stationary and crouched before angle, occlusion and suspicion. Full alert multiplies range by 1.25. Below 0.22 a slow or crouching player also gets a 0.72 recognition-rate multiplier. Very close frontal contact still wins. Smoke and walls matter for ordinary vision. The special four do not carry lamps, but nearby regular lanterns can contribute via a distance check without wall occlusion (`game/watch/senses.gd:12–24`, `game/watch/guard.gd:144–163`, `game/watch/watch.gd:336`, `game/main.gd:712–717`). “Blind” overpromises. Show whether the player is in light and explain the residual close threat.

### Eight Spears in a Yard · F07

- **Before entry.** `kill_box/spring` immediately creates `game/story/scenes.json#kill_box` when `ears` completes locally. No tracking, approach, entry or gate-close event is required. Stage lines at 1, 6 and 11 seconds are consumed even if outside the 45 m voice radius (160 m scoped) or the speaker has become active. See `game/scenes.gd:222–249` and `game/main.gd:800–804`.
- **Road trigger.** `places/capital/plan.json:3541` puts the yard at (58, 0, −88), yaw π. Actor `seven` at local (4.4, 0, 14) projects to (53.6, 0.4, −102). The public road point (53.6, 0.4, −111) is **9 m** away across the boundary at z ≈ −104. Even farther from the gate, (48, 0.4, −111) is only 10.6 m away. `game/watch/guard.gd:113` calls `spot()` under 18 m before ordinary sight checks. Stay unhidden on the street and this test passes through the wall, irrespective of disguise or darkness. Pursuit acquisition is certain under those inputs. How fast the group can path around the wall is a separate runtime question.
- **Who hears what.** `game/watch/watch.gd:448–456,505` short-circuits ordinary reporting for isolated enemies. It shares pursuit with any nearby `alone` guard within 40 m, without matching stage IDs. This alone does **not** alert all Yunjing. Public posts near (54.6, 0, −106.6) and (61.4, 0, −106.6) matter. A 70 m flash boom bypasses the wall attenuation branch for sounds ≥60. Eligible guards search for 45 seconds scaled by patience. The 18 m suppressed report can also be heard, with wall attenuation and rain. The rifle can raise ward unrest and send a runner if more than three hear. See `places/capital/plan.py:281–287`, `game/watch/watch.gd:97–108,350–394`, `game/watch/guard.gd:234–250,267–275`.
- **Magazine pressure.** Each fresh watchman absorbs the first pistol body hit as a stagger (`game/player/rifle.gd:547–562`). Eight guards take 16 body hits even with perfect accuracy. The pistol holds 15. A player following the advertised pistol approach must reload, land at least one headshot or switch tactics. Teach the plate reaction and reload before the trap. Reloading a reconstructed stage also loses a surviving guard’s `winged` metadata.
- **Actual flash and CQC.** The fuse begins on contact and lasts 0.7 s. Unobstructed guard eyes within 9 m get a stagger of 5 to ~3 s regardless of facing. The player gets facing-scaled screen dazzle. A single throw need not cover the whole formation. `game/player/throwing.gd:135–165`, `game/player/fight.gd:1112–1123` and `game/player/rifle.gd:565–581` select a witness for a reaction. `game/watch/guard.gd:322–333` rejects isolated actors, with no retry of the next eligible witness. All eight can be stunned, but none can deliver the shock response, including the darkness bark. The shock function itself speaks, while the stun is separate.
- **Aftermath.** Clear the group in melee, take a hit or leave it until after Cao’s defeat. `places/capital/story/cutscenes.json#end_kill_box` claims a locked gate and fresh magazine. The reward note says unhurt. The 18 coins and reputation are unconditional. Cao is not personally respawned. A surviving corrupt captain is plausible if the text acknowledges the change in command.

### Supplies, capture, retry and travel

| Point | Actual supply or cost | Consequence |
|---|---|---|
| Mountain case | 5 + 40 rifle, 15 + 60 pistol, 3 flash, 3 smoke, 2 medkits, 3 stones, full armor | Totals of 45 and 75. Jars add 3 rifle cartridges even on reserve exhaustion. No forced restock before Kou. |
| Optional Owens pack | +15 rifle, +45 pistol, +2 flash, +1 medkit, armor set to 100 | Requires `tian.after`. A skipped conversation can leave the pack unavailable. |
| Barrow and camp | 9 coins, or 3 if robbed. Shelter needs 4 timber and 2 salvage. Base lots of 3 timber and 2 salvage cost 4 coins each. | Buying from zero costs 12 before price modifiers. Ma’s recovered bill grants 6 timber and 4 salvage. The shop alone cannot fund the suggested build from that first payout. |
| Craft | 2 salvage → 5 rifle, 1 → 15 pistol, 1 + firecracker → 1 flash. Tier 2 offers 12 rifle for 3 salvage. | The pistol buys six times as many shots per salvage at standard rates. Per-ingredient rounding leaves single-unit ingredients unchanged despite the half-price label. |
| Loss | Both guns and loaded ammunition, reserves, confiscable gear, guard coat, all coins up to 5 or at least 5 and roughly half thereafter, plus 24 hours | A capture can consume a whole cargo window. Recovery supplies minimum totals of 10 rifle and 30 pistol and loads up to 5 and 15. |

Sources include `game/state.gd:34–39`, `game/story/missions.json#mountain_kept,short_iron,barrow,camp`, `game/story/goods.json#items,recipes,hideout,prices`, `game/story/talks.json#trader.bill`, `game/player/rifle.gd:178–193`, `game/watch/watch.gd:893–948` and `game/main.gd:1392–1428`. There is no guaranteed shortage. The friction is setting expectations before a live encounter and explaining where seized gear went.

**F03.** Lose in Yunjing without a local shelter. The wake fallback is labeled “the Tians’ farm” even at the regional spawn. A real chest exists and can be used locally (`game/player/reach.gd:489`). But `taken_back` omits `land`, so it belongs to Lingzhou by default (`places/places.gd:88–89`, `game/missions.gd:51–54,192,213–223`). Travel when calm. `game/state.gd:16–21,90–103` leaves evidence in the previous region. Gun ownership and `evidence.held` travel with the player. `game/player/rifle.gd:153–154` only tests current evidence. The now-empty guns become available and crafted rounds restore their usefulness. In Lingzhou the recovery mission can start with no local evidence target (`game/main.gd:1128`). A second capture can create another claim, and recovering either chest clears the shared flag. Test both directions and two consecutive seizures.

**F10.** Save at a quiet point late in the levy’s 300 s visit. Resume reconstructs scenes from past entry and exit commands. The clock and dialogue index start at zero. Downed actor tags survive while ordinary staged guard state is excluded from the watch save. Thus reloading can buy more time, repeat speech and remove a downed participant from the restored fight. Waiting advances campaign time without simulating all those stage seconds. This differs from the absolute Qiao, Lin and cargo deadlines. See `game/scenes.gd:95–104,222–251`, `game/missions.gd:338–350`, `game/watch/watch.gd:991`, `game/main.gd:432–436,519–561,1347–1375`.

## 3. Story continuity, non-linear play and mystery logic

### What the choice system actually commits

`game/story/options.json` contains the following route families in file order. `game/missions.gd:73–117,229–235` remembers a manual choice, then prefers evidence suggestions, then defaults to the first route. It displays the first outstanding substep. The underlying mission still advances on its own predicate. That flexibility lets a player improvise. It also leaves instructions pointing at dead contacts.

- `shen` — kill / expose / persuade
- `jin` — kill / close / expose / ransom
- `qiao` — warn / persuade / kill
- `lin` — warn / shoot / kill
- `wu` — shoot / duel / letters / soldiers
- `zhao` — shoot / persuade / kill
- `cao` — shoot / stage / papers / guards
- `thunder/stop` — shoot / scare / fight / pay
- `weather/choose` — home / stay
- `witnesses/keep` — burn / keep
- `six_chests/stop` — catch / shoot

**Act 1 and early casualties.** The opening establishes Tang, Dolan, driver Owens, medic Vega and engineer Pike. The grave and kit are a strong progression from physical proof to the first radio contact. After recovering the kit, try killing Tian, then continue through `thunder/down` and `barrow/road`. The generic dead-person rule bypasses the named steps, including the escort conditions. There is no permanent Tian escort lock. The later reward can still narrate Tian counting out money, while `tian.after` was never earned. Su’s two named teahouse steps can similarly yield a hook and a personal handoff message when she is dead. This same shortcut is unsafe when the next step depends on the skipped speaker’s unique contribution.

**Act 2, the medic and salt.**

- Kill An before `novice.sister`. After the porter, `knot/an` advances because its raw mark is An. Only `game/story/talks.json:36` sets `an.sister`. `game/story/folk.json:10` needs that fact for Vega’s overnight hospice shift. At 19:00 she is still away. Waiting cannot start the 60-hour Qiao clock, which only starts at the end of `knot`. Independently resolving Qiao can move Vega to the hermitage via the last matching schedule row (`game/people/figure.gd:54–58`). The journal continues to describe the night ward. This recovery prevents a P0 classification.
- Kill the lone bandaged porter before asking. The mark is a stage, so the dead-person shortcut does not apply. `porter.clear` and `porter.over` do not grant `porter.asked`. A cleared live stage is left alone by `game/scenes.gd:422–437`. Rebuilding the world can restage an absent cleared encounter through `missions.resume` and `main._second`. That is an accidental recovery with a resurrected witness.
- Kill a bystander in Silk Market from neutral trust. The −2 penalty can put Ma’s `distrusts` before `first`, `border`, `captive` and even the stolen bill turn-in (`game/main.gd:829`, `game/story/talks.json:21–33`). The only choices are trade or leave. His marker gives no repair instruction. With Jin hidden in a shelter, `game/people/bodies.gd:91–106` suspends waking while he holds office. A dead or refusing Ma thus strands the ransom route. Posting the sample and porter tally is still a viable different outcome.
- Deliver the salt tally before or after Jin’s fate. The side theft gives a fact, while the exposure route needs the physical west-store `porter_tally` and middle-store `salt_sample`. These are different records. Name the stolen village receipts distinctly on the prompt and in the journal.

**Act 3, withheld orders.** The carter’s red thread and forged receipt lead to the last delivery dates, three vanished silver convoys and an attack on the fourth. The withheld nine letters and Meng’s evidence undermine the case for sacking Lingzhou. `the_cells` explicitly accepts Meng’s death at all four steps and even writes `meng.out` when he died. Both Wu’s letters and soldiers options still start at Meng. Hu’s death likewise leaves the duel offered. Wu remains resolvable by other means. A dossier should identify which evidence or witness died with each route. The captured casing is optional and Pike has a different opening for players who missed it.

**Act 4, Yunjing.** `ears` can mark Qi, Ping and Wen as sources even on their death alternatives. Reading the arrest order remains possible. The 84-hour Lin clock begins on entering `reader/lin`. Her loss is a real timed consequence. Pike’s ship has a route for death, help or refusal. `curtain` still attributes the lead to both Yan and Pike. A dead Yan can be replaced by a fresh race actor because `swallow_race/ask` accepts death and the stage spawns its own stand-in (`game/scenes.gd:95–113,139–145`). Cao’s paper, stage and guard options can point at dead Yan, Feng or Rong.

**F01 in detail.** Kill Feng with a firearm before completing her `robe` choice. `game/player/rifle.gd:547–562`, `game/main.gd:814–828` and `places/capital/story/folk.json#feng` allow and record the death. `game/story/missions.json:171–175` accepts it, then requires **both** `above opera_east 7` and `wears silk`. The only `clothes silk` grant is `places/capital/story/talks.json:92`. Shops, crafting, bodies and chests provide no second source. Getting the book first does not bypass the seat. Death after the gift works and can reach the solitary ending. Also, at noon with the robe the seat predicate can fire outside the advertised 19:00–22:30 performance. `open` governs guidance and waiting, and `_met` never checks it. Gate the actual performance or label daytime reconnaissance separately.

**Act 4 → 5.** `steward/clear` opens the capital palace and begins `empty_granary` back in Lingzhou. The other city’s sealed gate is no safeguard against early action in Lingzhou (`places/capital/place.json:13`, `places/places.gd:21`). The evidence pickups and Zhao’s pre-Cao persuasion dialogue explicitly permit an early resolution (`game/player/reach.gd:42–47,474`, `game/story/talks.json:95–98`). Kill him early, finish Cao and copy the count. The gate and `end_empty_granary` still lead toward confronting Zhao, while the actual `chair/zhao` step accepts the prior fate immediately. Make this a public accounting branch.

**F05 in detail.** Persuasion leaves Zhao in the world. Shoot him after the agreement. The actor goes down before `fate zhao dead` is applied. `game/story.gd:149–152` ignores every second fate, including a genuine death. The first fate is useful history, but curfew, martial-law effects, dialogue and the epilogue then continue to read persuasion (`game/main.gd:751,814–828,862–870`, `game/people/court.gd:84–100`, `game/story/epilogue.json#zhao`). The same separation matters for persuaded Shen, Qiao and Wu and exposed or ransomed Jin. Preserve the decision and record subsequent mortality independently. A delayed arrest must never overwrite a valid earlier rescue.

### Act 5 clocks, retries and closure

| Trigger | Clock and edge case |
|---|---|
| Finish `knot` | 60 campaign hours until Qiao is taken. No clock while searching for Vega. |
| Enter `reader/lin` | 84 campaign hours until Lin is taken. An early fate can already satisfy the step. |
| Finish `chair` | `weather/wait` schedules the storm in 10 hours. The wait menu offers presets and opening times, with no explicit +10 option. |
| `mission chair` + `count.copied`, before either ending | `six_chests/check` is available at the same teahouse spot as the public copy. The ship has **no departure timer** until the player reads the second notice. |
| Read that notice | `stop` stages the landing and schedules departure in 14 hours. Start it immediately after the chair and the storm can arrive with about four hours left. A 24-hour defeat consumes the window. |
| Tune at the farm and choose | The storm does not impose a countdown to choose. Leave or stay before an active cargo result and none of the three cargo epilogue rows matches. |

**F04.** Track Lights Out at 19:59 and choose the mission wait for 20:00. `state.until` returns about 0.0167 h. `game/main.gd:1347–1350` converts anything below 0.05 h to 24, so the player returns at **19:59 tomorrow**, still outside the window. This also affects preset waits near their target. The deliberate same-hour defeat skip needs a separate explicit duration. Sleeping through 05:00 sets `_hour_shown` without calling the dawn branch that expires `lantern_pass` (`game/main.gd:612–617,1365–1375`). A pass can outlast its promised night.

Campaign deadlines use absolute day/hour values, but `later` is local. Travel advances the shared clock, archives the originating queue and loads the destination queue. A local deadline can disappear from `time_left` while away, then be overdue when the original region runs its next check. Surface the cost before departure (`game/story.gd:164–184`, `game/missions.gd:307–312`, `places/travel.gd:173–196`). A minute of ordinary real-time simulation corresponds to roughly one campaign hour. Pauses and cinema change wall-clock pacing.

**Cargo continuity.** The purser says Zhao is opening the doors even after regicide, although the public walk option correctly excludes that branch (`game/story/talks.json:312–314`). The public confession can queue `cao_walks`, then `end_cargo_taken` puts the speaker back at the dock. A knockout also gets the same lucid handover. Separate testimony, surrender and unconscious recovery. The purser and Cao are separate people. The old internal scene name alone is harmless.

### Evidence and Delta timeline

| Evidence | Consistency check |
|---|---|
| Shen and Jin | 1,100 collected minus 110 officially received leaves 990 unaccounted for. The 40 bushels are a recurring ten-day patrol entry. Shen’s 400-string debt is distinct from Cao’s monthly 400 silver. The ledger does not warrant treating all 990 as a single bribe. |
| Salt arithmetic | `papers.json#salt_sample` and `court.json#jin` say one part lime added to five parts salt. Forty sacks of salt then yield **48**, with lime one sixth of the total. `porter_tally` and `options.json#jin.expose` require **50** and one fifth. Specify one part lime for four parts salt, assuming equal sack measures. |
| Hospice | Sister Eleven occupies bed 11. Beds 12–22 inclusive give eleven deserters. Bed six is the burned child. Qiao’s position on the arrest list is a separate number. |
| Winter reserve | `papers.json#granary_count`, `empty_granary/witness` and the persuaded epilogue agree on 9,100 millet and 3,040 wheat. `endings.json#end_empty_granary` drops 40 wheat while purporting to read the count. Use the exact number. |
| Convoy | Different arrival offsets, Vega’s 41 days and Dolan’s 19 minutes can coexist. The fixed “two days ago” since Tang woke in `cutscenes.json#reunion` cannot follow arbitrary rest and travel. `talks.json:215` actually queues it. Derive elapsed days or use relative phrasing. |
| Pike | `papers.json#brass_case` puts the message on wood beneath the silk. `talks.json:230` has Pike scratch the casing on day 19. Align the surface. After refusal his dialogue promises silence, while `epilogue.json:47` invents a precise 98-second warning without a corresponding timed pursuit. |
| Owens | The physical tag may be offered to Pike. `owens_letter/rubbing` copies the grave marker, so it does not require getting the tag back. Keep the distinction between evidence known and an object carried. |

**Surviving companions.** `game/story/folk.json:11` puts allied Pike at the hermitage after the steward. `places/capital/story/folk.json:13` still puts him at the hideout after the powder mission. Neither schedule tests `pike.dead`. The two local courts restore their own actors (`game/people/court.gd:13–32,111–118`). Travel back after killing one to expose the second presence. Pike can still be told Vega lives after she dies, and `end_weather_stay` always reports both made it. `storm_back` uses Tian and Lan directly even on a broken-farm path. Automatic ending selection checks the cast. Direct queued scenes only recheck `only` and can retain lines for absent speakers (`game/cinema.gd:86–115,187–196,368–374`).

**Relationships.** `game/people/regard.gd:44–55,107–128,234–258` filters deceased partners and recognizes workshops in other regions. The spouse disclosure text can fall back to a raw ID outside that person’s local court. Mission chains have less protection. Finish `strings`, lose Su, then start `canal_walk`. The named ask skips, but the bridge requires `near su 8`. Dead actors no longer resolve for proximity (`game/main.gd:1056–1057,1109–1112`). Lan’s `ledge` has the parallel dependency. Explicitly close interrupted dates and suppress rewards for events that never occurred.

### Side mission coverage

All 43 side missions and 103 steps are below. The middle column is the actual entry rule. The act number is metadata unless a matching act condition appears. L includes Stone Ford and Lingzhou, B is Last Well, Y is Yunjing. Active errands may overlap without being tracked.

| Region · mission | Entry | Ordered steps |
|---|---|---|
| L · `taken_back` | `evidence.held` | go → chest → out |
| L · `camp` | begun by `barrow` | build |
| L · `short_iron` | `tian.after` | ask → dig |
| L · `fen_tools` | `mission thunder` | ask → take → back |
| L · `zhen_herbs` | `mission fen_tools` | find → bind → walk → home |
| L · `old_master` | `mission barrow` | meet → learn |
| L · `stamp` | `ma.asked` | bill → back |
| L · `little_fish` | `an.fish` | paper → burn |
| L · `third_spear` | `geng.asked` | roll → tell |
| L · `haws` | `mission first_horse` + `bond lan 2` | buy → give |
| L · `ledge` | `mission haws` + `legend 1` | ask → walk → talk |
| B · `border_home` | `mission last_well` | build |
| B · `hu_lessons` | `hu.met` | palm → shoulder → straw → back |
| B · `wolf_well` | `mission held_letters` | gan → men → fight → mount → ride → back |
| B · `toll_post` | `mission pay_caravan` + `mission held_letters` | ask → do → back |
| B · `ning_chest` | `mission pay_caravan` | ask → take → back |
| B · `tax_wagon` | `mission held_letters` | ask → rob → chest → back |
| Y · `capital_home` | `mission green_flag` | build |
| Y · `grain_ship` | `mission ears` | ask → sacks → back |
| Y · `swallow_race` | `mission roof_runner` + `mission ears` | ask → deck → race → talk |
| Y · `teachers_box` | `mission reader` | ask → take → back |
| Y · `stage_lessons` | `mission curtain` | throw → spin → twin → back |
| Y · `stage_part` | `mission curtain` | ask → play → back |
| L · `new_year` | `mission ledge` + `bond lan 6` + `act 3` | say |
| L · `strings` | `mission second_column` | buy → give |
| L · `canal_walk` | `mission strings` + `mission magistrate` | ask → walk → talk |
| L · `last_table` | `mission canal_walk` + `bond su 6` + `act 3` | say |
| L · `mei_debt` | `mission second_column` | ask → bao → back |
| L · `hua_pin` | `mission magistrate` | ask → pin → back |
| L · `measure` | `mission magistrate` + `legend 1` | meet |
| L · `butts` | `mission measure` + `act 3` + `!fate wu dead` | shoot |
| L · `string` | `mission butts` + `mission nine_letters` | face |
| L · `pass_seller` | `shrine.found` + `act 2` | do |
| L · `false_scale` | `mission pass_seller` | do |
| L · `press_gang` | `mission false_scale` + `act 3` | do |
| L · `first_horse` | `mission barrow` + `!lan.dead` | lan → mount → ride → call → race → stable |
| L · `witnesses` | `mission reader` + `!an.dead` | find → keep |
| L · `receipts` | `mission thunder_master` | trace → print |
| L · `seed_return` | `mission steward` + `!lan.dead` | mark → share |
| L · `owens_letter` | `mission steward` + `paper owens_tag` | rubbing → letter |
| L · `six_chests` | `mission chair` + `count.copied` + `!went.home` + `!stayed` | check → stop |
| L · `lights_out` | `mission teahouse` | dark → take |
| Y · `kill_box` | `mission ears` | spring |

The Fen–Zhen and shrine chains can be skipped without blocking the campaign. The three regional builds use local shelter progress. Qing’s practice explicitly excludes dead Wu at entry. The ward book permits destruction or retention. The cart receipts, seed return and Owens letter are separate closure beats. Read `needs` as **start conditions**. Losing the named contact once an errand is running does not automatically cancel it. Hu and Feng’s lessons even accept the teacher’s death in place of each trained move. Keep completion credit distinct from having actually learned the moves.

## 4. UI and visual feedback affecting play

| Situation | What the interface says or omits | Evidence and consequence |
|---|---|---|
| Stepping into the guild ambush | “Nobody can see you” or “No guard can see you” can coexist with active pursuers. | `game/watch/watch.gd:544–552` excludes isolated actors. `ui/trouble.gd:101–116` turns the count into a universal claim. The eye estimate also lacks the smoke test used by `guard.gd:144–146`. Separate active enemies, legal witnesses and threats investigating noise. |
| Crouching by the warehouse | A single sight-range estimate cannot predict a searching guard, a close encounter or a scripted proximity attack. | `ui/stealth.gd:15–22` uses a baseline. Label it for a calm guard. Show a lamp count and relight feedback when blacking out a group. Distinguish the front interaction from the indoor light targets. |
| Scoping to beat a timer | The tracked objective disappears. A new guide card can spend its display time behind the scope or wheel. | `ui/hud.gd:247–249,333–381,705–769,863–888`, `game/main.gd:567–572`. Card time checks page and hunt state, independent of whether the card is drawn. Preserve urgent clocks and pause obscured cards. |
| Arriving early or pinning a waypoint | The journal promises arrows for a tracked mission. A pin wins, an absent tracked contact can return no target, and a closed mission has no target until 1.5 h before opening. | `ui/book.gd:648–656`, `game/guide.gd:28–51,78–125`, `game/missions.gd:289–304`. Show what owns the route, the next open time and a one-action return to the mission. Use the departure stop when the destination is in another region. |
| Standing below the theatre gallery | Beacon membership allows a vertical difference under 3.2 m. The story requires height more than 2.4 m above the landmark and the outfit. | `game/beacon.gd:85–111`, `game/main.gd:1045–1048`. At a 3 m gallery a player below can be inside the beacon footprint while still needing stairs. Keep the upward cue and list any missing clothing. |
| Looking for concealed enemies | The minimap acquires up, visible-in-scene guards within 80 m, without checking sight or walls. Marked enemies are added separately. | `ui/minimap.gd:64–69,94–104`. It can reveal the ambush behind the wall while Trouble misses its attackers. `game/trail.gd:47–67` deliberately centers Cao’s doubles and clips the final segment, which is appropriate. Preserve that uncertainty for unobserved enemies. |
| Wearing silk in the guild | The item promises daytime access. The permitted tags omit `exchange`, which is the guild’s restricted zone. | `game/story/goods.json#clothes.silk`, `game/disguise.gd:36–61,122–126`, `game/zones.gd:6,48–54`, `places/capital/place.json:21`. Test at noon before any special ally exemption. Separate ordinary access from a deliberate ambush. |

**Night vision.** N toggles the goggles and records the tutorial action. The bag toggles directly while setting its row’s `on` value to false. Its action text changes, but that path never tells the lesson system. There is no battery, timed drain or saved on/off state. Recreating the world on travel or load constructs a new off-state layer. Menus suppress the effect, which can make the bag result hard to confirm until closing. See `game/main.gd:378–382,1703–1707`, `ui/bag.gd:53`, `game/goggles.gd:13–35`.

The shader covers the world and scope beneath text. Exposure varies from 1 to 5.5 outdoors and 3 to 5.5 indoors, with green luminance, grain, highlights and an aspect-corrected vignette. `game/goggles.gdshader:8–14` uses reversed smoothstep edges. Use an explicit inverse and verify dark corners, bright lantern transitions, reticle contrast and flash recovery in the renderer. I have no measured evidence of clipping or unreadable text. `tests/game_fight.gd:259–264` checks the toggle and camera attributes. It does not measure legibility.

**Input path.** `game/controls.gd:28–49,130–134` leaves night vision, binoculars, the direct grenade slot and scope cycling without default pad bindings. The hint function falls back to keyboard labels. The wheel and bag offer partial alternatives. Teach those alternatives on pad, expose current night-vision state in the bag and on the HUD, and use the same success event for every toggle. No battery meter is needed for this design.

## 5. Prioritized fix specification

The first ten rows correspond to the ranked findings. The other rows cover independent fixes exposed by the same playthrough. Each acceptance scenario should be run on a new save and, where facts can already be missing, a pre-fix save.

| ID · severity | Owner | Location and reproducer | Change and acceptance criterion |
|---|---|---|---|
| F01 · P0 | [Neon] | `missions.json:171–175`, `places/capital/story/talks.json:92`. Kill Feng before taking silk, then reach `seat`. | Offer a costume trunk while Feng is dead and silk absent, including saves already at `seat`. Record the alternate source. Confirm progression through the book and solitary ending. Preserve the post-gift route. |
| F02 · P1 | [Neon] | `game/missions.gd:229–235`, `knot/porter,an,vega`, `folk.json:10`. Kill either informant before speaking. | Let a dressing slip or hospice register identify Sister Eleven and activate the shift. Retarget an already relocated Vega. Verify without reload, forcing Qiao’s fate or reviving the porter. |
| F03 · P1 | [Neon] | `game/state.gd:21,90–103`, `watch.gd:893–948`, `taken_back`. Lose gear in each city and travel twice. | Track each seizure’s region and contents globally. Query all outstanding gun claims, route recovery to the owning region, clear only recovered claims and name the actual wake location. Test two seizures and save/load. |
| F04 · P1 | [Neon] | `game/main.gd:612–617,1347–1375,1411–1428`, `ui/pages.gd:332–346`. Wait at 19:59 with a deadline and sleep across dawn. | Separate explicit 24-hour defeat from next-occurrence waits. Process crossed expiry boundaries once, including travel. Verify 19:59 → 20:00 same day, exact same-hour defeat +24 and one-night pass expiry. |
| F05 · P1 | [Neon] | `game/story.gd:149–152`, `game/main.gd:751,814–828,862–870`, `epilogue.json#zhao`. Persuade then kill. | Keep the political result and current life state separately. Recompute law, future dialogue and ending from both. Raise the death consequence once. Exercise all officeholders who stay after resolution. |
| F06 · P1 | [Opus/Fable/Astra] | `lights_out/take`, `game/main.gd:1143–1163`. Use the exterior point in §2. | Anchor the prompt to the desk, require the interior or a clear hand path and recheck on completion. Verify exterior denial, interior success, dusk and dawn, and three physically identifiable lamp targets. |
| F07 · P1 | [Opus/Fable/Astra] | `kill_box/spring`, `game/watch/guard.gd:113`, `watch.gd:448–456`. Pass the north wall while tracking Lin. | Arm on yard entry or deliberate attack. Start chatter in earshot, group by encounter, and stage any gate closure with an escape and cleanup path. Street traversal must stay quiet. Test a flash, pistol and rifle separately against nearby regular posts. |
| F08 · P1 | [Neon] | `game/lessons.gd:97–164`, `lessons.json#run,map,draw,fire`. Walk only and equip during another card. | Suspend stale prompts, credit successful early actions, reoffer core gun lessons after the mountain and distinguish dismissed from practiced. Verify both players still receive combat, pistol and wheel instruction. |
| F09 · P1 | [Opus/Fable/Astra] | `hu_lessons/straw`, `pay_caravan/mount,ride,raid`, `scenes.json:11,14`. Ride to straw before raid. | Place targets outside the trigger and attack radii. Lend a weapon or teach bare-hand riding. Credit a mounted strike and allow an explicit skip. Verify the whole circuit before engaging a single raider. |
| F10 · P1 | [Neon] | `game/scenes.gd:95–104,222–251`, `game/missions.gd:338–350`. Save near 290 s into Kou’s visit. | Persist stage time, speech cursor and relevant live actor state. After reload expect about 10 s of quiet time left, no repeated opening lines and consistent downed or waking actors. |
| F11 · P1 | [Neon] | `talks.json#trader.distrusts`, `options.json#jin.ransom,wu,cao`. Arrive at −2 trust or lose a route contact. | Give Ma a repair dialogue and allow restitution before refusal. Disable impossible routes with a reason and switch guidance to a viable alternative. Include a way to release or resolve a captive without Ma. |
| F12 · P1 | [Neon] | `barrow`, `teahouse`, `ears`, `the_cells`, `canal_walk/walk`, `ledge/walk`. Kill the speaker before the ask. | Give each dependent step an explicit death result. Attribute recovered items correctly, distinguish lost informants from recruited ones and close interrupted dates without awarding meetings. |
| F13 · P1 | [Neon] | `game/story/folk.json:11`, `places/capital/story/folk.json:13`, `talks.json:229–239`. Revisit Yunjing after Pike moves or dies. | Set one active region per companion and honor global death on local restore. Branch news of Vega and Pike’s later work on actual survival. Verify both travel directions. |
| F14 · P1 | [Opus/Fable/Astra] | `ui/trouble.gd:101–116`, `game/watch/watch.gd:544–552`, `ui/minimap.gd:64–69`. Fight isolated guards or enter smoke. | Separate immediate aggressors from witnesses and use the same occlusion rules as live sight. Show last-known or marked contacts distinctly. Never show safety text while an attacker has direct sight. |
| F15 · P2 | [Opus/Fable/Astra] | `scenes.json#salt_blackout,kill_box`, `end_lights_out`, `end_kill_box`. Finish at dawn, injured, detected or unarmed. | Bind stage lifetime to actual access, show remaining lamps and relights, allow encounter-local shock barks independently of reporting, and choose endings from the actual combat record and surviving cast. |
| F16 · P2 | [Neon] | `game/player/rifle.gd:370–379`, `watch.gd:398–405`. Line up two fixtures, then a guard and a lamp. | Resolve the nearest eligible fixture along the projectile’s unobstructed travel segment. Verify both guns, intervening bodies, distance and single credit per impact. Align nighttime group checks with visible targets. |
| F17 · P2 | [Opus/Fable/Astra] | `game/story/cutscenes.json#storm_back`, `end_weather_stay`, `end_empty_granary`, `end_act_4_gate`, `swallow_race`. Lose family, teammates, Zhao or Yan early. | Recheck required cast at playback, supply short alternate lines or solo shots and suppress dead stand-ins. Test a broken farm and early resolution of the throne. |
| F18 · P2 | [Neon] | `six_chests`, `talks.json:312–314`, `epilogue.json:75–77`. Kill Zhao, take the boat offer, or end with cargo pending. | Branch the purser’s premise, store how the books were obtained and resolve or acknowledge unfinished cargo on departure. Preserve the notice-triggered 14 hours. |
| F19 · P2 | [Neon] | `salt_sample`, `court.json#jin`, `end_empty_granary`, `reunion`, `talks.json:230`, `epilogue.json:47`. Compare evidence after resting a week. | Use 1 lime to 4 salt, 3,040 wheat, campaign-relative wake time and one inscription location. Remove unsupported precision from Pike’s warning or implement and signal it. |
| F20 · P2 | [Opus/Fable/Astra] | `ui/hud.gd:333–381,705–769`, `ui/book.gd:648–656`, `game/beacon.gd:85–111`. Pin a place, scope during a card, wait below the gallery. | Show route ownership, missing floor and clothing, the next opening, and active deadlines even when another mission is followed. Add an exact storm wait and preview expiry before travel. Pause unread cards. |
| F21 · P2 | [Opus/Fable/Astra] | `ui/bag.gd:53`, `game/controls.gd:28–49,130–134`, `game/goggles.gd:13–35`. Toggle from the bag on pad, scope, then reload. | Share the toggle handler, bind or teach pad alternatives, show active optics and make reset behavior explicit. Check native and ultrawide night scenes with flash and bright doorways. |
| F22 · P2 | [Neon] | `goods.json#clothes.silk`, `curtain/seat`, `ui/pages.gd:325–328`, `game/people/regard.gd:126–128`. Enter at noon, craft one-unit recipes or discuss an absent spouse. | Align access text with exchange permissions, enforce performance time where required, show rounded material prices and resolve names from story records. |
| F23 · P2 | [Opus/Fable/Astra] | `storm/found/wake`, `mountain_kept/zero`, `thunder`, `end_act_4*`. Take a first run without skipping scenes or side training. | Give control earlier, shorten repeated explanations and offer brief safe melee, aiming, lamp and flash practice before live use. Retain an immediate bypass for experienced players. |

**First verification pass.** Start with a pre-gift Feng death save. Then test the two real-city coordinates at night and in daylight, capture outside Lingzhou, wait one minute before opening with cargo active, and reload a nearly expired levy. Finish twice with opposing Zhao outcomes, once carrying unresolved cargo. Check the actual journal, law, cast, inventory and epilogue together. These scenarios exercise the gaps that isolated condition checks miss.
