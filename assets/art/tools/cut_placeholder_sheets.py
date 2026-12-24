#!/usr/bin/env python3
"""Cut the Gemini sheets that answer assets/art/GEMINI-PLACEHOLDER-PROMPTS.md
(downloaded 2026-12-19) into the game's sprite paths.

    python3 assets/art/tools/cut_placeholder_sheets.py            # from the repo root

Reads assets/art/reference/gemini-2026-12-19/<prompt numbers>-<name>.webp and
writes every piece to the path its prompt names (sprites/, ground/, ui/,
portraits/). Pieces are found by keying out the flat magenta background, then
taken in reading order (rows top to bottom, left to right), which is the order
each prompt asked for. Big buildings are warped so their plot's left, bottom and
right corners land exactly on the footprint framing IsoCityView uses.
Run make_lights.py afterwards for the building folders (this script does).
"""
import json, pathlib, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

ROOT = pathlib.Path(__file__).resolve().parents[3]
ART = ROOT / "assets/art"
SRC = ART / "reference/gemini-2026-12-19"
SPR = ART / "sprites"
MAGENTA = np.array([255, 0, 255], np.float32)


# ---------------------------------------------------------------- keying

def key(path, thresh=70.0, soft=30.0):
    """RGBA array of a magenta sheet: background transparent, magenta spill removed."""
    rgb = np.asarray(Image.open(path).convert("RGB")).astype(np.float32)
    # distance from magenta, chroma weighted (dark outlines stay solid)
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mag = np.minimum(r, b) - g                    # how magenta a pixel is
    dist = np.sqrt(((rgb - MAGENTA) ** 2).sum(-1))
    fg = (dist > thresh) & (mag < 150)
    fg = ndi.binary_opening(fg, iterations=1)
    fg = ndi.binary_fill_holes(ndi.binary_closing(fg, iterations=2))
    alpha = np.clip((dist - (thresh - soft)) / (soft * 2.0), 0, 1)
    solid = ndi.binary_erosion(fg, iterations=2)
    alpha = np.where(solid, 1.0, alpha * fg)
    # despill: take back the magenta cast on edge pixels
    m = np.clip(mag, 0, None)
    edge = fg & ~solid
    rgb2 = rgb.copy()
    rgb2[..., 0] -= m
    rgb2[..., 2] -= m
    alpha = np.where(edge & (m > 70), 0.0, np.where(edge & (m > 30), alpha * 0.5, alpha))
    # pixels inside the sprite that are pure magenta (gaps in railings, under arms)
    hole = (dist < thresh * 0.6)
    alpha = np.where(hole, 0.0, alpha)
    out = np.dstack([rgb2.clip(0, 255), alpha * 255]).astype(np.uint8)
    return out


def pieces(rgba, min_area=400, join=6):
    """[(x0, y0, x1, y1)] of each separate piece."""
    a = rgba[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(a, iterations=join))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab), 1):
        if (a[sl] & (lab[sl] == i)).sum() < min_area:
            continue
        boxes.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
    return boxes


def reading_order(boxes):
    """Rows top to bottom (by vertical overlap), then left to right."""
    boxes = sorted(boxes, key=lambda b: (b[1] + b[3]) / 2)
    rows = []
    for b in boxes:
        cy = (b[1] + b[3]) / 2
        for row in rows:
            if row["y0"] <= cy <= row["y1"]:
                row["items"].append(b)
                row["y0"] = min(row["y0"], b[1])
                row["y1"] = max(row["y1"], b[3])
                break
        else:
            rows.append({"y0": b[1], "y1": b[3], "items": [b]})
    rows.sort(key=lambda r: r["y0"])
    return [sorted(r["items"], key=lambda b: b[0]) for r in rows]


