# The story, and how it is told

Everything here is data in `game/story/`. This page says what it is for, so that new
parts fit. The words of conditions and results are at the head of `game/story.gd`.

## In a paragraph

A Delta Force team drives for home and a sandstorm takes the road. Sergeant Eli Tang wakes
in a farmhouse under Cloud Mountain, an hour from the walled city of Lingzhou, eleven
centuries from anybody he knows. The Tians have pulled him there on a door. When levy
men come for the seed grain he stops them from a ledge three hundred feet off, and
nobody understands what they have seen. *Dry thunder*, they say, then *the Lightning
Ghost*. By day he is a farmer's simple nephew with a barrow. By night he is what
officials think of before they reach for something. Behind each man who does harm
stands another, all the way up the avenue, and the last of them is not the Emperor.

## Acts

What they are to become is planned in [ACTS.md](ACTS.md). Acts 1 to 3 are built so. Acts 4 and 5 have
no places of their own yet: their missions are played in Lingzhou, so that the game can be finished.

| | Act | Main missions | At the end | What changes |
| --- | --- | --- | --- | --- |
| 1 | The Farm (Stone Ford) | Waking Up. The Other Soldier. Get Your Gear Back. The Tax Captain | Captain Kou: shoot him, frighten him off, fight, pay, or do nothing | His orders carry the seal of the city. The village calls the player the Ghost |
| 2 | The City (Lingzhou) | Into the City. The Teahouse. The Secret Ledger. The Magistrate. A Familiar Bandage. The Arrest List. Poisoned Salt. The Salt Merchant | Jin Luo: from Kiln Knoll, close by, in public, or for ransom | Salt gets cheap. In the palace Steward Cao puts the Ghost on a list, and General Wu's soldiers march out to the east road |
| 3 | The Border (Last Well) | The Border Road. Last Well. The Pay Caravan. The Letters That Were Never Sent. The Captain in the Cell. General Wu | General Wu: from Red Bluff, in a duel, with his own letters, or by his soldiers | The army goes home, or falls apart. The road is open |
| 4 | The Palace | The Censor. Pike in the Palace. The Hidden Grain. The Emperor. The Man Behind It All | Grand Steward Cao | Everybody above the city |
| 5 | The Storm Returns | The Storm Returns | Nobody: go home, or stay | The end |

In Act 2 one thing leads to the next: Shen's ledger names Jin, the porter's bandage leads to Vega, her
patients have burned mouths, and the salt that burned them is Jin's.

In Act 3 the palace's man in the camp, Inspector Pei, robs the army of its pay and keeps the general's nine letters, so
that hungry men will march on Lingzhou. Wu does not know it. Roshan's caravan brings the pay, Nara knows who is in the
camp, and Captain Meng sits in a cell for asking to go home. Pei's orders have the seal of the palace and no name. Lin Yue knows the
hand, and with her Act 4 begins.

Titles, places, bosses and how each can end are the `acts` of `missions.json`. The last mission of an Act has its
boss. A scene that `ends` "act 2" closes the Act, and `next` says what follows a scene.

Asides of Act 3, all at Last Well: a hideout, Sergeant Hu's lessons, the men at Wolf Well, the toll post, Doctor Ning's medicine.

Asides: Fen's tools and Zhen on the mountain in Act 1, a shelter, Ma Kuan's stamp, Little Fish, Old Geng's son, three chapters each with
Lan and Su Yin, three with Wu Qing, and papers left under a stone by people who want the Ghost.

## Rules for writing it

- **Nobody is only a villain.** Shen steals and guards the road with it. Jin is the only door
  because every other was shut. Cao kept a city alive on fear and arithmetic. There is a paper that tells the other side of each.
- **Every one of the great can be dealt with alive**, and each way is told afterwards by the street, the prices and the epilogue.
- **A mission is never failed for good.** A step that can be lost says what happens then, and the story goes on worse.
- **Things have dates.** `in 60 fate qiao taken` runs in the background. The player can be late.
- **Dry, short, kind.** People talk about food, feet and money while they mean something else. No speeches, no "chosen one".
- **Love.** Lan (26), Su Yin (34) and Wu Qing (28) are grown women with work of their own and an opinion of him. Affection comes from what he does
  and pays attention to, they may say it first, a no is taken well on both sides, and a scene ends at a kiss or at the door.
  He can be with several, as was usual then, and marry them; each wants to hear of the others from him. So do Fen (30) and Zhen (27) in Stone Ford, Mei (29) and Hua (31) in the city, each with a short mission of her own first, and Yun (28), who has none. At Last Well there are Roshan (31), Nara (28) and Doctor Ning (33), each after a mission.

## How it is told, from quiet to loud

| Means | Where | Use it for |
| --- | --- | --- |
| Remarks | `remarks.json`, `game/people/remarks.gd` | One line in passing: his clothes, his elbows, the hour, the news |
| Overheard talk | `gossip.json`, `game/people/gossip.gd` | Two or three people, a few lines. With `must`, a mission waits for it to be heard |
| Talk on the way | `banter.json`, `game/scenes.gd` | Whoever walks with him. A road is never silent |
| Questions | `questions.json` | What a man says who is held from behind |
| Talks | `talks.json` | Choices, face to face |
| Papers | `papers.json` | What people wrote down and should not have |
| Stages | `scenes.json`, `game/scenes.gd` | People put somewhere for the player to deal with as he likes |
| Watched scenes | `cutscenes.json`, `game/cinema.gd` | Meetings, deaths, turns. Under half a minute, and always to be skipped |
| Pages | `tales.json` | A thought on black, a voice in the storm, the name of an act |

A watched scene is written in the frame of a place: x right, z out of its front, metres.
Draw it before believing it: `tests/scene_views.gd -- OUT world Low name:hour`.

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
| Shen, Qiao, Jin, Wu, Lin, Zhao | Those who are to be dealt with | `court.json` |
| Grand Steward Cao | Behind them | That it adds up |

## Open threads

Who keys the radio. Whether the storm can be chosen. What the southern merchant does with six chests, if he got away.
