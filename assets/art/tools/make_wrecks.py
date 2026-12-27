"""Wrecked versions of the building sprites, made from the sprites themselves.

For every building sprite it finds the windows, then writes next to it:
  broken/<name>.png   laid over the building: every pane out, splinters left in the frames
  burnt/<name>.png    the whole building as a burnt-out shell (replaces the sprite)
and sprites/windows.json: where the windows are ([x, y, w, h] as fractions of
the sprite), for the glass, flames and smoke that come out of them.

These stand in until painted versions exist. A painted file saved at the same
path wins: list its art name in KEEP so a re-run leaves it alone.

Run from the repository root: python3 assets/art/tools/make_wrecks.py
Needs numpy, scipy and Pillow.
"""
import json
import os
import zlib

import numpy as np
from PIL import Image
from scipy import ndimage

SPRITES = "assets/art/sprites"
SHEETS = ["sheet-01", "sheet-03", "sheet-04", "sheet-05", "sheet-06", "sheet-08", "terraces", "landmarks"]
BIG = {"landmarks/church", "landmarks/factory", "landmarks/pier-warehouse"}   # come down as rubble
KEEP = set()
NOT_BUILDINGS = ("tile-", "el-station", "el-train")
MIN_WIDTH = 200            # smaller sprites in the sheets are props and cars


def load(path):
    return np.asarray(Image.open(path).convert("RGBA")).astype(np.float32)


def wall_span(alpha):
    """For each column, the lowest row that is still roof, and the foot of the wall."""
    h, w = alpha.shape
    solid = alpha > 100
    top = int(np.argmax(solid.any(1)))
    row = np.where(solid[min(h - 1, top + int(w * 0.25))])[0]
    left, right = row[0], row[-1]
    x = np.arange(w)
    front = top + (right - left) * 0.5 + 6 - np.abs(x - (left + right) / 2) * 0.5
    ground = np.where(solid.any(0), h - 1 - solid[::-1].argmax(0), 0) - (w - (right - left)) * 0.3
    return front, ground


def find_windows(a, lit):
    r, g, b, alpha = (a[..., i] for i in range(4))
    lum = r * 0.3 + g * 0.6 + b * 0.1
    h, w = lum.shape
    dark = (alpha > 200) & (lum < 78) & (lum > 8) & (b >= r - 14)
    glowing = (alpha > 200) & (r > 175) & (g > 125) & (r - b > 55) & (r - g < 80)
    mask = ndimage.binary_opening(dark, np.ones((3, 2))) | (lit > 60) | ndimage.binary_opening(glowing, np.ones((4, 3)))
    mask = ndimage.binary_closing(mask, np.ones((2, 2)))
    labels, _ = ndimage.label(mask)
    out = np.zeros_like(mask)
    boxes = []
    roof, foot = wall_span(alpha)
    for i, s in enumerate(ndimage.find_objects(labels), 1):
        bh, bw = s[0].stop - s[0].start, s[1].stop - s[1].start
        here = labels[s] == i
        if here.sum() < 16 or bw < 3 or bh < 6 or bw > 50 or bh > 50 or here.mean() < 0.42 or bh < bw * 0.7:
            continue
        cx, cy = (s[1].start + s[1].stop) / 2, (s[0].start + s[0].stop) / 2
        if cy < roof[int(cx)] or cy > foot[int(cx)]:
            continue
        out[s] |= here
        boxes.append([round(v, 4) for v in (cx / w, cy / h, bw / w, bh / h)])
    return out, boxes, roof