def crop(rgba, box, pad=0):
    x0, y0, x1, y1 = box
    sub = rgba[y0:y1, x0:x1].copy()
    # keep only this piece's pixels (a neighbour's stray edge can sit in the box)
    a = sub[..., 3] > 40
    lab, n = ndi.label(ndi.binary_dilation(a, iterations=6))
    if n > 1:
        sizes = ndi.sum(a, lab, range(1, n + 1))
        keep = lab == (int(np.argmax(sizes)) + 1)
        sub[..., 3] = np.where(keep, sub[..., 3], 0)
    img = Image.fromarray(sub, "RGBA")
    bb = img.getbbox()
    img = img.crop(bb)
    if pad:
        big = Image.new("RGBA", (img.width + pad * 2, img.height + pad * 2))
        big.paste(img, (pad, pad))
        img = big
    return img


def union(boxes):
    return (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))


def split_columns(img, min_gap=6):
    """Split a row of touching-in-dilation pieces at empty columns."""
    a = np.asarray(img)[..., 3] > 40
    cols = a.any(0)
    runs, start = [], None
    for x, c in enumerate(list(cols) + [False]):
        if c and start is None:
            start = x
        elif not c and start is not None:
            runs.append([start, x])
            start = None
    merged = [runs[0]]
    for r in runs[1:]:
        if r[0] - merged[-1][1] < min_gap or r[1] - r[0] < 12:
            merged[-1][1] = r[1]
        else:
            merged.append(r)
    out = []
    for x0, x1 in merged:
        p = img.crop((x0, 0, x1, img.height))
        out.append(p.crop(p.getbbox()))
    return out


def save(img, path):
    path = pathlib.Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path)
    print("  ", path.relative_to(ROOT), img.size)


