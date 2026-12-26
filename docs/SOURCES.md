# Sources

The game is all rights reserved (see LICENSE). What it takes from outside is
CC0, MIT, CC BY, OFL or public domain, and keeps its own licence. Credits
marked **show** must appear in the game's credits.

| What | From | Licence |
| --- | --- | --- |
| Engine modules in `addons/anka_world` | Atum World, commits in `engine.lock.json` | All rights reserved, Anka Ventures, used here by its owner |
| Twenty scanned surfaces in `art/materials` | [Poly Haven](https://polyhaven.com), names in `tools/sources.json` | CC0 |
| Cloud decks `art/sky/low.webp`, `high.webp` | Poly Haven `kloofendal_48d_partly_cloudy_puresky`, `evening_road_01_puresky`, flattened by Atum World's `tools/cloud_deck.py` for Wanderlust | CC0 |
| Overcast sky `art/sky/overcast.webp` | Poly Haven `kloofendal_overcast_puresky`, from Wanderlust | CC0 |
| Yunjing: its land, horizon and buildings | Made here (`places/capital/*.py`, `city/kit/capital.py`). Dimensions from published figures named at the head of `city/kit/capital.py`, and there also what was looked for and not found | none needed |
| Last Well: its land, horizon and buildings | Made here (`places/border/*.py`, `city/kit/fort.py`). Dimensions from published figures named at the head of `city/kit/fort.py`; photographs looked at, nothing copied | none needed |
| Buildings | [SOURCES_kit.md](SOURCES_kit.md) | |
| People | [SOURCES_people.md](SOURCES_people.md) | |
| Trees, hills, props, guns | [SOURCES_nature.md](SOURCES_nature.md) | |
| Horses, mule, ox | below | CC BY 4.0, **show** |
| Sound | [SOURCES_sound.md](SOURCES_sound.md) | |
| Fonts | `fonts/`, licence files beside them | OFL |

## Animals

Both files come from Sketchfab by way of
[Objaverse](https://huggingface.co/datasets/allenai/objaverse), which carries models that
their makers put under Creative Commons. The licence was read at the maker's own page, by
Sketchfab's public interface, on 25 December 2026. `animals/make/sources.json` pins the
files; they are not in the repository.

| What | Maker, date | Licence | SHA-256 of the file |
| --- | --- | --- | --- |
| [FREE Horse 3D model](https://sketchfab.com/3d-models/free-horse-3d-model-e4ebd72418bb4256b04d0adca6324cdd): the body of `pony`, `courier`, `war` and `mule` | DinoReplicas, 7 September 2022 | CC BY 4.0, **show** | `75ffd9c7a76d875868182fb01d0307141a80b4d0502a7c10ca1f2a8b5a1c6e69` |
| [Cow / Vaca](https://sketchfab.com/3d-models/cow-vaca-4fe5e63b33074b9892285f452820307a): the body of `ox` | felipepresenza, 5 October 2021 | CC BY 4.0, **show** | `9b7ea44d07122a8219da791cacf627dcad74f1460a17f699bfea32ffd189244d` |
| Bones, weights, proportions of each kind, mane, tail, horns, saddles, bridles, coats, every motion | Made for the game in `animals/` | ours | |

Changed: seams of the sculpture smoothed, teeth and hooves thinned, the bodies stretched to
each kind, the udder taken off the cow.

Looked at and turned down: "Horse test" by rtep_zip and "Horse" by icenvain (nothing says
where the mesh is from), "Animated Rigged Horse With Saddle" (likewise), the horses of
Guimet and Hyde Park on Zenodo (non-commercial, share-alike), "Horse Rig" by CreativeMachine
and "Draft Horse" by BlueMesh (CC BY and good, but coarser heads). Not reachable without an
account, and worth a look: [Akhal-Teke Stallion, rigged and animated](https://sketchfab.com/3d-models/3d6e93ffd4154c308ee2e35cfde3bc42)
by animalanimator, CC BY 4.0, October 2026.
