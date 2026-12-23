"""Puts leaves on the trees: a plain round core and a coat of leaf shapes over it,
brighter and darker by turns. Writes canopy_a, canopy_b and pine_tier into sculpts/.

    python3 tools/make_leaves.py && python3 tools/pack_models.py canopy_a canopy_b pine_tier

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


canopy("canopy_a", 3)
canopy("canopy_b", 8)
pine_tier()