def fit_square(img, size, margin=2):
    s = (size - margin * 2) / max(img.size)
    im = img.resize((max(1, round(img.width * s)), max(1, round(img.height * s))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size))
    out.paste(im, ((size - im.width) // 2, (size - im.height) // 2))
    return out


def sheet(name):
    return key(SRC / f"{name}.webp")


# ---------------------------------------------------------------- big buildings

def plot_corners(img):
    """Left, bottom and right corners of a building's plot (alpha extremes)."""
    a = np.asarray(img)[..., 3] > 128
    ys, xs = np.nonzero(a)
    def at(mask_x=None, mask_y=None):
        if mask_x is not None:
            sel = xs == mask_x
            return np.array([mask_x, np.median(ys[sel])], float)
        sel = ys == mask_y
        return np.array([np.median(xs[sel]), mask_y], float)
    left = at(mask_x=xs.min())
    right = at(mask_x=xs.max())
    bottom = at(mask_y=ys.max())
    return left, bottom, right


def frame_on_footprint(img, fu, fv, scale=None):
    """Warp a building so its plot corners sit on an fu x fv footprint's framing:
    the image is as wide as the footprint's diamond and its bottom row is the
    footprint's bottom corner (IsoCityView._sprite_rect)."""
    l, b, r = plot_corners(img)
    if scale is None:
        scale = (r[0] - l[0]) / ((fu + fv) * 64.0)        # image px per world px, keep the art's resolution
    W = (fu + fv) * 64.0 * scale
    # target corners, y measured up from the bottom (filled in once the height is known)
    tl = np.array([0.0, -fu * 32.0 * scale])
    tb = np.array([fu * 64.0 * scale, 0.0])
    tr = np.array([W, -fv * 32.0 * scale])
    src = np.array([l, b, r])
    dst = np.array([tl, tb, tr])
    # affine dst = A @ src + t
    M = np.hstack([src, np.ones((3, 1))])
    A = np.linalg.solve(M, dst)                           # 3x2
    corners = np.array([[0, 0, 1], [img.width, 0, 1], [0, img.height, 1], [img.width, img.height, 1]], float)
    tc = corners @ A
    top = tc[:, 1].min()
    H = int(np.ceil(-top)) + 1
    # PIL wants the inverse map: output (x, y_out) -> source; y_out = y + H - 1 (bottom corner on the last row)
    full = np.vstack([A.T, [0, 0, 1]])                    # 3x3: [x', y', 1] = full @ [x, y, 1]
    shift = np.array([[1, 0, 0], [0, 1, H - 1], [0, 0, 1]], float)
    inv = np.linalg.inv(shift @ full)
    out = img.transform((int(round(W)), H), Image.AFFINE, tuple(inv[:2].ravel()), resample=Image.BICUBIC)
    return out.crop((0, out.getbbox()[1], out.width, out.height))


# ---------------------------------------------------------------- sheets

def city_poles_signals():
    print("01-02-08 signals, tram poles, park ironwork")
    s = sheet("01-02-08-signals-poles-railings")
    rows = reading_order(pieces(s))
    top, bottom = rows[0], rows[1]
    lamps = {}
    for b, state in zip(top[:3], ["green", "amber", "red"]):
        im = crop(s, b)
        save(im, SPR / f"signals/traffic-light-{state}.png")
        lamps[state] = lit_lamp_y(im, state)
    (SPR / "signals/lamps.json").write_text(json.dumps(lamps, indent=1) + "\n")
    for b, name in zip(top[3:6], ["catenary-pole", "catenary-pole-sign", "catenary-pole-wood"]):
        im = crop(s, b)
        save(centre_post(im), SPR / f"tram/{name}.png")
        if name == "catenary-pole":
            save(centre_post(bare_post(im)), SPR / "tram/catenary-pole-bare.png")
    # bottom row: railing (down-right), railing (down-left), post, gates (gate pair split in two by the slicer)
    bottom = sorted(bottom, key=lambda b: b[0])
    rails = [b for b in bottom if (b[2] - b[0]) > 180]
    rest = [b for b in bottom if (b[2] - b[0]) <= 180]
    save(crop(s, rails[0]), SPR / "park/railing-u.png")
    save(crop(s, rails[1]), SPR / "park/railing-v.png")
    # the lone post is the narrowest; the gate is the two pieces either side of a gap
    rest.sort(key=lambda b: b[2] - b[0])
    post = rest[0]
    save(crop(s, post), SPR / "park/railing-post.png")
    gate = [b for b in rest if b != post]
    if gate:
        g = Image.fromarray(s[union(gate)[1]:union(gate)[3], union(gate)[0]:union(gate)[2]].copy(), "RGBA")
        save(g.crop(g.getbbox()), SPR / "park/gates.png")


def lit_lamp_y(im, state):
    """Where the lit lamp sits, as fractions of the sprite (for the night glow)."""
    a = np.asarray(im).astype(np.int16)
    r, g, b, al = a[..., 0], a[..., 1], a[..., 2], a[..., 3]
    if state == "green":
        m = (g > 150) & (g - r > 50) & (g - b > 30)
    elif state == "amber":
        m = (r > 180) & (g > 110) & (b < 90) & (r - g < 110)
    else:
        m = (r > 170) & (g < 90) & (b < 90)
    m &= al > 128
    ys, xs = np.nonzero(m)
    if len(ys) == 0:
        return [0.5, 0.2]
    return [round(float(np.median(xs)) / im.width, 3), round(float(np.median(ys)) / im.height, 3)]


def post_x(im):
    a = np.asarray(im)[..., 3] > 128
    lower = a[int(im.height * 0.55):int(im.height * 0.85)]
    cols = lower.sum(0)
    xs = np.nonzero(cols > cols.max() * 0.5)[0]
    return (xs.min() + xs.max() + 1) / 2.0


def centre_post(im):
    """Pad a pole sprite so its post stands on the middle column."""
    px = post_x(im)
    half = int(np.ceil(max(px, im.width - px)))
    out = Image.new("RGBA", (half * 2, im.height))
    out.paste(im, (int(round(half - px)), 0))
    return out


def bare_post(im):
    """The pole without its bracket arm: keep only the post's columns (plus the finial)."""
    px = post_x(im)
    a = np.asarray(im)[..., 3] > 128
    lower = a[int(im.height * 0.55):int(im.height * 0.85)]
    cols = lower.sum(0)
    xs = np.nonzero(cols > 0)[0]
    base = a[int(im.height * 0.9):]
    bx = np.nonzero(base.any(0))[0]
    x0, x1 = min(xs.min(), bx.min()), max(xs.max(), bx.max()) + 1
    w = max(px - x0, x1 - px)
    x0, x1 = int(px - w), int(np.ceil(px + w))
    arr = np.asarray(im).copy()
    arr[:, :x0, 3] = 0
    arr[:, x1:, 3] = 0
    out = Image.fromarray(arr, "RGBA")
    return out.crop(out.getbbox())


def city_rubble_warehouses():
    print("03-07 rubble, dock warehouses")
    s = sheet("03-07-rubble-dock-warehouses")
    rows = reading_order(pieces(s, join=3))
    flat = [b for r in rows for b in r]
    imgs = []
    for b in flat:
        im = crop(s, b)
        parts = split_columns(im)
        imgs.extend(parts)
    imgs = [i for i in imgs if i.width > 60]
    for i, im in enumerate(imgs[:4]):
        save(im, SPR / f"rubble/rubble-{i + 1}.png")
    for i, im in enumerate(imgs[4:7]):
        save(im, SPR / f"landmarks/dock-warehouse-{i + 1}.png")


def city_landmarks():
    print("04-06 church, factory, pier warehouse")
    for name, fu, fv in [("04-church", 3, 3), ("05-factory", 3, 3), ("06-pier-warehouse", 7.3, 3)]:
        s = sheet(name)
        b = max(pieces(s, join=10), key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
        im = crop(s, b)
        out = frame_on_footprint(im, fu, fv)
        save(out, SPR / f"landmarks/{name[3:]}.png")


def city_motorway_harbour():
    print("09-11 motorway, quay and pier pieces")
    s = sheet("09-11-motorway-harbour-pieces")
    rows = reading_order(pieces(s))
    top, bottom = rows[0], rows[1]
    # both deck sections came out running down-left (Gemini drew the same one twice);
    # the deck strip is made from the first by make_deck() below
    deck = crop(s, top[0])
    save(deck, ART / "reference/gemini-2026-12-19/cut/motorway-deck-section.png")
    save(crop(s, top[2]), SPR / "motorway/pier.png")
    names = ["quay-edge", "pier-planks", "bollard", "rope-crates"]
    # bottom row order on the sheet: quay edge, pier, bollard, rope + crates
    for b, n in zip(bottom, names):
        save(crop(s, b), SPR / f"harbour/{n}.png")


# Mirrored deck section (road running down-right), measured on the sprite:
# image px of the road's middle at the section's far (upper-left) cut, the
# image px per lot along x (64 world px), and the section's length in lots.
DECK_O = (122.5, 81.0)
DECK_PX_PER_LOT = 89.6
DECK_LEN = 3.17
DECK_PIECES = 7
DECK_HALF = 1.2               # lots from the middle to each outer parapet
DECK_FASCIA = 41.0            # world px from the road surface to the bottom of the beams


def make_deck():
    """Cut the deck section into DECK_PIECES slices along the road, each its
    own sprite, so each sorts with what's near it (CityMotorway). A pixel's
    place along the road is read off the road surface, or off the near or far
    edge for the parapets and beams below and above it; anything past the
    section's near end (the cut face with the beam ends) is dropped, so
    sections join without showing it."""
    from PIL import ImageOps
    sec = ImageOps.mirror(Image.open(ART / "reference/gemini-2026-12-19/cut/motorway-deck-section.png").convert("RGBA"))
    a = np.asarray(sec).copy()
    k = DECK_PX_PER_LOT / 64.0                          # image px per world px
    H, W = a.shape[:2]
    ys, xs = np.mgrid[0:H, 0:W].astype(np.float32)
    X = (xs - DECK_O[0]) / k
    Y = (ys - DECK_O[1]) / k
    u = (X / 64.0 + Y / 32.0) / 2.0
    v = (Y / 32.0 - X / 64.0) / 2.0
    h = DECK_HALF
    along = np.where(v > h, X / 64.0 + h, np.where(v < -h, X / 64.0 - h, u))
    d = DECK_LEN / DECK_PIECES
    meta = {"k": round(k, 4), "piece": round(d, 4), "fascia": DECK_FASCIA, "pieces": []}
    for i in range(DECK_PIECES):
        lo, hi = i * d - 0.01, (i + 1) * d + 0.01           # a hair of overlap, so no seams
        m = (along >= lo) & (along < hi)
        piece = a.copy()
        piece[..., 3] = np.where(m, piece[..., 3], 0)
        im = Image.fromarray(piece, "RGBA")
        bb = im.getbbox()
        im = im.crop(bb)
        # image px of this piece's start on the road's middle line, (i * d, 0, 0)
        ox = DECK_O[0] + (i * d) * 64.0 * k - bb[0]
        oy = DECK_O[1] + (i * d) * 32.0 * k - bb[1]
        save(im, SPR / f"motorway/deck-{i + 1}.png")
        meta["pieces"].append([round(ox, 2), round(oy, 2)])
    (SPR / "motorway/deck.json").write_text(json.dumps(meta, indent=1) + "\n")


def boats():
    print("12-15 boats")
    dirs = ["s", "sw", "w", "nw", "n", "ne", "e", "se"]
    for name, kind in [("12-boat-tug", "tug"), ("13-boat-barge", "barge"), ("14-boat-lighter", "lighter"), ("15-boat-steamer", "steamer")]:
        s = sheet(name)
        rows = reading_order(pieces(s, join=8))
        flat = [b for r in rows for b in r]
        assert len(flat) == 8, (name, len(flat))
        for b, d in zip(flat, dirs):
            save(crop(s, b), SPR / f"boats/{kind}/{d}.png")


def textures():
    print("10, 16 water and yard textures")
    rgb = np.asarray(Image.open(SRC / "10-16-water-yard-textures.webp").convert("RGB")).astype(np.int16)
    mag = (np.minimum(rgb[..., 0], rgb[..., 2]) - rgb[..., 1]) > 120
    lab, n = ndi.label(~mag)
    boxes = sorted([sl for sl in ndi.find_objects(lab) if (sl[0].stop - sl[0].start) > 200], key=lambda sl: sl[1].start)
    for sl, name in zip(boxes, ["water", "yard"]):
        y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
        inset = 8                                         # skip the soft rim Gemini paints at the edge
        tile = Image.fromarray(rgb[y0 + inset:y1 - inset, x0 + inset:x1 - inset].astype(np.uint8), "RGB")
        side = min(tile.size)
        tile = tile.crop((0, 0, side, side)).resize((512, 512), Image.LANCZOS)
        save(seamless(tile), ART / f"ground/{name}.png")


def seamless(img, band=0.25):
    """Make a texture wrap: blend each edge into the opposite one over a band."""
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    b = int(w * band)
    rolled = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    t = np.ones((h, w), np.float32)
    ramp = np.linspace(0, 1, b)
    t[:, :b] = np.minimum(t[:, :b], ramp[None, :])
    t[:, -b:] = np.minimum(t[:, -b:], ramp[::-1][None, :])
    t[:b, :] = np.minimum(t[:b, :], ramp[:, None])
    t[-b:, :] = np.minimum(t[-b:, :], ramp[::-1][:, None])
    # edges come from the rolled copy (whose edges are the source's middle, so they
    # wrap), the middle from the source itself
    out = rolled * (1 - t[..., None]) + a * t[..., None]
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGB")


def ui_icons():
    print("17-18 map pins and card icons")
    s = sheet("17-18-map-and-card-icons")
    rows = reading_order(pieces(s, min_area=150, join=4))
    flat = [b for r in rows for b in r]
    names = ["pin-gang", "pin-front", "pin-warning", "pin-destroyed", "pin-order", "flag",
             "sound-on", "sound-off", "day", "night", "add", "heat",
             "fortify", "upgrade", "zoom", "racket-gambling", "racket-vice", "garrison",
             "resistance", "wage", "income", "captain", "crew", None,          # second moon: duplicate
             None, "cancel", "history"]                                        # second sun: duplicate
    assert len(flat) == len(names), len(flat)
    for b, n in zip(flat, names):
        if n is None:
            continue
        save(fit_square(crop(s, b), 64), ART / f"ui/icons/{n}.png")


def sandbags():
    """The sandbags under the fortify icon's window, cut free of it and sheared so
    they run down-right along a wall (the game mirrors them for the other side)."""
    print("17-18 sandbags, from the fortify icon")
    x0, y0, x1, y1 = 15, 505, 157, 580
    bags = Image.fromarray(sheet("17-18-map-and-card-icons")[y0:y1, x0:x1].copy(), "RGBA")
    # the top edge of the pile, traced at 7x; everything above it is window and brick
    top = [(60, 140), (110, 88), (165, 60), (230, 54), (290, 64), (318, 82), (370, 74), (430, 78), (490, 108),
           (530, 133), (545, 116), (600, 83), (680, 64), (730, 66), (790, 60), (850, 86), (910, 135)]
    mask = Image.new("L", ((x1 - x0) * 7, (y1 - y0) * 7), 0)
    ImageDraw.Draw(mask).polygon(top + [(994, 160), (994, 525), (0, 525), (0, 160)], fill=255)
    a = np.minimum(np.asarray(bags)[..., 3], np.asarray(mask.resize(bags.size, Image.LANCZOS)))
    bags.putalpha(Image.fromarray(a))
    bags = bags.crop(bags.getbbox())
    w, h = bags.size
    out = bags.transform((w, h + w // 2), Image.AFFINE, (1, 0, 0, -0.5, 1, 0), Image.BICUBIC)
    save(out.crop(out.getbbox()), SPR / "fortify/sandbags.png")


def ui_bits():
    print("19 card bits")
    s = sheet("19-card-bits")
    rows = reading_order(pieces(s, min_area=150))
    names = [["tag", "tag-paper"], ["bar-empty", "bar-fill"], ["meter-on", "meter-off"],
             ["arrow-up", "arrow-down"], ["label-box", "toast-box"]]
    assert [len(r) for r in rows] == [2, 2, 2, 2, 2], [len(r) for r in rows]
    for r, ns in zip(rows, names):
        for b, n in zip(r, ns):
            save(crop(s, b), ART / f"ui/{n}.png")
    # the tag at label size, so its 9-slice rim (6 px) stays thin
    for n in ["tag", "tag-paper"]:
        im = Image.open(ART / f"ui/{n}.png")
        h = 22
        save(im.resize((round(im.width * h / im.height), h), Image.LANCZOS), ART / f"ui/{n}-small.png")


def ui_backdrops():
    print("20 card backdrops")
    s = sheet("20-card-backdrops")
    boxes = sorted(pieces(s, min_area=150), key=lambda b: b[0])
    big = [b for b in boxes if (b[2] - b[0]) > 150]
    corners = [b for b in boxes if (b[2] - b[0]) <= 150]
    save(crop(s, big[0]), ART / "ui/backdrop-studio.png")
    save(crop(s, big[1]), ART / "ui/backdrop-sky.png")
    u = union(corners)
    g = Image.fromarray(s[u[1]:u[3], u[0]:u[2]].copy(), "RGBA")
    save(g, ART / "ui/photo-corners.png")


def portraits():
    print("21-22 portraits")
    for name, out in [("21-portrait-gangster", "gangster-1-light"), ("22-portrait-businessman", "businessman-1-light")]:
        im = Image.open(SRC / f"{name}.webp").convert("RGB").resize((512, 512), Image.LANCZOS)
        save(im, ART / f"portraits/kinds/{out}.png")


def lights():
    tool = ART / "tools/make_lights.py"
    subprocess.run([sys.executable, str(tool), str(SPR / "landmarks"), str(SPR / "landmarks/lights")], check=True)


if __name__ == "__main__":
    city_poles_signals()
    city_rubble_warehouses()
    city_landmarks()
    city_motorway_harbour()
    make_deck()
    boats()
    textures()
    ui_icons()
    sandbags()
    ui_bits()
    ui_backdrops()
    portraits()
    lights()
