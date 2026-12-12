"""Generates every VFX / UI texture used by the spin show, auras, combat hits and the UI kit.

All textures are white (so the game can tint them) with the shape in the alpha channel, drawn at 2x
and downsampled so edges stay clean. Run:  python3 tools/vfx/gen.py [name ...]
Output goes to assets/vfx/*.png.  Flipbooks are 4x4 grids (16 frames) on a 1024 sheet.
"""
import math
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "vfx")
os.makedirs(OUT, exist_ok=True)


# ---------------------------------------------------------------- noise helpers
def _hash(ix, iy, iz, seed):
    h = (ix * 374761393 + iy * 668265263 + iz * 2147483647 + seed * 974711) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    h = h ^ (h >> 16)
    return (h & 0xFFFFFF) / float(0xFFFFFF)


def vnoise(x, y, z=0.0, seed=0, wrap=None):
    """Value noise in [0,1]. wrap=(wx, wy, wz) makes it tile on those integer periods (0 = no wrap)."""
    x, y, z = np.broadcast_arrays(np.asarray(x, float), np.asarray(y, float), np.asarray(z, float))
    ix, iy, iz = np.floor(x).astype(np.int64), np.floor(y).astype(np.int64), np.floor(z).astype(np.int64)
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = [f * f * f * (f * (f * 6 - 15) + 10) for f in (fx, fy, fz)]

    def h(dx, dy, dz):
        ax, ay, az = ix + dx, iy + dy, iz + dz
        if wrap:
            if wrap[0]:
                ax = ax % wrap[0]
            if wrap[1]:
                ay = ay % wrap[1]
            if wrap[2]:
                az = az % wrap[2]
        return _hash(ax, ay, az, seed)

    c00 = h(0, 0, 0) * (1 - fx) + h(1, 0, 0) * fx
    c10 = h(0, 1, 0) * (1 - fx) + h(1, 1, 0) * fx
    c01 = h(0, 0, 1) * (1 - fx) + h(1, 0, 1) * fx
    c11 = h(0, 1, 1) * (1 - fx) + h(1, 1, 1) * fx
    return (c00 * (1 - fy) + c10 * fy) * (1 - fz) + (c01 * (1 - fy) + c11 * fy) * fz


def fbm(x, y, z=0.0, seed=0, octaves=4, wrap=None, gain=0.5):
    total, amp, norm, f = 0.0, 1.0, 0.0, 1
    for o in range(octaves):
        w = tuple(v * f for v in wrap) if wrap else None
        total = total + amp * vnoise(x * f, y * f, z * f, seed + o * 17, w)
        norm += amp
        amp *= gain
        f *= 2
    return total / norm


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a + 1e-9), 0, 1)
    return t * t * (3 - 2 * t)


def grid(n, lo=-1.0, hi=1.0):
    a = np.linspace(lo, hi, n)
    return np.meshgrid(a, a)  # x, y (y grows downward in the image)


def save(name, alpha, rgb=None, size=None):
    """alpha: float HxW in [0,1]; rgb: None (white) or float HxW (grey value) or HxWx3."""
    alpha = np.clip(alpha, 0, 1)
    h, w = alpha.shape
    out = np.ones((h, w, 4), np.float64)
    if rgb is not None:
        rgb = np.clip(rgb, 0, 1)
        out[..., :3] = rgb[..., None] if rgb.ndim == 2 else rgb
    out[..., 3] = alpha
    img = Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA")
    if size and size != (w, h):
        img = img.resize(size, Image.LANCZOS)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)
    print("wrote", name, img.size)
    return img


