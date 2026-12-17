"""Slice a generated asset sheet into individual transparent PNG sprites.

Usage: python3 slice_sheet.py <sheet.jpg|png> <out_dir> [--prefix sheet01] [--thresh 38]

Works on sheets with a flat (or faintly gridded) background colour, like the
Gemini sheets. Background colour is sampled from the image border.
Writes one PNG per detected sprite plus index.json with bounding boxes.
"""
import argparse, json, os
import numpy as np
from PIL import Image
from scipy import ndimage as ndi


def main():
    p = argparse.ArgumentParser()
    p.add_argument("sheet")
    p.add_argument("out")
    p.add_argument("--prefix", default="sprite")
    p.add_argument("--thresh", type=float, default=38.0, help="colour distance counted as foreground")
    p.add_argument("--soft", type=float, default=14.0, help="width of the soft alpha edge")
    p.add_argument("--despill", action="store_true", help="remove background colour cast from edges (use for magenta sheets)")
    p.add_argument("--min-area", type=int, default=600)
    p.add_argument("--close", type=int, default=4, help="closing iterations to seal small gaps")
    p.add_argument("--no-fill", action="store_true", help="keep background showing through enclosed gaps (wheel spokes, trolley poles, bare branches)")
    p.add_argument("--join", type=int, default=6, help="px dilation used to group nearby parts")
    a = p.parse_args()

    im = Image.open(a.sheet).convert("RGB")
    rgb = np.asarray(im)
    h, w, _ = rgb.shape
    border = np.concatenate([rgb[:8].reshape(-1, 3), rgb[-8:].reshape(-1, 3),
                             rgb[:, :8].reshape(-1, 3), rgb[:, -8:].reshape(-1, 3)])
    bg = np.median(border, 0)
    # Grid lines differ from the background mostly in brightness, sprites mostly in hue,
    # so weight chroma difference above luminance difference.
    f = rgb.astype(np.float32)
    lum = f.mean(-1)
    chroma = np.stack([f[..., 0] - f[..., 1], f[..., 2] - f[..., 1]], -1)
    bg_chroma = np.array([bg[0] - bg[1], bg[2] - bg[1]], np.float32)
    dc = np.sqrt(((chroma - bg_chroma) ** 2).sum(-1))
    dl = np.abs(lum - bg.mean())
    dist = 2.0 * dc + 0.5 * dl

    fg = dist > a.thresh
    fg = ndi.binary_opening(fg, iterations=1)           # drop grid-line speckle
    fg = ndi.binary_closing(fg, iterations=a.close) if a.close else fg
    if not a.no_fill:
        fg = ndi.binary_fill_holes(fg)
    groups = ndi.binary_dilation(fg, iterations=a.join)
    labels, n = ndi.label(groups)

    alpha_full = np.clip((dist - (a.thresh - a.soft)) / (a.soft * 2), 0, 1)
    os.makedirs(a.out, exist_ok=True)
    index = []
    k = 0
    for i, sl in enumerate(ndi.find_objects(labels), 1):
        region = (labels[sl] == i) & fg[sl]
        if region.sum() < a.min_area:
            continue
        k += 1
        # keep solid interior opaque, soft edge only at the silhouette
        solid = ndi.binary_erosion(region, iterations=2)
        alpha = np.where(solid, 1.0, alpha_full[sl] * region)
        if not a.no_fill:
            alpha = np.maximum(alpha, ndi.binary_fill_holes(region & (alpha_full[sl] > 0.5)))
        px = rgb[sl]
        if a.despill:
            # strip magenta cast: lower R and B by the amount both exceed G, and fade edge pixels that were mostly background
            f = px.astype(np.int16)
            m = np.clip(np.minimum(f[..., 0], f[..., 2]) - f[..., 1], 0, None)
            px = np.dstack([f[..., 0] - m, f[..., 1], f[..., 2] - m]).clip(0, 255).astype(np.uint8)
            edge = ~ndi.binary_erosion(region, iterations=2)
            alpha = np.where(edge & (m > 60), 0, np.where(edge & (m > 25), alpha * 0.5, alpha))
        rgba = np.dstack([px, (alpha * 255).astype(np.uint8)])
        name = f"{a.prefix}_{k:02d}.png"
        Image.fromarray(rgba, "RGBA").save(os.path.join(a.out, name))
        y0, x0 = sl[0].start, sl[1].start
        index.append({"file": name, "x": int(x0), "y": int(y0),
                      "w": int(sl[1].stop - x0), "h": int(sl[0].stop - y0)})
    index.sort(key=lambda e: (round(e["y"] / 150), e["x"]))
    with open(os.path.join(a.out, "index.json"), "w") as f:
        json.dump({"sheet": os.path.basename(a.sheet), "background": bg.tolist(), "sprites": index}, f, indent=1)
    print(f"{len(index)} sprites -> {a.out}")


if __name__ == "__main__":
    main()
