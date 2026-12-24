#!/usr/bin/env python3
"""Cut the 2026-12-19 evening Gemini sheets: terraced / semi-detached / corner
houses (front and back of each) and a vegetation sheet.

    python3 assets/art/tools/cut_terraces.py            # from the repo root

Sheets (assets/art/reference/gemini-2026-12-19/):
  23-terraces-corners-a.webp  top row fronts, bottom row the same buildings from behind
  24-terraces-corners-b.webp  same layout (its last back is the same as sheet a's)
  25-vegetation.webp          trees, shrubs, hedges, planters

Every house is drawn with its front on the sprite's down-left face. Gemini
painted the plots as rectangles (a terrace is long and shallow), so the art is
not warped onto a square lot: plots.json records each sprite's plot corners and
IsoCityView fits the plot inside its lot, against the street it fronts.
The game shows <name>.png where a lot fronts a near street and
<name>_back.png where it backs onto its block's yard (mirrored for +u / -u).
"""
import json, pathlib, subprocess, sys
import numpy as np
from PIL import Image

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import cut_placeholder_sheets as C

SRC = C.ART / "reference/gemini-2026-12-19"
OUT = C.SPR / "terraces"
VEG = C.SPR / "vegetation"

# reading order on each sheet: 4 fronts, then their 4 backs
SHEET_A = ["terrace-stoops", "semi-dormers", "corner-shop", "brownstone-row"]
SHEET_B = ["corner-fire-escape", "corner-turret", "corner-awnings", "brownstone-shop"]
VEG_NAMES = ["tree-maple-grate", "tree-spruce", "tree-oak-railed", "tree-birch",
             "tree-young-guard", "shrub-spruce", "tree-shrubby", "hedge-railed",
             "flower-patch", "topiary-urns", "ivy-trellis", "planter-bed"]
# plot corners Gemini's shopfront hides from the automatic search: (left, bottom, right) in piece px
MANUAL = {"brownstone-shop": ((0, 171), (212, 273), (292, 233))}


def base_corners(img, tol=4):
    """Left, bottom and right corners of a plot: the bottom is the lowest painted
    point; walking out from it along the 2:1 iso slopes, a corner is the last
    column whose lowest painted pixel still sits on that slope (roof cornices
    and overhangs stand above it and are skipped)."""
    a = np.asarray(img)[..., 3] > 128
    H, W = a.shape
    low = np.array([(np.nonzero(a[:, x])[0].max() if a[:, x].any() else -1) for x in range(W)])
    by = low.max()
    bx = float(np.median(np.nonzero(low >= by - 1)[0]))
    def walk(step):
        best = bx
        for x in range(int(bx), -1 if step < 0 else W, step):
            if low[x] >= by - abs(x - bx) * 0.5 - tol:
                best = x
        return best
    lx, rx = walk(-1), walk(1)
    return (np.array([lx, by - (bx - lx) * 0.5]), np.array([bx, by]), np.array([rx, by - (rx - bx) * 0.5]))


def houses():
    plots = {}
    jobs = [("23-terraces-corners-a", SHEET_A), ("24-terraces-corners-b", SHEET_B)]
    for sheet, names in jobs:
        print(sheet)
        s = C.key(SRC / f"{sheet}.webp")
        boxes = sorted(C.pieces(s, join=10), key=lambda b: (b[1] // 200, b[0]))
        assert len(boxes) == 8, (sheet, len(boxes))
        for k, box in enumerate(boxes):
            name = names[k % 4] + ("_back" if k >= 4 else "")
            if name == "brownstone-shop_back":
                continue                  # the same back as brownstone-row's
            im = C.crop(s, box)
            l, b, r = MANUAL.get(name) or base_corners(im)
            C.save(im, OUT / f"{name}.png")
            # bottom corner (x, y) and the plot's two faces' widths, in sprite px:
            # "left" runs along the down-left (front) face, "right" along the side
            plots[name] = {"bottom": [round(float(b[0]), 1), round(float(b[1]), 1)],
                           "left": round(float(b[0] - l[0]), 1), "right": round(float(r[0] - b[0]), 1)}
    (OUT / "plots.json").write_text(json.dumps(plots, indent=1) + "\n")


def vegetation():
    print("25-vegetation")
    s = C.key(SRC / "25-vegetation.webp")
    boxes = sorted(C.pieces(s, join=8), key=lambda b: (b[1] // 220, b[0]))
    assert len(boxes) == len(VEG_NAMES), len(boxes)
    for name, box in zip(VEG_NAMES, boxes):
        C.save(C.crop(s, box), VEG / f"{name}.png")


def lights():
    tool = C.ART / "tools/make_lights.py"
    subprocess.run([sys.executable, str(tool), str(OUT), str(OUT / "lights")], check=True)


if __name__ == "__main__":
    houses()
    vegetation()
    lights()
