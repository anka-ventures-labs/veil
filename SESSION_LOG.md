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

To do at assembly: take the weapons module from Atum World once its PR 20 is
merged (reviewed at 1595395), with its commit in `engine.lock.json`. Shots
then hit a solid they start inside. `game/player/rifle.gd` sends a pierced
shot on from 2 cm past the far face, which is outside, so it should hold: check
paper, cloth and wood after the update. `props/rifle_moves.gd` then goes.
