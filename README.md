# Veil of the Mandate

A single-player stealth game for desktop. A Delta Force marksman wakes above
Lingzhou's silk market in the first week of December. The radio is silent. Below, an
empire collects its winter taxes, and six people hold the city up.

Lingzhou and the Jade Dynasty are invented. What they are built from is not: Pingyao's
streets and walls, the Fogong pagoda at Yingxian, a real basin of the Taihang mountains,
scanned materials, recorded sound and measured light. The city is one continuous place.
Play in any order. Nobody has to die, and there is no final mission.

![The market street in the afternoon](docs/pictures/market.jpg)

| | |
| --- | --- |
| ![The rifle over the market](docs/pictures/lookout.jpg) | ![The market after dark](docs/pictures/night_market.jpg) |
| ![The grand canal](docs/pictures/canal.jpg) | ![Rain on the fourth day](docs/pictures/rain.jpg) |
| ![Talking to a dealer in the market](docs/pictures/talk.jpg) | |

It began as a [low-polygon prototype](docs/pictures/prototype.jpg).

## Run it

1. Install [Godot 4.7.2 Standard](https://godotengine.org/download/archive/4.7.2-stable/). Other versions are not tested.
2. Import `project.godot`. The first import takes about ten minutes, most of it compressing textures.
3. Press F5.

It needs a graphics card that runs Godot's Forward+ renderer (Vulkan, Metal or Direct3D 12).
It is tuned on an Apple M2 laptop. **Settings, Quality** trades shadows, reflections and lamps
for speed.

`tools/mac_app.sh` builds the game as an app for the Apple silicon Mac it runs on and puts it in
`~/Applications`. It needs Godot's export templates. The app is not notarized, so it is not for giving out.

From a terminal use `tools/godot.sh`, which picks the right version and keeps two runs from
getting in each other's way.

## Play

Walk among people in clothes that fit the place, and nobody looks twice. Carry a rifle
through a gate and everyone does. The opening teaches the rest in a few minutes.

| Action | Keys | Action | Keys |
| --- | --- | --- | --- |
| Walk, look, run | WASD, mouse, Shift | Draw or put away the rifle | F |
| Crouch, jump | C, Space | Scope, magnification | Right mouse, wheel |
| Use, climb, talk, take | E | Fire, reload | Left mouse, R |
| Map, people, papers | Tab | Field kit | B |

Every key can be changed under **Settings, Keys and buttons**, and gamepads work. There are three
save slots and one the game keeps itself.

## For developers

Start with [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), which says which folder does what and what
each promises the others. Then:

| Document | About |
| --- | --- |
| [docs/DESIGN.md](docs/DESIGN.md) | What the game is for, the city and its people |
| [docs/GAME.md](docs/GAME.md) | Rules, watch, story data, tests |
| [docs/KIT.md](docs/KIT.md) | How buildings are made and placed |
| [docs/NATURE.md](docs/NATURE.md) | Trees, hills, props, the rifle |
| [docs/PEOPLE.md](docs/PEOPLE.md) | Bodies, dress, faces, motion |
| [docs/SOUND.md](docs/SOUND.md) | Recordings, levels, what plays when |
| [docs/SOURCES.md](docs/SOURCES.md) | Where everything from outside came from |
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