def sheet(name, frames, cell=256, cols=4):
    """frames: list of (alpha, grey) float arrays (any square size) -> flipbook sheet."""
    S = Image.new("RGBA", (cell * cols, cell * cols), (255, 255, 255, 0))
    for i, fr in enumerate(frames):
        a, g = fr if isinstance(fr, tuple) else (fr, None)
        a = np.clip(a, 0, 1)
        g = np.ones_like(a) if g is None else np.clip(g, 0, 1)
        arr = np.dstack([g, g, g, a])
        im = Image.fromarray((arr * 255 + 0.5).astype(np.uint8), "RGBA").resize((cell, cell), Image.LANCZOS)
        # keep a transparent 2px gutter so neighbouring frames never bleed
        px = np.array(im)
        px[:2, :, 3] = 0
        px[-2:, :, 3] = 0
        px[:, :2, 3] = 0
        px[:, -2:, 3] = 0
        S.paste(Image.fromarray(px, "RGBA"), ((i % cols) * cell, (i // cols) * cell))
    S.save(os.path.join(OUT, name + ".png"), optimize=True)
    print("wrote", name, S.size)
    return S


def blur(a, r):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8), "L").filter(ImageFilter.GaussianBlur(r))
    return np.asarray(im, float) / 255


# ---------------------------------------------------------------- simple shapes
def glow_soft():
    x, y = grid(256)
    r = np.sqrt(x * x + y * y)
    a = np.exp(-(r * 2.6) ** 2) * 0.75 + 0.25 * np.clip(1 - r, 0, 1) ** 3
    save("glow_soft", a * sstep(1.0, 0.85, r))


def star4():
    x, y = grid(512)
    r = np.sqrt(x * x + y * y)
    ax, ay = np.abs(x), np.abs(y)
    # two crossed needle shapes, each a product of a sharp perpendicular falloff and a long axial one
    def needle(u, v, length, thick):
        return np.clip(1 - v / length, 0, 1) ** 2.2 * np.exp(-(u / (thick * (1 - np.clip(v / length, 0, 1)) + 0.004)) ** 2)
    s = needle(ax, ay, 0.98, 0.07) + needle(ay, ax, 0.98, 0.07)
    xr, yr = (x + y) / math.sqrt(2), (x - y) / math.sqrt(2)
    s += 0.6 * (needle(np.abs(xr), np.abs(yr), 0.5, 0.05) + needle(np.abs(yr), np.abs(xr), 0.5, 0.05))
    a = np.clip(s, 0, 1) + 0.55 * np.exp(-(r * 5) ** 2) + 0.18 * np.exp(-(r * 2.2) ** 2)
    save("star4", a * sstep(1.0, 0.9, np.maximum(ax, ay)), size=(256, 256))


def spark_streak():
    w, h = 128, 512
    x = np.linspace(-1, 1, w)[None, :]
    y = np.linspace(0, 1, h)[:, None]  # 0 = head (top), 1 = tail
    width = 0.42 * (1 - y) ** 0.8 + 0.02
    a = np.exp(-(x / width) ** 2 * 2.2) * (1 - y) ** 1.3 * sstep(0.0, 0.05, y)
    core = np.exp(-(x / (width * 0.4)) ** 2 * 2.2) * (1 - y) ** 0.8
    save("spark_streak", np.clip(a * 0.8 + core * 0.6, 0, 1), size=(64, 256))


def shard():
    x, y = grid(256)
    d = np.abs(x) / 0.42 + np.abs(y) / 0.95
    a = sstep(1.0, 0.96, d)
    shade = 0.62 + 0.38 * sstep(-0.1, 0.1, x * 0.8 - y * 0.25)  # two facets
    shade = np.where(np.abs(x * 0.8 - y * 0.25) < 0.025, 1.0, shade)
    glow = 0.35 * np.exp(-(d * 1.1) ** 4)
    save("shard", np.clip(a + glow * (1 - a), 0, 1), shade, size=(128, 128))


def petal():
    x, y = grid(256)
    # teardrop petal pointing down, with a centre vein and soft shading
    yy = (y + 1) / 2
    width = 0.62 * np.sin(np.clip(yy, 0, 1) * math.pi) ** 0.7 * (1 - 0.35 * yy)
    a = sstep(0.0, 0.05, width - np.abs(x)) * sstep(0.0, 0.04, yy) * sstep(1.0, 0.96, yy)
    shade = 0.78 + 0.22 * np.cos(x / (width + 1e-3) * math.pi / 2) - 0.12 * np.exp(-(x / 0.03) ** 2) * sstep(0.1, 0.5, yy)
    save("petal", a, np.clip(shade, 0, 1), size=(128, 128))


# ---------------------------------------------------------------- flames
def _flame_frame(n, t, life, seed, width=0.55, sway=0.18, tongues=2.6, cel=True):
    """One stylised flame frame. t = animation time, life in [0,1] across the particle's life."""
    x, y = grid(n)
    v = (1 - y) / 2  # 0 at the bottom, 1 at the top
    grow = sstep(0.0, 0.22, life)  # the flame shoots up fast...
    fade = sstep(0.45, 1.0, life)  # ...then is eaten away from below and the sides
    height = 0.35 + 0.65 * grow
    vv = v / height
    # side-to-side lick, stronger near the tip
    wob = sway * (vv ** 1.4) * np.sin(vv * 5.0 - t * 7.0 + seed) + 0.5 * sway * (vv ** 2) * np.sin(vv * 11.0 - t * 11.0 + seed * 2.3)
    w = width * (np.clip(1 - vv, 0, 1) ** 0.62) * (0.55 + 0.45 * sstep(0.0, 0.12, vv))
    base = 1 - np.abs(x - wob) / (w + 1e-4)
    # rising turbulence that splits the tip into tongues
    n1 = fbm(x * tongues + 5, v * tongues * 1.4 - t * 3.2, t * 0.9, seed, 3)
    n2 = fbm(x * tongues * 2.3, v * tongues * 2.6 - t * 5.0, t * 1.7, seed + 31, 2)
    f = base + (n1 - 0.5) * (0.9 + 1.4 * vv) + (n2 - 0.5) * 0.5 * vv
    f = f - fade * (1.25 - 0.6 * vv) - 0.25 * (vv > 1) * (vv - 1) * 8
    f = f - sstep(0.16, 0.0, v) * (0.35 + 2.2 * (x / (width + 1e-4)) ** 2)
    if not cel:
        a = sstep(0.0, 0.5, f)
        return a, None
    edge = 0.035
    a = sstep(0.05, 0.05 + edge, f)
    mid = sstep(0.36, 0.36 + edge, f)
    core = sstep(0.72, 0.72 + edge, f)
    grey = 0.5 + 0.25 * mid + 0.25 * core
    # soft outer halo so additive blending gets a bloom-like fringe
    halo = 0.22 * sstep(-0.35, 0.05, f) * (1 - a)
    return np.clip(a + halo, 0, 1), np.where(a > 0.01, grey, 0.5)


def flame():
    frames = [_flame_frame(512, i / 16 * 1.25, i / 15, seed=3) for i in range(16)]
    sheet("flame_4x4", frames)


def flame_wisp():
    frames = [_flame_frame(512, i / 16 * 1.4, i / 15, seed=11, width=0.26, sway=0.3, tongues=3.4) for i in range(16)]
    sheet("wisp_4x4", frames)


def flame_soft():
    # painterly, non-cel flame used as the big soft under-layer of auras
    frames = [(_flame_frame(384, i / 16 * 1.1, i / 15 * 0.9, seed=7, width=0.7, sway=0.12, tongues=2.0, cel=False)[0], None) for i in range(16)]
    sheet("flame_soft_4x4", frames)


# ---------------------------------------------------------------- lightning
def _bolt_points(rng, p0, p1, rough, depth):
    pts = [p0, p1]
    for _ in range(depth):
        nxt = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
            dx, dy = b[0] - a[0], b[1] - a[1]
            ln = math.hypot(dx, dy) + 1e-6
            off = (rng.random() - 0.5) * rough * ln
            nxt += [(mx - dy / ln * off, my + dx / ln * off), b]
        pts = nxt
    return pts


def _draw_bolt(d, rng, p0, p1, width, rough=0.55, depth=5, branch=0.35, level=0):
    pts = _bolt_points(rng, p0, p1, rough, depth)
    n = len(pts)
    for i in range(n - 1):
        k = i / (n - 1)
        w = max(1, int(width * (1 - 0.55 * k)))
        d.line([pts[i], pts[i + 1]], fill=255, width=w)
        d.ellipse([pts[i][0] - w / 2, pts[i][1] - w / 2, pts[i][0] + w / 2, pts[i][1] + w / 2], fill=255)
    if level < 2:
        for i in range(2, n - 2):
            if rng.random() < branch * 4 / n * 3:
                a = pts[i]
                dx, dy = p1[0] - p0[0], p1[1] - p0[1]
                ang = math.atan2(dy, dx) + (rng.random() - 0.5) * 1.9
                ln = math.hypot(dx, dy) * (0.18 + 0.3 * rng.random()) * (1 - i / n * 0.5)
                _draw_bolt(d, rng, a, (a[0] + math.cos(ang) * ln, a[1] + math.sin(ang) * ln), max(1, width * 0.5), rough, max(2, depth - 2), branch * 0.6, level + 1)


def _bolt_image(n, rng, p0, p1, width, **kw):
    im = Image.new("L", (n, n), 0)
    _draw_bolt(ImageDraw.Draw(im), rng, p0, p1, width, **kw)
    core = np.asarray(im.filter(ImageFilter.GaussianBlur(n / 700)), float) / 255
    g1 = np.asarray(im.filter(ImageFilter.GaussianBlur(n / 90)), float) / 255
    g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(n / 28)), float) / 255
    a = np.clip(core + g1 * 1.6 + g2 * 1.4, 0, 1)
    return a


