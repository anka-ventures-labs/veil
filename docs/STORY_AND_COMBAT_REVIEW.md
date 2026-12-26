# Veil of the Mandate
## Story and combat review

**Spoilers through the last scene.** This review covers the playable Godot campaign based on
`53b6526`. The [story guide](STORY.md) lists the five acts. [Game systems](GAME.md)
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
| Affection often changed a label and a menu. | Each of 20 people has four two-person scenes. At 2, 4, 6 and 8 points the next nearby, peaceful goodbye can play one unseen exchange. The rest wait for another conversation. | Does a friendship feel as specific as a romance? Does the exchange fit the conversation that just ended? |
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
`bash tools/godot.sh -- --spar` for four guards and all five techniques.
Practice uses its own save slots. Enter restarts the round.

When a strike starts, movement chooses a guard. At close range the player
can chain a jab, cross, kick, hook, body punch and uppercut. Across the
group a stepping punch or flying kick closes the gap. The original input
still decides whether a blow can break a guard. Space can interrupt the
approach to answer a threat from behind.

For hand combat, `people/fight.gd` records when a limb reaches full
extension. `game/player/fight.gd` plans the steps and turn. After the
player moves, the fight controller checks the line to the opponent
again, samples the striking limb, then applies the hit. Breaking a
counter into a deflection and a return lets the defence work immediately
while keeping the impact on the right frame.

### What still needs a person at the controls

1. Start a new game. Let the first meal and grave visit play at normal reading speed. Avoid skipping on this pass. Check whether the new interactions give the scene room to settle.
2. Try Kou twice. Use the watch once, then go down unarmed. Compare Tian's response, the first market trip and the first time a stranger tells the story.
3. Spend an afternoon on the side stories. Visit a friend after a large gain in trust, then return later. Watch the reverse angle in a doorway and against a wall.
4. At the border, read the poster before checking the register. Try to explain why Wu is angry and what Pei kept from him.
5. Fight three guards in the open and in a lane, on mouse and controller. Try an early dodge, a late dodge, a direction change during recovery and a finisher near cover. Check whether the camera crowds the player or the text hides a hand.
6. Compare both register choices. Finish once with seed and receipts and once without. Check the letter on both sides of the storm.

Automated play can check state, markers, camera geometry and whether an input
lands. Timing, emotional weight, animation transitions and camera comfort still
need that live pass. The final act is deliberately a short return to familiar
places. The larger capital and separate palace region in the original design
remain future level work.

### Reproduce the focused checks

From an imported checkout with Godot 4.7.2 available, run

```sh
sh tests/check.sh campaign acts act3 endings story regard guide saves places
sh tests/check.sh fight flow street watch social revision
```

The harness uses temporary save directories and the greybox world by default.
The flow suite measures the striking limb against the opponent, tests interrupted
attacks and checks practice restarts and the camera during slow motion.
The campaign test takes shortcuts through some encounters and dialogue. The
revision suite exercises the new actions and the save boundary before each finale.
