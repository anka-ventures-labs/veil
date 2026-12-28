# Veil of the Mandate

A single-player open-world stealth game for desktop. A Delta Force sniper drives into a
sandstorm and wakes in a farmhouse under a mountain, an hour's walk and eleven centuries
from anybody he knows. The family that saved him has already paid its winter tax.
A captain comes to collect it again, carrying a drawing of the three red stitches
on their seed sacks. In Lingzhou, people start telling stories about a Lightning Ghost.

Lingzhou and the Jade Dynasty are invented. What they are built from is not: Pingyao's
streets and walls, the Fogong pagoda at Yingxian, a real basin of the Taihang mountains,
scanned materials, recorded sound and measured light. City and country are one
continuous place. The caravan road leads to Last Well, and a grain ship takes you to Yunjing. The campaign has five acts, each of its great men can be dealt with
alive, and the city remembers how it was done.

![The market street in the afternoon](docs/pictures/market.jpg)

| | |
| --- | --- |
| ![The rifle over the market](docs/pictures/lookout.jpg) | ![The market after dark](docs/pictures/night_market.jpg) |
| ![The grand canal](docs/pictures/canal.jpg) | ![Rain on the fourth day](docs/pictures/rain.jpg) |
| ![Talking to a dealer in the market](docs/pictures/talk.jpg) | ![The city from Kiln Knoll](docs/pictures/knoll.jpg) |
| ![The storm in the opening](docs/pictures/storm.jpg) | ![The way to the next goal](docs/pictures/guide.jpg) |
| ![The farm under Cloud Mountain](docs/pictures/farm.jpg) | ![A scene on the ledge at dusk](docs/pictures/ledge.jpg) |

The last five were drawn in software at the lowest quality.

It began as a [low-polygon prototype](docs/pictures/prototype.jpg).

## Run it

1. Install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/). Other versions are not tested.
2. Import `project.godot`. The first import takes about ten minutes, most of it compressing textures.
3. Press F5.

The native game uses Godot's Forward+ renderer (Vulkan, Metal or Direct3D 12).
It is tuned on an Apple M2 laptop. **Settings, Quality** trades shadows, reflections and lamps
for speed.

From a terminal use `tools/godot.sh`, which picks the right version and keeps two runs from
getting in each other's way.

### Play in a browser on a Mac

Double-click **Play Veil.command** inside `~/Veil-browser` with Node.js 20+ installed.
It starts a local server at `http://127.0.0.1:8766/` and opens the game. Use a
desktop browser with WebGL 2, keyboard and mouse. Click the game to recapture the
pointer after Escape. Use the browser's full-screen control. Save before closing
the tab. Browser saves live in site storage for this address and browser profile;
clearing site data can erase them. The desktop game keeps separate saves.

To rebuild and launch, install Godot 4.7.2 Standard, its **non-threaded Web release**
template, Python 3 with Pillow and Node.js 20+, then run `sh tools/play_web.sh`.
For building only, run `sh tools/web/build.sh`. See [browser packaging and checks](docs/WEB.md).

## Play

With [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) in Applications, run `sh tools/play.sh`.
It prepares the artwork, which takes ten minutes or more the first time, and starts the game.

Walk among people in clothes that fit the place, and nobody looks twice. Carry a rifle
through a gate and everyone does. The first act teaches the rest.

| Action | Keys | Action | Keys |
| --- | --- | --- | --- |
| Walk, look, run | WASD, mouse or arrow keys, Shift | Weapon wheel | hold Tab (mouse wheel: next of a kind), or 1 to 8 |
| Jump and climb, crouch | Space, Option (Alt) | Hold to aim or tap to stay aimed | Right mouse |
| Talk, search, hold to carry a body or chest | E | Scope, three zoom levels | Enter |
| Strike, heavy strike, finish | Left mouse, R, E | Fire or throw, reload | Left mouse, R |
| Counter, guard, dodge | Tap C, hold C, Space | Binoculars, night vision | V, N |
| Inventory, map, missions | I, M, J | Eat or use medicine | T |
| Grab, quick knife cut | F, Q | Throw the knife | G |
| All controls | ? | Whistle, call horse, quick throw | L, H, G |

Steer a strike with WASD. **Tap C to counter** a normal attack, or hold C
to guard. With empty hands (1), wait for the gold ring and tap C to catch
a spearman’s arm and drive a knee into his body. Against a captain, you’ll
turn his sword aside and strike with your palm. **Space dodges** red attacks.
Outside a fight, Space jumps or climbs. To finish a staggered opponent, press
E. You can also finish when all eight bars fill. Empty hands spare his life.

Try **left click → F → R**. As the punch lands, catch the guard’s arm and
drive a knee into him. After F you can also left click for an elbow, tap F
again to throw him, or use Q for a knife cut. **Q can kill.** Follow a cut
with R to drive your shoulder into him. You can queue the next two different
moves during a strike. Steer a punch away to switch opponents. F from a
standstill outside a brawl still attempts a hold, which a guard facing you
can resist.

**Aim a throw.** In a brawl, press **F** to trap an arm. Hold **WASD** toward a
second fighter or a wall and tap **F** again. You can release the keys as soon
as you press them. With no direction, the opponent goes over your hip.
A second fighter can dodge out of the way. A bench catches the legs, a wall
stops the body, and a tumble down steps leaves the opponent open. In a crowd
the camera widens to show a new threat. You can turn off **Fight camera**
under **Settings → Fighting**.

