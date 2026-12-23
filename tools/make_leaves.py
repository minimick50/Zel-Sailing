"""Everything with leaves on. Trees are a plain round core and a coat of leaf shapes over it,
brighter and darker by turns; what grows under them is mostly just the leaves. Writes into sculpts/.

    python3 tools/make_leaves.py && python3 tools/pack_models.py canopy_a canopy_b pine_tier ug_fern ug_bush ug_berries ug_broad ug_reed ug_tails ug_spike ug_bells ug_caps ug_stems ug_ivy

Needs what pack_models.py needs. The brightness goes in the points' colour, which the
game multiplies by whatever colour that tree is.
"""
import json
import os
import struct

import meshoptimizer as mo
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "sculpts")


def unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


class Heap:
    def __init__(self):
        self.P, self.N, self.C, self.T, self.n = [], [], [], [], 0
        self.far = []         # [how coarse, its triangles], for a long way off

    def add(self, P, N, bright, T):
        P, N = np.asarray(P, float), unit(np.asarray(N, float))
        b = np.broadcast_to(np.asarray(bright, float), (len(P),))
        self.P.append(P)
        self.N.append(N)
        self.C.append(b)
        self.T.append(np.asarray(T, np.uint32) + self.n)
        self.n += len(P)

    def save(self, name):
        P, N, b, T = np.vstack(self.P), np.vstack(self.N), np.concatenate(self.C), np.vstack(self.T)
        c = np.clip(np.round(b * 255), 0, 255).astype(np.uint8)
        C = np.stack((c, c, c, np.full(len(c), 255, np.uint8)), 1)
        if hasattr(self, "rgb"):
            C[:, :3] = np.clip(np.round(self.rgb * 255), 0, 255).astype(np.uint8)
        parts, views, accs = bytearray(), [], []

        def put(a, ctype, kind, norm=False, ends=False):
            views.append({"buffer": 0, "byteOffset": len(parts), "byteLength": a.nbytes})
            q = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(a), "type": kind}
            if norm:
                q["normalized"] = True
            if ends:
                q["min"], q["max"] = a.min(0).tolist(), a.max(0).tolist()
            accs.append(q)
            parts.extend(a.tobytes())
            while len(parts) % 4:
                parts.append(0)
            return len(accs) - 1

        at = {"POSITION": put(P.astype(np.float32), 5126, "VEC3", ends=True), "NORMAL": put(N.astype(np.float32), 5126, "VEC3"), "COLOR_0": put(C, 5121, "VEC4", True)}
        count = [len(T)] + [len(t) for _, t in self.far]
        ind = put(np.vstack([T] + [t for _, t in self.far]).reshape(-1).astype(np.uint32), 5125, "SCALAR")
        extra = {"tris": count, "coarse": [e for e, _ in self.far]}
        doc = json.dumps({"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [{"name": name, "mesh": 0}],
                          "meshes": [{"name": name, "extras": extra, "primitives": [{"attributes": at, "indices": ind}]}], "accessors": accs, "bufferViews": views, "buffers": [{"byteLength": len(parts)}]}).encode()
        doc += b" " * (-len(doc) % 4)
        with open(os.path.join(OUT, name + ".glb"), "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(doc) + len(parts)) + struct.pack("<I4s", len(doc), b"JSON") + doc + struct.pack("<I4s", len(parts), b"BIN\0") + parts)
        print("%s: %d points, %s triangles" % (name, len(P), count))


def leaf(h, p, n, along, long_, wide, lift, bright, rnd, tilt=0.30):
    """One leaf lying on a surface, its tip standing off it. Seen from both sides."""
    side = unit(np.cross(n, along))
    nn = unit(n + tilt * (rnd.random(3) - 0.5) * 2.0)
    base, mid, tip = p - along * long_ * 0.30, p + along * long_ * 0.22 + n * lift * 0.75, p + along * long_ * 0.72 + n * lift
    pts = [base, mid + side * wide * 0.5, tip, mid - side * wide * 0.5]
    h.add(pts, [nn] * 4, bright, [(0, 1, 2), (0, 2, 3)])
    h.add(pts, [nn] * 4, bright * 0.80, [(0, 2, 1), (0, 3, 2)])


def balls(seed):
    rnd = np.random.default_rng(seed)
    out = [((0, 0.12, 0), 0.80)]
    for i in range(7):
        a = i / 7 * 2 * np.pi + rnd.uniform(-0.3, 0.3)
        d = rnd.uniform(0.52, 0.72)
        out.append(((np.cos(a) * d, rnd.uniform(-0.2, 0.22), np.sin(a) * d), rnd.uniform(0.40, 0.54)))
    for i in range(3):
        a = rnd.uniform(0, 2 * np.pi)
        out.append(((np.cos(a) * 0.3, 0.56, np.sin(a) * 0.3), rnd.uniform(0.36, 0.48)))
    return np.array([b[0] for b in out]), np.array([b[1] for b in out])


def canopy(name, seed, leaves=74):
    """A ball pushed out to the furthest of a lot of smaller ones, all run together a bit."""
    rnd = np.random.default_rng(seed + 40)
    C, R = balls(seed)

    def field(p):
        d = np.linalg.norm(p[:, None] - C[None], axis=2) - R[None]
        return -np.log(np.exp(-d * 9.0).sum(1)) / 9.0

    def out_to(v):
        lo, hi = np.zeros(len(v)), np.full(len(v), 2.2)
        for _ in range(26):
            m = (lo + hi) / 2
            inside = field(v * m[:, None]) < 0
            lo, hi = np.where(inside, m, lo), np.where(inside, hi, m)
        return v * lo[:, None]

    def slope(p):
        e = 0.01
        return unit(np.stack([field(p + d) - field(p - d) for d in np.eye(3) * e], 1))

    # An icosphere, twice split.
    g = (1 + 5 ** 0.5) / 2
    V = unit(np.array([(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)], float))
    T = np.array([(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)])
    shell = []
    for _ in range(2):
        shell.append((V, T))
        seen, W, Q = {}, list(V), []

        def half(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                seen[k] = len(W)
                W.append(unit((W[a] + W[b]) / 2))
            return seen[k]
        for a, b, c in T:
            x, y, z = half(a, b), half(b, c), half(c, a)
            Q += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        V, T = np.array(W), np.array(Q)
    P = out_to(V) * 0.95
    N = slope(P)
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (f * P[T[:, 0]]).sum() < 0:
        T = T[:, ::-1]
    h = Heap()
    deep = np.linalg.norm(P, axis=1)
    b = 0.60 + 0.16 * np.clip((P[:, 1] + 0.5) / 1.3, 0, 1) + 0.06 * np.clip((deep - 0.8) / 0.4, 0, 1)
    h.add(P, N, b, T)
    # A plainer ball to stand in for the lot, as bright as the leaves are on the whole.
    v, t = shell[1]
    p = out_to(v) * 0.98
    ball = np.asarray(t if T[0][0] == Q[0][0] else t[:, ::-1], np.uint32) + h.n
    h.add(p, slope(p), 0.74 + 0.16 * np.clip((p[:, 1] + 0.5) / 1.3, 0, 1), np.zeros((0, 3), np.uint32))
    # Leaves, no two on top of one another.
    ways = unit(rnd.normal(size=(1600, 3)))
    ways = ways[ways[:, 1] > -0.62]
    spots = out_to(ways)
    kept = []
    for i, p in enumerate(spots):
        if all(np.linalg.norm(p - spots[k]) > 0.265 for k in kept):
            kept.append(i)
        if len(kept) >= leaves:
            break
    pts = spots[kept]
    nrm = slope(pts)
    for p, n in zip(pts, nrm):
        w = np.array([0, -0.75, 0]) + rnd.normal(size=3) * 0.55
        along = unit(w - n * (w @ n))
        up = np.clip((p[1] + 0.4) / 1.4, 0, 1)
        leaf(h, p, n, along, rnd.uniform(0.40, 0.58), rnd.uniform(0.24, 0.33), rnd.uniform(0.10, 0.19), rnd.uniform(0.74, 0.92) + 0.08 * up, rnd)
    coat = [t[:2] for t in h.T[2:]]
    h.far = [(0.06, np.vstack([ball] + coat[::2])), (0.22, np.vstack([ball] + coat[::6]))]
    h.save(name)


def pine_tier():
    """One skirt of a pine: a cone in the shade, and three rows of boughs hung over it."""
    rnd = np.random.default_rng(5)
    h = Heap()
    k = 12
    a = np.arange(k) / k * 2 * np.pi
    ring = lambda r, y: np.stack((np.cos(a) * r, np.full(k, y), np.sin(a) * r), 1)
    P = np.vstack(([[0, 0.5, 0]], ring(0.80, -0.34), [[0, -0.30, 0]]))
    N = np.vstack(([[0, 1, 0]], ring(0.8, 0.6), [[0, -1, 0]]))
    T = [(0, 1 + (i + 1) % k, 1 + i) for i in range(k)] + [(k + 1, 1 + i, 1 + (i + 1) % k) for i in range(k)]
    h.add(P, N, np.array([0.66] + [0.56] * k + [0.42]), T)
    k = 9
    a = np.arange(k) / k * 2 * np.pi
    P = np.vstack(([[0, 0.5, 0]], ring(0.92, -0.42), [[0, -0.34, 0]]))
    N = np.vstack(([[0, 1, 0]], ring(0.8, 0.6), [[0, -1, 0]]))
    cone = np.array([(0, 1 + (i + 1) % k, 1 + i) for i in range(k)] + [(k + 1, 1 + i, 1 + (i + 1) % k) for i in range(k)], np.uint32) + h.n
    h.add(P, N, np.array([0.92] + [0.80] * k + [0.46]), np.zeros((0, 3), np.uint32))
    for count, r0, y0, r1, y1, wide, shade, turn in ((17, 0.46, 0.02, 1.02, -0.50, 0.40, 0.80, 0.0), (12, 0.24, 0.26, 0.74, -0.14, 0.38, 0.88, 0.2), (8, 0.02, 0.52, 0.44, 0.16, 0.32, 0.96, 0.1)):
        for i in range(count):
            t = (i + turn + rnd.uniform(-0.18, 0.18)) / count * 2 * np.pi
            d, s = np.array([np.cos(t), 0, np.sin(t)]), np.array([-np.sin(t), 0, np.cos(t)])
            far = r1 * rnd.uniform(0.92, 1.10)
            low = y1 - rnd.uniform(-0.03, 0.07)
            base, tip = d * r0 + np.array([0, y0, 0]), d * far + np.array([0, low, 0])
            mid = base * 0.42 + tip * 0.58 + np.array([0, 0.055, 0])
            L, R = mid - s * wide * 0.5 - np.array([0, 0.075, 0]), mid + s * wide * 0.5 - np.array([0, 0.075, 0])
            up = unit(d * 0.62 + np.array([0, 0.78, 0]))
            b = shade * rnd.uniform(0.90, 1.05)
            pts = [base, L, mid, R, tip]
            nn = [up, unit(up - s * 0.55), up, unit(up + s * 0.55), unit(up + d * 0.3)]
            tri = [(0, 2, 1), (0, 3, 2), (1, 2, 4), (2, 3, 4)]
            f = np.cross(np.subtract(pts[2], pts[0]), np.subtract(pts[1], pts[0]))
            if f @ up < 0:
                tri = [(q[0], q[2], q[1]) for q in tri]
            h.add(pts, nn, [b * 0.86, b * 0.94, b * 0.96, b * 0.94, min(b * 1.10, 1.0)], tri)
            h.add([L, R, tip], [unit(-up + d * 0.4)] * 3, b * 0.60, [(0, 1, 2) if tri[0][1] == 2 else (0, 2, 1)])
    rows = [t for t in h.T[2:] if len(t) == 4]
    h.far = [(0.06, np.vstack([cone] + rows[:17] + rows[29:])), (0.22, np.vstack([cone] + rows[:17:2]))]
    h.save("pine_tier")


# ---------------------------------------------------------------- what grows underneath

UP = np.array([0.0, 1.0, 0.0])


def way(a):
    return np.array([np.cos(a), 0.0, np.sin(a)])


def fern():
    """Fronds out of the middle, each a rib with leaflets down both sides, getting smaller."""
    rnd = np.random.default_rng(12)
    h = Heap()
    for i in range(11):
        a = i * 2.399 + rnd.uniform(-0.2, 0.2)
        d, s = way(a), way(a + np.pi / 2)
        inner = i >= 7
        reach, top = (0.42, 0.78) if inner else (rnd.uniform(0.72, 0.95), rnd.uniform(0.46, 0.60))
        n = 9
        rib = []
        for k in range(n + 1):
            t = k / n
            rib.append(d * reach * t ** 1.05 + UP * (top * np.sin(min(t * 1.35, 1.0) * np.pi * 0.5) - (0.0 if inner else 0.34) * max(t - 0.45, 0) ** 1.6 * 2.0))
        shade = rnd.uniform(0.80, 1.0)
        for k in range(1, n):
            along = unit(rib[k + 1] - rib[k - 1])
            nn = unit(np.cross(s, along))
            nn = nn if nn[1] > 0 else -nn
            L = 0.215 * np.sin((k + 0.9) / (n + 1.2) * np.pi) ** 0.8 * (0.8 if inner else 1.0)
            for side in (-1, 1):
                tip = rib[k] + s * side * L + along * L * 0.42 - nn * L * 0.10
                w = along * 0.052
                lean = unit(nn + s * side * 0.35)
                h.add([rib[k] - w, rib[k] + w, tip], [lean, lean, lean], [shade * 0.72, shade * 0.80, min(shade * 1.04, 1)], [(0, 1, 2)])
        h.add([rib[n - 1] - s * 0.03, rib[n - 1] + s * 0.03, rib[n]], [UP] * 3, shade, [(0, 1, 2)])
        for k in range(n):
            t = 0.014
            h.add([rib[k] - s * t, rib[k] + s * t, rib[k + 1]], [UP] * 3, 0.55, [(0, 1, 2)])
    h.save("ug_fern")


def bush():
    """About knee high, and round. The berries are a separate thing, so they can be a separate colour."""
    rnd = np.random.default_rng(31)
    h, red = Heap(), Heap()
    C = [((0, 0.30, 0), 0.34), ((0.30, 0.22, 0.08), 0.26), ((-0.26, 0.24, 0.14), 0.27), ((0.02, 0.22, -0.30), 0.27), ((0.06, 0.48, 0.04), 0.22), ((-0.10, 0.20, 0.34), 0.22)]
    C, R = np.array([c[0] for c in C]), np.array([c[1] for c in C])

    def field(p):
        d = np.linalg.norm(p[:, None] - C[None], axis=2) - R[None]
        return -np.log(np.exp(-d * 16.0).sum(1)) / 16.0

    def out_to(v):
        o = np.array([0, 0.24, 0])
        lo, hi = np.zeros(len(v)), np.full(len(v), 1.2)
        for _ in range(24):
            m = (lo + hi) / 2
            inside = field(o + v * m[:, None]) < 0
            lo, hi = np.where(inside, m, lo), np.where(inside, hi, m)
        return o + v * lo[:, None]

    def slope(p):
        return unit(np.stack([field(p + d) - field(p - d) for d in np.eye(3) * 0.01], 1))
    rows, k = 5, 10
    v = np.array([unit(np.array([np.cos(b) * np.cos(a), np.sin(b), np.cos(b) * np.sin(a)])) for b in np.linspace(-0.55, 1.35, rows) for a in np.arange(k) / k * 2 * np.pi] + [[0, 1, 0]])
    p = out_to(v) * np.array([0.93, 0.95, 0.93])
    T = []
    for r in range(rows - 1):
        for i in range(k):
            a, b, c, d = r * k + i, r * k + (i + 1) % k, (r + 1) * k + (i + 1) % k, (r + 1) * k + i
            T += [(a, c, b), (a, d, c)]
    T += [((rows - 1) * k + i, rows * k, (rows - 1) * k + (i + 1) % k) for i in range(k)]
    h.add(p, slope(p), 0.52 + 0.20 * np.clip(p[:, 1] / 0.6, 0, 1), T)
    ways = unit(rnd.normal(size=(900, 3)))
    ways = ways[ways[:, 1] > -0.42]
    spots, kept = out_to(ways), []
    for i, q in enumerate(spots):
        if all(np.linalg.norm(q - spots[j]) > 0.150 for j in kept):
            kept.append(i)
        if len(kept) >= 62:
            break
    pts = spots[kept]
    for q, n in zip(pts, slope(pts)):
        w = np.array([0, -0.5, 0]) + rnd.normal(size=3) * 0.6
        leaf(h, q, n, unit(w - n * (w @ n)), rnd.uniform(0.20, 0.29), rnd.uniform(0.115, 0.165), rnd.uniform(0.05, 0.10), rnd.uniform(0.72, 0.94) + 0.06 * min(q[1], 1), rnd)
    for q, n in list(zip(pts, slope(pts)))[3::4]:
        c = q + n * 0.055 + rnd.normal(size=3) * 0.02
        r = rnd.uniform(0.026, 0.036)
        o = np.array([(1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)], float)
        red.add(c + o * r, o, rnd.uniform(0.82, 1.0), [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)])
    h.save("ug_bush")
    red.save("ug_berries")


def broad():
    """Eight big leaves lying about, each with a crease down it."""
    rnd = np.random.default_rng(4)
    h = Heap()
    for i in range(9):
        a = i * 2.399 + rnd.uniform(-0.25, 0.25)
        d, s = way(a), way(a + np.pi / 2)
        L, high, wide = rnd.uniform(0.46, 0.66), rnd.uniform(0.20, 0.42), rnd.uniform(0.15, 0.20)
        mid = [d * L * t + UP * high * np.sin(t * np.pi * 0.72) for t in (0.04, 0.38, 0.68, 1.0)]
        w = [0.02, wide, wide * 0.92, 0.0]
        up = [0.0, 0.055, 0.045, 0.0]
        b = rnd.uniform(0.78, 1.0)
        for side in (-1, 1):
            edge = [m + s * side * q + UP * u for m, q, u in zip(mid, w, up)]
            nn = unit(UP - s * side * 0.42 + d * 0.15)
            h.add(mid + edge[:3], [nn] * 7, [b * 0.72, b * 1.0, b * 1.0, b * 0.9, b * 0.64, b * 0.86, b * 0.84], [(0, 1, 5), (0, 5, 4), (1, 2, 6), (1, 6, 5), (2, 3, 6)])
    h.save("ug_broad")


def reeds():
    """Tall blades, leaning on each other, and three of the brown things on sticks."""
    rnd = np.random.default_rng(8)
    h, t = Heap(), Heap()
    for i in range(15):
        a, r = i * 2.399, 0.20 * np.sqrt(rnd.random())
        o = way(a) * r
        d = way(a + rnd.uniform(-0.7, 0.7))
        s = way(np.arctan2(d[2], d[0]) + np.pi / 2)
        H, lean = rnd.uniform(0.95, 1.65), rnd.uniform(0.10, 0.42)
        w = rnd.uniform(0.024, 0.036)
        P, N, b = [], [], []
        for k in range(5):
            q = k / 4
            m = o + d * lean * q ** 2.2 + UP * H * q * (1 - 0.10 * q * lean)
            P += [m - s * w * (1 - q ** 2.5), m + s * w * (1 - q ** 2.5)]
            N += [unit(d * 0.5 + UP * 0.6)] * 2
            b += [0.56 + 0.42 * q] * 2
        h.add(P, N, np.array(b) * rnd.uniform(0.88, 1.02), [f for k in range(4) for f in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))])
    for i in range(3):
        o = way(i * 2.1 + 0.4) * 0.12
        top = o + UP * (1.35 + 0.16 * i) + way(i * 2.1) * 0.10
        h.add([o - [0.01, 0, 0], o + [0.01, 0, 0], top], [UP] * 3, 0.7, [(0, 1, 2)])
        h.add([o - [0, 0, 0.01], o + [0, 0, 0.01], top], [UP] * 3, 0.7, [(0, 1, 2)])
        k = 7
        a = np.arange(k) / k * 2 * np.pi
        ring = lambda r, y: top + np.stack((np.cos(a) * r, np.full(k, y), np.sin(a) * r), 1)
        P = np.vstack((ring(0.018, -0.30), ring(0.044, -0.25), ring(0.044, -0.05), ring(0.012, 0.0)))
        N = np.vstack([np.stack((np.cos(a), np.full(k, y), np.sin(a)), 1) for y in (-0.6, 0, 0, 0.8)])
        t.add(P, N, 0.9, [f for r in range(3) for j in range(k) for f in ((r * k + j, r * k + k + (j + 1) % k, r * k + (j + 1) % k), (r * k + j, r * k + k + j, r * k + k + (j + 1) % k))])
    h.save("ug_reed")
    t.save("ug_tails")


