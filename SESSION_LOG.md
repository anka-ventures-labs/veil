# Session log

## 2026-12-23, branch `feat/lingzhou`: from prototype to the full game

Goal: the whole of Veil at the visual level of Wanderlust and Mirasa, on Atum
World's engines, starting each thing from scans, manuals and measurements.

Decided:

- Forward+ on Metal with BPTC textures. The Compatibility renderer of the
  prototype cannot carry the light rig.
- One shared material for everything built: two arrays of twenty scans.
- The city is data, `city/plan.json`, written and checked by `city/plan.py`.
  The check covers overlaps, buried chests and beats that cross a wall.
- Weather follows from the date, so saves hold only the hour and day.
- The rifle is the model made in Atum World's weapons thread (CC BY, credit
  must show), not one of our own.

State: see `git log`. World, light, ground, water, weather and assembly are in.
Kit, people, trees and props, gameplay and sound are being built in parallel.

Traps: the first import of `art/materials` takes about six minutes. Godot on
PATH may be 4.8; use `tools/godot.sh`. Disk on the build Mac is nearly full.

Published the same evening at the owner's word: public, all rights reserved,
`anka-ventures-labs/veil`, so that checks run on free GitHub runners. Push
branches by name. Never `git push --all` or `--mirror`: T3 keeps snapshots of
unfinished work under `refs/t3`.

Since assembly the weapons module is Atum World's own from `main`, noted in
`engine.lock.json`. Shots now hit a solid they start inside; a pierced shot goes
on from 2 cm past the far face, so paper, cloth and wood still let it through.

### Assembled, 24 December

Every building, prop, tree and hill stands, and the game runs in it. All nine
suites pass in the greybox and in the real city (`PLACE=world sh tests/check.sh`).

- Rooms are furnished from the kit's marks (`world/dressing.gd`, table `AT`). By
  day the lamp pool lights them from their windows, by night from their lamps.
- The kit offers a post at every wall module and shop. `POSTS` in
  `game/watch/watch.gd` says which are manned: 88 guards, not 323. Shop posts and
  the places behind stalls belong to sellers.
- Navigation synchronises at load. Left to threads, the first seconds had no map.
  Its surface lies up to 0.4 m over the floor; put people down with a ray.
- Courtyard gates moved out 0.8 m, since a side wing blocked four of them.
- Three papers lay in houses that are sealed. `game.spot()` now falls back to the
  porch bench, then the door.
- The mansion's board read 大和, which is Japan. It is 太和 now, and the
  pavilion's 和風 is 風和.
- Guards speak the recorded line and the subtitle is that line's meaning.
- Credits page from `tools/credits.py`. Run it after changing `sound/recipe.json`.

### Frame times by tier

`tests/game_pace.gd` measures six views. With the build Mac busy indexing:
Low 11 to 18 ms, Medium 15 to 31, High 20 to 55. High is not for a fanless
laptop, so first runs there start on Medium. Measure again on a quiet Mac.

- Bare twigs by noise below High, saving 7 ms on the avenue. Soft lamp shadows
  from High up, saving 3 ms at night. Lanterns on one string share a light: 837
  lamps became 634, and 20 lights fill the night market that wanted 28.
- Blown leaves lay in a straight row: the shader took the eye from the node's
  matrix, which a MultiMesh does not give. It is a uniform now (`Trees.gather`).
- A willow's trunk beside the camera filled half the picture. Bark within 1.1 m
  of a camera over the shoulder fades out; with the rifle up it stays solid.

### Seen in play, and put right

- A body never left the place where it fell: `stride()` put it back every
  frame, so carrying and hiding only looked right to the old test. The fallen are
  not walked any more; `tests/game_social.gd` follows one on the shoulder.
- It never rained. The noise behind the weather keeps between 0.3 and 0.7 and
  the thresholds lay above. Now an hour in ten is wet, never the first evening.
  Overcast noon is exposed as a camera would, and hills take the deck's grey.
- A takedown lines the two people up (0.42 m, facing one way). Reloading shows
  the magazine and both hands. The spent case is the real one, and falls.
- People take the world's light field (`people/stock.gd`, `bind`).
- Tests save as `test_veil_*.save`, apart from anyone's campaign.
- Licences: five motions are CMU's, free in a sold game, not for resale as data.
  Lettering on props is drawn with LXGW WenKai TC (OFL covers the font, not
  pictures made with it). Both are on the credits page.
- War drums hang in the lookouts, and a runner had no way up: he stood at the
  foot for ever and the hunt with him. `walker.climb()` takes him up and down.
- A guard with a drawn rifle in front of him no longer turns away at a scream.
  One who cannot reach the last place he saw you gives up after 20 seconds.
- Conversations have their own camera (`view.gd`, `_converse`).
- Exported for macOS as a pack (no templates are installed on this Mac) and run
  from an empty folder: it plays. 895 MB, 720 MB zipped, over the 600 MB goal.
  Nearly all is textures; the shared surfaces are 224 MB and the rifle about 50.
  `build/` and `docs/` no longer slip into exports.
- Faces were rebuilt from Chinese head measurements, with hair in strands
  (docs/PEOPLE.md). The player's town robe is a mid indigo (`people/person.gd`):
  the drawn dye was nearly black and hid its folds, seen from behind all game.
- The talk camera moves to whichever side has nobody standing in front of the
  face (`view.gd`, `_clear`).
- GitHub's Linux checks pass on this branch in 13 minutes, without a cache.

### 24 December, checkpoint review

- Load offers the prototype campaign read-only. Its lookout, streets, chests
  and watch no longer exist. Start on the new lookout on day one, keeping
  the hour, kit, health, shelter by index, tracked mark and six vacancies.
  Old favour becomes a penalty from neutral in each ward. Timers, position,
  camera and alerts start fresh. Only the six deaths were recorded.
- A bad slot no longer replaces its good backup. Each campaign starts its own
  autosave clock. Loads restore ladder holds, fallen townspeople, Jin after a
  ransom and guard identities even when reserves came before martial law.
  Gate hinges now keep their original angle across campaigns.
- Drowning goes through the death rules. Hidden story characters wake unless
  held for ransom. Dismissals during a grab or conversation, a missing key
  binding and cutting the last drum could raise script errors. A guard now
  leaves a search when time runs out even on a long route.
- Added Microsoft's Rocketbox notice, included licence files in each preset
  and credited rifle changes and attribution terms in the game. Checked all
  51 named recordings against the recipe. Rebuilt the plan and paving in a
  temporary folder, both byte-identical. Reproduced gameplay failures in the
  isolated suites, then checked fixes with Godot 4.7.2 and synthetic saves.

The checkout action in `checks.yml` is pinned to its commit, as the review asked.

### On the laptop, 24 December

Merged as pull request 2. `tools/mac_app.sh` packs the game into Godot's own
Mac player and installs it in `~/Applications`, 956 MB. Godot's own export
refuses Apple silicon without a second, ASTC copy of every texture; these Macs
read BPTC. Signed for this Mac only. Seen starting and playing from the app.

First hour on the laptop:

- The first hint says to stand at the rail and look through the scope, and whoever
  did was seen from below in 24 seconds and hunted. While the hints last nobody
  looks up at the first platform, unless a shot is fired (`opening.sheltered()`).
  `tests/game_slice.gd` now lingers there for a minute.
- Laptops start on Low. In the installed app on the M2, first view, 1280x720 on a
  dense screen: Low 18 to 20 ms, Medium 27 to 31, and little to tell them apart.
- In the installed app: a campaign starts, saves by itself after 75 seconds and
  saves when asked.
