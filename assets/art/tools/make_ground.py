"""Make the seamless ground textures the city's streets, pavements and squares are painted with.

Usage: python3 make_ground.py <out_dir>   (default: ../ground next to this script)

Every texture is square, tiles without seams, and is laid out in the city's own (u, v)
lot space, not on screen: the game projects it into the isometric view, so stones and
slabs stay square to the streets at any zoom. x runs along u, y along v. One texture
covers TILE_UNITS lots (set per material in iso_city_view.gd). Colours are sampled
from the Gemini road and park sheets so the paint matches the buildings.
"""
import os, sys
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(1923)


def noise(scale, n=N):
    """Periodic smooth noise in [-1, 1]: white noise low-passed in frequency space wraps by construction."""
    f = np.fft.fftfreq(n)
    r = np.sqrt(f[None, :] ** 2 + f[:, None] ** 2)
    filt = np.exp(-(r * scale) ** 2)
    x = np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * filt))
    return x / (np.abs(x).max() + 1e-9)


def fractal(scales=(48, 16, 5), weights=(0.6, 0.3, 0.1), n=N):
    return sum(w * noise(s, n) for s, w in zip(scales, weights))


def save(a, path):
    Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB").save(path)


def shade(base, amount):
    return base[None, None, :] + amount[..., None]


def asphalt():
    base = np.array([74, 73, 72], np.float32)
    a = shade(base, 7 * fractal() + 5 * rng.standard_normal((N, N)))
    # tar-sealed repairs: a few slightly darker rectangles
    for _ in range(5):
        x, y = rng.integers(0, N, 2)
        w, h = rng.integers(20, 70, 2)
        ys = np.arange(y, y + h) % N
        xs = np.arange(x, x + w) % N
        a[np.ix_(ys, xs)] -= 4
    # hairline cracks: wandering dark lines, wrapped
    for _ in range(6):
        p = rng.uniform(0, N, 2)
        d = rng.uniform(0, 2 * np.pi)
        for _ in range(rng.integers(30, 90)):
            d += rng.normal(0, 0.35)
            p = (p + [np.cos(d), np.sin(d)]) % N
            a[int(p[1]), int(p[0])] -= 22
    # light aggregate speckle
    m = rng.random((N, N)) < 0.012
    a[m] += 20
    return a


def stones(rows, length, base, jitter, joint, gap=2, bevel=16, n=N, warm=0.25):
    """Rows of rectangular stones (courses run along x), offset row to row, seamless."""
    a = np.zeros((n, n, 3), np.float32)
    mottle = 6 * fractal((10, 3), (0.7, 0.3), n)
    rh = n // rows
    yy, xx = np.mgrid[0:rh, 0:n]
    for r in range(rows):
        lengths = []
        while sum(lengths) < n - length[1]:
            lengths.append(int(rng.integers(*length)))
        lengths.append(n - sum(lengths))
        x0 = int(rng.integers(0, n))
        for L in lengths:
            col = base + rng.normal(0, 1.5, 3)
            col = col + (rng.random() - 0.5) * 2 * warm * np.array([14, 4, -10])
            col += rng.normal(0, jitter)
            xs = (x0 + np.arange(L)) % n
            ys = r * rh + np.arange(rh)
            block = np.empty((rh, L, 3), np.float32)
            block[:] = col
            ly, lx = np.mgrid[0:rh, 0:L]
            edge = (ly < gap) | (lx < gap)
            # bevel: light from the upper left (low x, low y), dark lower right
            lit = (ly < gap + 2) | (lx < gap + 2)
            dark = (ly >= rh - 2) | (lx >= L - 2)
            block[lit & ~edge] += bevel
            block[dark & ~edge] -= bevel
            # rounded tops: a little lighter in the middle
            cy = 1 - np.abs((ly - rh / 2) / (rh / 2))
            cx = 1 - np.abs((lx - L / 2) / (L / 2))
            block += (np.minimum(cy, cx) * 8)[..., None]
            block[edge] = joint
            a[np.ix_(ys, xs)] = block
            x0 += L
    a += mottle[..., None] * (a.mean(-1, keepdims=True) > joint.mean() + 4)
    return a


def setts():
    """Granite setts for side streets: courses across the street."""
    return stones(9, (24, 42), np.array([112, 101, 90], np.float32), 7, np.array([58, 52, 47], np.float32), gap=2, bevel=14, n=252)