def spikes():
    """Foxgloves, near enough: a rosette, three stalks, and bells all up one side of them."""
    rnd = np.random.default_rng(6)
    h, f = Heap(), Heap()
    for i in range(7):
        a = i * 2.399
        d, s = way(a), way(a + np.pi / 2)
        L, b = rnd.uniform(0.24, 0.36), rnd.uniform(0.74, 0.95)
        m = d * L * 0.5 + UP * 0.10
        h.add([d * 0.02, m - s * 0.065, d * L + UP * 0.03, m + s * 0.065], [unit(UP + d * 0.2)] * 4, [b * 0.7, b, b, b], [(0, 1, 2), (0, 2, 3)])
    for i in range(3):
        o = way(i * 2.2) * 0.07
        lean = way(i * 2.2 + 0.4) * 0.10
        H = (1.02, 0.80, 0.90)[i]
        for w in (np.array([0.011, 0, 0]), np.array([0, 0, 0.011])):
            h.add([o - w, o + w, o + lean + UP * H], [UP] * 3, 0.66, [(0, 1, 2)])
        n = 13
        for k in range(n):
            q = 0.40 + 0.56 * k / (n - 1)
            at = o + lean * q ** 1.6 + UP * H * q
            a = i * 2.2 + 1.2 * ((k * 0.618) % 1.0 - 0.5) * 2.6
            d, s = unit(way(a) - UP * 0.55), way(a + np.pi / 2)
            size = 0.125 * (1.08 - 0.62 * k / (n - 1))
            u = np.cross(d, s)
            mouth = at + d * size
            ringp = [mouth + (s * np.cos(z) + u * np.sin(z)) * size * 0.40 for z in np.arange(5) / 5 * 2 * np.pi]
            b = rnd.uniform(0.84, 1.0)
            f.add([at] + ringp, [unit(d * 0.2 + UP * 0.4)] + [unit(r - at - d * size * 0.5) for r in ringp], [b * 0.80] + [b] * 5, [(0, 1 + j, 1 + (j + 1) % 5) for j in range(5)])
    h.save("ug_spike")
    f.save("ug_bells")


