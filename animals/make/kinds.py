"""What makes one kind differ from another, as stretches of the source horse:
(along the bone, across it, sideways, degrees turned).

Proportions in withers heights (W), measured on standing horses:
  head 0.40 to 0.42 W in riding horses, 0.43 in Mongolian ponies; trunk from
  point of shoulder to buttock 1.00 to 1.05 W; chest depth 0.45 W, 0.47 in
  ponies; cannon round 0.13 W. Mongolian horse W 1.28 m, chest girth 1.18 W
  (Hendricks, International Encyclopedia of Horse Breeds, 1995); Guizhou pony
  W 1.15 m, body length 1.03 W (FAO Animal Genetic Resources, Asian breeds).
  Horses from the pit of the Tang tombs and of the Qin army stand 1.33 to
  1.45 m (Creel, The Role of the Horse in Chinese History, 1965). Mules have
  the ears, narrow hooves and thin mane of the donkey. Southern yellow cattle
  oxen stand 1.15 to 1.3 m with a low hump."""

HANG = {}

KINDS = {
	"pony": {"of": "horse", "withers": 1.25, "mane": "bushy", "tail": 1.0, "tack": "plain", "shape": dict(HANG,
		Head=(1.17, 1.14, 1.16, 6), Jaw=(1.17, 1.14, 1.16, 6), Ear=(0.98, 1.1, 1.1, 0), Lid=(1.1, 1.1, 1.1, 0), Neck1=(.88, 1.16, 1.28, 8), Neck2=(.86, 1.20, 1.36, 8), Neck3=(.86, 1.20, 1.30, 8),
		Body=(.99, 1.06, 1.12, 0), Chest=(1.0, 1.05, 1.12, 0), Pelvis=(.98, 1.03, 1.04, 0), FScap=(1, 1.02, 1.08, 0), FHum=(.98, 1.05, 1.1, 0),
		FFore=(.88, 1.12, 1.16, 0), FCann=(.84, 1.16, 1.18, 0), FPast=(.86, 1.14, 1.16, 0), FHoof=(1, 1.06, 1.08, 0),
		HThigh=(.97, 1.02, 1.03, -5), HShin=(.88, 1.10, 1.12, -9), HShank=(.86, 1.14, 1.16, 3), HPast=(.86, 1.14, 1.16, 0), HHoof=(1, 1.06, 1.08, 0))},
	"courier": {"of": "horse", "withers": 1.42, "mane": "long", "tail": 1.0, "tack": "courier", "shape": dict(HANG,
		Head=(1.09, 1.04, 1.08, 6), Jaw=(1.09, 1.04, 1.08, 6), Lid=(1.05, 1.05, 1.05, 0), Neck1=(.96, 1.05, 1.10, 4), Neck2=(.94, 1.08, 1.14, 4), Neck3=(.94, 1.08, 1.12, 4),
		Body=(.98, 1.0, 1.02, 0), Chest=(1, 1.0, 1.02, 0), FFore=(.97, 1.04, 1.06, 0), FCann=(.95, 1.06, 1.08, 0), FPast=(.95, 1.05, 1.06, 0),
		HThigh=(1, 1, 1, -5), HShin=(.96, 1.03, 1.05, -9), HShank=(.96, 1.05, 1.06, 3), HPast=(.95, 1.05, 1.06, 0))},
	"war": {"of": "horse", "withers": 1.50, "mane": "cropped", "tail": 0.9, "tack": "war", "shape": dict(HANG,
		Head=(1.09, 1.08, 1.12, 12), Jaw=(1.09, 1.08, 1.12, 12), Lid=(1.05, 1.05, 1.05, 0), Neck1=(.94, 1.16, 1.28, -4), Neck2=(.93, 1.22, 1.36, 2), Neck3=(.93, 1.20, 1.28, 12),
		Body=(.98, 1.05, 1.10, 0), Chest=(1.02, 1.06, 1.13, 0), Pelvis=(1, 1.04, 1.07, 0), FScap=(1, 1.04, 1.10, 0), FHum=(1, 1.06, 1.12, 0),
		FFore=(.94, 1.12, 1.14, 0), FCann=(.92, 1.13, 1.15, 0), FPast=(.92, 1.12, 1.14, 0), FHoof=(1.02, 1.08, 1.08, 0),
		HThigh=(1, 1.03, 1.06, -5), HShin=(.94, 1.10, 1.14, -9), HShank=(.93, 1.12, 1.14, 3), HPast=(.92, 1.12, 1.14, 0), HHoof=(1.02, 1.08, 1.08, 0))},
	"mule": {"of": "horse", "withers": 1.35, "mane": "mule", "tail": 0.6, "tack": "pack", "shape": dict(HANG,
		Head=(1.17, 1.08, 1.08, 8), Jaw=(1.17, 1.08, 1.08, 8), Ear=(1.72, 1.2, 1.25, 0), Lid=(1.1, 1.08, 1.05, 0), Neck1=(.94, .94, 1.0, 10), Neck2=(.92, .95, 1.02, 10), Neck3=(.92, .98, 1.04, 10),
		Body=(.98, .98, 1.0, 0), Chest=(.99, .99, .98, 0), Pelvis=(.97, .97, .95, 0), FFore=(.96, 1.0, 1.02, 0), FCann=(.95, 1.02, 1.04, 0), FPast=(.95, 1.0, 1.0, 0), FHoof=(1.04, .88, .84, 0),
		HThigh=(1, .97, .95, -5), HShin=(.96, .98, .98, -9), HShank=(.96, 1.02, 1.03, 3), HPast=(.95, 1.0, 1.0, 0), HHoof=(1.04, .88, .84, 0))},
	"ox": {"of": "ox", "withers": 1.28, "mane": "", "tail": 0, "tack": "yoke", "shape": dict(
		Head=(.96, 1.0, 1.02, 0), Neck1=(1, 1.02, 1.1, 0), Body=(.96, .90, .90, 0), Chest=(1, 1.0, 1.04, 0), Pelvis=(1, 1, 1, 0), FCann=(1.12, 1.1, 1.1, 0), FPast=(1.1, 1.1, 1.1, 0), FFore=(1.03, 1.08, 1.08, 0),
		HShank=(1, 1, .95, 0))},
}
