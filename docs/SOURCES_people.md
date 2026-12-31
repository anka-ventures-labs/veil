# Sources: people

No face was scanned for this game. The heads come from Rocketbox, an avatar
library its owner released under [MIT](../ROCKETBOX-LICENSE.txt), and most are blends of two of them,
reshaped to published measurements.
Whether its authors worked from photographs of real people was not looked into.

| What | From | Licence |
| --- | --- | --- |
| Skeleton, bodies, 51 heads (blended from the 8 avatars that look East Asian and 11 others that lend skin, brows and lips; two more give the clean skull and the lines of age), hands, their pictures, 26 motion clips | [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox), Microsoft, commit `0943055`. Files are named in `people/make/sources.json` | MIT |
| Arms that hold a gun, `art/hands/field`: Male_Adult_05 | The same library and commit, cut out and refined by Atum World's `tools/weapons/hands.py`; [its notes](../art/hands/CREDITS.md); the sleeves made grey by `props/make/sleeve.py` | MIT |
| Five motions: sweeping `13_23`, falling back `90_18`, picking up `115_06`, crouched walk `136_09`, searching a chest `143_28` | [CMU Graphics Lab Motion Capture Database](http://mocap.cs.cmu.edu), created with funding from NSF EIA-0196217, in the BVH form of [una-dinosauria/cmu-mocap](https://github.com/una-dinosauria/cmu-mocap) (conversion by B. Hahne) | CMU's own terms, see below |
| Badge of a lion | [Metropolitan Museum, DT4781](https://commons.wikimedia.org/wiki/File:明早期_緙絲獅子補-Rank_Badge_with_Lion_MET_DT4781.jpg) | CC0 |
| Badge of a beast, worn by the censor | [Metropolitan Museum, DP162880](https://commons.wikimedia.org/wiki/File:MET_DP162880.jpg) | CC0 |
| Badge of two peacocks, worn by the official | [Metropolitan Museum, DP-14150-013](https://commons.wikimedia.org/wiki/File:明中期_緙絲孔雀紋補-Medallion_with_two_peacocks_MET_DP-14150-013.jpg) | CC0 |
| Dragon roundels of the emperor | [Metropolitan Museum, DT217](https://commons.wikimedia.org/wiki/File:清早期_彩絨龍袍料-Velvet_Textile_for_a_Dragon_Robe_MET_DT217.jpg) | CC0 |
| Clothes, armour, hats, hair, beards, the picture of strands, things in the hand, all twenty weaves | Cut, hung and drawn for the game in `people/make` | ours |
| Picture maps for skin (`people/make/person_maps.py`), skin and hair lobes in `people/light.gdshaderinc` | Atum World, same owner | ours |

**CMU's terms are not CC BY.** They read: "This data is free for use in
research projects. You may include this data in commercially-sold products,
but you may not resell this data directly, even in converted form." Motion
baked into a game is allowed by that; publishing `art/people/motion.res` as a
motion pack is not. To be rid of the condition, replace the five clips named
above; nothing else depends on them.

## Measurements of faces and hair

Only numbers were taken from these. They stand beside the code that uses them,
in `people/make/shape.py`, `hair.py` and `heads.py`.

| What | From |
| --- | --- |
| Breadth of face, head and jaw, length of face and head, nose, lips, pupils | Du et al. 2008, *Annals of Occupational Hygiene* 52, 773, tables 5 and 7: 3 000 Chinese workers, and the 1981 survey behind GB 2428 for lean faces |
| How far the nose stands out, angles of the profile | [PMC3139855](https://pmc.ncbi.nlm.nih.gov/articles/PMC3139855), its Chinese column |
| Distances between the corners of the eyes, opening of the lids, how much of the iris they hide | [PMC10371930](https://pmc.ncbi.nlm.nih.gov/articles/PMC10371930), East Asians |
| How many have a double lid | [PMC5665901](https://pmc.ncbi.nlm.nih.gov/articles/PMC5665901): 70 % of 97 Chinese adults |
| Rounder skull, flatter at the back | Ball et al. 2010, *Applied Ergonomics* 41, 832 |
| Thickness of hairs of scalp and beard | Tolgyesi et al. 1983, *J. Soc. Cosmet. Chem.* 34, 361; Loussouarn et al. 2016, *Eur. J. Dermatology* 26, 144; Na et al. 2006, *British J. Dermatology* 155, 1170 |

Set by eye, for want of a number: how deep the root of the nose and the brow
lie, the fullness of cheeks and lids, the size of the iris (11.3 mm), and the
colours of eye and hair. The surveys are of people of today; none is of 1600.

Read, not copied: Xiao et al. 2017, *Skin Research and Technology*, for the
colour of skin; Ashikhmin and Premoze 2007 for the sheen of wool. The dress
follows surviving Ming robes (flat T cut, crossed collar closing to the
wearer's right, round collar with rank badge and black winged hat, brigandine
with studs in threes, lamellar) seen in museum photographs. The dynasty is
invented and so is the mixture.

Left out: 100STYLE, because Rocketbox's own walks were enough.