def toadstools():
    rnd = np.random.default_rng(15)
    c, s = Heap(), Heap()
    for i in range(6):
        a, r = i * 2.399, 0.05 + 0.055 * i
        o = way(a) * r
        size = (1.0, 0.72, 0.52, 0.80, 0.40, 0.58)[i]
        H, R = 0.24 * size + 0.04, 0.155 * size
        lean = way(a) * 0.05 * size
        k = 9
        z = np.arange(k) / k * 2 * np.pi
        ring = lambda q, y, m: m + np.stack((np.cos(z) * q, np.full(k, y), np.sin(z) * q), 1)
        s.add(np.vstack((ring(0.036 * size, -0.02, o), ring(0.026 * size, H, o + lean))), np.vstack([np.stack((np.cos(z), 0 * z, np.sin(z)), 1)] * 2), [0.72] * k + [0.95] * k,
              [f for j in range(k) for f in ((j, k + (j + 1) % k, (j + 1) % k), (j, k + j, k + (j + 1) % k))])
        top = o + lean
        P = np.vstack((ring(R * 0.30, H - 0.012 * size, top), ring(R, H - 0.034 * size, top), ring(R * 0.94, H + 0.035 * size, top), ring(R * 0.56, H + 0.105 * size, top), [top + UP * (H + 0.128 * size)]))
        N = np.vstack((np.tile(-UP, (k, 1)), np.stack((np.cos(z), 0 * z - 0.4, np.sin(z)), 1), np.stack((np.cos(z), 0 * z + 0.5, np.sin(z)), 1), np.stack((np.cos(z) * 0.6, 0 * z + 1, np.sin(z) * 0.6), 1), [UP]))
        T = [f for r_ in range(3) for j in range(k) for f in ((r_ * k + j, r_ * k + k + (j + 1) % k, r_ * k + (j + 1) % k), (r_ * k + j, r_ * k + k + j, r_ * k + k + (j + 1) % k))]
        T += [(3 * k + j, 4 * k, 3 * k + (j + 1) % k) for j in range(k)]
        c.add(P, N, [0.62] * k + [0.78] * k + [0.94] * k + [1.0] * (k + 1), T)
        # Spots, stood a hair off it.
        for j in range(5):
            y, w = rnd.uniform(0.25, 0.85), rnd.uniform(0, 2 * np.pi)
            q = R * (0.94 - 0.55 * y)
            m = top + np.array([np.cos(w) * q, H + (0.035 + 0.078 * y) * size, np.sin(w) * q])
            n = unit(np.array([np.cos(w) * 0.8, 0.8, np.sin(w) * 0.8]))
            e, g = unit(np.cross(n, UP)), unit(np.cross(n, np.cross(n, UP)))
            u = 0.022 * size
            s.add([m + n * 0.006 + (e * np.cos(b) + g * np.sin(b)) * u for b in np.arange(5) / 5 * 2 * np.pi], [n] * 5, 1.0, [(0, 1, 2), (0, 2, 3), (0, 3, 4)])
    c.save("ug_caps")
    s.save("ug_stems")