**Street fights.** Put your weapon away with **1**, face someone on foot
and hold **C**. A gold marker shows who you picked. Check the cost, then
left click for a jab or press **R** for a heavy opener. Release C to back
out. A stray punch or a buffered combo won’t drag a bystander into the fight.
Friends can fight back and yield. You can talk to them afterwards.

| Who you challenge | What happens when you land a punch |
| --- | --- |
| Drunk townsman | 1 coin for the whole group. No loss of trust. |
| Other townspeople | 3 coins and 1 local trust. A guard who sees it investigates. |
| Guard | The watch can pursue you. The usual arrest and alarm rules apply. |

The charge is capped at the coins you carry. From **16:00 to 22:00**
look for drinkers on market streets, alone or in groups of three or four.
Walk away when they warn you, or stand your ground. If they start it,
defending yourself with your fists is free. A witnessed knife attack still
counts as armed assault. A street fighter can leave you bruised at 1 HP.
Guards and weapons remain dangerous.

**Four-on-one brawl.** Run `sh tools/play.sh --spar --brawl` to practise
against four drinkers in the market. Steer your next punch with WASD,
counter with **C** and dodge red attacks with **Space**. Press **Enter**
for another round. Practice leaves your campaign alone.

The five acts have 29 main missions and 41 side stories. The campaign takes you to Yunjing in Act IV, then back to Lingzhou for the hearing and Stone Ford for the storm.

**Market practice** starts a four-guard fight with all seven techniques unlocked. You start empty-handed and can equip a pair of swords from the weapon wheel. From the
project directory run `bash tools/godot.sh -- --spar`. For six guards, run
`bash tools/godot.sh -- --spar --surround`. Start with the guard on the left
and turn to the guard at your right shoulder. Press Enter to restart the same
round. Practice has separate save slots. Return to the title screen to access
your campaign.

**Pressure practice** pits you against sixteen guards in one fight. Run
`sh tools/play.sh --spar --pressure`. Six guards start in the market.
As you drop them, pairs run in from opposite ends of the street. The number
at the top right includes everyone still to come. The guards surround you,
but only one starts a melee attack at a time.

A circle over a guard means you can counter his blow. A red diamond means
you need to dodge. When the fight slows, press the button shown near the
bottom of the screen before the bar runs out. The prompt follows your bindings. By default,
counter with **C** or **LT** and dodge with **Space** or **A**. In Fighting
settings, switch off **Fight lighting** to keep the street evenly lit, or
**Slow motion** to play at full speed. The prompts stay visible either way.
**Impact shockwave** controls the ripple around strong hits. Set **Camera
shake** to zero to remove rotation or turn off **Fight camera** to remove
the automatic zoom and framing. See the [combat design notes](docs/COMBAT_FEEL.md)
for timing, references and ways to compare the effects.

For a dodge, hold a direction or release movement to slip sideways. Tap attack
during the step to hit back as your foot plants. Steer that tap toward
another guard to keep moving through the crowd. A counter or a well-timed
dodge keeps your place in the punching sequence. Taking a hit breaks the combo.

With empty hands, tap left mouse for a jab, cross, kick, hook, body shot and
uppercut. To switch opponents, hold a direction toward the next guard and
tap attack while the first punch is still landing. You can release the keys
straight away. The first hit lands before you turn, and a sharp turn can
bring the outside fist around into the second guard. At three combo points
you can cross the group in a single strike. Time one press as the
last move recovers to score double. Try R followed by left mouse for a kick and
uppercut. Once Sai Feng teaches you the hip throw, it replaces that uppercut. With two swords in your bag and one drawn, light, light, heavy uses both blades.

Every key can be changed under **Settings, Keys and buttons**, and gamepads work. There are three
save slots and one the game keeps itself.

## For developers

[Current story](docs/STORY.md) · [Story and combat review](docs/STORY_AND_COMBAT_REVIEW.md)

Start with [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), which says which folder does what and what
each promises the others. Then:

| Document | About |
| --- | --- |
| [docs/STORY.md](docs/STORY.md) | The campaign and every way it is told |
| [docs/DESIGN.md](docs/DESIGN.md) | What the game is for, the city and its people |
| [docs/GAME.md](docs/GAME.md) | Rules, watch, story data, tests |
| [docs/KIT.md](docs/KIT.md) | How buildings are made and placed |
| [docs/NATURE.md](docs/NATURE.md) | Trees, hills, props, the rifle |
| [docs/PEOPLE.md](docs/PEOPLE.md) | Bodies, dress, faces, motion |
| [docs/SOUND.md](docs/SOUND.md) | Recordings, levels, what plays when |
| [docs/SOURCES.md](docs/SOURCES.md) | Where everything from outside came from |
| [docs/HANDOVER.md](docs/HANDOVER.md) | Where everything stands, and what comes next |
| [SESSION_LOG.md](SESSION_LOG.md) | Decisions, traps and what is left |

After changing `city/plan.py`:

    python3 city/plan.py                                        # checks and writes the plan
    tools/godot.sh --headless --import                          # the ground's paving is a picture
    tools/godot.sh --headless --script res://tools/navigate.gd  # where people can walk

Test with `sh tests/check.sh`. Pull requests run it on Linux.

## Licence

Copyright 2026 Anka Ventures. All rights reserved. The repository is public to be read, not to be
reused: see [LICENSE](LICENSE).

Works by others keep their own licences and are listed in [docs/SOURCES.md](docs/SOURCES.md) and on
the game's credits page. Godot Engine is under the MIT licence, see [GODOT-LICENSE.txt](GODOT-LICENSE.txt).
The Noto fonts are under the SIL Open Font License, see [fonts/LICENSE.txt](fonts/LICENSE.txt).