def lightning():
    rng = np.random.default_rng(5)
    frames = []
    n = 768
    for i in range(16):
        x0 = n * (0.5 + (rng.random() - 0.5) * 0.25)
        x1 = n * (0.5 + (rng.random() - 0.5) * 0.5)
        a = _bolt_image(n, rng, (x0, n * 0.04), (x1, n * 0.96), n / 62, rough=0.6, branch=0.4)
        frames.append((a, None))
    sheet("lightning_4x4", frames)


def bolt_beams():
    # horizontal strips for Beam textures: start and end on the centre line so they tile
    rng = np.random.default_rng(21)
    for k, nm in enumerate(["bolt_a", "bolt_b", "bolt_c"]):
        W, H = 2048, 512
        im = Image.new("L", (W, H), 0)
        d = ImageDraw.Draw(im)
        pts = _bolt_points(rng, (0, H / 2), (W, H / 2), 0.16, 7)
        pts = [(p[0], H / 2 + (p[1] - H / 2) * min(1.0, H * 0.36 / (max(abs(q[1] - H / 2) for q in pts) + 1))) for p in pts]
        for a, b in zip(pts, pts[1:]):
            d.line([a, b], fill=255, width=14)
            d.ellipse([a[0] - 7, a[1] - 7, a[0] + 7, a[1] + 7], fill=255)
        for _ in range(3):
            i = int(rng.integers(4, len(pts) - 4))
            a = pts[i]
            ang = (rng.random() - 0.5) * 2.2
            ln = 180 + 220 * rng.random()
            b = (a[0] + math.cos(ang) * ln, min(max(a[1] + math.sin(ang) * ln, 40), H - 40))
            sub = _bolt_points(rng, a, b, 0.5, 3)
            for p, q in zip(sub, sub[1:]):
                d.line([p, q], fill=255, width=6)
        core = np.asarray(im.filter(ImageFilter.GaussianBlur(2)), float) / 255
        g1 = np.asarray(im.filter(ImageFilter.GaussianBlur(14)), float) / 255
        g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(40)), float) / 255
        a = np.clip(core + g1 * 1.5 + g2 * 1.3, 0, 1)
        save(nm, a, size=(1024, 256))


