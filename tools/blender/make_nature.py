"""Rocks and the like: whatever nobody made. Split along the layers, cracked across them, and knocked about at the corners.

    blender -b --python tools/blender/make_nature.py [-- --only rock_a,rock_b]     then tools/pack_models.py

These go into the game as plain shapes with light and shade on their points, so the game can paint them any colour.
"""
import math
import os
import random
import sys
import types

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "..")]
sys.modules.setdefault("meshoptimizer", types.ModuleType("meshoptimizer"))
from make_leaves import Heap                                                      # noqa: E402
from sdfkit import F, both, bounds, net, shade, snap, thin                               # noqa: E402


def unit(v):
    v = np.asarray(v, float)
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def noise(p, seed=0):
    """Smooth lumps, one to the metre, from 0 to 1."""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)

    def at(d):
        q = i + d
        h = (q[:, 0] * 374761393 + q[:, 1] * 668265263 + q[:, 2] * 2147483647 + seed * 974711) & 0xFFFFFFFF
        h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0
    out = 0.0
    for x in (0, 1):
        for y in (0, 1):
            for z in (0, 1):
                w = (f[:, 0] if x else 1 - f[:, 0]) * (f[:, 1] if y else 1 - f[:, 1]) * (f[:, 2] if z else 1 - f[:, 2])
                out = out + w * at(np.array([x, y, z]))
    return out


def smax(a, b, k):
    h = np.clip(0.5 + 0.5 * (a - b) / k, 0, 1)
    return b + (a - b) * h + k * h * (1 - h)


def egg(p, c, r):
    q = (p - c) / r
    n = np.linalg.norm(q, axis=1)
    return (n - 1.0) * n / np.maximum(np.linalg.norm(q / r, axis=1), 1e-9)


def weather(core, seed, beds, cracks, chips, size=1.0, rough=0.016, tilt=(0.10, 0.28), about=None):
    """core: a plain lump. Gives back the same lump after a few thousand winters.
    about: if it's several lumps, how far off a chip can be felt; or knocking a corner off one beheads its neighbours."""
    r = np.random.default_rng(seed)
    a = r.uniform(0, math.tau)
    t = r.uniform(*tilt)
    up = unit([math.cos(a) * t, 1.0, math.sin(a) * t])
    lo, hi = bounds(F(core), (-2.6 * size,) * 3, (2.6 * size,) * 3, 0.06 * size)
    low, high = lo[1], hi[1]
    lines = np.sort(low + (high - low) * (np.arange(1, beds + 1) + r.uniform(-0.28, 0.28, beds)) / (beds + 1))
    step = r.uniform(-0.026, 0.026, beds + 1) * size
    # Cracks across the beds, none of them straight.
    cut = [(unit([math.cos(b), r.uniform(-0.25, 0.25), math.sin(b)]), r.uniform(-0.35, 0.35) * size, r.uniform(0.010, 0.019) * size, r.uniform(0.07, 0.15) * size) for b in r.uniform(0, math.pi, cracks)]
    bites = []
    ways = unit(r.normal(size=(chips * 30, 3)) * (1, 0.8, 1))
    for w in ways:
        q = w[None] * np.linspace(0.1, 2.6, 160)[:, None] * size
        d = core(q)
        k = np.argmax(d > 0)
        if k == 0:
            continue
        s = q[k]
        # Only where there's a corner to knock off.
        e = 0.10 * size
        n = unit(np.array([core((s + d_)[None])[0] - core((s - d_)[None])[0] for d_ in np.eye(3) * 0.02 * size]))
        if core((s - n * e)[None])[0] > -e * 0.82 and all(np.linalg.norm(s - b[0]) > 0.26 * size for b in bites):
            m = unit(n + r.normal(size=3) * 0.22)
            bites.append((s, m, float(s @ m) - r.uniform(0.035, 0.095) * size))
        if len(bites) >= chips:
            break

    def bed(p):
        h = p @ up + (noise(p * 1.7 / size, seed) - 0.5) * 0.10 * size
        return h, np.searchsorted(lines, h)

    def f(p):
        # All this is only worth working out near the edge of it.
        v = np.array(core(p), float)
        near = np.abs(v) < 0.30 * size
        if near.any():
            v[near] = old(p[near], v[near])
        return v

    def old(p, v):
        h, k = bed(p)
        v = v + step[k]
        deep = v
        for i, y in enumerate(lines):
            # Worn right in for a bit, and then hardly there.
            worn = np.clip((noise(p * 1.35 / size + i * 3.7, seed + 5) - 0.34) * 3.2, 0, 1)
            v = smax(v, -np.maximum(np.abs(h - y) - (0.004 + 0.012 * worn) * size, -(deep + (0.008 + 0.062 * worn) * size)), 0.020 * size)
        for n, at, wide, far in cut:
            s = p @ n - at + (noise(p * 3.1 / size, seed + 7) - 0.5) * 0.16 * size
            open_ = np.clip((noise(p * 1.1 / size + 9.1, seed + 8) - 0.30) * 3.0, 0, 1)
            v = smax(v, -np.maximum(np.abs(s) - wide * (0.25 + 0.75 * open_), -(deep + far * open_)), 0.016 * size)
        for s, n, at in bites:
            v = smax(v, p @ n - at if about is None else np.minimum(p @ n - at, about - np.linalg.norm(p - s, axis=1)), 0.012 * size)
        v = v + (noise(p * 3.4 / size, seed + 1) - 0.5) * rough * 2.4 * size + (noise(p * 9.0 / size, seed + 2) - 0.5) * rough * 1.1 * size
        return v
    return F(f), bed, r


