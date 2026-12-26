# Veil of the Mandate

A single-player open-world stealth game for desktop. A Delta Force sniper drives into a
sandstorm and wakes in a farmhouse under a mountain, an hour's walk and eleven centuries
from anybody he knows. By day he is a farmer's simple nephew with a barrow. By night, and
from the woods above the walls, he is what the city has begun to call the Lightning Ghost.

Lingzhou and the Jade Dynasty are invented. What they are built from is not: Pingyao's
streets and walls, the Fogong pagoda at Yingxian, a real basin of the Taihang mountains,
scanned materials, recorded sound and measured light. City and country are one
continuous place, and a garrison town on the desert's edge and a capital by a river can be travelled to. The campaign has five acts, each of its great men can be dealt with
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

It needs a graphics card that runs Godot's Forward+ renderer (Vulkan, Metal or Direct3D 12).
It is tuned on an Apple M2 laptop. **Settings, Quality** trades shadows, reflections and lamps
for speed.

From a terminal use `tools/godot.sh`, which picks the right version and keeps two runs from
getting in each other's way.

## Play

With [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) in Applications, run `sh tools/play.sh`.
It prepares the artwork, which takes ten minutes or more the first time, and starts the game.

Walk among people in clothes that fit the place, and nobody looks twice. Carry a rifle
through a gate and everyone does. The first act teaches the rest.

| Action | Keys | Action | Keys |
| --- | --- | --- | --- |
| Walk, look, run | WASD, mouse or arrow keys, Shift | Weapon wheel | hold Tab (mouse wheel: next of a kind), or 1 to 8 |
| Jump and climb, crouch | Space, C | Aim: hold, or tap to stay | Right mouse |
| Talk, search; hold: carry a body or a chest | E | Scope, three zoom levels | Enter |
| Hit; heavy blow; finish him | Left mouse; R; E | Fire or throw, reload | Left mouse, R |
| Block; counter and dodge | Right mouse, Space | Binoculars, night vision | V, N |
| Inventory, map, missions | I, M, J | Eat or use medicine | T |
| Grab; cut with the knife | F, Q | Throw the knife | G |
| Call the horse; lure a guard | H, L | All controls | ? |

Every key can be changed under **Settings, Keys and buttons**, and gamepads work. There are three
save slots and one the game keeps itself.

## For developers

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
