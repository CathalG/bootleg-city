#!/usr/bin/env python3
"""Make night-light masks for building sprites.

For each sprite PNG, finds the window panes (small dark, cool-toned patches on
the facade), switches on a random-but-stable share of them, and writes
<out>/<name>.png: warm window glow plus a soft halo, transparent elsewhere.
The game draws this over the building at dusk and night. Also writes
<src>/outline/<name>.png, a white silhouette used for highlight outlines.

    python3 make_lights.py sprites/sheet-01 sprites/sheet-01/lights --lit 0.55
"""
import argparse, pathlib, zlib
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage


def lights_for(img: Image.Image, lit: float, seed: int) -> Image.Image:
    a = np.asarray(img.convert("RGBA")).astype(np.int16)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    lum = (r * 0.3 + g * 0.59 + b * 0.11)
    glass = (al > 200) & (lum < 95) & (b >= r - 12) & (lum > 18)
    glass = ndimage.binary_opening(glass, np.ones((2, 2)))
    labels, n = ndimage.label(glass)
    rng = np.random.default_rng(seed)
    out = np.zeros(a.shape, np.uint8)
    sizes = ndimage.sum(glass, labels, range(1, n + 1))
    slices = ndimage.find_objects(labels)
    for k in range(n):
        sl = slices[k]
        h, w = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        # Window panes: small, taller than wide or square, mostly filled.
        if not (10 <= sizes[k] <= 260 and 4 <= h <= 30 and 2 <= w <= 22):
            continue
        if sizes[k] / (h * w) < 0.45 or h < w * 0.6:
            continue
        if sl[0].stop > a.shape[0] * 0.82:      # pavement and kerb, not facade
            continue
        m = labels == k + 1
        if rng.random() > lit:
            continue
        warm = rng.choice([(255, 214, 140), (255, 196, 110), (250, 226, 170), (255, 180, 95)])
        out[m] = (*warm, 235)
    glow = Image.fromarray(out, "RGBA")
    halo = glow.filter(ImageFilter.GaussianBlur(4))
    ha = np.asarray(halo).copy()
    ha[..., 3] = (ha[..., 3].astype(np.float32) * 0.55).astype(np.uint8)
    halo = Image.fromarray(ha, "RGBA")
    halo.alpha_composite(glow)
    return halo


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("src")
    ap.add_argument("out")
    ap.add_argument("--lit", type=float, default=0.55, help="share of windows switched on")
    args = ap.parse_args()
    out = pathlib.Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    sil_dir = pathlib.Path(args.src) / "outline"
    sil_dir.mkdir(exist_ok=True)
    for p in sorted(pathlib.Path(args.src).glob("*.png")):
        img = Image.open(p).convert("RGBA")
        m = lights_for(img, args.lit, zlib.crc32(p.stem.encode()))
        m.save(out / p.name)
        # White silhouette for hover/selection outlines (saves building it in-game).
        sil = Image.new("RGBA", img.size, (255, 255, 255, 0))
        sil.putalpha(img.getchannel("A"))
        sil.save(sil_dir / p.name)
        print(p.name, int((np.asarray(m)[..., 3] > 200).sum()), "lit px")


if __name__ == "__main__":
    main()
