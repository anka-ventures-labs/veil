# /// script
# requires-python = ">=3.11"
# dependencies = ["numpy", "opencv-python-headless"]
# ///
"""Paints away the hair that was painted into a face with the skin: the locks over the brow
and along the cheeks, which are not there when the head wears other hair.

    uv run people/make/mend_brow.py lead|lucia DIR     (pigment.png and detail.png of face_maps.gd, mended in place)

The colour under the locks is drawn in from the clean skin around them. The pores have
the grain of a clean piece of the same face, thrown at random, so that nothing repeats."""
import sys
import cv2, numpy as np

# Measured on a chart of 900. `hair` is what goes, `pores` the clean piece (x0, y0, x1, y1).
FACES = {
    "lead": {"brows": [[(190, 268), (720, 268), (720, 460), (190, 460)]], "pores": (500, 190, 660, 262), "hair": [
        [(195, 150), (430, 150), (446, 236), (474, 300), (492, 338), (474, 360), (428, 340), (404, 312), (384, 300), (345, 284), (290, 270), (225, 276), (195, 296)],
        [(676, 165), (720, 165), (720, 300), (697, 300), (688, 272)],
        [(140, 300), (194, 300), (186, 350), (184, 440), (160, 470), (150, 548), (100, 548), (100, 500)]]},
    "lucia": {"brows": [[(180, 262), (440, 300), (460, 300), (720, 262), (720, 460), (180, 460)]], "pores": (396, 188, 500, 282), "hair": [
        [(215, 290), (225, 165), (392, 150), (388, 200), (366, 276), (338, 300), (312, 290), (268, 278)],
        [(456, 150), (640, 165), (690, 290), (640, 282), (592, 290), (562, 300), (540, 282), (500, 220)],
        [(95, 430), (180, 430), (190, 480), (178, 540), (176, 620), (180, 740), (190, 800), (100, 760)],
        [(732, 520), (800, 520), (800, 760), (745, 790), (735, 700)]]}}


def mend(path, face, soft):
    a = cv2.imread(path, cv2.IMREAD_UNCHANGED).astype(np.float32)
    n = a.shape[0]; k = n / 900
    hole = np.zeros((n, n), np.uint8)
    for p in face["hair"]: cv2.fillPoly(hole, [np.int32(np.array(p) * k)], 255)
    grown = cv2.dilate(hole, np.ones((int(7 * k),) * 2))
    # The colour: a small picture, filled from the rim inwards, without the pores.
    # Brows and lashes are no skin either.
    for p in face["brows"]: cv2.fillPoly(grown, [np.int32(np.array(p) * k)], 255)
    clean = (grown == 0).astype(np.float32)
    low = np.zeros_like(a); weight = np.full((n, n), 1e-6, np.float32)
    for s in (9, 18, 36, 72, 144):
        w = cv2.GaussianBlur(clean, (0, 0), s * k); v = cv2.GaussianBlur(a * clean[..., None], (0, 0), s * k)
        take = np.clip(w * 6, 0, 1) * (1 - np.clip(weight, 0, 1)); low += v / np.maximum(w, 1e-5)[..., None] * take[..., None]; weight += take
    low /= weight[..., None]
    low = cv2.GaussianBlur(low, (0, 0), 6 * k)
    # The pores.
    x0, y0, x1, y1 = (int(v * k) for v in face["pores"])
    bit = a[y0:y1, x0:x1]; bit = bit - cv2.GaussianBlur(bit, (0, 0), 5 * k)
    bit = np.clip(bit, -2.5 * bit.std((0, 1)), 2.5 * bit.std((0, 1)))
    h, w = bit.shape[:2]
    seen = bit * np.outer(np.hanning(h), np.hanning(w))[..., None].astype(np.float32); seen -= seen.mean((0, 1))
    noise = np.random.default_rng(7).standard_normal((n, n)).astype(np.float32)
    off = np.dstack([cv2.filter2D(noise, -1, seen[..., c]) for c in range(a.shape[2])])
    off *= bit.std((0, 1)) / np.maximum(off.std((0, 1)), 1e-6)
    # A chart that is plain at its edge has no pores there either.
    fine = cv2.GaussianBlur(np.abs(a - cv2.GaussianBlur(a, (0, 0), 5 * k)).mean(2), (0, 0), 14 * k)
    plain = np.clip(fine / max(np.median(fine[y0:y1, x0:x1]), 1e-3), 0, 1)[..., None]
    m = cv2.GaussianBlur(hole.astype(np.float32) / 255, (0, 0), soft * k)[..., None]
    m = np.clip(m * 1.5 - .1, 0, 1)
    out = a * (1 - m) + (low + off * plain) * m
    cv2.imwrite(path, np.clip(out + .5, 0, 255).astype(np.uint8))


if __name__ == "__main__":
    for name in ("pigment", "detail"): mend(f"{sys.argv[2]}/{name}.png", FACES[sys.argv[1]], 5)