# ---------------------------------------------------------------- smoke / explosion / impact
def _puff(n, rng_seed, life, lobes=9, spread=0.42, dissolve=True):
    x, y = grid(n)
    grow = 0.5 + 0.5 * (1 - (1 - life) ** 2.5)

    def lobe_field(shift, scale):
        rng = np.random.default_rng(rng_seed)
        f = np.zeros_like(x)
        for i in range(lobes):
            ang = rng.random() * math.tau
            rad = rng.random() ** 0.6 * spread * (0.55 + 0.6 * grow)
            ph = rng.random() * math.tau
            r = (0.2 + 0.17 * rng.random()) * (0.7 + 0.45 * grow) * (1 - 0.35 * life * rng.random())
            cx = math.cos(ang) * rad + 0.03 * math.sin(ph + life * 5)
            cy = math.sin(ang) * rad - 0.16 * life * (0.4 + rng.random())
            d = np.sqrt((x - (cx - r * shift)) ** 2 + (y - (cy - r * shift * 1.1)) ** 2)
            f = np.maximum(f, 1 - d / (r * scale))
        return f

    field = lobe_field(0, 1)
    lit = lobe_field(0.2, 0.78)
    a = sstep(0.0, 0.05, field)
    if dissolve:
        holes = fbm(x * 2.4 + 3, y * 2.4 + life * 1.2, life * 1.6, rng_seed, 3)
        a = a * sstep(0.0, 0.08, holes + 0.75 - life * 1.3 + field * 0.3)
    grey = 0.6 + 0.4 * sstep(-0.02, 0.05, lit)
    return a, grey


