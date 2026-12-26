# Handover, 26 December 2026

For whoever goes on from here, without the conversation in which this was made. Read this, then the last sections of
[SESSION_LOG.md](../SESSION_LOG.md), then [ACTS.md](ACTS.md), [GAME.md](GAME.md) and [PLACES.md](PLACES.md).

Everything is on the branch `claude/gifted-johnson-78beq0`, draft pull request 3. `main` is far behind it. The owner plays from a
folder of that branch: `sh tools/play.sh` updates it and starts the game, so **whatever is pushed there is played minutes later**.
Never push there what does not play from the farmhouse to the end.

## What there is

| Act | Place | Story |
| --- | --- | --- |
| 1 The Farm | Stone Ford | Done. Captain Kou |
| 2 The City | Lingzhou | Done. Jin Luo. Lan teaches riding early in it |
| 3 The Border | Last Well | Done. General Wu |
| 4 The Capital | Yunjing | Done. Grand Steward Cao |
| 5 The Palace | Lingzhou and Stone Ford | The public grain count, the Emperor's hearing, the optional ferry pursuit and the last radio call. The future finale in Yunjing's palace remains unwritten. |

The combined campaign has 29 main missions and 41 optional ones. Cao's showdown is in Yunjing. His paymaster takes
the ledgers downriver in *Six Chests*. Read the shipping notice outside the Lingzhou teahouse after the hearing
to start the fourteen-hour clock. See [the story guide](STORY.md) and [the combat review](STORY_AND_COMBAT_REVIEW.md).

Save version 8 reads the earlier campaigns. An active pursuit from the public-count build keeps its remaining
time and selected route. A save already at the final decision keeps that choice open. Earlier builds cannot load
a version 8 save.

Use market practice to try all seven learned techniques in the four-, six- and sixteen-guard fights.
To look at a place
without playing up to it: `sh tools/play.sh place=border` or `place=capital`.

## Next, in this order

1. **What the owner finds by playing.** Nobody has played Acts 1 to 4 in their new form by hand, nor ridden, nor fought any of the four
   bosses. How hard they are, how riding feels and how fast it runs on an M2 are all guesses.
2. **Act 5** in the palace of Yunjing: "The palace in Yunjing" in PLACES.md names every spot. What the plan asks for: the
   Emperor as last boss, a move of his own that the player puts together, everybody he has won taking a side, at least two new
   women met in missions, the last fight in the great court, the last scene on the high tower, then the storm: home, or stay. Act 4 ends by setting
   `place.palace.open` and sends him to Lingzhou for now (`end_act_4_gate`); that has to change. Old saves must go on.
3. **The batch for Atum World** ([GIVING_BACK.md](GIVING_BACK.md)): one comprehensive contribution, asked for once the round is built.
   Its `main` has moved to `4bda8bc` since the list was checked against `9733dd1`: look again before starting.

## What is known to be missing or weak

- The women of Acts 3 and 4 share faces with others: there are eight faces of women in the kit.
- Sounds of horses are made by code, not recorded, and nobody has listened to them. `tests/sound.gd`, `sound_town.gd` and `sound_storm.gd` fail:
  they want a recording for every cue, and the newer cues have only what `game/cues.gd` makes up. They are not in `tests/check.sh`.
- Check rewritten dialogue, letters and overheard clues against the route players actually take. Watch when the four personal conversations for each of the 26 relationships play.
- Not built: a boat that he steers himself, swimming (he wades), saddlebags, jumping from horse to horse, a bow from the saddle as something that is taught.
- In the last fight of Act 4 the marker always shows the real Cao, which weakens his trick with the doubles.
- Yunjing's buildings are at the limit of 180 MB and a little over: the next one has to replace one. With the palace open 134 guards are about.
- Evening scenes of Act 4 are dark. Many side endings of Acts 3 and 4 have been tested and never looked at.
- The Mac app and the browser build (`tools/release.sh`) were last made before all of this.

## What the owner has asked for again and again

- **Total honesty.** What failed, what was left out, what nobody has judged. Neither flattery nor gloom.
- **At every moment the exact next step is clear**: marker, light on the thing itself, minimap, words, the key. They got stuck five times. Nothing matters more.
- Controls as in GTA and Bully, on a trackpad. **One key, one thing, in a fight**: the table at the head of `game/player/fight.gd`. "Combat is only satisfying when it's intentional."
- Hours of missions are kept, by markers and by people. Nothing leads anywhere outside of them.
- Everything happens on the exact spot, with a motion of its own.
- Nothing ends unceremoniously: a scene, a card, a reward.
- At least two new women in every Act, met in a mission, visited afterwards. Romance goes as far as a kiss; the lamp goes out, and morning comes.
- Modern weapons are never lost for good. Being caught completes no mission.
- A watchtower has one way up. Hiding cools the search down, and the stars go out one by one.
- Never call the targets "the six".
- Realistic look, on an M2 MacBook Air. No paid assets without their word.

## Rules of the house

- This repository is public. Nothing from the private `atum-world-assets` may enter it. Outside files only CC0, MIT, CC BY or public domain, in [SOURCES.md](SOURCES.md).
- The two animal models are CC BY 4.0 and have to be credited in the game (`game/story/credits.json`).
- `tests/check.sh` runs in six parts on every push to the pull request, in the plain boxes and in the real cities. On one's own machine: [tools/workshop](../tools/workshop/README.md).
- Everything is merged by one person and tested as a whole, in both worlds. Every merge so far broke something that no part had broken alone.
