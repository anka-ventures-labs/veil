"""Writes docs/SOURCES_sound.md from sound/recipe.json: python3 sound/sources.py"""
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
recipe = json.load(open(HERE + "/recipe.json", encoding="utf-8"))
speech = json.load(open(HERE + "/cues.json", encoding="utf-8"))["speech"]
used = {}
for clip, parts in recipe["clips"].items():
    for part in parts if isinstance(parts, list) else [parts]:
        names = used.setdefault(part["from"], [])
        if clip not in names: names.append(clip)
LINK = {"CC0-1.0": "https://creativecommons.org/publicdomain/zero/1.0/", "CC-BY-3.0": "https://creativecommons.org/licenses/by/3.0/", "CC-BY-4.0": "https://creativecommons.org/licenses/by/4.0/"}


def plain(text):
    return re.sub(r"[|\s]+", " ", text).replace("[", "(").replace("]", ")").strip()


def rows(licence):
    out = ["| Used in | Recording | By | Page |", "| --- | --- | --- | --- |"]
    for key, s in sorted(recipe["sources"].items(), key=lambda kv: used[kv[0]][0]):
        if s["license"] == licence and s["by"] != "Common Voice contributor":
            out.append("| %s | %s | %s | [%s](%s) |" % (", ".join("`%s`" % c for c in used[key]), plain(s["title"]), plain(s["by"]), s["page"].rstrip("/").split("/")[-1], s["page"]))
    return out


voices = [(used[k][0], s) for k, s in recipe["sources"].items() if s["by"] == "Common Voice contributor"]
counts = {l: sum(s["license"] == l for s in recipe["sources"].values()) for l in LINK}
text = ["# Sources: sound", "",
        "Written by `sound/sources.py` from `sound/recipe.json`. Do not edit by hand.", "",
        "%d recordings: %d under CC0, %d under CC BY 4.0, %d under CC BY 3.0. Nothing" % (len(recipe["sources"]), counts["CC0-1.0"], counts["CC-BY-4.0"], counts["CC-BY-3.0"]),
        "share-alike, non-commercial or unclear was used. By their makers' notes all are",
        "recordings, some of them foley or mixed from takes. No synthetic speech.", "",
        "The recordings were taken from two hosted copies whose licence field was read",
        "for every file: [FSD50K](https://huggingface.co/datasets/Fhrozen/FSD50k) and",
        "[freesound-laion-640k](https://huggingface.co/datasets/benjamin-paine/freesound-laion-640k).",
        "The pages below are where the makers published them. `sound/recipe.json` has the",
        "exact address, the SHA-256 digest and the seconds used of each.", "",
        "Every recording was changed: cut, filtered, some cleaned of steady noise,",
        "levelled, looped where it is a bed, mixed to mono where it has a place, and",
        "packed as Ogg Vorbis into `sound/town.bin`."]
for licence, title in [("CC-BY-4.0", "CC BY 4.0. **Show** in the game's credits"), ("CC-BY-3.0", "CC BY 3.0. **Show** in the game's credits"), ("CC0-1.0", "CC0")]:
    text += ["", "## " + title, "", "Licence: <%s>" % LINK[licence], ""] + rows(licence)
text += ["", "## Speech, CC0", "", "%d lines read by volunteers for [Mozilla Common Voice](https://commonvoice.mozilla.org)," % len(voices),
         "Chinese (China) and Chinese (Taiwan), CC0. Contributors are anonymous, and",
         "Common Voice asks everybody not to try to find out who they are.", "", "| Clip | Said | Meaning | Copy, split and row |", "| --- | --- | --- | --- |"]
for clip, s in sorted(voices):
    o = s["origin"]
    text.append("| `%s` | %s | %s | [%s](https://huggingface.co/datasets/%s) %s %s |" % (clip, plain(speech[clip]["chinese"]), plain(speech[clip]["english"]), o["dataset"].split("/")[-1], o["dataset"], o["split"], o["row"]))
open(ROOT + "/docs/SOURCES_sound.md", "w", encoding="utf-8").write("\n".join(text) + "\n")
print(len(recipe["sources"]), counts)