def cobbles():
    """Warmer, smaller rounded cobbles for squares."""
    n = N
    a = np.zeros((n, n, 3), np.float32) + [70, 60, 52]
    cell = 16
    base = np.array([146, 128, 108], np.float32)
    yy, xx = np.mgrid[0:n, 0:n]
    best = np.full((n, n), 1e9)
    owner = np.zeros((n, n), int)
    pts = []
    for j in range(n // cell):
        for i in range(n // cell):
            off = (cell / 2) * (j % 2)
            pts.append(((i * cell + off + rng.normal(0, 2.0)) % n, (j * cell + cell / 2 + rng.normal(0, 2.0)) % n))
    cols = [base + rng.normal(0, 9) + rng.normal(0, 1.5, 3) for _ in pts]
    second = np.full((n, n), 1e9)
    for k, (px, py) in enumerate(pts):
        dx = (xx - px + n / 2) % n - n / 2
        dy = (yy - py + n / 2) % n - n / 2
        d = np.sqrt(dx * dx + dy * dy)
        closer = d < best
        second = np.where(closer, best, np.minimum(second, d))
        owner = np.where(closer, k, owner)
        best = np.where(closer, d, best)
        # remember offsets for the bevel
        if k == 0:
            ox = np.zeros((n, n)); oy = np.zeros((n, n))
        ox = np.where(closer, dx, ox)
        oy = np.where(closer, dy, oy)
    cols = np.array(cols)
    a = cols[owner]
    rim = second - best
    a[rim < 1.6] = [66, 58, 50]
    light = np.clip(-(ox + oy) / cell, -1, 1)
    a += (light * 16)[..., None] * (rim >= 1.6)[..., None]
    a += (4 * fractal((12, 3), (0.7, 0.3)))[..., None]
    return a


def slabs():
    """Pavement flagstones: a 4 x 4 grid of slabs, the odd one cracked or stained."""
    n = N
    s = n // 4
    a = np.zeros((n, n, 3), np.float32)
    base = np.array([146, 137, 124], np.float32)
    for j in range(4):
        for i in range(4):
            col = base + rng.normal(0, 5) + rng.normal(0, 1, 3)
            blk = np.zeros((s, s, 3), np.float32) + col
            blk += (5 * fractal((8, 3), (0.7, 0.3), s))[..., None]
            ly, lx = np.mgrid[0:s, 0:s]
            blk[(ly < 3) | (lx < 3)] += 10
            blk[(ly >= s - 2) | (lx >= s - 2)] -= 12
            if rng.random() < 0.25:
                p = rng.uniform(8, s - 8, 2); d = rng.uniform(0, 6.3)
                for _ in range(40):
                    d += rng.normal(0, 0.4)
                    p = np.clip(p + [np.cos(d), np.sin(d)], 0, s - 1)
                    blk[int(p[1]), int(p[0])] -= 30
            if rng.random() < 0.2:
                cy, cx = rng.uniform(10, s - 10, 2)
                st = np.exp(-(((ly - cy) ** 2 + (lx - cx) ** 2) / (2 * rng.uniform(40, 120))))
                blk -= (st * 14)[..., None]
            blk[(ly < 1) | (lx < 1)] = [92, 86, 78]
            a[j * s:(j + 1) * s, i * s:(i + 1) * s] = blk
    return a


def kerb():
    """Granite kerb stones, laid end to end along x; y is across the kerb, face at the bottom."""
    a = stones(4, (52, 84), np.array([168, 161, 150], np.float32), 6, np.array([96, 90, 82], np.float32), gap=2, bevel=10)
    return a[:64]


def grass():
    n = N
    g = fractal((40, 12, 3), (0.5, 0.3, 0.2))
    base = np.array([78, 98, 48], np.float32)
    a = base + g[..., None] * [18, 22, 10]
    # tufts: short darker and lighter blades
    for _ in range(1600):
        x, y = rng.integers(0, n, 2)
        c = rng.choice([-22, -14, 16, 24])
        for k in range(rng.integers(2, 5)):
            a[(y - k) % n, x] += [c, c * 1.1, c * 0.5]
    # worn patches and the odd daisy
    worn = noise(30) > 0.55
    a[worn] = a[worn] * 0.6 + np.array([112, 104, 74]) * 0.4
    for _ in range(40):
        x, y = rng.integers(0, n, 2)
        a[y, x] = [230, 226, 200]
    return a


def yard():
    """Bare backyard earth with gravel, for inner yards that are not planted."""
    a = np.array([92, 82, 68], np.float32) + (9 * fractal())[..., None]
    m = rng.random((N, N))
    a[m < 0.03] += 22
    a[m > 0.985] -= 20
    return a


# ------------------------------------------------------------ from the Gemini sheets
#
# The Gemini road sheet paints each piece as an isometric diamond. Unskewing a
# diamond gives the same piece seen straight down, in (u, v) lot space, which the
# game lays back into the view along each street: so the streets are the sheet's
# own art, stretched only to fit each street's width.

def _cells(sheet, bands, cols, cell_w):
    rgb = np.asarray(Image.open(sheet).convert("RGB")).astype(np.float32)
    mag = (rgb[..., 0] > 180) & (rgb[..., 2] > 180) & (rgb[..., 1] < 90)
    return rgb, mag


def unskew(rgb, mag, box, xr=(0.015, 0.985), yr=(0.015, 0.985), size=256):
    """box: (x0, y0, x1, y1) around one diamond. xr/yr: part of the piece to keep, 0..1 along u/v."""
    x0, y0, x1, y1 = box
    m = ~mag[y0:y1, x0:x1]
    ys, xs = np.nonzero(m)
    l, t, r, b = x0 + xs.min(), y0 + ys.min(), x0 + xs.max(), y0 + ys.max()
    cx, cy = (l + r) / 2, (t + b) / 2
    top, right, left = np.array([cx, t]), np.array([r, cy]), np.array([l, cy])
    S, T = np.meshgrid(np.linspace(*xr, size), np.linspace(*yr, size))
    P = top + S[..., None] * (right - top) + T[..., None] * (left - top)
    xi = np.clip(P[..., 0], 0, rgb.shape[1] - 1.001)
    yi = np.clip(P[..., 1], 0, rgb.shape[0] - 1.001)
    xa, ya = np.floor(xi).astype(int), np.floor(yi).astype(int)
    fx, fy = (xi - xa)[..., None], (yi - ya)[..., None]
    return (rgb[ya, xa] * (1 - fx) * (1 - fy) + rgb[ya, xa + 1] * fx * (1 - fy)
            + rgb[ya + 1, xa] * (1 - fx) * fy + rgb[ya + 1, xa + 1] * fx * fy)


def from_sheets(art, out):
    roads = os.path.join(art, "reference", "new", "roads.jpg")
    green = os.path.join(art, "reference", "new", "greenery.jpg")
    rgb, mag = _cells(roads, None, None, None)
    R1, R2 = (50, 210), (300, 460)
    box = lambda col, band: (col * 224, band[0], (col + 1) * 224, band[1])
    pieces = {
        # straight road along v: kerbs at 0.155 / 0.845 of the piece; keep a thin pavement margin
        "road": (box(0, R1), (0.10, 0.90), (0.015, 0.985)),
        "junction": (box(2, R1), (0.10, 0.90), (0.10, 0.90)),        # zebra crossings, corner kerbs
        "junction-plain": (box(3, R1), (0.10, 0.90), (0.10, 0.90)),
        "tram": (box(5, R2), (0.18, 0.92), (0.015, 0.985)),          # two tracks, centres at 0.33 / 0.76
        "setts": (box(1, R2), (0.015, 0.985), (0.015, 0.985)),       # granite setts, gutter down the middle
        "slabs": (box(2, R2), (0.015, 0.985), (0.015, 0.985)),       # pavement flags
        "plaza": (box(3, R2), (0.015, 0.985), (0.015, 0.985)),       # herringbone brick
        "flags": (box(4, R2), (0.015, 0.985), (0.015, 0.985)),       # big square flags
    }
    for name, (bx, xr, yr) in pieces.items():
        save(unskew(rgb, mag, bx, xr, yr), os.path.join(out, name + ".png"))
        print(name, "<- roads sheet")
    grgb, gmag = _cells(green, None, None, None)
    save(unskew(grgb, gmag, (15, 575, 275, 722), (0.06, 0.94), (0.06, 0.94)), os.path.join(out, "grass.png"))
    print("grass <- greenery sheet")


def cloud_noise(path):
    """Tileable noise for the weather shader: R big billows, G medium, B fine detail.
    Sampling this is far cheaper on the GPU than computing noise per pixel."""
    chans = []
    for scales in [(60, 24), (24, 9), (9, 3)]:
        x = fractal(scales, (0.75, 0.25))
        x = (x - x.min()) / (x.max() - x.min())
        chans.append(x * 255)
    Image.fromarray(np.dstack(chans).astype(np.uint8), "RGB").save(path)


def unskew_top(rgb, box, xr, yr, size=256):
    """Like unskew, for pieces drawn as slabs with a visible edge: the top face is the
    diamond whose height is half the piece's width; the slab's side below it is dropped."""
    l, t, r, _ = box
    w = r - l
    top, right, left = np.array([(l + r) / 2, t]), np.array([r, t + w / 4]), np.array([l, t + w / 4])
    S, T = np.meshgrid(np.linspace(*xr, size), np.linspace(*yr, size))
    P = top + S[..., None] * (right - top) + T[..., None] * (left - top)
    xi = np.clip(P[..., 0], 0, rgb.shape[1] - 1.001)
    yi = np.clip(P[..., 1], 0, rgb.shape[0] - 1.001)
    xa, ya = np.floor(xi).astype(int), np.floor(yi).astype(int)
    fx, fy = (xi - xa)[..., None], (yi - ya)[..., None]
    return (rgb[ya, xa] * (1 - fx) * (1 - fy) + rgb[ya, xa + 1] * fx * (1 - fy)
            + rgb[ya + 1, xa] * (1 - fx) * fy + rgb[ya + 1, xa + 1] * fx * fy)


def from_junction_sheet(art, out):
    """Second road sheet (reference/new/junctions.png, Gemini 2026-12-17): T and L junctions,
    setts junctions, backyards and lawn. Kerbs sit at 0.29 / 0.74 of each piece; the
    pieces are cropped to 0.22..0.78 so they reach just past the kerbs."""
    from scipy import ndimage as ndi
    rgb = np.asarray(Image.open(os.path.join(art, "reference", "new", "junctions.png")).convert("RGB")).astype(np.float32)
    mag = (rgb[..., 0] > 170) & (rgb[..., 2] > 170) & (rgb[..., 1] < 100)
    lab, _ = ndi.label(ndi.binary_opening(~mag, iterations=2))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if (lab[sl] == i + 1).sum() >= 2000:
            boxes.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
    boxes.sort(key=lambda b: (round(b[1] / 150), b[0]))
    crop = (0.22, 0.78)
    whole = (0.01, 0.99)
    pieces = {"t-junction": (0, crop), "corner": (5, crop), "setts-cross": (10, crop),
              "setts-corner": (12, crop), "yard": (14, whole), "cinder": (15, whole), "grass": (16, whole)}
    for name, (i, r) in pieces.items():
        save(unskew_top(rgb, boxes[i], r, r), os.path.join(out, name + ".png"))
        print(name, "<- junction sheet")


def from_kerb_sheet(art, out):
    """Kerb sheet (reference/new/kerbs.png, Gemini 2026-12-17): footpaths with a raised
    kerb. Straight strips come out with x running across the footpath (0 = the kerb's
    road edge, 1 = its inner edge, C of a tile wide) and y along it; the four corners
    are C x C squares cut round each rounded kerb, in world (u, v) orientation.
    Kerb road edges, measured on the sheet: near sides (facing +u/+v, kerb face
    showing) 0.60 on the straight tiles and ~0.83 on the corner tiles; far sides 0.20."""
    from scipy import ndimage as ndi
    rgb = np.asarray(Image.open(os.path.join(art, "reference", "new", "kerbs.png")).convert("RGB")).astype(np.float32)
    mag = (rgb[..., 0] > 170) & (rgb[..., 2] > 170) & (rgb[..., 1] < 100)
    lab, _ = ndi.label(ndi.binary_opening(~mag, iterations=2))
    boxes = []
    for i, sl in enumerate(ndi.find_objects(lab)):
        if (lab[sl] == i + 1).sum() >= 2000:
            boxes.append((sl[1].start, sl[0].start, sl[1].stop, sl[0].stop))
    boxes.sort(key=lambda b: (round(b[1] / 150), b[0]))
    C = 0.3
    n = 600
    k = int(round(C * n))
    tile = lambda i: unskew_top(rgb, boxes[i], (0.0, 1.0), (0.0, 1.0), size=n)
    px = lambda f: int(round(f * n))
    t0, t3, t11, t12, t14, t15 = tile(0), tile(3), tile(11), tile(12), tile(14), tile(15)
    strips = {
        # rows y = v, cols x = u; turn each so x = across (kerb first), y = along
        "footpath-pv": t0[px(0.60) - k:px(0.60), px(0.02):px(0.98)][::-1].transpose(1, 0, 2),
        "footpath-pu": t3[px(0.02):px(0.98), px(0.60) - k:px(0.60)][:, ::-1],
        "footpath-mv": t12[px(0.20):px(0.20) + k, px(0.5):px(0.98)].transpose(1, 0, 2),
        "footpath-mu": t12[px(0.5):px(0.98), px(0.20):px(0.20) + k],
    }
    corners = {
        "footpath-top": t12[px(0.20):px(0.20) + k, px(0.20):px(0.20) + k],
        "footpath-right": t15[px(0.205):px(0.205) + k, px(0.84) - k:px(0.84)],
        "footpath-left": t11[px(0.84) - k:px(0.84), px(0.197):px(0.197) + k],
        "footpath-bottom": t14[px(0.825) - k:px(0.825), px(0.82) - k:px(0.82)],
    }
    for name, a in strips.items():
        save(a, os.path.join(out, name + ".png"))
        print(name, a.shape[:2], "<- kerb sheet")
    # Corners: the sheet's road round the curve is cut away (it is a lighter grey
    # than our streets), so the junction underneath shows through.
    road_corner = {"footpath-top": (0, 0), "footpath-right": (0, -1), "footpath-left": (-1, 0), "footpath-bottom": (-1, -1)}
    for name, a in corners.items():
        lum = a.mean(axis=2)
        sat = a.max(axis=2) - a.min(axis=2)
        roadish = (lum > 88) & (lum < 128) & (sat < 30)
        lab, _ = ndi.label(roadish)
        cy, cx = road_corner[name]
        road = lab == lab[cy, cx]
        road = ndi.binary_opening(road, iterations=1)
        alpha = 255.0 * (1.0 - ndi.gaussian_filter(road.astype(np.float32), 0.8))
        rgba = np.dstack([np.clip(a, 0, 255), alpha]).astype(np.uint8)
        Image.fromarray(rgba, "RGBA").save(os.path.join(out, name + ".png"))
        print(name, a.shape[:2], "<- kerb sheet, road cut away")


def match_asphalt(out, names=("setts", "setts-corner", "setts-cross"), light=1.2, keep=0.35):
    """Cathal (2026-12-17): the setts looked like a different palette from the asphalt.
    Re-grade the setts pieces to the road's grey: same hue and saturation as road.png,
    a little lighter so the stones still read, and all three pieces at one brightness."""
    road = np.asarray(Image.open(os.path.join(out, "road.png")).convert("RGB"), dtype=np.float32)
    lum = lambda a: a[..., 0] * 0.299 + a[..., 1] * 0.587 + a[..., 2] * 0.114
    road_mean = road.reshape(-1, 3).mean(0)
    tint = road_mean / max(lum(road_mean[None])[0], 1.0)          # the asphalt's colour per unit of brightness
    target = lum(road_mean[None])[0] * light
    for name in names:
        path = os.path.join(out, name + ".png")
        img = Image.open(path)
        has_alpha = img.mode == "RGBA"
        rgba = np.asarray(img.convert("RGBA"), dtype=np.float32)
        a = rgba[..., :3]
        g = lum(a)
        scale = target / max(g.mean(), 1.0)
        chroma = a - g[..., None]
        new = (g * scale)[..., None] * tint + chroma * keep
        rgba[..., :3] = np.clip(new, 0, 255)
        res = rgba.astype(np.uint8)
        Image.fromarray(res if has_alpha else res[..., :3], "RGBA" if has_alpha else "RGB").save(path)
        print(name, "<- re-graded to the asphalt's palette")


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "ground")
    os.makedirs(out, exist_ok=True)
    art = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    from_sheets(art, out)
    from_junction_sheet(art, out)
    from_kerb_sheet(art, out)
    match_asphalt(out)
    os.makedirs(os.path.join(art, "fx"), exist_ok=True)
    cloud_noise(os.path.join(art, "fx", "cloud-noise.png"))
    print("fx/cloud-noise")


if __name__ == "__main__":
    main()