def ivy():
    """A curtain of it, hung from the top edge (y = 0) down a wall that faces +z. Two yards long."""
    rnd = np.random.default_rng(22)
    h = Heap()
    out = np.array([0, 0, 1.0])
    for i in range(9):
        x = -0.72 + 0.18 * i + rnd.uniform(-0.05, 0.05)
        L = rnd.uniform(0.75, 2.05) * (1.0 - 0.35 * abs(i - 4) / 4)
        n = int(L / 0.105)
        for k in range(-2, n):
            y = -k * 0.105
            m = np.array([x + 0.05 * np.sin(k * 0.9 + i), min(y, 0.05), 0.06 + 0.03 * rnd.random() - (0.13 * (-k) if k < 0 else 0)])
            size = 0.135 * (1.0 - 0.45 * max(k, 0) / n) * rnd.uniform(0.85, 1.15)
            turn = rnd.uniform(-0.7, 0.7)
            d = np.array([np.sin(turn), -np.cos(turn), 0.25]) if k >= 0 else np.array([np.sin(turn), 0.1, 1.0])
            nn = unit(out * 0.9 + UP * 0.42 + rnd.normal(size=3) * 0.22) if k >= 0 else unit(UP + out * 0.3)
            d = unit(d - nn * (d @ nn))
            s = np.cross(nn, d)
            b = rnd.uniform(0.66, 1.0)
            # Heart shaped, or as near as four corners will go.
            h.add([m - d * size * 0.30, m + s * size * 0.58 - d * size * 0.12, m + d * size * 0.88, m - s * size * 0.58 - d * size * 0.12], [nn] * 4, [b * 0.72, b, b, b], [(0, 1, 2), (0, 2, 3)])
    h.save("ug_ivy")


if __name__ == "__main__":
    for grow in (fern, bush, broad, reeds, spikes, toadstools, ivy):
        grow()
    canopy("canopy_a", 3)
    canopy("canopy_b", 8)
    pine_tier()
