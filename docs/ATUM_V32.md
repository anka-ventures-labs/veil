# Atum World V32 cast in Veil

Source credits
and notices live in `people/v25/CREDITS.txt`, `NOTICE.txt`, and `APACHE-2.0.txt`.
No raw takes, reference photos, or workshop binaries ship here.

## The squad's faces

The owner chose who plays Eli's squad on 2026-12-31. The table is `SQUAD` in
`people/v32/cast.gd`, and everything else reads it from there.

| Person | Performer | Stands in without the private files |
|---|---|---|
| Danny Owens | p011 | p028 |
| Pike | p045 | p071 |
| Captain Dolan | p013 | p024 |
| Vega | lucia | Veil's own head f12 |
| Eli | lead, ships with the game | |

Install these four and nobody else, about 16 MB:

```sh
sh tools/play_cast.sh --squad               # downloads about 540 MB, fits, installs
sh tools/play_cast.sh --squad --from DIR    # installs packs that were made before
```

After that `sh tools/play.sh` shows them with no further step. They are ignored
files (`build/cast32/packs`, `people/v32/installed.json`), so an update leaves
them alone and `git status` stays clean. The other performers stay off: the game
puts on only whoever is in `installed.json`. **The repository is public. Never
commit a mesh, texture, picture or data of these four.**

`VEIL_CAST_WORK=/some/folder` puts the downloads and the temporary studio there
instead of on the Mac's own disk; it needs about 2 GB, on a disk in a Mac format
(APFS). On an exFAT drive make a disk image first.

Owens, Pike and Dolan are the performer himself: `person.gd:fit_market_actor`
takes body and face from the pack through `cast.gd:own`, with his height, girth
and arm set, and the distance loader leaves him alone. It also gives a person
whose role is one of the squad that person's face whatever id it was called
with, which is how Pike on the pier is the man from the back seat. Vega keeps
Veil's female frame and clothes and wears the face over them, from the first
frame in the truck and through every cut. With it goes a braid; under the helmet
`squad.gd:_braid` leaves only the part below the rim. She wears no glasses. In
the browser the four are sent for like the others, over the stand-ins.

Three things are put right as a pack is read, in `cast.gd`, so packs made
before need no new fit:

* `_whole_shapes`: the packs keep expressions as differences with zero normals,
  which Godot cannot store. The face went grey and glossy as the mouth opened.
  This one is for every performer.
* `_clear_mouth`: the fit kept two of the lower teeth, which stood alone in the
  open mouth. The squad has none, and neither do `lead` and the shipped faces
  that stand in for it: `fit_market_actor` takes them out of those too.
* `SKIN`: Owens's plain neck, ears and hands were lighter than his painted face.

Veil's combs were cut for a narrower head. `headwear.gd:crown(.., low)` brings
Vega's hairline down to her own, and `nape` closes her hair above the ears.

`person.gd:_find_eyes` finds the middle of the eyeball for the eyes to turn
about. The performers' eyes are all in one place, but each head they are put on
hangs a few millimetres higher or lower. With one fixed point Vega's irises went
under the white when she looked down. This one is for every performer too.
Dolan is 14 cm taller than his stand-in; `first_light.gd:_sit` lowers his hips
by 3.4 cm and leaves his hands and boots where they were.

To see them, drawn off screen with what a frame costs:

```sh
sh tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/squad_views.gd -- OUT storm#3 storm#22
```

## Play privately

Eli ships with the game. The other 99 performers are an optional local install.
Use Python 3.9+, Godot 4.7.2 Standard and a GitHub login with HTTPS
Git access to `anka-ventures-labs/atum-world-assets`. Allow several GiB of
free space for the temporary studio, imports and local game. The first run can
take several minutes. Run these from the Veil checkout.

