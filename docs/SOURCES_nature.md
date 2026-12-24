# Sources: props, trees, hills, rifle

Every file named here was fetched by `props/make/sources.py`, which keeps a
SHA-256 digest of each in `props/make/pins.json`. The downloads are deleted
once baked. These pins are not merged into `tools/sources.json`: `tools/fetch.py`
would then download all of them on every fresh checkout, and nothing but
`props/make` and `nature/make` needs them.

One source is outside the CC0, public domain, MIT and CC BY rule: the font LXGW
WenKai TC (SIL OFL 1.1). The font file is not in the repo; only lettering drawn
with it is, inside `prints_albedo.webp`, which the OFL allows without conditions.

## Props

| What | From | Licence |
| --- | --- | --- |
| 54 scanned models | [Poly Haven](https://polyhaven.com/models), page `https://polyhaven.com/a/<name>`: `WoodenTable_01`, `antique_ceramic_vase_01`, `boulder_01`, `brass_pot_01`, `brass_pot_02`, `brass_vase_01`, `brass_vase_03`, `carved_wooden_plate`, `ceramic_pot`, `ceramic_vase_01`, `ceramic_vase_02`, `ceramic_vase_03`, `ceramic_vase_04`, `chinese_armchair`, `chinese_cabinet`, `chinese_chandelier`, `chinese_commode`, `chinese_console_table`, `chinese_screen_panels`, `chinese_sofa`, `chinese_stool`, `chinese_tea_table`, `dead_tree_trunk`, `dry_branches_medium_01`, `folding_wooden_stool`, `food_ginger_01`, `food_lychee_01`, `food_pears_asian_01`, `food_pomegranate_01`, `planter_pot_clay`, `rock_moss_set_01`, `rusted_spade_01`, `spinning_wheel_01`, `stone_fire_pit`, `sweet_potato`, `treasure_chest`, `tree_stump_01`, `wicker_basket_01`, `wicker_basket_02`, `wine_barrel_01`, `wooden_axe`, `wooden_barrels_01`, `wooden_bowl_01`, `wooden_bowl_02`, `wooden_bucket_01`, `wooden_bucket_02`, `wooden_candlestick`, `wooden_crate_01`, `wooden_cutting_board`, `wooden_ladder`, `wooden_lantern_01`, `wooden_spoon`, `wooden_stool_02`, `yellow_onion` | CC0 |
| Hanging scroll paintings, screen and calligraphy in `art/props/prints_albedo.webp` | The Metropolitan Museum of Art, Open Access, objects [41185](https://www.metmuseum.org/art/collection/search/41185), [39547](https://www.metmuseum.org/art/collection/search/39547), [44590](https://www.metmuseum.org/art/collection/search/44590), [40424](https://www.metmuseum.org/art/collection/search/40424), [41191](https://www.metmuseum.org/art/collection/search/41191), [36105](https://www.metmuseum.org/art/collection/search/36105), [40056](https://www.metmuseum.org/art/collection/search/40056), [40105](https://www.metmuseum.org/art/collection/search/40105), [39918](https://www.metmuseum.org/art/collection/search/39918) | CC0 |
| Lettering on shop cloths, notices and ledgers, drawn into the same picture | [LXGW WenKai TC](https://github.com/lxgw/LxgwWenKaiTC), LXGW | SIL OFL 1.1 |
| Everything else in `art/props/props.json` | Modelled for the game in `props/make/make.py`, over the surfaces of `art/materials` | ours |

Looked at and turned down: a photogrammetry pair of guardian lions on
Wikimedia Commons (CC BY-SA). The lions in the game were sculpted here.

## Trees and plants

| What | From | Licence |
| --- | --- | --- |
| Six barks in `art/nature/bark_*.webp` | [Poly Haven](https://polyhaven.com/textures), page `https://polyhaven.com/a/<name>`: `pine_bark`, `bark_willow_02`, `tree_bark_03`, `bark_brown_01`, `metasequoia_bark`, `sakura_bark` | CC0 |
| Everything else in `art/nature`: trees, sprigs, leaves, grasses, far cards | Grown, modelled and photographed for the game by `nature/make` | ours |

## Hills

| What | From | Licence |
| --- | --- | --- |
| Ground heights behind `art/hills`, zoom 12 round 36.549 N 113.663 E | [Terrain Tiles](https://registry.opendata.aws/terrain-tiles/) on AWS, made by Tilezen (Mapzen); here they carry NASA SRTM, courtesy of the U.S. Geological Survey. [Attribution](https://github.com/tilezen/joerd/blob/master/docs/attribution.md) | public domain |

## Stones outside the walls

| What | From | Licence |
| --- | --- | --- |
| `art/stones` | Poly Haven `boulder_01` (Rico Cilliers), `namaqualand_boulder_03` and `_05` (Dario Barresi, Jenelle van Heerden), `_04` (Jenelle van Heerden), `_06` (Greg Zaal, Jenelle van Heerden), thinned and packed by Atum World | CC0 |

The shape of Cloud Mountain is ours: drawn, then worn by a simulation in
`city/country.py`. No survey is in it.

## The rifle

| What | From | Licence |
| --- | --- | --- |
| `art/rifle` | "Sniper Rifle" by [awakov_dawid](https://sketchfab.com/awakov_dawid), <https://sketchfab.com/3d-models/sniper-rifle-e5930a4ddbec4cae9909706e29c8d55a>. Changed: scaled, levelled, regrouped, brands removed, repainted, suppressor added; here also packed as WebP, and a light version cut from it | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

**The game must show this credit:** "Sniper Rifle" by awakov_dawid, licensed
under CC BY 4.0, changed.

## The pistol

| What | From | Licence |
| --- | --- | --- |
| `art/pistol` | "Beretta M9A1" by [Hung Do](https://sketchfab.com/hungdo), <https://sketchfab.com/3d-models/beretta-m9a1-94b88255551048d7990252946b5195be>, the copy in Objaverse, checked by its SHA-256. Changed: scaled, parts regrouped, hammer cocked, brands removed, lamp left out, a suppressor added by `props/make/pistol.py` | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |

Its maker calls it "a little project done in my free time", with renders of it
on his own page; Atum World's `tools/weapons/models.json` counts its origin as
clear. **The game must show this credit:** "Beretta M9A1" by Hung Do, licensed
under CC BY 4.0, changed.