def smoke():
    frames = [_puff(512, 4, i / 15) for i in range(16)]
    sheet("smoke_4x4", frames)


def explosion():
    frames = []
    n = 512
    x, y = grid(n)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    for i in range(16):
        life = i / 15
        if i < 6:
            # spiky cartoon burst
            k = (i + 1) / 6
            spikes = 0.5 + 0.5 * np.cos(th * 9 + 0.7)
            spikes2 = 0.5 + 0.5 * np.cos(th * 14 + 2.1)
            rad = (0.35 + 0.55 * k) * (0.55 + 0.3 * spikes ** 3 + 0.15 * spikes2 ** 2)
            a = sstep(0.0, 0.03, rad - r)
            inner = sstep(0.0, 0.03, rad * (0.62 + 0.1 * k) - r)
            hole = sstep(0.0, 0.03, rad * (k - 0.45) * 1.1 - r) if k > 0.5 else 0
            grey = 0.6 + 0.4 * inner
            frames.append((a * (1 - hole), grey))
        else:
            a, g = _puff(n, 9, (i - 6) / 9, lobes=12, spread=0.55)
            frames.append((a, g * 0.9))
    sheet("explosion_4x4", frames)


def impact():
    # anime hit spark: sharp starburst that snaps out, then a thin ring with streaks
    frames = []
    n = 512
    x, y = grid(n)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    rng = np.random.default_rng(8)
    k_ang = rng.random(14) * math.tau
    k_len = 0.55 + 0.45 * rng.random(14)
    k_w = 0.05 + 0.07 * rng.random(14)
    for i in range(16):
        life = i / 15
        out = 1 - (1 - life) ** 3
        a = np.zeros_like(x)
        for ang, ln, w in zip(k_ang, k_len, k_w):
            d = np.abs(((th - ang + math.pi) % math.tau) - math.pi)
            tip = ln * (0.25 + 0.75 * out)
            tail = tip * (0.0 + 0.9 * sstep(0.15, 0.9, life))
            width = w * (1 - life) * np.clip((tip - r) / (tip - tail + 1e-3), 0, 1) ** 0.7 * 2.2
            ray = sstep(0, 0.02, width - d * r * 3.2) * (r > tail) * (r < tip)
            a = np.maximum(a, ray)
        core = sstep(0, 0.03, 0.32 * (1 - life * 2.2) - r)
        ring_r = 0.2 + 0.72 * out
        ring = np.exp(-((r - ring_r) / (0.035 * (1 - life) + 0.004)) ** 2) * (1 - life) ** 0.6
        frames.append((np.clip(a + core + ring, 0, 1), None))
    sheet("impact_4x4", frames)


# ---------------------------------------------------------------- rings, swirls, ribbons
def ring_shock():
    x, y = grid(1024)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    u = th / math.tau * 48
    streak = fbm(u, r * 3, 0, 2, 3, wrap=(48, 0, 0))
    streak2 = vnoise(th / math.tau * 160, 0, 0, 5, wrap=(160, 0, 0))
    edge = sstep(0.97, 0.93, r)
    body = sstep(0.55, 0.93, r) ** 2.2
    a = edge * body * (0.35 + 0.9 * streak) + edge * sstep(0.86, 0.93, r) * (0.5 + 0.5 * streak2)
    save("ring_shock", np.clip(a, 0, 1), size=(512, 512))


