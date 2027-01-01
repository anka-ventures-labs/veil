# The story, and how it is told

Everything here is data in `game/story/`. This page says what it is for, so that new
parts fit. The words of conditions and results are at the head of `game/story.gd`.

## Why Tang keeps going

In *Ghost in the Twelfth Year of Zhao* (*Ghost*), Sergeant Eli Tang drives into a desert
storm on 17 October 2026 and wakes up eleven centuries earlier (about 926 AD) in Great
Zhao—an invented dynasty, in the twelfth year of Zhao. Because ordinary people never speak
a living emperor's given name, every ruler of the line is called Emperor Zhao; the current
emperor is the nineteenth of his line, and years are counted from his accession ("the
twelfth year of Zhao" in speech, "Twelfth Year of Zhao" on documents).

A farm family hauled him out of the storm in their handcart. Their daughter, Lan, has
buried his driver, Daniel Owens. When a tax detail arrives for the grain the Tians need to
plant next spring, Tang has a reason to stay at least one more day. All five acts unfold
within that single winter of the twelfth year; only the epilogue crosses into the spring
of the thirteenth year.

The mystery starts with a mark you could make with a needle. Someone in the city
knows exactly how Zhou mends a sack. The family's last payment appears in a public
tax roll, a private ledger and a cart driver's receipt. The three accounts disagree.
Follow the same load far enough and an army is about to march over it.

At the other end of the story, a voice on Tang's radio still expects him back
with the convoy. How will he explain to Owens's daughter where her father is?

## The five acts in the playable campaign

| Act | Where it begins | What the player learns | How it turns |
| --- | --- | --- | --- |
| I · The seed grain | Stone Ford, four missions | Repair Owens's grave marker, recover the radio and decide how to handle Kou. | The tax office drew Zhou's three red stitches on its orders. |
| II · The price of a bowl | Lingzhou, eight missions | Follow Shen's payments and Vega's patients to Jin's salt. Take the broth off the stove. | After the market reacts, open the cart driver's parcel at the shrine. Last month's grain was signed for at a fort the driver never reached. |
| III · Nine unanswered letters | The caravan road and Last Well, six missions | Compare freight dates with the notice, recover the pay and learn why no one answered Wu. | Pei intercepted the letters. The seal on his orders leads back to court. |
| IV · The Capital | The river crossing and Yunjing, eight missions | Follow the handwriting to Cao. Find his couriers, save the Chief Inspector, deal with Pike on the powder ship and trace the merchants through the theatre. | After Cao falls, the palace gates open. The Emperor has been wintering back in Lingzhou. |
| V · The long way home | Lingzhou, Stone Ford and Cloud Mountain, three missions | Check the reserve against the clan letters, leave a copy in public and confront the Emperor. Make time for the people Tang knows before tuning the radio at the farm gate. | Go through the storm or stay at the shrine. Each choice has a film, a last page and a conditional epilogue. |

There are 29 main missions and 41 optional ones. The [plan](ACTS.md) also describes a future finale in Yunjing's palace. The current Emperor encounter takes place in Lingzhou.

In Act 2 one thing leads to the next: Shen's ledger names Jin, the porter's bandage leads to Vega, her
patients have burned mouths, and the salt that burned them is Jin's.

In Act 3 the palace's man in the camp, Inspector Pei, robs the army of its pay and keeps the general's nine letters, so
that hungry men will march on Lingzhou. Wu does not know it. Roshan's caravan brings the pay, Nara knows who is in the
camp, and Captain Meng sits in a cell for asking to go home. Pei's orders have the seal of the palace and no name. Su Yin knows the
hand: it is Grand Steward Cao's, and he lives in Yunjing. There Act 4 begins.

In Act 4 every inn writes down its guests, and Cao reads the lists. Ferryman Lu cannot write, so he is the one to ask for a bed.
Yan carries Cao's letters over the roofs until she is caught. She names three who hear everything: Blind Qi, Ping the cook, Wen the
copyist. Each wants something first, and each then does something: Qi's boys send the guards the wrong way, Ping leaves the kitchen
gate open, Wen has the order against her teacher, Lin Yue. Lin's desk leads to Pike on the powder ship, and Yan's letter to
the merchants who pay Cao in the theatre. Sai Feng knows who he was before: an actor, on her stage.

Titles, places, bosses and how each can end are the `acts` of `missions.json`. The last mission of an Act has its
boss. A scene that `ends` "act 2" closes the Act, and `next` says what follows a scene.

Asides of Act 3, all at Last Well: a hideout, Sergeant Hu's lessons, the men at Wolf Well, the toll post, Doctor Ning's medicine, the
tax wagon. Asides of Act 4: a hideout, thirty sacks from a ship, a race with Yan, Lin Yue's box for Wen, Sai Feng's lessons, and an evening as
an actor in her play.

Asides: Fen's tools and Zhen on the mountain in Act 1, a shelter, Ma Kuan's stamp, Little Fish, Old Geng's son, three chapters each with
Lan and Su Yin, three with Wu Qing, and papers left under a stone by people who want the Ghost.

After the Chief Inspector and the powder ship, the player can return to Lingzhou to recover the clinic register and publish the cart tally. Both choices can matter when the first carts get home. At the farm, save seed for spring or leave a letter for Owens's daughter.

**Six Chests.** After the hearing, check the sailing notice by the teahouse where Tang left the count. That starts a fourteen-hour pursuit. Cao's paymaster has the original ledgers at the ferry. He can surrender, die or escape. The timer, the escorted landing and the payoff are independent of Cao's four verdicts in Yunjing.

## Hero's Journey & Playable Show mapping

`game/story/episodes.json` maps the five acts onto a six-episode, twelve-stage Hero's Journey mini-series arc so linear episode scripts and playable game sandboxes stay locked to the same facts, cast and non-spoiler order:

- **Stages 1–5 (Ep 1 · *Three Red Stitches*, Stone Ford):** Squad storm (`storm`) → Tian kitchen & Owens's grave (`wake`, `two_of_you`) → Eli's explicit refusal to get involved (`four_places`) → Cloud Mountain `EMER 1` & Kou's raid (`mountain_kept`, `compare_seals`) → warning shot / threshold (`thunder`, `end_thunder_road`).
- **Stages 6–7a (Eps 2–4 · Lingzhou & Last Well):** Escalating allies, mentors and moral grayness (Shen, Vega, Qiao, Jin, Wu, Pei).
- **Stages 7b–9 (Ep 5 · *The Actor on the Stage*, Yunjing):** Pike as Eli's dark mirror (`end_thunder_master_with`), Cao on stage, and the Ordeal valley of the Emperor's hooked red stroke (`end_act_4*`, `end_act_4_gate`).
- **Stages 10–12 (Ep 6 · *Five Seconds*, Lingzhou & Stone Ford):** The road back, full-repertoire Act V combat routes (`six_chests/stop` `brawl` against the boss-grit ferry escort and `zhao` `storm_gate`), Emperor Zhao's hearing, and the irreversible `five_seconds` / `weather` radio choice.

Verify episode references against game data with `python3 tools/check_episodes.py`.

## Rules for writing it

- **Nobody is only a villain.** Shen steals and guards the road with it. Jin is the only door
  because every other was shut. Cao kept a city alive on fear and arithmetic. There is a paper that tells the other side of each.
- **Every one of the great can be dealt with alive**, and each way is told afterwards by the street, the prices and the epilogue.
- **A mission is never failed for good.** A step that can be lost says what happens then, and the story goes on worse.
- **Things have dates.** `in 60 fate qiao taken` runs in the background. The player can be late.
- **Dry, short, kind.** People talk about food, feet and money while they mean something else. No speeches, no "chosen one".
- **Love.** Lan (26), Su Yin (34) and Wu Qing (28) are grown women with work of their own and an opinion of him. Affection comes from what he does
  and pays attention to, they may say it first, a no is taken well on both sides, and a scene ends at a kiss or at the door.
  He can be with several, as was usual then, and marry them; each wants to hear of the others from him. So do Fen (30) and Zhen (27) in Stone Ford, Mei (29) and Hua (31) in the city, each with a short mission of her own first, and Yun (28), who has none. At Last Well there are Roshan (31), Nara (28) and Doctor Ning (33), each after a mission. In Yunjing, Yan, Wen and Sai Feng each have their own story.

## How it is told, from quiet to loud

| Means | Where | Use it for |
| --- | --- | --- |
| Remarks | `remarks.json`, `game/people/remarks.gd` | One line in passing: his clothes, his elbows, the hour, the news |
| Overheard talk | `gossip.json`, `game/people/gossip.gd` | Two or three people, a few lines. With `must`, a mission waits for it to be heard |
| Talk on the way | `banter.json`, `game/scenes.gd` | Whoever walks with him. A road is never silent |
| Questions | `questions.json` | What a man says who is held from behind |
| Talks | `talks.json` | Choices, face to face |
| Personal scenes | `confidences.json`, `game/people/regard.gd` | One exchange at the end of a conversation for each new level of trust |
| Papers | `papers.json` | What people wrote down and should not have |
| Stages | `scenes.json`, `game/scenes.gd` | People put somewhere for the player to deal with as he likes |
| Watched scenes | `cutscenes.json`, `game/cinema.gd` | Meetings, deaths, turns. Allow a pause before the cut. Players can skip a scene |
| Pages | `tales.json` | A thought on black, a voice in the storm, the name of an act |
| Intro cards | `cards.json` | Age and short first-meeting role shown beneath each named character on first appearance |

A watched scene is written in the frame of a place: x right, z out of its front, metres.
Draw it before believing it: `tests/scene_views.gd -- OUT world Low name:hour`.

## Writing the next scene

Give the player a reason to visit a person, an action they can perform there
and a question to carry away. Put essential evidence in something the player
can inspect or hear. A character can misunderstand it. The journal should be
precise about what has actually been established.

- **Zhou and Tian** want seed for spring and a son back from the wall. Lan wants a say in who leaves next.
- **Su Yin** knows the city by who buys a bowl, who buys two and who cannot pay.
- **Qing** knows more about angles than any of the guards telling stories about the Ghost.
- **Vega** has found work the city needs. **Pike** has done work he wishes he could undo.
- **Wu** thinks the palace ignored him. **Lin** knows what happens to letters on their way upstairs.
- **Dolan** hears Tang's signal after nineteen minutes. Tang has lived through a winter.

When adding a character, check the routes where they are absent. Keep the evidence
available if the speaker is gone. The cart driver's receipt has a solo scene for this reason.

## People
| | Who | Wants |
| --- | --- | --- |
| Old Tian, Auntie Zhou, Tian Lan | The farm | A spring. One son back. Somebody to stay |
| Su Yin | The teahouse | True things, and one hour without anybody else's voice |
| Wu Qing | The general's daughter, with a knotted string | To know who can do that. Then, whether he counts both columns |
| Vega, Pike, Owens, Captain Dolan | The team | The medic found a job. The engineer needs forgiving. Owens is under a post with his name on it upside down. Of Dolan there are three clicks on a radio |
| Ma Kuan, Novice An, Old Geng | Friends of the first version | As before |
| Captain Kou | Collects the tax in Stone Ford | More than he was sent for. `acts` in `missions.json` |
| Sergeant Hu, Captain Meng, Inspector Pei | The border | Horses. To go home. That the army is hungry |
| Yan, Wen, Sai Feng, Qi, Ping, Lu, Captain Rong | Yunjing | Up there nobody writes her down. One sentence of her own. An empty chair in the third row. To hear without two men behind him. Her husband. His son. His pay |
| Shen, Qiao, Jin, Wu, Lin, Cao, Zhao | Those who are to be dealt with | `court.json` |
| Grand Steward Cao | Behind them, until the capital | That it adds up |
