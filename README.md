# Veil of the Mandate

A single-player stealth sandbox for desktop. A Delta Force marksman wakes up above Lingzhou’s silk market. The radio is silent. Below him, an empire collects its winter taxes.

Lingzhou and the Jade Dynasty are fictional. This playable prototype takes place in one continuous walled city inspired by ancient China. Play in any order. There is no compulsory kill list or final mission.

## Start

Extract the whole archive. On Windows, run **Veil.exe**. On Linux x86-64, run **Veil.x86_64**. Keep **Veil.pck** beside the executable. On macOS, open the included app. The builds are independently packaged and have no commercial signing certificate or Apple notarization. If your platform blocks the build, you can run the project in the official Godot editor.

For the source project, import **project.godot** into [Godot 4.7.2 Standard](https://godotengine.org/) and press **F5**. The level, models and audio are generated at startup. The editor scene starts with a single root node. Allow a few seconds for construction.

## Your first evening

1. Press **Tab** to read about the six people at the center of the city. Select a name to track that person. The gold diamond on the compass points toward them. The map also tracks a trader and the nearest unclaimed hideout.
2. Walk to the chest on your lookout and press **E**. Return to the middle and press **E** to descend. Six lookouts have ladders. You can leave a platform by jumping, too.
3. Follow the gold dots on the map for supplies. Chests refill after 105 seconds of play. Trade near the striped market awnings or press **B** to craft rounds, fictional thunder charges and medical supplies.
4. Find a green flag. Spend 7 timber and 4 salvage on a shelter. Choose carefully, since you can claim just one of three sites. The bunker upgrade costs another 12 timber and 8 salvage. Holster your rifle there to conceal yourself and craft ammunition at half cost. Rest or wait for moonrise when the watch has lost you.
5. Draw the rifle to switch to first person. Holding the scope over a person reveals their identity. A shot can bring the watch even if you miss. The five diamonds show your wanted level. Red arcs warn of incoming attacks.
6. Break line of sight, holster the rifle and walk among civilians. A trusted stranger can blend into a crowd. The search runs down faster while concealed. Darkness reduces the watch's sight range. You can listen to residents and offer aid to restore lost trust.

## Controls

| Action | Keyboard or mouse |
| --- | --- |
| Walk, look, run | WASD, mouse, hold Shift |
| Crouch, jump | C or Ctrl, Space |
| Draw rifle or holster | F |
| Scope, magnification | Hold right mouse, wheel for 4× or 8× |
| Fire, reload | Left mouse, R |
| Thunder charge | G while armed and aiming within 30 m |
| Interact, climb, gather, trade, talk | E |
| Field kit | B |
| Map and court dossier | Tab or M |
| Navigate and choose | Mouse or arrows and Enter, number keys |
| Pause or close a menu | Esc |
| Save, fullscreen | F5, F11 |

One local campaign slot persists your inventory, home, political outcomes, wanted level, location, time and depleted chests. Save manually with **F5** or use **Save & quit** in the pause menu. Automatic saves occur in quiet periods and after trade or construction. Individual patrol routes, guard casualties and civilian placement reset on load. Getting caught costs up to five coins and sends you to your hideout or initial tower.

## Scope of this build

This is a stylized low-poly prototype. Most buildings are exterior scenery. The economy and court respond through six authored events. For example, removing a commander slows pursuit, while the emperor's death brings additional patrols. The sandbox continues after all six offices fall vacant. Construction uses preselected sites and two building stages. Rifle bullets and guard bolts have travel time. A bullet takes a quarter of a second to 200 m and falls 9 cm there with the scope zeroed at 100 m, so lead a walking target by about 34 cm. Crafting is an abstract resource exchange.

## Project guide

- **game.gd** handles camera modes, movement, actions, resources, sound and saves.
- **city.gd** builds the street grid, landmarks, cover, shelters and the dusk-to-night cycle.
- **population.gd** holds court data, movement, detection, searches and reinforcements.
- **addons/anka_world/weapons** is the rifle: flight, action and recoil. Copied unchanged from anka-ventures-labs/atum-world at a5b38708638b2f8db6bf264ac2486d16f4371b44. Change it there. Its data sheet holds the numbers, and `rifle_sheet()` in game.gd holds Veil's own.
- **geometry.gd** and **figures.gd** build original meshes and animated character rigs.
- **interface.gd** draws the HUD, scope, map and menus.
- **export_presets.cfg** contains the desktop presets. Install matching Godot export templates before exporting.

After importing, run **tests/check.sh** from Linux with Godot on PATH. It isolates test saves under the project’s ignored .godot directory. The checks cover camera changes, firing, escalation, escape, construction, trading, court events, saves, public trust and projectiles.

Godot Engine is distributed under the MIT license. See **GODOT-LICENSE.txt** and [third-party notices](https://godotengine.org/license/). Noto fonts are distributed under the SIL Open Font License. See **fonts/LICENSE.txt** in the source or **FONT-LICENSE.txt** beside the application.

## Licence

Copyright 2026 Anka Ventures. All rights reserved. The repository is public to be read, not to be reused: see [LICENSE](LICENSE).