def ring_thin():
    x, y = grid(1024)
    r = np.sqrt(x * x + y * y)
    a = np.exp(-((r - 0.86) / 0.022) ** 2) + 0.35 * np.exp(-((r - 0.86) / 0.09) ** 2)
    save("ring_thin", np.clip(a, 0, 1), size=(512, 512))


def swoosh():
    x, y = grid(1024)
    r = np.sqrt(x * x + y * y)
    th = (np.arctan2(y, x) + math.tau) % math.tau  # 0..tau
    span = math.radians(250)
    k = np.clip(th / span, 0, 1)  # 0 = tail, 1 = head
    inside = th < span
    thick = 0.02 + 0.34 * np.sin(k * math.pi) ** 0.8 * k
    outer = 0.9
    d = outer - r
    band = sstep(0, 0.012, d) * sstep(0, 0.012, thick - d)
    streak = 0.65 + 0.35 * sstep(0.3, 0.7, fbm(r * 26, th * 0.6, 0, 3, 2))
    lead = sstep(0, 0.02, d) * sstep(0.05, 0.0, d)  # crisp bright outer edge
    a = inside * band * (0.25 + 0.75 * k ** 1.5) * streak * sstep(1.0, 0.985, k)
    grey = 0.6 + 0.4 * np.clip(lead + sstep(0.6, 1.0, k), 0, 1)
    save("swoosh", np.clip(a, 0, 1), grey, size=(512, 512))


def vortex():
    x, y = grid(1024)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    arms = 5
    twist = 5.2
    phase = th * arms + np.log(r + 0.02) * twist
    arm = (0.5 + 0.5 * np.cos(phase)) ** 3.5
    fine = (0.5 + 0.5 * np.cos(phase * 3 + 1.3)) ** 6
    n = fbm(np.cos(th) * r * 5 + 3, np.sin(th) * r * 5 + 3, 0, 4, 3)
    a = (arm * 0.9 + fine * 0.35) * (0.55 + 0.6 * n)
    a *= sstep(0.98, 0.55, r) * sstep(0.03, 0.2, r)
    a += 0.5 * np.exp(-(r / 0.12) ** 2)
    save("vortex", np.clip(a, 0, 1), size=(512, 512))


def ribbon():
    # energy ribbon for Beams: streaky, tiles horizontally, soft top and bottom
    W, H = 1024, 256
    x = np.linspace(0, 1, W, endpoint=False)[None, :]
    y = np.linspace(-1, 1, H)[:, None]
    a = np.zeros((H, W))
    rng = np.random.default_rng(12)
    for i in range(9):
        cy = (rng.random() - 0.5) * 1.3
        amp = 0.05 + 0.1 * rng.random()
        f = int(rng.integers(1, 4))
        ph = rng.random() * math.tau
        thick = 0.03 + 0.09 * rng.random()
        yy = cy + amp * np.sin(x * math.tau * f + ph)
        pulse = 0.35 + 0.65 * (0.5 + 0.5 * np.sin(x * math.tau * int(rng.integers(1, 3)) + rng.random() * 6)) ** 2
        a += np.exp(-((y - yy) / thick) ** 2) * pulse * (0.5 + 0.5 * rng.random())
    grain = fbm(x * 24, (y + 1) * 3, 0, 6, 3, wrap=(24, 0, 0))
    a = a * (0.6 + 0.7 * grain) * sstep(1.0, 0.55, np.abs(y))
    save("ribbon", np.clip(a, 0, 1))


def pillar():
    W, H = 256, 1024
    x = np.linspace(-1, 1, W)[None, :]
    y = np.linspace(0, 1, H)[:, None]  # 0 top
    streak = fbm((x + 1) * 7, y * 1.2, 0, 3, 3, wrap=None)
    fine = vnoise((x + 1) * 26, y * 0.6, 0, 9)
    a = (np.exp(-(x / 0.55) ** 2) * (0.45 + 0.8 * streak) + 0.5 * np.exp(-(x / 0.16) ** 2)) * (0.7 + 0.5 * fine)
    a *= sstep(0.0, 0.3, y) * sstep(1.0, 0.985, y) * sstep(1.0, 0.8, np.abs(x))
    save("pillar", np.clip(a, 0, 1))


