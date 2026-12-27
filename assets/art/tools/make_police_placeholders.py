"""Stand-in police art, recoloured from sprites the game already has (PLACEHOLDERS.md):

  sprites/citizens/police-1-<skin>.png   the businessman walk sheet in navy, with brass buttons and a badge,
                                       once per skin tone
  sprites/police/station.png             the domed bank with a slate-blue roof, blue lamps and a sign

Run from the repo root: python3 assets/art/tools/make_police_placeholders.py
Then the station's night windows and outline:
  python3 assets/art/tools/make_lights.py assets/art/sprites/police assets/art/sprites/police/lights
Real sprites saved at the same paths replace both with no code change.
"""
import pathlib

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

ART = pathlib.Path("assets/art/sprites")
FONT = "assets/fonts/LeagueGothic-Regular.ttf"
CELL = (112, 128)                       # walk sheet cells (slice_walk_sheet.py)
GOLD = (236, 196, 92, 255)
SILVER = (232, 236, 240, 255)
SKINS = {"light": (1, 1, 1), "olive": (0.92, 0.84, 0.74), "brown": (0.64, 0.54, 0.47), "dark": (0.45, 0.36, 0.32)}


def officer(tone: tuple) -> Image.Image:
    img = Image.open(ART / "citizens/businessman-1-any.png").convert("RGBA")
    a = np.asarray(img).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    skin = _big_patches((r > 140) & (r - b > 45), 14)      # hands and face, not highlights on the cloth
    paper = (lum > 105) & (r - b <= 60) & ~skin
    ys = np.arange(a.shape[0])[:, None] % CELL[1]
    ys = ys - _tops(a[..., 3])          # rows down from the hat
    paper &= ys > 44                    # the folded newspaper, not the shirt front
    cloth = ~skin & ((lum <= 105) | (r - b > 45)) | paper
    level = np.where(paper, 34 + lum * 0.12, lum)
    navy = np.stack([level * 0.44 + 3, level * 0.62 + 6, level * 1.12 + 18], -1)
    out = a.copy()
    out[..., :3] = np.where(cloth[..., None], navy, np.where(skin[..., None], a[..., :3] * tone, a[..., :3]))
    out = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA").copy()
    _brass(out)
    return out


def _big_patches(mask: np.ndarray, least: int) -> np.ndarray:
    labels, n = ndimage.label(mask)
    sizes = np.concatenate([[0], ndimage.sum(mask, labels, range(1, n + 1))])
    return sizes[labels] >= least


def _tops(alpha: np.ndarray) -> np.ndarray:
    """The row each cell's figure starts on, for every pixel."""
    out = np.zeros(alpha.shape, np.int32)
    for y in range(0, alpha.shape[0], CELL[1]):
        for x in range(0, alpha.shape[1], CELL[0]):
            rows = np.nonzero((alpha[y:y + CELL[1], x:x + CELL[0]] > 128).any(1))[0]
            out[y:y + CELL[1], x:x + CELL[0]] = rows[0] if len(rows) else 0
    return out


def _brass(img: Image.Image) -> None:
    """Buttons down the coat and a badge, on the frames that face the viewer."""
    px = img.load()
    alpha = np.asarray(img)[..., 3]
    for row, col in [(0, c) for c in range(6)] + [(2, 0), (2, 2)]:
        cell = alpha[row * 128:row * 128 + 128, col * 112:col * 112 + 112] > 128
        ys, xs = np.nonzero(cell)
        if len(ys) == 0:
            continue
        top = ys.min()
        head = xs[(ys > top + 4) & (ys < top + 22)]
        mid = int(head.mean()) + (0 if row == 2 and col == 2 else -2)
        ox, oy = col * 112, row * 128
        for dy in (40, 48, 56):
            for x in (mid - 4, mid + 4):
                _dab(px, ox + x, oy + top + dy, GOLD)
        _dab(px, ox + mid + 9, oy + top + 37, SILVER)
        _dab(px, ox + mid + 9, oy + top + 39, SILVER)
        _dab(px, ox + mid, oy + top + 6, SILVER)          # the hat's badge


def _dab(px, x: int, y: int, colour) -> None:
    for dx in (0, 1):
        for dy in (0, 1):
            if px[x + dx, y + dy][3] > 128:
                px[x + dx, y + dy] = colour


def station() -> Image.Image:
    img = Image.open(ART / "sheet-01/bank.png").convert("RGBA")
    a = np.asarray(img).astype(np.float32)
    # only the building itself: the old sheet cut a street lamp in two beside it
    labels, n = ndimage.label(a[..., 3] > 0)
    sizes = ndimage.sum(a[..., 3] > 0, labels, range(1, n + 1))
    a[..., 3] *= labels == 1 + int(np.argmax(sizes))
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    lum = 0.3 * r + 0.59 * g + 0.11 * b
    roof = np.arange(a.shape[0])[:, None] < 200
    copper = (r - b > 42) & roof
    patina = (g - r > 8) & roof
    metal = ndimage.binary_closing(_big_patches(copper | patina, 60), np.ones((3, 3)))
    slate = np.stack([lum * 0.50, lum * 0.72, lum * 1.12 + 14], -1)
    a[..., :3] = np.where(metal[..., None], slate, a[..., :3])
    globe = _big_patches((lum > 200) & (np.arange(a.shape[0])[:, None] > 230), 20)
    a[..., :3] = np.where(globe[..., None], (90, 170, 255), a[..., :3])
    out = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA").copy()
    # pavement over the stump of that lamp, nothing beyond the pavement's edge
    out.paste(out.crop((38, 252, 56, 276)), (16, 236))
    for x in range(16, 34):
        for y in range(230, 262):
            if y < 255 - (x - 6) * 0.5:
                out.putpixel((x, y), (0, 0, 0, 0))
    out.alpha_composite(_sign(), SIGN_AT)
    return out


SIGN_AT = (63, 176)


def _sign() -> Image.Image:
    """A blue POLICE board, sheared onto the front's down-right slope."""
    k = 4
    w, h = 78, 17
    board = Image.new("RGBA", (w * k, h * k), (24, 46, 96, 255))
    d = ImageDraw.Draw(board)
    d.rectangle([0, 0, w * k - 1, h * k - 1], outline=(214, 190, 120, 255), width=k)
    d.text((w * k / 2, h * k / 2), "P O L I C E", fill=(244, 240, 225, 255), anchor="mm", font=ImageFont.truetype(FONT, 14 * k))
    drop = w // 2
    out = board.transform((w * k, (h + drop) * k), Image.AFFINE, (1, 0, 0, -0.5, 1, 0), Image.BICUBIC)
    return out.resize((w, h + drop), Image.LANCZOS)


if __name__ == "__main__":
    for skin, tone in SKINS.items():
        officer(tone).save(ART / f"citizens/police-1-{skin}.png")
    (ART / "police").mkdir(exist_ok=True)
    station().save(ART / "police/station.png")
