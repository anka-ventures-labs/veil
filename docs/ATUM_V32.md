# Eli / Atum Training Hall V32

Private prototype. Keep the art, performances and review captures private.
The source terms in `people/v25/CREDITS.txt`, `NOTICE.txt` and `APACHE-2.0.txt`
still apply. Clear the likenesses, reference art and recorded material before
distribution. No raw takes, reference photos or workshop binaries ship here.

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
  wake. Only Lead receives the extra animation library and groom. Save IDs,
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

## Rollout budget (proposed, before adding any more actors)

1. Use the snapshot's `.agents/skills/atum-cast/SKILL.md`, `pipeline/batches.json`
   and `tests/batches` receipts. Start with the remaining Veil-priority
   performers, five per batch (last partial). Record numeric ID, role, source
   hashes, master, lengths, eye and jaw calibration, groom, compatible outfit
   and licence status. Validate identities against the directory and reject
   unapproved substitutions. The current fitted path asserts a male skeleton;
   build and test the female wardrobe/bind mapping before assigning those roles.
2. Share the animation masters, materials and guide families. Bake actor
   differences offline; deduplicate neutral topology and common rig data before
   scaling up. Keep ordinary crowds on Stock LODs. Use a measured budget of
   at most two detailed speakers on Web initially; start with 512² background
   atlases, 1024² population leads and 1280² principals. Measure actual
   GPU memory, peak WASM heap and frame time before raising concurrency.
3. Eli's four resources total 10,491,407 bytes versus 8,480,674 before.
   At this size 99 more would add roughly 991 MiB. Cap additional base Web
   PCK growth at 5 MiB for roster metadata and shared assets. Keep optional
   character packs outside `res://` during the base export (`all_resources`
   otherwise includes every `.res`). Target ≤10 MiB per detailed character
   and ≤20 MiB per district download, measured after packing. Veil's existing
   16 MiB HTTP pieces alone do not provide demand loading.
4. Export non-overlapping, versioned supplemental PCKs. Fetch only required
   packs before entering a district or scene, verify manifest digests, mount
   with `ProjectSettings.load_resource_pack(path, false)` and use stable
   actor-specific paths. Release scene resource references at transitions;
   mounted packs persist for the process. Keep a bounded download cache and
   test memory after repeated travel. Preserve old roles on missing packs;
   require the correct actor for review, never silently sign off a fallback.
5. Gate each batch on both renderers: profile, eyelids, speech, grip, stair
   and saddle contacts, kicks, throws, reactions, outfit swaps and save reload.
   Capture actual PCK deltas and worst-case frame times. Keep release rights,
   Web gameplay testing and art approval separate from numerical fit receipts.
