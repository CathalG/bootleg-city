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


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(__file__), "..", "ground")
    os.makedirs(out, exist_ok=True)
    for name, fn in [("asphalt", asphalt), ("setts", setts), ("cobbles", cobbles), ("slabs", slabs),
                     ("kerb", kerb), ("grass", grass), ("yard", yard)]:
        save(fn(), os.path.join(out, name + ".png"))
        print(name)


if __name__ == "__main__":
    main()
