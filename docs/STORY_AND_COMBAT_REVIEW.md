# Ghost in the Twelfth Year of Zhao
## Story and combat review

**Spoilers through the last scene.** This review covers the playable Godot campaign combining the Yunjing branch at
`1cb1fe0` and the story and combat work at `bdd4de9`. The [story guide](STORY.md) lists the five acts. [Game systems](GAME.md)
covers inputs and scene selection.

### The most important change

The strongest story in the game is the one about a family being charged twice for the same harvest.
A player can understand the danger of losing next spring's seed before they know
the name of a single official. The city, the army and the palace should each give
a different answer to the same question. Where did the first payment go?

The other question belongs to Tang. In the opening minutes, Owens is a father
who wants the slice of birthday cake his family saved for him. After the storm,
Tang has to work out what he can tell that family. The final decision costs him
something whichever way he goes.

### Findings and changes

| Finding in the original campaign | Change in the game | What to listen for in a playtest |
| --- | --- | --- |
| Several missions ended as soon as the player found a clue. The next conversation supplied its meaning. | The player straightens the grave marker, takes contaminated broth off the stove, compares freight dates, leaves a public copy of the count and answers the convoy. | Can a new player explain why the next destination matters before opening the journal? |
| Seven consecutive films and pages closed the salt investigation and opened the border. | The market reacts to Jin's fate. Control returns for the carter's parcel. The next act's roadblock waits for the caravan enquiry. | After Jin, does the player remember the sick child and recognise the sack? |
| The first village errand arrived as the player was leaving. Later acts offered little reason to wander. | Fen becomes available after the first meal. Four new optional stories carry people and evidence through the palace and homecoming. | Do players choose to stop or feel forced to finish every marker? |
| Affection often changed a label and a menu. | Each of 26 people has four two-person scenes. At 2, 4, 6 and 8 points the next nearby, peaceful goodbye can play one unseen exchange. The rest wait for another conversation. | Does a friendship feel as specific as a romance? Does the exchange fit the conversation that just ended? |
| An unrelated investigation could interrupt an act transition. | Qing demonstrates her method when the player speaks to her. | Does the player understand why she suspects Tang? |
| Witnesses, papers and instructions sometimes disagreed. | The salt sample, the count of beds and the date of the missing grain agree across sources. Street talk, dossiers, party conversations, optional encounters and evidence use the same facts. | Have someone find the salt by listening alone. Ask who pays the road patrol. |
| A shooting route could take priority over the evidence in the player’s hands. | Carrying the ledger, salt sample, border evidence or palace records can suggest a nonlethal lead. A route selected in the journal takes priority. | Do players find a use for the evidence without losing their chosen route? |
| The storm decision could end with a short page and leave the outcome reel unseen. | Both choices now lead into their own film, last page and conditional epilogue. Pending scenes survive saves. Older saves already at the decision keep their place. | Does the last scene recall something the player personally did? |
| A buffered punch could follow a changed camera angle or the old lock. A cancelled finisher could already have changed the target. | Movement is captured on press. A directional attack can switch the lock. Contact checks distance, elevation and obstruction. Finisher costs and damage resolve on contact. | Point at a second guard during the first punch, let go, and watch which guard gets hit. |
| Blocking, countering and dodging gave similar feedback in a crowd. | Staggered attack starts, distinct red warnings, a timed riposte and a wider group camera separate the decisions. Guards can read repeated light openings. | Can the player tell a missed dodge from an early one? Can they see who attacked from the edge of the picture? |

### What can change

| Choice | Immediate consequence | Later consequence |
| --- | --- | --- |
| Frighten, pay, fight, kill or let Kou take the grain | The Tians react to the way the levy ended. Failure reduces the money from the market. | The earlier shipment is still missing. The family may have to borrow seed if it loses this harvest too. |
| Expose Shen, negotiate or remove him | The public learns different amounts about the ledger. | The south road can lose the patrol funded by the missing grain. |
| Act on Qiao's arrest list or take too long | A warning can get patients out. The arrest clock can run out. | Treatment and shelter change. The ward's fate can still matter after the player reaches the palace. |
| **The Spare Register** · destroy addresses or keep the full record | Two different exchanges at the temple. | The families can sleep at home or the clerk can identify officers at a hearing. |
| **What a Sack Is Worth** · post the cart tally | A driver can prove a disputed delivery. | **Spring Planting** can match sacks to individual families. Posting the tally alone also has an outcome. |
| **Six Chests** · stop the paymaster or let him sail | Reading the notice starts a fourteen-hour clock. | If the boat gets away, a public copy of the count survives. |
| **For His Daughter** · leave a copy of the letter | Zhou places the copy in the family book. | Going home brings the story to Owens's daughter. Staying makes the letter part of the family's yearly visit to the grave. |

### Combat feel