def cushion(m, f, pal, seed, vox, tris, thick=0.075, keen=0.5, scale=1.0, tone=None, lo=None, hi=None, on=None):
    """Lays moss (or snow) on f, where it would lie: on what faces up, in cushions, running down a bit where it's damp.
    on: only within this."""
    def fat(p):
        v = f(p)
        near = np.abs(v) < 0.4 * scale
        out = v.copy()
        q = p[near]
        if len(q):
            e = 0.05 * scale
            up = np.clip((f(q + (0, e, 0)) - f(q - (0, e, 0))) / (2 * e), -1, 1)
            damp = noise(q * 1.5 / scale + 3.1, seed + 40)
            some = np.clip((up - (1.15 - keen - 0.65 * damp)) * 3.2, 0, 1)
            deep = thick * (0.55 + 0.9 * noise(q * 6.5 / scale, seed + 41)) + 0.020 * noise(q * 17.0 / scale, seed + 42)
            out[near] = v[near] - (deep * some - 0.016) * scale
        return out
    g = F(fat)
    if on is not None:
        g = both(g, on)
    if lo is None:
        lo, hi = bounds(f, (-3.9, -3.7, -8.7), (3.9, 7.7, 3.9), 0.16)
    P, Q = net(g, np.array(lo) - 0.2, np.array(hi) + 0.2, vox, 2)
    # Whatever's under the stone, nobody sees.
    shown = f(P) > -0.006 * scale
    Q = Q[shown[Q].any(1)]
    # Nor the crumbs of it.
    kin = np.arange(len(P))
    while True:
        low = kin[Q].min(1)
        was = kin.copy()
        for k in range(4):
            np.minimum.at(kin, Q[:, k], low)
        if (kin == was).all():
            break
    size = np.bincount(kin[Q[:, 0]], minlength=len(P))
    Q = Q[size[kin[Q[:, 0]]] > 60]
    used = np.unique(Q)
    back = np.full(len(P), -1)
    back[used] = np.arange(len(used))
    P, T = thin(P[used], back[Q], tris)
    P = snap(g, P, vox, 1)
    P, N, T = shade(g, P, T, 50.0)
    m.raw(P, N, T, pal, tone=tone)


def shut_in(f, P, N, size, floor_=0.26):
    """How much sky a point can see, near enough: dark in the cracks, light on the corners."""
    o = 0.0
    for h, w in ((0.035, 0.40), (0.09, 0.35), (0.20, 0.25)):
        o = o + w * np.clip(f(P + N * h * size) / (h * size), 0, 1)
    return floor_ + (1 - floor_) * np.clip(o, 0, 1) ** 1.35


def mesh(f, vox, tris, crease=34.0):
    lo, hi = bounds(f, (-3, -3, -3), (3, 4, 3), max(vox * 2, 0.05))
    P, Q = net(f, lo, hi, vox)
    P, T = thin(P, Q, tris)
    P = snap(f, P, vox, 2)
    return shade(f, P, T, crease)


def split(f, ways, deep=0.30):
    """A boulder that's very nearly several: jagged cracks right down it, (which way, how wide, how it wanders) each."""
    def crack(p):
        out = np.full(len(p), 1e9)
        for yaw, wide, seed in ways:
            d, t = np.array((math.sin(yaw), 0.0, math.cos(yaw))), np.array((math.cos(yaw), 0.0, -math.sin(yaw)))
            y = p[:, 1]
            tri = lambda u: np.abs(np.mod(u, 1.0) - 0.5) * 4 - 1
            wander = 0.075 * tri(y * 1.75 + seed) + 0.032 * tri(y * 4.3 + seed * 2.7) + 0.05 * y
            s = p @ t - wander
            w = wide * np.clip((y + 0.72) / 1.2, 0.18, 1.0)
            out = np.minimum(out, np.maximum(np.abs(s) - w, 0.02 - p @ d))
            # And one off the side of it.
            y0 = 0.30 - 0.22 * (seed % 1.0)
            s2 = p @ t - wander - np.sign(math.sin(seed * 9.0)) * (y0 - y) * (0.85 + 0.35 * tri(y * 3.1 + seed))
            out = np.minimum(out, np.maximum(np.maximum(np.abs(s2) - wide * 0.55 * np.clip((y + 0.55) / 0.7, 0.0, 1.0), y - y0), 0.02 - p @ d))
        return out

    def g(p):
        v = f(p)
        return smax(v, -np.maximum(crack(p), -(v + deep)), 0.010)
    return F(g), crack