| Command | Result |
|---|---|
| `sh tools/play_cast.sh` | Prepare and play the campaign or practice on desktop |
| `sh tools/play_cast.sh --web` | Build and open the [browser game](WEB.md) on a Mac |
| `sh tools/play_cast.sh --prepare` | Install or verify the private files without launching |
| `sh tools/play_cast.sh --squad` | Install only Eli's squad for the ordinary game, see above |
| `sh tests/check.sh squad32` | Check who plays whom and the fallback; needs no private files |
| `sh tests/check.sh cast32 first_light` | Check the packs (all, or the squad's four), costumes, rig, speech and campaign opening |

The Web build also needs the matching export templates, Pillow and Node.js.
Reopen `~/Veil-cast-browser/Play Veil.command` after the first Web build.
It uses loopback port 8767 and a separate browser save origin. The original
launcher stays on 8766. Run the build command again after updating the code.

The installer downloads only the required LFS volumes at the commit below, over
HTTPS with the GitHub login that git has. Git LFS itself is not needed.
Set `ATUM_SOURCE` to use a local checkout of that commit with those volumes
already pulled. Set `GODOT` to the executable if necessary. By default the
installer writes `build/cast32/packs` and `people/v32/installed.json`.
Both are ignored by Git. For a custom location export `VEIL_CAST_DIR` as
an absolute path when installing, playing and testing. The installer verifies
each ZIP on reuse. Run `python3 -B tools/workshop/cast32/build.py --rebuild`
to repair a damaged cache or to rebuild after changing the fit or shaders.

Keep the generated files and browser bundle private and noncommercial.
Ordinary release builds use tracked files and exclude the local cast. To return
to the base desktop cast, move the generated installed.json out of the checkout.
The installer can restore it from the local cache.

## Source and reproduction

* `anka-ventures-labs/atum-world` main `2f1f9be2f0c805907cf0bbf3632e67034420083c`,
  `feat/people` `cbef90f5f34261d838f867e4e51a471dd4cdb45e`,
  `feat/photo-humans` `5a777bd28948acd891edb8bd1aaf8b54fbc3680d`:
  `addons/anka_world/people` supplies a separate painted-atlas pipeline.
  Leave Veil's vendored `engine.lock.json` pin intact.
* `anka-ventures-labs/atum-world-assets` `studio/restore-v32`
  `a15490a649915a899644043464cea5a6bdea7335` is the cast source.
  `Restore.py` applies successive overlays; `Volumes.json.expected` identifies
  the final bytes, including inherited files. `Cast/app` alone is incomplete.
  In particular, Lead is one of three motion masters. V32 extends their
  system to 97 transfers, with shared guide families and pooled proportions.
  The 100 are authored characters with differing levels of detail.
* On a build host use a verified restored `v32/app` or just the four entries
  below under the same relative paths. For a sparse recovery read only the
  central directory and these ZIP entries using LFS HTTP byte ranges.
  Check each extracted SHA-256 against `Volumes.json.expected`. ZIP prefixes
  are `v25/app/` for the first volume and `Changes/` for the other two.

| Volume | App path | Purpose |
|---|---|---|
| 17-Hair-lead-00.zip | `hairdata/lead2.res` | short cut, paired strand ribbons |
| V26.zip | `hairdata/lead_silks26_1.res` | fine flyaways |
| V26.zip | `dermis25/lead.skin` | 1280² WebP pigment, 640² deflated RGBA detail |
| V27.zip | `kinetics27/performances/lead-run.dyn` | DY27 v2, 120 Hz, 90-tick cycle |

Use the pinned Godot 4.7.2 on a clean working branch. The bake reads Veil's
existing fitted Lead meshes (originals at `8574b41`), replaces their material
data in place and writes two additional resources. Reimport before testing:

```sh
tools/godot.sh --headless --script res://tools/workshop/lead32.gd -- /path/to/v32/app
tools/godot.sh --headless --import
bash tools/workshop/lint.sh
bash tests/check.sh fight flow practice traveller eli body first_light
mkdir -p /tmp/veil-test-eli
HOME=/tmp/veil-test-eli tools/godot.sh --fixed-fps 60 --audio-driver Dummy --script res://tests/eli_views.gd -- /tmp/veil-test-eli
```

The run is adapted from Atum V27 motion in V32. The data used in this
project was obtained from mocap.cs.cmu.edu. The database was created with
funding from NSF EIA-0196217. CMU-Mocap-SOMA conversion by tensimiku (2026),
https://github.com/tensimiku/CMU-Mocap-SOMA, dataset
https://huggingface.co/datasets/kakakim/CMU-Mocap-SOMA at
`9ce6c8b80e8d213b0531faab788366c02363062f`. Atum edited and retargeted
the takes. No raw motion for resale. See the snapshot's `app/CREDITS.txt`,
`app/physics29/CREDITS.md` and `authoring/anatomy32` for full provenance.

## Runtime boundary

* `game/player/player.gd:dress` → `game/main.gd:dress_tang` →
  `game/sets/squad.gd:on_road` → `people/person.gd:fit_market_actor`.
  Practice selects the uncovered Lead. `game/cinema.gd` uses the same
  wardrobe for doubles. `first_light.gd` uses `Squad.dress` for convoy and
  wake. Only Lead receives the strand groom. Save IDs,
  roles and clothing keys stay unchanged. `--legacy-moves` still bypasses
  fitting on the road.
* The Training Hall is a Linux single-precision lab with native motor and
  surface solvers. Its `addons/atum_motion/rig.gd` uses metres, +Y up, +Z
  front, 22 world rotation deltas. `performance.gd` reads 176 floats/frame,
  including contact sites. `fit32.gd` handles support changes for transfers.
  Veil's `people/v25/atlas.gd` and `anatomy.gd` already map 128 bind slots
  onto one skeleton with garment, roll and grip bones. Keep those proportions
  (1.78 m, girth 1.005) and the root turn to −Z. For run/run_fast the bake
  maps Lumbar/Spine/Chest to Spine/Spine1/Spine2, Head to the Head_2 alias,
  and left/right arm chains to Veil's names. Convert parent-relative
  quaternions at 60 Hz and match left-thigh lead phase. Veil keeps root,
  leg, finger and garment tracks. Walk, crouch, wading, ladder rungs,
  `game/riding/riding.gd` seat and mount IK stay with Veil. There is no
  separate free-swimming controller in this revision.
* `people/person.gd:_advance` switches to `people/v25/motion.gd` for
  Freeflow. Preserve the repertoire, paired throws, limb and weapon sockets,
  floor contacts, hit and recovery clocks. A laboratory kick has no Veil
  partner, interrupt, weapon or 64-move contact contract. No DY27 clip
  replaces a gameplay attack. Gun and first-person arm rigs stay separate.
* A sword or spear is in that driver only while the pose is `ready`, `sword`
  or `winded`. `idle` is a weapon carried in peace: the recorded gaits move
  Eli and `people/v25/carry.gd` closes his fist and keeps the blade on its
  line. `game/player/fight.gd` chooses between `ready` and `idle`.
* `people/v25/lead_body.res` retains eyes, teeth, ears, neck and hands.
  The iris caps get disc UVs in bind space and Lead's calibrated stroma dye.
  `lead_face.res` retains Blink, Brace, Speech, Smile, Round in that order,
  jaw hinge 0.171588, cheek weights and fitted chart. `first_light.gd` and
  `last_call.gd` animate these channels; combat drives per-person compression
  and flush. The three shaders in `people/v32` adapt `dermis25/materials.gd`,
   `skin.gdshader`, `iris.gdshader` and `hair25/lead26_close.gdshader` to
   Veil's scene lights and available vertex data. Calibration comes from
   `dermis25/pigment.json` and `dermis25/reflectance.json`; only Lead's
   constants are needed at runtime. The lab's UV2 anatomical
  masks, fixed lights, live guide solver and full-resolution fibres are
  omitted. The short cut follows Head rigidly. Disguises cover it, leaving
  the wristwatch, sleeves, helmets and garment weights under `Squad` and
  `people/v25/tailor.gd` control.

## Optional performers

The installer checks all 20 upstream batch receipts and uses the pinned LFS
object hashes and final source manifest. It applies the overlays needed by the
offline fitter to the studio scene. It does not run the Training Hall simulation.
The fitter transfers faces, eyes, skin, necks and hands to Veil’s male and
female bind positions. Clothing and period hairstyles stay with Veil. The three
run masters supply the upper body tracks. Each actor receives the run matching
its transfer record. The combat controller and hit timings stay in Veil.

`people/v32/cast.gd` maps 48 story identities, including squad members, and
reserves p095 for practice. No two share a performer. Old Shu has p024, whom
Dolan left; p016, p028 and p071 went to the crowd. The remaining 50 performers form two stable pools
for speaking or fighting extras. The director uses the camera, distance and
speech to select up to two additional close performers on Web or six on
desktop. On desktop at most two of the
six may be people merely walking by, within 10 m and in view (kept to 13 m),
after whoever talks or fights. Characters outside that selection use the existing
base appearance.
The player keeps Eli regardless of the selection. Save IDs are unchanged.

Only the digest index goes into the private Web PCK. The first full bake
produced about 388 MB of separate ZIPs with a 10 MiB cap per actor. The server
allows only versioned actor URLs. The client verifies length and SHA-256
before loading resources, then removes temporary files. It caches four
recent packs on Web and eight on desktop. Opening the browser practice menu
starts warming the four rotating partner packs, one at a time. Missing or damaged downloads leave
the base costume visible. Native resources and the index must come from a
trusted build. There is no public distribution of these new packs.

The cast suite checks identity coverage, facial channels, iris materials,
run clips, actor selection, clothing changes and restoration. It cannot
assess art quality or frame time on a target device. Check dialogue, eyelids,
wardrobe and contact poses in motion before broader release.
