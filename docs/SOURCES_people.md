# Sources: people

No face was scanned for this game. The heads come from Rocketbox, an avatar
library its owner released under MIT, and most are blends of two of them.
Whether its authors worked from photographs of real people was not looked into.

| What | From | Licence |
| --- | --- | --- |
| Skeleton, bodies, 24 heads (blended from 12 avatars), hands, their pictures, 26 motion clips | [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), Microsoft, commit `0943055`. Files are named in `people/make/sources.json` | MIT |
| Five motions: sweeping `13_23`, falling back `90_18`, picking up `115_06`, crouched walk `136_09`, searching a chest `143_28` | [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), created with funding from NSF EIA-0196217, in the BVH form of [una-dinosauria/cmu-mocap](https://github.com/una-dinosauria/cmu-mocap) (conversion by B. Hahne) | CMU's own terms, see below |
| Badge of a lion | [Metropolitan Museum, DT4781](https://commons.wikimedia.org/wiki/File:明早期_緙絲獅子補-Rank_Badge_with_Lion_MET_DT4781.jpg) | CC0 |
| Badge of a beast, worn by the censor | [Metropolitan Museum, DP162880](https://commons.wikimedia.org/wiki/File:MET_DP162880.jpg) | CC0 |
| Badge of two peacocks, worn by the official | [Metropolitan Museum, DP-14150-013](https://commons.wikimedia.org/wiki/File:明中期_緙絲孔雀紋補-Medallion_with_two_peacocks_MET_DP-14150-013.jpg) | CC0 |
| Dragon roundels of the emperor | [Metropolitan Museum, DT217](https://commons.wikimedia.org/wiki/File:清早期_彩絨龍袍料-Velvet_Textile_for_a_Dragon_Robe_MET_DT217.jpg) | CC0 |
| Clothes, armour, hats, hair, beards, things in the hand, all twenty weaves | Cut, hung and drawn for the game in `people/make` | ours |
| Picture maps for skin (`people/make/person_maps.py`), skin and hair lobes in `people/light.gdshaderinc` | Atum World, same owner | ours |

**CMU's terms are not CC BY.** They read: "This data is free for use in
research projects. You may include this data in commercially-sold products,
but you may not resell this data directly, even in converted form." Motion
baked into a game is allowed by that; publishing `art/people/motion.res` as a
motion pack is not. To be rid of the condition, replace the five clips named
above; nothing else depends on them.

Read, not copied: Xiao et al. 2017, *Skin Research and Technology*, for the
colour of skin; Ashikhmin and Premoze 2007 for the sheen of wool. The dress
follows surviving Ming robes (flat T cut, crossed collar closing to the
wearer's right, round collar with rank badge and black winged hat, brigandine
with studs in threes, lamellar) seen in museum photographs. The dynasty is
invented and so is the mixture.

Left out: 100STYLE, because Rocketbox's own walks were enough.
