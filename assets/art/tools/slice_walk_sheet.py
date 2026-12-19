"""Cut a walk-cycle sheet (PROMPTS.md #12: magenta background, row 1 = 6 frames
walking down-left, row 2 = 6 walking up-left, row 3 = 4 idle poses) into the
game's grid: 6 x 3 cells of CELL_W x CELL_H, each figure's feet on the cell's
baseline and its legs centred, all sheets at one scale (adults ADULT_H tall).

Figures are found by gaps in the art, so frames that aren't on an exact grid
(row 3 often starts a column in) still come out right.

Usage: python slice_walk_sheet.py <out.png> <sheet.png> [--scale S]
       python slice_walk_sheet.py --batch <out_dir> <sheet.png>...  (one scale for all)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

CELL_W, CELL_H = 112, 128
ADULT_H = 112          # an adult figure's height in the cell, px
BASE = 124             # feet line in the cell
# Walk frames to keep, per sheet and row (0 = down-left, 1 = up-left), in play
# order. Generated sheets swap the carried item between hands in some frames,
# or turn the body; those frames flicker or make the walk look like a skip,
# so they're left out. Kept frames go in the first cells; the rest stay empty.
FRAMES = {
    "businessman": {1: [1, 2, 4, 5]},
    "newsboy": {0: [0, 1, 4], 1: [0, 2, 3, 5]},
    "older-woman": {0: [0, 1, 3, 4], 1: [0, 1, 3, 4]},
    "woman-evening": {0: [0, 2, 3, 5], 1: [0, 1, 3, 4]},
    "workman": {0: [0, 1, 2, 5], 1: [3, 4, 5, 1]},
    "gangster-a": {0: [3, 4, 5], 1: [0, 1, 2, 3, 4]},
}
SIZE = {"newsboy": 0.7, "woman-day": 0.96, "woman-evening": 0.95}   # drawn adult-size on the sheet; shrink here


def key_magenta(img: Image.Image) -> np.ndarray:
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    # how magenta a pixel is: red and blue high, green low
    m = np.minimum(r, b) - g
    alpha = np.clip((150 - m) * 255 / 90, 0, 255)          # m >= 150 clear, m <= 60 solid
    rgba = np.dstack([a, alpha]).astype(np.float32)
    # take the magenta spill out of edge pixels
    spill = np.clip(np.minimum(r, b) - g - 20, 0, None) * (1 - alpha / 255.0)
    rgba[..., 0] -= spill
    rgba[..., 2] -= spill
    rgba[..., 3] = alpha
    out = np.clip(rgba, 0, 255).astype(np.uint8)
    out[alpha == 0, :3] = 0
    return out


def runs(mask_1d, min_gap, min_len):
    """Spans of True separated by at least min_gap False."""
    spans, start, gap = [], None, 0
    for i, v in enumerate(mask_1d):
        if v:
            if start is None:
                start = i
            gap = 0
            end = i
        elif start is not None:
            gap += 1
            if gap >= min_gap:
                if end - start + 1 >= min_len:
                    spans.append((start, end + 1))
                start = None
    if start is not None and end - start + 1 >= min_len:
        spans.append((start, end + 1))
    return spans


def figures(rgba):
    solid = rgba[..., 3] > 100
    rows = runs(solid.any(axis=1), 12, 40)
    out = []
    for y0, y1 in rows[:3]:
        band = solid[y0:y1]
        cols = runs(band.any(axis=0), 10, 12)
        figs = []
        for x0, x1 in cols:
            sub = solid[y0:y1, x0:x1]
            ys = np.nonzero(sub.any(axis=1))[0]
            figs.append((x0, y0 + ys[0], x1, y0 + ys[-1] + 1))
        out.append(figs)
    return out


def leg_centre(rgba, box):
    x0, y0, x1, y1 = box
    sub = rgba[y0:y1, x0:x1, 3] > 100
    h = y1 - y0
    legs = sub[int(h * 0.72):]
    xs = np.nonzero(legs)[1]
    return x0 + (xs.mean() if xs.size else (x1 - x0) / 2)


def heights(path):
    rgba = key_magenta(Image.open(path))
    rows = figures(rgba)
    return [b[3] - b[1] for r in rows[:2] for b in r]


def slice_sheet(path, out, scale):
    rgba = key_magenta(Image.open(path))
    rows = figures(rgba)
    cols = max(6, max(len(r) for r in rows[:2]))       # 6- or 8-frame walks
    sheet = Image.new("RGBA", (CELL_W * cols, CELL_H * 3), (0, 0, 0, 0))
    src = Image.fromarray(rgba, "RGBA")
    keep = FRAMES.get(Path(path).stem, {})
    for r, figs in enumerate(rows):
        want = cols if r < 2 else 4
        if len(figs) != want:
            print(f"  {Path(path).name}: row {r + 1} has {len(figs)} figures (expected {want})")
        figs = figs[:want]
        if r in keep:
            figs = [figs[k] for k in keep[r] if k < len(figs)]
        for c, box in enumerate(figs):
            x0, y0, x1, y1 = box
            cx = leg_centre(rgba, box)
            fig = src.crop(box)
            w = max(1, round((x1 - x0) * scale))
            h = max(1, round((y1 - y0) * scale))
            fig = fig.resize((w, h), Image.LANCZOS)
            px = round(c * CELL_W + CELL_W / 2 - (cx - x0) * scale)
            py = r * CELL_H + BASE - h
            # keep inside its own cell
            cell = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
            cell.alpha_composite(fig, (px - c * CELL_W, py - r * CELL_H)) if px - c * CELL_W >= 0 and px - c * CELL_W + w <= CELL_W \
                else cell.paste(fig, (px - c * CELL_W, py - r * CELL_H), fig)
            sheet.alpha_composite(cell, (c * CELL_W, r * CELL_H))
    sheet.save(out)


def main(argv):
    if argv[0] == "--batch":
        out_dir = Path(argv[1])
        out_dir.mkdir(parents=True, exist_ok=True)
        sheets = argv[2:]
        adults = [h for s in sheets if "newsboy" not in s and "child" not in s for h in heights(s)]
        scale = ADULT_H / float(np.median(adults))
        print(f"scale {scale:.4f} (adult median {np.median(adults):.0f}px)")
        for s in sheets:
            slice_sheet(s, out_dir / (Path(s).stem + "-1-any.png"), scale * SIZE.get(Path(s).stem, 1.0))
    else:
        scale = float(argv[argv.index("--scale") + 1]) if "--scale" in argv else ADULT_H / float(np.median(heights(argv[1])))
        slice_sheet(argv[1], argv[0], scale)


if __name__ == "__main__":
    main(sys.argv[1:])
