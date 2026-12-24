"""Cut Cathal's Gemini portrait sheets (26, 27) into assets/art/portraits/kinds/.

Each sheet is a grid of square sepia photos on flat magenta. Photos are found
by keying out the magenta, then saved 512x512 in reading order as
<kind>-<n>-<skin>.png (see scripts/ui/portraits.gd for how they are picked).
Run from the repo root: python3 assets/art/tools/cut_portrait_sheets.py
"""
from pathlib import Path
import numpy as np
from PIL import Image

ART = Path(__file__).resolve().parents[1]
REF = ART / "reference/gemini-2026-12-19"
OUT = ART / "portraits/kinds"

SHEETS = {
    "26-portraits-cast.webp": [
        "workman-1-light", "older-man-1-light", "young-man-1-light", "workman-2-light", "workman-3-light",
        "older-man-2-light", "older-woman-1-light", "woman-1-light", "newsboy-1-light", "priest-1-light",
        "police-1-light", "gangster-2-light", "gangster-3-light", "businessman-2-light", "workman-4-light",
        "gangster-4-light", "gangster-5-light", "older-man-3-light", "woman-evening-1-light", "older-man-4-light",
    ],
    "27-portraits-by-group.webp": [
        "workman-5-light", "workman-6-dark", "workman-7-olive", "older-man-5-olive",
        "woman-2-light", "woman-3-dark", "woman-4-olive", "woman-5-asian",
        "older-woman-2-light", "older-woman-3-dark", "older-woman-4-light", "older-woman-5-olive",
        "newsboy-2-light", "newsboy-3-dark", "newsboy-4-light", "newsboy-5-olive",
        "gangster-6-light", "gangster-7-dark", "gangster-8-olive", "gangster-9-olive",
    ],
}


def runs(on):
    out, start = [], None
    for i, v in enumerate(list(on) + [False]):
        if v and start is None:
            start = i
        elif not v and start is not None:
            if i - start > 40:
                out.append((start, i))
            start = None
    return out


def cut(sheet, names):
    im = Image.open(REF / sheet).convert("RGB")
    a = np.asarray(im).astype(int)
    photo = ~((a[..., 0] > 180) & (a[..., 2] > 180) & (a[..., 1] < 110))
    rows = runs(photo.mean(1) > 0.1)
    cols = runs(photo.mean(0) > 0.1)
    boxes = [(c0, r0, c1, r1) for r0, r1 in rows for c0, c1 in cols if photo[r0:r1, c0:c1].mean() > 0.8]
    assert len(boxes) == len(names), (sheet, len(boxes), rows, cols)
    for (c0, r0, c1, r1), name in zip(boxes, names):
        inset = 3  # drop the magenta fringe on the photo's edge
        im.crop((c0 + inset, r0 + inset, c1 - inset, r1 - inset)).resize((512, 512), Image.LANCZOS).save(OUT / f"{name}.png")
    print(sheet, len(boxes))


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for sheet, names in SHEETS.items():
        cut(sheet, names)