Keep an eye on the opponent's shoulders. Ordinary attacks invite a counter.
Countering late breaks balance. A red warning asks for room, and the last
moment of a dodge earns a short chance to strike back. Direct that reply
toward a second guard or a wall. The arena should affect which direction
feels useful.

The previous build already had counters, lunges, learned moves and a combo
meter. This pass changes how they connect. The timing window rewards one
deliberate input, including one just before recovery ends. A miss breaks
the chain. A ready guard can block repeated frontal jabs, while a heavy can
interrupt an attack. A boss still has a chance to rally against a large hit.
The [controls](../README.md#play) also work in market practice. Run
`bash tools/godot.sh -- --spar` for four guards and all seven techniques.
Practice uses its own save slots. Enter restarts the round.

When a strike starts, movement chooses a guard. At close range the player
can chain a jab, cross, kick, hook, body punch and uppercut. Across the
group a stepping punch or flying kick closes the gap. The original input
still decides whether a blow can break a guard. Tap C to counter or Space to dodge
during the approach, even if the threat comes from behind.

For hand combat, `people/fight.gd` records when a limb reaches full
extension. `game/player/fight.gd` plans the steps and turn. After the
player moves, the fight controller checks the line to the opponent
again, samples the striking limb, then applies the hit. Breaking a
counter into a deflection and a return lets the defence work immediately
while keeping the impact on the right frame.

Sai Feng teaches a hip throw, a spinning kick and a dual-sword sweep. After the lesson, heavy then light throws an opponent behind you. Light, light, heavy uses both swords when carrying two with one drawn. With empty hands the same combination still uses Tiger’s Palm if learned.

### Linking attacks

In an empty-handed combo, press F while the strike is still moving. The arm
trap takes effect only if you make contact. Keep your direction neutral to
elbow the same guard with left mouse, knee him with R, cut with Q or throw
with F. Steering toward another guard releases the arm. A quick knife cut
can lead straight into a shoulder strike with R. A stationary grab keeps the
original hold, interrogation and throw options.

You can queue a change of attack and its follow-up during a single punch.
Each press remembers its direction. A counter interrupts the pending attacks
and a hit clears both, so you can start fresh after a knockback.

### Reading the next opening

For a reversal in market practice, get between two guards. Punch the one
on your left, then tap attack with the direction held toward the one on
your right. Release the direction before the first hit lands. The first
arm still reaches full extension. As it comes back, the head turns, the
knees dip and the outside hand comes around to hit the second guard.
C can still interrupt that step to counter an incoming attack.

The game remembers the direction in world space when you press. After
contact it picks the next guard and starts the turn during recovery.
The next attack inherits the turn speed and the movement left after
collision checks. If the guard moves past the point directly behind you,
the turn continues in the same direction. The camera shifts its focus
ahead and briefly holds its angle. Manual camera input still takes effect.

The two turning punches keep the original strike's damage and place in the
combo. The animation carries the previous pose and joint velocities into
the new move. The blend ends before contact so that the wrist, impact
effect and guard reaction agree on where the punch landed.

### Fighting the group

Run `bash tools/godot.sh -- --spar --pressure` to try a sixteen-guard
round. Six start in the street. The reserve sends a pair from opposite
ends each time the group falls to four. This keeps the pressure up
without stacking extra attackers on a struggling player. Enter restarts
the round. The practice HUD shows a circle above a counterable weapon,
a diamond for an unblockable one and the total guards left, including
reserves.

The watch remembers the direction of the last attack for 1.85 seconds.
When a fresh guard has an opening on another side, a guard on the old
line yields. A flanker can close up to 55 cm during the wind-up, checking
the lane and the ground as he goes. A recovering guard steps out to
clear that lane. An incoming strike still has to land in reach.

On Traveller and Marksman, only one guard can start a melee attack at
a time. That guard keeps his turn through the planned contact even if
interrupted. The next attacker waits an extra 340 ms on Traveller or
180 ms on Marksman. The others can still circle and close the distance.

On Ghost, two guards can wind up together. The second guard needs a clear
angle at least 66 degrees from the first. Every third entry allows a
longer pause. One press can counter two ordinary attacks. If either is red, the
second contact must be at least 620 ms after the first so the player
can respond to each cue separately. The earlier normal attack can still be countered
while a later red warning is visible.

The nearest ready guards can close in. Others step around the sides and
keep facing the player. During a wind-up, watch the weapon. The spear
commits to its line 180 ms before contact. A captain commits 230 ms before
contact and his cut covers a wider arc. Once committed, either attack can
miss if you get outside its path. The countdown and the weapon use the
same physics clock, even while the guards make movement decisions at
different intervals.

Try the same attack twice with empty hands. Press C early in the
counter window for a quick deflection and punch. Wait for the gold ring
and the last 300 ms of an ordinary attack to get inside the weapon arm.
Against a watchman you catch the wrist and drive a knee into his body.
Against a captain you slip under the sword arm and strike up with the
opposite palm. A red warning still calls for a dodge.

In the last 340 ms of a red attack, dodge across the weapon's line.
The guard finishes the swing where you were. A neutral tap chooses
a lateral step if the path is clear. Steer to pick a side yourself.
Buffer an attack during that step to leave on the plant, up to 120 ms
before recovery ends. With no new direction, the reply targets the
guard who missed. With a direction, you can switch opponents. A pass
around a guard must still finish before the next punch.

The two characters share a clock until contact. The guide hand reaches
for the other wrist within the length of the player's arm. Interrupting
the exchange releases both poses. The first deflection protects against
all counterable strikes in reach. The attacker whose weapon was about
to land first takes the return hit. Press E in the last 70 ms before that hit to queue a
finisher. If the exchange breaks off or that guard recovers, the input
expires. It cannot carry over to a different guard.

Watch the support foot during a kick. `people/footwork.gd` keeps the
ankle over the same spot while the body passes over it, then releases the
foot for the recovery step. The solver works from each character's ground
height and leg lengths. On uneven ground the feet can still miss the
surface of an individual step. A flying kick uses the landing sound when
the back foot comes down.

**Settings → Fighting → Slow motion** controls both anticipation and impact.
The button appears when a press will work. A bar under it shows how long
you have left. The game eases to 58% speed for a counter or 38% for a red
dodge. That gives you about one second to counter and 0.85 seconds to dodge
when the attacker stays in reach. Counters and dodges share a 3.2 metre
reach so a step towards a second guard can still leave you time to respond.
The prompt follows your bindings and stays visible with slow motion off.
The move timings above are in game time.

At contact, light and heavy hits hold for 25–57 ms, then ease back over
76–173 ms. The hardest blows get a further 42 ms of slow recoil. The last
nearby knockout holds for 62 ms, stays at 26% speed for another 115 ms
and eases out over 310 ms. These timings use an unscaled clock.

During the decision window, the street dims around both fighters. The
camera leaves room for other attackers. As a counter lands it moves in
and follows the direction of the blow. A brief highlight at contact and
a low thump mark the impact. Switch off **Fight lighting** to remove the
light change while keeping the timing. The HUD stays at full brightness.

Design references include [Mix and Jam's last-hit logic](https://github.com/mixandjam/Batman-Arkham-Combat/blob/644e96ddc54dbccaff1d4edb1ec9ddbaab5f4295/Assets/Scripts/CombatScript.cs#L121-L154),
[Masahiro Sakurai on hit stop](https://www.youtube.com/watch?v=OdVkEOzdCPw)
and [Sloclap on managing a group of attackers](https://blog.playstation.com/?p=356872).
Veil's timings are tuned for its own moves and camera.

### What still needs a person at the controls

1. Start a new game. Let the first meal and grave visit play at normal reading speed. Avoid skipping on this pass. Check whether the new interactions give the scene room to settle.
2. Try Kou twice. Use the watch once, then go down unarmed. Compare Tian's response, the first market trip and the first time a stranger tells the story.
3. Spend an afternoon on the side stories. Visit a friend after a large gain in trust, then return later. Watch the reverse angle in a doorway and against a wall.
4. At the border, read the poster before checking the register. Try to explain why Wu is angry and what Pei kept from him.
5. Fight three guards in the open and in a lane, on mouse and controller. Try an early dodge, a late dodge, a direction change during recovery and a finisher near cover. Check whether the camera crowds the player or the text hides a hand.
6. Compare both register choices. Finish once with seed and receipts and once without. Check the letter on both sides of the storm.

Automated play can check state, markers, camera geometry and whether an input
lands. Timing, emotional weight, animation transitions and camera comfort still
need that live pass. Act IV takes the player through Yunjing. The gates to its palace
open when Cao falls. Act V follows Zhao back to Lingzhou. The version of
Act V set inside Yunjing’s palace remains future work.

### Reproduce the focused checks

From an imported checkout with Godot 4.7.2 available, run

```sh
sh tests/check.sh campaign acts act3 act4 endings story regard guide saves places
sh tests/check.sh fight flow street watch social revision
```

The harness uses temporary save directories and the greybox world by default.
The flow suite checks limb contact, foot drift, hip movement, paired counters,
stagger direction, guard spacing, weapon commitment, close-range crossbow
counters, the return to full speed and practice restarts. It also checks
the attack limit, flank angles, interruptions, overlapping warnings on Ghost,
a half-second reaction delay with a remapped key in pressure practice,
the slip into a riposte and the arrival of all five pairs. Its four turn tests
measure facing on each physics tick, check both hands at contact and track
how far the camera moves during the switch.
The campaign test takes shortcuts through some encounters and dialogue. The
revision suite exercises the new actions and the save boundary before each finale.