def rock(name, seed, squash, cuts, beds, cracks, chips, tris=5600, ways=None):
    """The outline's what it always was (the same planes taken off the same ball), so everything that stands on one still does."""
    rnd = random.Random(seed)
    sx, sy, sz = squash
    R = np.array([sx, sy, sz])
    planes = []
    for _ in range(cuts):
        a, el = rnd.uniform(0, math.tau), rnd.uniform(-0.15, 1.2)
        n = (math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el))
        planes.append((n, rnd.uniform(0.66, 0.9)))
    planes.append(((0.0, 0.0, -1.0), 0.35 * sy / 0.85))
    flat = []
    for n, d in planes:
        at = np.array([n[0] * d * sx, n[2] * d * sy, -n[1] * d * sz])
        g = np.array([n[0], n[2], -n[1]])
        flat.append((g, float(g @ at)))

    def core(p):
        q = p / R
        lump = 1.0 + 0.08 * np.sin(q[:, 0] * 3.1 + seed) * np.cos(-q[:, 2] * 2.7 + seed * 1.3)
        v = egg(p, 0.0, R) - (lump - 1.0) * R.min()
        for n, h in flat:
            v = smax(v, p @ n - h, 0.022)
        return v
    f, bed, r = weather(core, seed, beds, cracks, chips)
    crack = None
    if ways:
        f, crack = split(f, ways)
    P, N, T = mesh(f, 0.021, tris)
    _, k = bed(P)
    own = r.uniform(0.86, 1.0, beds + 1)[k]
    b = shut_in(f, P, N, 1.0) * own * (0.94 + 0.06 * noise(P * 5.0, seed + 3))
    if crack is not None:
        b = b * np.where(crack(P) < 0.006, 0.30, 1.0)
    h = Heap()
    h.add(P, N, b, T)
    h.alpha = 230                # tells the paint they've cracks of their own
    h.save(name)
    print(name, "box", P.min(0).round(2), np.ptp(P, 0).round(2))


def rock_a():
    rock("rock_a", 3, (1.05, 0.85, 0.95), 12, 3, 2, 9)


def rock_b():
    rock("rock_b", 11, (0.95, 0.8, 1.1), 14, 4, 2, 8)


def rock_split():
    """rock_b, and it won't take much."""
    rock("rock_split", 11, (0.95, 0.8, 1.1), 14, 4, 1, 8, 7400, [(0.5, 0.055, 0.3), (2.6, 0.050, 1.45), (4.7, 0.052, 2.8)])


def rock_c():
    rock("rock_c", 23, (0.85, 1.25, 0.9), 11, 5, 3, 10)


def rock_d():
    rock("rock_d", 37, (1.15, 0.6, 1.05), 13, 3, 2, 8)


def bark():
    """A yard of pine trunk, one across at the bottom and a bit less at the top: plates of bark with furrows between."""
    def f(p):
        y = np.clip(p[:, 1], -0.1, 1.1)
        r = np.hypot(p[:, 0], p[:, 2])
        a = np.arctan2(p[:, 2], p[:, 0])
        # Round the trunk there and back to where it started, so there's no seam.
        q = np.stack((np.cos(a) * 1.35, y * 2.3, np.sin(a) * 1.35), 1)
        w = noise(q, 5) * 2.2
        n = 11
        t = np.abs(np.mod(a / math.tau * n + w + 40, 1.0) - 0.5) * 2
        plate = np.clip((t - 0.10) / 0.34, 0, 1) ** 0.6
        across = np.abs(np.mod(y * 3.4 + 1.7 * noise(q * 1.7, 9) + np.floor(a / math.tau * n + w) * 0.37, 1.0) - 0.5) * 2
        plate = plate * (0.62 + 0.38 * np.clip((across - 0.06) / 0.2, 0, 1))
        R = (1.0 - 0.17 * y) * (0.90 + 0.115 * plate) + 0.03 * (noise(q * 5.0, 11) - 0.5)
        return np.maximum((r - R) * 0.6, np.abs(p[:, 1] - 0.5) - 0.5)
    F_ = F(f)
    P, N, T = mesh(F_, 0.045, 1900, 40.0)
    # Nobody sees the ends.
    c = P[T].mean(1)
    T = T[(c[:, 1] > 0.012) & (c[:, 1] < 0.988)]
    R = np.hypot(P[:, 0], P[:, 2]) / (1.0 - 0.17 * P[:, 1])
    h = Heap()
    h.add(P, N, 0.40 + 0.60 * np.clip((R - 0.89) / 0.12, 0, 1), T)
    h.alpha = 230
    h.save("bark")


CAST = (rock_a, rock_b, rock_split, rock_c, rock_d, bark)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for make in CAST:
            make()
    print("NATURE DONE")