def rays():
    x, y = grid(1024)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    rng = np.random.default_rng(4)
    a = np.zeros_like(x)
    n = 22
    for i in range(n):
        ang = (i + 0.2 * rng.random()) / n * math.tau
        w = 0.035 + 0.07 * rng.random()
        ln = 0.7 + 0.3 * rng.random()
        d = np.abs(((th - ang + math.pi) % math.tau) - math.pi)
        a = np.maximum(a, sstep(w, w * 0.55, d) * sstep(ln, ln * 0.35, r) * (0.55 + 0.45 * rng.random()))
    a = a * sstep(0.0, 0.16, r) + 0.0
    save("rays", np.clip(a, 0, 1), size=(512, 512))


def sunburst_ui():
    # even alternating wedges (the classic rotating reward backdrop), hard edged, fading out at the rim
    x, y = grid(2048)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    w = 0.5 + 0.5 * np.cos(th * 14)
    a = sstep(0.42, 0.58, w) * sstep(1.0, 0.6, r) * (0.55 + 0.45 * sstep(0, 0.5, r))
    save("sunburst", np.clip(a, 0, 1), size=(1024, 1024))


def speedlines(name, seed):
    x, y = grid(2048)
    r = np.sqrt(x * x + y * y)
    th = np.arctan2(y, x)
    rng = np.random.default_rng(seed)
    a = np.zeros_like(x)
    for i in range(110):
        ang = rng.random() * math.tau
        w = 0.004 + 0.016 * rng.random() ** 2
        start = 0.5 + 0.45 * rng.random()
        d = np.abs(((th - ang + math.pi) % math.tau) - math.pi)
        taper = np.clip((r - start) / (1.45 - start), 0, 1)
        a = np.maximum(a, sstep(w * taper, w * taper * 0.6, d) * (r > start))
    save(name, np.clip(a, 0, 1), size=(1024, 1024))


def vignette():
    x, y = grid(512)
    r = np.sqrt((x * 0.92) ** 2 + (y * 0.92) ** 2)
    a = sstep(0.55, 1.25, r) ** 1.4
    save("vignette", a, np.zeros_like(a))


def dots():
    # the faint dotted print pattern from the reference UI. Tiles.
    n = 256
    yy, xx = np.mgrid[0:n, 0:n]
    a = np.zeros((n, n))
    step = 64
    for ox, oy in ((step / 4, step / 4), (step * 3 / 4, step * 3 / 4)):
        dx = (xx - ox + step / 2) % step - step / 2
        dy = (yy - oy + step / 2) % step - step / 2
        a = np.maximum(a, sstep(11.5, 9.5, np.sqrt(dx * dx + dy * dy)))
    save("ui_dots", a, size=(64, 64))


def gloss():
    # soft top highlight band for buttons and header bars (stretched 9-slice style)
    W, H = 256, 128
    y = np.linspace(0, 1, H)[:, None]
    x = np.linspace(-1, 1, W)[None, :]
    a = sstep(0.62, 0.5, y) * (0.5 + 0.5 * sstep(0.0, 0.25, y)) * sstep(1.0, 0.96, np.abs(x)) + 0 * x
    save("ui_gloss", a * 0.9)