def noise(rng, shape, cell):
    small = rng.random((shape[0] // cell + 3, shape[1] // cell + 3))
    big = ndimage.zoom(small, cell, order=1)
    return big[:shape[0], :shape[1]]


def broken(a, windows, rng):
    out = np.zeros_like(a)
    hole = ndimage.binary_dilation(windows) & (a[..., 3] > 200)
    out[hole] = (13, 14, 19, 255)
    # splinters: what is left of the pane, hanging in from the frame
    depth = ndimage.distance_transform_edt(hole)
    jag = noise(rng, hole.shape, 3)
    left = hole & (depth <= 1.0 + 3.2 * (jag > 0.68)) & (jag > 0.55)
    out[left] = (112, 134, 146, 255)
    out[left & (jag > 0.84)] = (196, 214, 222, 255)
    return out


def burnt(a, windows, roof, rng):
    out = a.copy()
    h, w = windows.shape
    y = np.arange(h)[:, None]
    rough = noise(rng, (h, w), 7) * 0.6 + noise(rng, (h, w), 3) * 0.4
    lum = a[..., :3].mean(2, keepdims=True)
    # the pavement in front is only sooty: pale grey, low on the sprite
    grey = (np.ptp(a[..., :3], axis=2) < 40) & (lum[..., 0] > 95) & (y > roof + (h - roof) * 0.45)
    ground = ndimage.binary_opening(grey, np.ones((3, 3)))
    char = (lum * 0.75 + a[..., :3] * 0.25) * (0.32 + 0.34 * rough[..., None])
    out[..., :3] = np.where(ground[..., None], a[..., :3] * (0.45 + 0.35 * rough[..., None]), char + (9, 6, 3))
    # tongues of soot above every window
    hole = ndimage.binary_dilation(windows, np.ones((3, 3)))
    soot = np.zeros((h, w), np.float32)
    grown = hole.astype(np.float32)
    for k in range(1, 22):
        soot = np.maximum(soot, np.roll(grown, -k, 0) * (1 - k / 22))
    out[..., :3] *= 1 - 0.7 * ndimage.gaussian_filter(soot, 1.2)[..., None]
    out[hole & (a[..., 3] > 200)] = (7, 6, 7, 255)
    # the roof has fallen in: black inside, charred beams across, a ragged parapet
    up = roof - y                              # px above the roof's front edge
    solid = a[..., 3] > 100
    inner = ndimage.binary_erosion(solid & (up > 5), iterations=9)
    out[inner & (rough > 0.33)] = (10, 8, 8, 255)
    x = np.arange(w)[None, :]
    beam = inner & ((x + 2 * y) % 34 < 5) & (rough > 0.3)
    out[beam] = (46, 34, 28, 255)
    embers = inner & (noise(rng, (h, w), 2) > 0.95)
    out[embers] = (205, 84, 26, 255)
    top = np.where(solid.any(0), solid.argmax(0), h)
    bite = noise(rng, (4, w), 9)[1] * 26 - 8
    gone = (y < (top + bite)[None, :]) & (up > -6)
    out[gone] = 0
    out[..., 3] = np.where(solid | (a[..., 3] > 0), out[..., 3], 0)
    return out


def save(path, a):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(path, optimize=True)


def main():
    where = {}
    for sheet in SHEETS:
        for f in sorted(os.listdir(f"{SPRITES}/{sheet}")):
            name = f"{sheet}/{f[:-4]}"
            if not f.endswith(".png") or name in BIG or any(k in f for k in NOT_BUILDINGS):
                continue
            a = load(f"{SPRITES}/{sheet}/{f}")
            if a.shape[1] < MIN_WIDTH:
                continue
            lit_path = f"{SPRITES}/{sheet}/lights/{f}"
            lit = load(lit_path)[..., 3] if os.path.exists(lit_path) else np.zeros(a.shape[:2])
            windows, boxes, roof = find_windows(a, lit)
            where[name] = boxes
            if name in KEEP:
                continue
            rng = np.random.default_rng(zlib.crc32(name.encode()))
            save(f"{SPRITES}/{sheet}/broken/{f}", broken(a, windows, rng))
            save(f"{SPRITES}/{sheet}/burnt/{f}", burnt(a, windows, roof, rng))
    with open(f"{SPRITES}/windows.json", "w") as out:
        json.dump(where, out, separators=(",", ":"))
    print(len(where), "buildings;", min(where, key=lambda n: len(where[n])), "has the fewest windows:", min(map(len, where.values())))


if __name__ == "__main__":
    main()