# ---------------------------------------------------------------- mandala (ground circle)
def _mandala(draw, S, layers):
    c = S / 2
    for L in layers:
        kind = L[0]
        if kind == "ring":
            _, rad, w = L
            draw.ellipse([c - rad * c, c - rad * c, c + rad * c, c + rad * c], outline=255, width=int(w * c))
        elif kind == "dots":
            _, rad, n, size, off = L
            for i in range(n):
                a = (i + off) / n * math.tau
                px, py = c + math.cos(a) * rad * c, c + math.sin(a) * rad * c
                draw.ellipse([px - size * c, py - size * c, px + size * c, py + size * c], fill=255)
        elif kind == "ticks":
            _, r0, r1, n, w = L
            for i in range(n):
                a = i / n * math.tau
                draw.line([c + math.cos(a) * r0 * c, c + math.sin(a) * r0 * c, c + math.cos(a) * r1 * c, c + math.sin(a) * r1 * c], fill=255, width=int(w * c))
        elif kind == "petals":
            _, r0, r1, n, w, off, fill = L
            half = math.pi / n
            for i in range(n):
                a = (i + off) / n * math.tau
                pts = []
                for s in range(25):
                    k = s / 24
                    rr = r0 + (r1 - r0) * math.sin(k * math.pi) ** 0.85
                    aa = a - half + 2 * half * k
                    # pull the sides in so each petal has a pointed tip
                    bulge = math.sin(k * math.pi)
                    aa = a + (aa - a) * (1 - 0.35 * bulge)
                    pts.append((c + math.cos(aa) * rr * c, c + math.sin(aa) * rr * c))
                if fill:
                    draw.polygon(pts, fill=fill)
                draw.line(pts, fill=255, width=int(w * c), joint="curve")
        elif kind == "poly":
            _, rad, n, skip, w, off = L
            pts = [(c + math.cos((i * skip + off) / n * math.tau) * rad * c, c + math.sin((i * skip + off) / n * math.tau) * rad * c) for i in range(n + 1)]
            draw.line(pts, fill=255, width=int(w * c), joint="curve")
        elif kind == "scallop":
            _, rad, n, depth, w = L
            pts = []
            for s in range(n * 24 + 1):
                a = s / (n * 24) * math.tau
                rr = rad + depth * abs(math.sin(a * n / 2))
                pts.append((c + math.cos(a) * rr * c, c + math.sin(a) * rr * c))
            draw.line(pts, fill=255, width=int(w * c), joint="curve")


def _mandala_save(name, layers):
    S = 2048
    im = Image.new("L", (S, S), 0)
    _mandala(ImageDraw.Draw(im), S, layers)
    line = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6)), float) / 255
    g1 = np.asarray(im.filter(ImageFilter.GaussianBlur(10)), float) / 255
    g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(34)), float) / 255
    save(name, np.clip(line + g1 * 0.9 + g2 * 0.9, 0, 1), size=(1024, 1024))


def mandalas():
    _mandala_save("mandala_outer", [
        ("scallop", 0.90, 32, 0.045, 0.006),
        ("ring", 0.885, 0.012),
        ("ring", 0.80, 0.006),
        ("ticks", 0.805, 0.88, 64, 0.005),
        ("dots", 0.845, 32, 0.012, 0.5),
        ("petals", 0.56, 0.79, 16, 0.008, 0, 0),
        ("petals", 0.56, 0.70, 16, 0.006, 0.5, 0),
        ("ring", 0.56, 0.012),
        ("ring", 0.52, 0.005),
    ])
    _mandala_save("mandala_inner", [
        ("ring", 0.92, 0.014),
        ("dots", 0.84, 24, 0.016, 0),
        ("ring", 0.76, 0.006),
        ("poly", 0.75, 8, 3, 0.008, 0),
        ("poly", 0.75, 8, 3, 0.008, 0.5),
        ("petals", 0.2, 0.5, 8, 0.012, 0, 0),
        ("petals", 0.2, 0.38, 8, 0.008, 0.5, 0),
        ("ring", 0.2, 0.012),
        ("dots", 0.0, 1, 0.07, 0),
        ("ticks", 0.09, 0.19, 12, 0.008),
    ])


ALL = {
    "glow_soft": glow_soft, "star4": star4, "spark_streak": spark_streak, "shard": shard, "petal": petal,
    "flame": flame, "flame_wisp": flame_wisp, "flame_soft": flame_soft,
    "lightning": lightning, "bolt_beams": bolt_beams,
    "smoke": smoke, "explosion": explosion, "impact": impact,
    "ring_shock": ring_shock, "ring_thin": ring_thin, "swoosh": swoosh, "vortex": vortex, "ribbon": ribbon,
    "pillar": pillar, "rays": rays, "sunburst": sunburst_ui,
    "speedlines_a": lambda: speedlines("speedlines_a", 1), "speedlines_b": lambda: speedlines("speedlines_b", 2),
    "vignette": vignette, "dots": dots, "gloss": gloss, "mandalas": mandalas,
}

if __name__ == "__main__":
    names = sys.argv[1:] or list(ALL)
    for nm in names:
        ALL[nm]()
