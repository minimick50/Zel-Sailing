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
import shutil

import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.join(ROOT, "sculpts")


UP = np.array([0.0, 1.0, 0.0])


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
        C = np.stack((c, c, c, np.full(len(c), getattr(self, "alpha", 255), np.uint8)), 1)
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


def blade(h, p, n, along, L, W, lift, bright, rnd, tilt=0.26):
    """A proper leaf: folded down the middle, wider near the stalk, and paler underneath than you'd think."""
    s = unit(np.cross(n, along))
    m = unit(n + tilt * rnd.normal(size=3) * 0.6)
    at = lambda t, up: p + along * L * t + n * (lift * (0.35 + 0.65 * (t + 0.3)) + up * W)
    r0, r1, r2 = at(-0.30, 0.0), at(0.12, 0.10), at(0.74, -0.04)
    pts, nrm, br = [r0, r1, r2], [m, m, m], [bright * 0.80, bright * 0.96, min(bright * 1.08, 1.0)]
    for q in (1, -1):
        pts += [at(-0.10, -0.03) + s * q * W * 0.44, at(0.34, -0.05) + s * q * W * 0.40]
        k = unit(m + s * q * 0.34)
        nrm += [k, k]
        br += [bright * 0.90, bright * 1.0]
    h.add(pts, nrm, np.minimum(br, 1.0), [(0, 3, 1), (3, 4, 1), (4, 2, 1), (0, 1, 5), (5, 1, 6), (6, 1, 2)])
    e = [r0, at(0.14, -0.04) + s * W * 0.44, r2, at(0.14, -0.04) - s * W * 0.44]
    h.add(e, [m] * 4, bright * 0.76, [(0, 2, 1), (0, 3, 2)])


def spread(spots, gap, most):
    """Those of them that aren't on top of one another."""
    cell, kept = {}, []
    for i, p in enumerate(spots):
        k = tuple(np.floor(p / gap).astype(int))
        near = [j for a in (-1, 0, 1) for b in (-1, 0, 1) for c in (-1, 0, 1) for j in cell.get((k[0] + a, k[1] + b, k[2] + c), ())]
        if all(np.linalg.norm(p - spots[j]) > gap for j in near):
            cell.setdefault(k, []).append(i)
            kept.append(i)
        if len(kept) >= most:
            break
    return kept


def coat(h, rnd, out_to, slope, ways, big, few, squash=1.0):
    """Leaves for close to, and then a plainer lot for further off. Gives back the plainer lot's triangles."""
    spots = out_to(ways)
    near = spots[spread(spots, big * 0.40, 9999)]
    n0 = len(h.T)
    for deep, lot in ((1.0, near), (0.90, near[1::3])):
        for p, n in zip(lot, slope(lot)):
            w = np.array([0, -0.75, 0]) + rnd.normal(size=3) * 0.60
            along = unit(w - n * (w @ n))
            up = np.clip((p[1] + 0.4) / 1.4, 0, 1)
            blade(h, p * deep, n, along, big * rnd.uniform(0.84, 1.20), big * rnd.uniform(0.42, 0.56), big * rnd.uniform(0.10, 0.42), (rnd.uniform(0.72, 0.94) + 0.08 * up) * (1.0 if deep == 1.0 else 0.82), rnd)
    close = np.vstack(h.T[n0:])
    n1 = len(h.T)
    pts = spots[spread(spots, few, 9999)]
    for p, n in zip(pts, slope(pts)):
        w = np.array([0, -0.75, 0]) + rnd.normal(size=3) * 0.55
        up = np.clip((p[1] + 0.4) / 1.4, 0, 1)
        leaf(h, p, n, unit(w - n * (w @ n)), few * rnd.uniform(1.55, 2.15), few * rnd.uniform(0.90, 1.22), few * rnd.uniform(0.36, 0.66), rnd.uniform(0.74, 0.92) + 0.08 * up, rnd)
    plain = h.T[n1:]
    h.T[n1:] = [np.zeros((0, 3), np.uint32)] * len(plain)
    return close, plain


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


def canopy(name, seed, C=None, R=None, big=0.27, few=0.255, below_=-0.62, core=0.95):
    """A ball pushed out to the furthest of a lot of smaller ones, all run together a bit."""
    rnd = np.random.default_rng(seed + 40)
    if C is None:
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
    P = out_to(V) * core * 0.97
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
    ways = unit(rnd.normal(size=(9000, 3)))
    ways = ways[ways[:, 1] > below_]
    _, plain = coat(h, rnd, out_to, slope, ways, big, few)
    # Up close it's leaves; then fewer and bigger; then hardly any, on a ball the right brightness.
    h.far = [(0.022, np.vstack([h.T[0]] + plain)), (0.06, np.vstack([ball] + plain[::2])), (0.22, np.vstack([ball] + plain[::6]))]
    h.save(name)


def bough(h, rnd, base, tip, wide, shade, sprigs=6, sag=0.075, comb=False):
    """A branch of a pine: a spine with a bit of a bow to it, and sprays of needles off both sides, drooping."""
    d = unit(tip - base)
    side = unit(np.cross(d, UP))
    top = unit(np.cross(side, d))
    far = np.linalg.norm(tip - base)
    spine = lambda t: base + (tip - base) * t + UP * sag * 4 * t * (1 - t)
    for k in range(sprigs):
        t = 0.10 + 0.80 * k / (sprigs - 1)
        L = wide * (1.0 - 0.52 * t) * rnd.uniform(0.86, 1.14)
        at = spine(t)
        w = far / sprigs * 0.62
        for q in (1, -1):
            way_ = unit(side * q + d * (0.55 + 0.5 * t) - UP * rnd.uniform(0.18, 0.42))
            end = at + way_ * L
            n = unit(top + side * q * 0.45 + rnd.normal(size=3) * 0.12)
            b = shade * rnd.uniform(0.86, 1.06)
            if comb:
                needles(h, rnd, at, way_, L * 1.06, n, unit(np.cross(way_, n)), max(w, 0.075) * 1.12, b)
                continue
            pts = [at - d * w, at + top * 0.022 + way_ * L * 0.30, at + d * w, at + way_ * L * 0.60 + d * w * 0.52, end, at + way_ * L * 0.60 - d * w * 0.62]
            tri = [(0, 1, 5), (1, 4, 5), (0, 2, 1), (1, 2, 3), (1, 3, 4)]
            f = np.cross(np.subtract(pts[2], pts[0]), np.subtract(pts[4], pts[0]))
            if f @ n < 0:
                tri = [(a, c, e) for a, e, c in tri]
            h.add(pts, [n, top, n, n, unit(n + way_ * 0.4), n], np.minimum([b * 0.70, b * 0.84, b * 0.74, b * 0.98, b * 1.12, b * 0.98], 1.0), tri)
            under = [(0, 2, 4)] if tri[0][1] == 5 else [(0, 4, 2)]
            h.add([pts[0], pts[2], end], [unit(-top + side * q * 0.3)] * 3, b * 0.56, [(0, 1, 2) if (np.cross(np.subtract(pts[2], pts[0]), np.subtract(end, pts[0])) @ top) < 0 else (0, 2, 1)])
    # The last spray, straight on.
    b = shade * 1.05
    if comb:
        needles(h, rnd, spine(0.66), unit(tip - spine(0.66)), far * 0.40, top, side, wide * 0.24, b, 7)
        return
    a, w = spine(0.80), wide * 0.20
    pts = [a - side * w, a + top * 0.02, a + side * w, tip]
    tri = [(0, 1, 3), (1, 2, 3)]
    if np.cross(np.subtract(pts[1], pts[0]), np.subtract(pts[3], pts[0])) @ top < 0:
        tri = [(x, z, y) for x, y, z in tri]
    h.add(pts, [top] * 4, np.minimum([b * 0.9, b * 0.9, b * 0.9, b * 1.1], 1.0), tri)


def needles(h, rnd, at, way_, L, n, across, wide, shade, m=6):
    """One spray, close to: a twig with a comb of needles down each side, lying nearly flat, and the end one straight on."""
    twig = lambda t: at + way_ * L * t - UP * 0.10 * L * t * t
    top, nn, lit = [], [], []
    for i in range(m + 1):
        t = i / m
        top.append(twig(t * 0.94))
        nn.append(n)
        lit.append(shade * (0.66 + 0.22 * t))
    for q in (1, -1):
        for i in range(m):
            t = (i + 0.5) / m
            long_ = wide * (1.0 - 0.62 * t ** 1.5) * rnd.uniform(0.88, 1.12)
            top.append(twig(t * 0.94) + across * q * long_ + way_ * L * rnd.uniform(0.13, 0.20) - n * wide * rnd.uniform(0.05, 0.30))
            nn.append(unit(n + across * q * 0.45))
            lit.append(shade * rnd.uniform(0.98, 1.20))
    top.append(twig(1.0) + way_ * L * 0.10)
    nn.append(unit(n + way_ * 0.4))
    lit.append(shade * 1.18)
    T = []
    for q in range(2):
        for i in range(m):
            f = (i, i + 1, m + 1 + q * m + i)
            c = np.cross(top[f[1]] - top[f[0]], top[f[2]] - top[f[0]])
            T.append(f if c @ n > 0 else (f[0], f[2], f[1]))
    e = len(top) - 1
    for q in (1, -1):
        top.append(twig(0.80) + across * q * wide * 0.13)
        nn.append(n)
        lit.append(shade * 0.92)
    c = np.cross(top[e + 1] - top[e + 2], top[e] - top[e + 2])
    T.append((e + 2, e + 1, e) if c @ n > 0 else (e + 1, e + 2, e))
    h.add(top, nn, np.minimum(lit, 1.0), T)
    h.add(np.array(top) - n * 0.004, [-q for q in nn], np.minimum(lit, 1.0) * 0.62, [(a, c, b) for a, b, c in T])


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
    # That's what it looks like from over there. From here it's got needles on.
    plain, n0 = [t for t in h.T[2:]], len(h.T)
    h.far.insert(0, (0.022, np.vstack(h.T)))
    h.T[2:] = [np.zeros((0, 3), np.uint32)] * len(plain)
    def hang(comb):
        rnd = np.random.default_rng(6)
        for count, r0, y0, r1, y1, wide, shade, turn in ((17, 0.40, 0.02, 1.02, -0.50, 0.34, 0.80, 0.0), (13, 0.18, 0.26, 0.76, -0.14, 0.33, 0.88, 0.2), (9, 0.02, 0.50, 0.46, 0.16, 0.27, 0.96, 0.1)):
            for i in range(count):
                t = (i + turn + rnd.uniform(-0.2, 0.2)) / count * 2 * np.pi
                d = np.array([np.cos(t), 0, np.sin(t)])
                low = y1 - rnd.uniform(-0.04, 0.09)
                bough(h, rnd, d * r0 + UP * y0, d * r1 * rnd.uniform(0.92, 1.10) + UP * low, wide, shade * rnd.uniform(0.92, 1.06), comb=comb)
    # Sprays all of a piece for across the clearing, and every needle for when you're stood under it.
    n1 = len(h.T)
    hang(False)
    h.far.insert(0, (0.0032, np.vstack([h.T[0]] + h.T[n1:])))
    h.T[n1:] = [np.zeros((0, 3), np.uint32)] * (len(h.T) - n1)
    hang(True)
    # And something to look up at.
    for i in range(34):
        t, r = i * 2.399, 0.10 + 0.60 * ((i + 0.5) / 34) ** 0.6
        d = np.array([np.cos(t), 0, np.sin(t)])
        s = np.array([-np.sin(t), 0, np.cos(t)])
        way_ = unit(d + s * rnd.uniform(-0.5, 0.5) - UP * rnd.uniform(0.10, 0.34))
        needles(h, rnd, d * r + UP * (-0.335 + rnd.uniform(-0.02, 0.01)), way_, rnd.uniform(0.28, 0.40), unit(-UP + way_ * (way_ @ UP)), unit(np.cross(way_, UP)), 0.125, rnd.uniform(0.50, 0.66))
    h.save("pine_tier")


def snow_pine():
    """Two metres of pine with most of the winter on it. Painted by slot, like everything at Rimehold."""
    SNOW, TIMBER, NEEDLE = 2, 4, 6
    rnd = np.random.default_rng(3)
    h, slots = Heap(), []

    def of(slot, make):
        n = h.n
        make()
        slots.append((slot, h.n - n))

    def trunk():
        k, ys = 10, np.linspace(-0.12, 2.0, 8)
        a = np.arange(k) / k * 2 * np.pi
        P, N = [], []
        for y in ys:
            q = (0.085 - 0.036 * (y + 0.12) / 2.12) * (1 + 0.16 * np.sin(a * 3 + y * 4) * (y < 1)) + 0.05 * np.exp(-(y + 0.12) * 9)
            P.append(np.stack((np.cos(a) * q, np.full(k, y), np.sin(a) * q), 1))
            N.append(np.stack((np.cos(a), 0 * a, np.sin(a)), 1))
        h.add(np.vstack(P), np.vstack(N), np.tile(0.40 + 0.10 * (np.arange(k) % 2), len(ys)), [f for i in range(len(ys) - 1) for j in range(k) for f in ((i * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k), (i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k))])

    def pad(base, tip, r, thick):
        """What's settled on one branch: rounded over, thicker in the middle, and about to go."""
        d = unit(tip - base)
        s = unit(np.cross(d, UP))
        up = unit(np.cross(s, d))
        nu, nv = 9, 7
        far = np.linalg.norm(tip - base)
        lump = rnd.uniform(0.75, 1.25, (nu, 3))
        P = np.zeros((nu, nv, 3))
        for i in range(nu):
            u = i / (nu - 1)
            c = base + (tip - base) * (0.04 + 0.90 * u) + UP * 0.030 * 4 * u * (1 - u)
            w = r * 0.165 * (0.30 + 0.70 * np.sin(np.pi * min(u * 0.86 + 0.10, 1.0)) ** 0.7) * np.interp(1, [0, 2], lump[i, :2])
            t = thick * np.sin(np.pi * np.clip(u * 0.94 + 0.05, 0, 1)) ** 0.55 * lump[i, 2]
            for j in range(nv):
                v = 2 * j / (nv - 1) - 1
                P[i, j] = c + s * w * np.sin(v * 1.5) + up * (t * np.cos(v * 1.5) ** 0.8 if abs(v) < 0.99 else -0.012) - UP * 0.10 * w * v * v
        P = P.reshape(-1, 3)
        T = np.array([f for i in range(nu - 1) for j in range(nv - 1) for f in ((i * nv + j, i * nv + j + 1, (i + 1) * nv + j + 1), (i * nv + j, (i + 1) * nv + j + 1, (i + 1) * nv + j))])
        fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        if (fn @ UP).sum() < 0:
            T, fn = T[:, ::-1], -fn
        N = np.zeros_like(P)
        for q in range(3):
            np.add.at(N, T[:, q], fn)
        edge = np.abs(np.tile(np.linspace(-1, 1, nv), nu))
        h.add(P, N, 0.50 - 0.08 * edge ** 3, T)

    rows = []
    for k in range(7):
        y, r = 0.40 + 0.250 * k, 0.665 - 0.088 * k
        n = 11 - k
        for i in range(n):
            t = (i + 0.37 * k + rnd.uniform(-0.16, 0.16)) / n * 2 * np.pi
            d = np.array([np.sin(t), 0, np.cos(t)])
            reach = r * rnd.uniform(0.90, 1.08)
            rows.append((d * r * 0.10 + UP * (y + 0.17), d * reach + UP * (y - 0.10 - rnd.uniform(0, 0.05)), r, k))
    of(TIMBER, trunk)
    near = [h.T[0]]

    def boughs():
        for a, b, r, k in rows:
            bough(h, rnd, a, b, r * 0.50, rnd.uniform(0.44, 0.54), 6, 0.040)
    of(NEEDLE, boughs)
    of(SNOW, lambda: [pad(a + UP * 0.012, b + UP * 0.012, r, 0.030 + 0.030 * r) for a, b, r, k in rows])

    def top():
        m, k = 7, 10
        a = np.arange(k) / k * 2 * np.pi
        P, N = [], []
        for i in range(m):
            e = -0.7 + (np.pi / 2 + 0.7) * i / (m - 1)
            o = np.stack((np.cos(a) * np.cos(e), np.full(k, np.sin(e)), np.sin(a) * np.cos(e)), 1)
            P.append(o * (0.062, 0.115, 0.062) + (0, 2.02, 0))
            N.append(o)
        h.add(np.vstack(P), np.vstack(N), 0.50, [f for i in range(m - 1) for j in range(k) for f in ((i * k + j, (i + 1) * k + (j + 1) % k, i * k + (j + 1) % k), (i * k + j, (i + 1) * k + j, (i + 1) * k + (j + 1) % k))])
    of(SNOW, top)
    close = len(h.T)

    # Further off: a folded card for a branch, and another for what's on it.
    def cards(slot, lift, wide, b):
        out = []
        for a, e, r, k in rows:
            d = unit(e - a)
            s = unit(np.cross(d, UP))
            up = unit(np.cross(s, d))
            q = 1.0 if slot == NEEDLE else 0.88
            tip = a + (e - a) * q + up * lift
            m = a + (e - a) * 0.52 * q + up * (lift + 0.035)
            w = r * wide
            pts = [a + up * lift, m - s * w - up * 0.05, m, m + s * w - up * 0.05, tip]
            t = [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3)]
            if np.cross(np.subtract(pts[1], pts[0]), np.subtract(pts[2], pts[0])) @ up < 0:
                t = [(x, z, y) for x, y, z in t]
            out.append(np.array(t, np.uint32) + h.n)
            h.add(pts, [up, unit(up - s * 0.5), up, unit(up + s * 0.5), up], b, np.zeros((0, 3), np.uint32))
        return out

    def cones(slot, k0, b, lift, size):
        out = []
        for k in range(7):
            y, r, n = 0.40 + 0.250 * k, (0.665 - 0.088 * k) * size, 9
            a = np.arange(n) / n * 2 * np.pi + k
            P = np.vstack(([[0, y + 0.27 + lift, 0]], np.stack((np.cos(a) * r, np.full(n, y - 0.10 * size + lift), np.sin(a) * r), 1)))
            N = np.vstack(([UP], np.stack((np.cos(a), 0 * a + 0.8, np.sin(a)), 1)))
            out.append(np.array([(0, 1 + (j + 1) % n, 1 + j) for j in range(n)], np.uint32) + h.n)
            h.add(P, N, b, np.zeros((0, 3), np.uint32))
        return out
    def lids(b):
        """A long way off: the snow on each tier, in tongues, lying just on top of the green and stopping short of its edge."""
        out = []
        for k in range(7):
            y, r, n = 0.40 + 0.250 * k, 0.665 - 0.088 * k, 18
            a = np.arange(n) / n * 2 * np.pi + k
            q = r * np.where(np.arange(n) % 2, 0.90, 0.60)
            P = np.vstack(([[0, y + 0.30, 0]], np.stack((np.cos(a) * q, y + 0.27 - 0.364 * q / (0.94 * r) + 0.034, np.sin(a) * q), 1)))
            N = np.vstack(([UP], np.stack((np.cos(a), 0 * a + 1.6, np.sin(a)), 1)))
            out.append(np.array([(0, 1 + (j + 1) % n, 1 + j) for j in range(n)], np.uint32) + h.n)
            h.add(P, N, b, np.zeros((0, 3), np.uint32))
        return out
    got = {}
    of(NEEDLE, lambda: got.update(card=cards(NEEDLE, 0.0, 0.30, 0.48)))
    of(SNOW, lambda: got.update(lying=cards(SNOW, 0.035, 0.15, 0.50)))
    of(NEEDLE, lambda: got.update(cone=cones(NEEDLE, 0, 0.44, 0.0, 0.94)))
    of(SNOW, lambda: got.update(cap=lids(0.50)))
    ends = [near[0], h.T[close - 1]]
    h.far = [(0.014, np.vstack(ends + got["card"] + got["lying"] + got["cone"])), (0.05, np.vstack([near[0]] + got["cone"] + got["cap"]))]
    P, b = np.vstack(h.P), np.concatenate(h.C)
    slot = np.concatenate([np.full(n, q) for q, n in slots])
    out = np.hypot(P[:, 0], P[:, 2])
    k = np.clip((P[:, 1] + 0.10 - 0.40) / 0.250, 0, 6)
    open_ = np.clip(out / (0.70 - 0.088 * k), 0, 1)
    shade = np.where(slot == SNOW, 0.66 + 0.34 * open_, 0.34 + 0.66 * open_ ** 1.3)
    h.rgb = np.stack(((slot + 0.5) / 16.0, shade, b), 1)
    h.save("snow_pine")


def regrow(name, slot, big, gap, up, seed=5, core=0.10, tone=(0.80, 1.14), wide=1.0):
    """A tree Blender's sculpted, by slot, whose leaves are one smooth lump: takes the lump off and puts leaves on.
    big: how long a leaf is; wide: how broad it is for that; gap: how far apart; up: whether they hug it, pointing up, or
    hang off it."""
    import pack_models as pm
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "sculpts")
    bare = os.path.join(out, name + "_bare.glb")
    if not os.path.exists(bare):
        shutil.copy(os.path.join(out, name + ".glb"), bare)
    m, _ = pm.read_glb(bare)
    P, N, C, T = m["POSITION"].astype(float), m["NORMAL"].astype(float), m["COLOR_0"], m["I"]
    C = C.astype(float) / (255.0 if C.dtype == np.uint8 else 65535.0 if C.dtype == np.uint16 else 1.0)
    kind = np.clip((C[:, 0] * 15.9375).astype(int), 0, 15)
    crown = T[kind[T[:, 0]] == slot]
    rest = T[kind[T[:, 0]] != slot]
    rnd = np.random.default_rng(seed)
    h = Heap()
    h.add(P, N, 0.5, rest)
    # Dark in the middle, so you can't see through it.
    levels = pm.lods(P, N, np.zeros((len(P), 1), np.uint8), crown)
    dull = next((t for e, t in levels if len(t) < 900), crown)
    h.add(P - N * core, N, 0.5, dull)
    a, b, c = P[crown[:, 0]], P[crown[:, 1]], P[crown[:, 2]]
    size = np.linalg.norm(np.cross(b - a, c - a), axis=1)
    pick = rnd.choice(len(crown), 60000, p=size / size.sum())
    u, v = rnd.random(60000), rnd.random(60000)
    flip = u + v > 1
    u[flip], v[flip] = 1 - u[flip], 1 - v[flip]
    spots = a[pick] + (b - a)[pick] * u[:, None] + (c - a)[pick] * v[:, None]
    face = unit(N[crown[pick]].mean(1))
    lo, hi = spots[:, 1].min(), spots[:, 1].max()
    lit = []
    for deep, lot in ((0.0, spread(spots, gap, 9999)), (0.55, spread(spots[::-1], gap * 1.5, 9999))):
        for i in lot:
            i = i if deep == 0.0 else len(spots) - 1 - i
            n = face[i]
            w = np.array([0, up, 0]) + rnd.normal(size=3) * 0.45
            along = unit(w - n * (w @ n))
            n0 = h.n
            blade(h, spots[i] - n * core * deep, n, along, big * rnd.uniform(0.82, 1.20), big * rnd.uniform(0.40, 0.54) * wide, big * rnd.uniform(0.10, 0.40), 1.0 if deep == 0.0 else 0.80, rnd)
            lit += [((spots[i][1] - lo) / (hi - lo), rnd.uniform(0.90, 1.10))] * (h.n - n0)
    # Fewer and bigger, for across the green.
    n1 = len(h.T)
    for i in spread(spots, gap * 2.1, 9999):
        n = face[i]
        w = np.array([0, up, 0]) + rnd.normal(size=3) * 0.40
        n0 = h.n
        leaf(h, spots[i] + n * 0.01, n, unit(w - n * (w @ n)), big * rnd.uniform(1.75, 2.35), big * rnd.uniform(0.95, 1.30), big * rnd.uniform(0.20, 0.55), 0.95, rnd)
        lit += [((spots[i][1] - lo) / (hi - lo), rnd.uniform(0.88, 1.10))] * (h.n - n0)
    plain = h.T[n1:]
    h.T[n1:] = [np.zeros((0, 3), np.uint32)] * len(plain)
    n0 = len(P) * 2
    b_ = np.concatenate(h.C)
    rgb = np.zeros((h.n, 3))
    rgb[:len(P)] = C[:, :3]
    rgb[len(P):n0] = C[:, :3] * (1, 0.62, 0.74)
    lit = np.array(lit)
    rgb[n0:, 0] = (slot + 0.5) / 16.0
    rgb[n0:, 1] = (0.62 + 0.38 * lit[:, 0]) * np.clip(b_[n0:], 0, 1)
    rgb[n0:, 2] = 0.5 * (tone[0] + (tone[1] - tone[0]) * lit[:, 0]) * lit[:, 1]
    h.rgb = np.clip(rgb, 0, 1)
    # A long way off it's the lump it always was, with a few of them on.
    zero = np.zeros((len(P), 1), np.uint8)
    wood = [t for _, t in pm.lods(P, N, zero, rest)] or [rest]
    ball = [t for _, t in levels] or [crown]
    h.far = [(0.024, np.vstack([wood[0], dull + len(P)] + plain)), (0.075, np.vstack([wood[min(1, len(wood) - 1)], ball[min(1, len(ball) - 1)]] + plain[::3])), (0.26, np.vstack([wood[-1], ball[-1]]))]
    h.save(name)


# ---------------------------------------------------------------- what grows underneath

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
    ways = unit(rnd.normal(size=(5000, 3)))
    ways = ways[ways[:, 1] > -0.42]
    spots, kept = out_to(ways), []
    for i, q in enumerate(spots):
        if all(np.linalg.norm(q - spots[j]) > 0.150 for j in kept):
            kept.append(i)
        if len(kept) >= 62:
            break
    pts = spots[kept]
    _, plain = coat(h, np.random.default_rng(32), out_to, slope, ways, 0.150, 0.150)
    h.far = [(0.014, np.vstack([h.T[0]] + plain)), (0.05, np.vstack([h.T[0]] + plain[::4]))]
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


def lump():
    """A big lump of leaves for the end of a branch: flatter than a treetop, and not so round."""
    rnd = np.random.default_rng(19)
    C, R = [(0, 0.02, 0)], [0.66]
    for i in range(8):
        a = i / 8 * 2 * np.pi + rnd.uniform(-0.25, 0.25)
        d = rnd.uniform(0.62, 0.84)
        C.append((np.cos(a) * d, rnd.uniform(-0.24, 0.20), np.sin(a) * d))
        R.append(rnd.uniform(0.32, 0.45))
    for i in range(3):
        a = i * 2.1 + 0.6
        C.append((np.cos(a) * 0.36, 0.34, np.sin(a) * 0.36))
        R.append(rnd.uniform(0.36, 0.46))
    canopy("tr_leafy", 9, np.array(C), np.array(R), big=0.225, few=0.225, below_=-0.80)


def fronds():
    """The top of a palm, the middle of it at nought."""
    rnd = np.random.default_rng(6)
    h = Heap()
    old = []
    for k in range(13):
        a = k * 2.39996
        up, ln = 0.75 - 0.075 * k, rnd.uniform(2.1, 2.7)
        d, s = np.array([np.sin(a), 0, np.cos(a)]), np.array([np.cos(a), 0, -np.sin(a)])
        rib = lambda t: d * ln * t + UP * (up * ln * 1.1 * t - 1.75 * ln * 0.55 * t * t * (1.0 + 0.03 * k))
        tone_ = rnd.uniform(0.84, 1.0)
        # Its stalk, three-sided.
        n = 12
        P, N = [], []
        for i in range(n):
            t = i / (n - 1)
            w = 0.045 * (1 - 0.85 * t)
            c = rib(t)
            P += [c - s * w, c + UP * w * 0.9, c + s * w]
            N += [unit(UP * 0.3 - s), UP, unit(UP * 0.3 + s)]
        h.add(P, N, 0.72 * tone_, [f for i in range(n - 1) for j in range(2) for f in ((3 * i + j, 3 * i + j + 1, 3 * i + j + 4), (3 * i + j, 3 * i + j + 4, 3 * i + j + 3))])
        m = 21
        for i in range(m):
            t = 0.10 + 0.89 * i / (m - 1)
            c, on = rib(t), unit(rib(min(t + 0.03, 1.0)) - rib(t - 0.03))
            L = 0.66 * np.sin(np.pi * min(t * 0.86 + 0.13, 1.0)) ** 0.75 * rnd.uniform(0.90, 1.08)
            for q in (1, -1):
                g = unit(s * q + on * (0.50 + 0.75 * t) - UP * rnd.uniform(0.14, 0.40))
                mid, tip = c + g * L * 0.50 + UP * 0.02, c + g * L - UP * L * rnd.uniform(0.20, 0.42)
                w = on * 0.052
                nn = unit(UP + s * q * 0.42 + rnd.normal(size=3) * 0.08)
                b = tone_ * rnd.uniform(0.88, 1.06)
                h.add([c - w * 0.6, c + w * 0.6, mid + w, mid - w, tip], [nn] * 5, np.minimum([b * 0.74, b * 0.74, b * 0.98, b * 0.90, b * 1.05], 1.0), [(0, 1, 2), (0, 2, 3), (3, 2, 4)] if q > 0 else [(0, 2, 1), (0, 3, 2), (3, 4, 2)])
        # And for further off, each side of it in one piece.
        for q in (1, -1):
            P, N = [], []
            for i in range(10):
                t = i / 9
                w = 0.52 * np.sin(np.pi * min(t * 0.92 + 0.08, 1.0)) ** 0.7
                c = rib(t)
                P += [c, c + s * q * w * (1.0 if i % 2 else 0.62) - UP * 0.30 * w + d * 0.16 * w]
                N += [unit(UP + s * q * 0.5)] * 2
            T = [f for i in range(9) for f in ((2 * i, 2 * i + 1, 2 * i + 3), (2 * i, 2 * i + 3, 2 * i + 2))]
            old.append(np.array(T, np.uint32) + h.n)
            h.add(P, N, 0.92 * tone_, np.zeros((0, 3), np.uint32))
    h.far = [(0.035, np.vstack(old)), (0.30, np.vstack(old[::2]))]
    h.save("tr_fronds")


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
    h, old = Heap(), []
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
            # Heart shaped, or as near as four corners will go, for further off. Close to, it's got its five points.
            old.append(np.array([(0, 1, 2), (0, 2, 3)], np.uint32) + h.n)
            h.add([m - d * size * 0.30, m + s * size * 0.58 - d * size * 0.12, m + d * size * 0.88, m - s * size * 0.58 - d * size * 0.12], [nn] * 4, [b * 0.72, b, b, b], np.zeros((0, 3), np.uint32))
            for twin in range(3):
                z = size * (0.86, 0.66, 0.58)[twin] * rnd.uniform(0.9, 1.1)
                c = m + (s * rnd.uniform(-0.5, 0.5) + d * rnd.uniform(-0.5, 0.4)) * size * (twin > 0) * 1.5 + nn * rnd.uniform(0.0, 0.03)
                w = rnd.uniform(-0.5, 0.5) * (twin > 0)
                e, g = d * np.cos(w) + s * np.sin(w), s * np.cos(w) - d * np.sin(w)
                f = unit(nn + rnd.normal(size=3) * 0.16)
                shape = [(-0.32, 0.0), (-0.30, 0.34), (0.06, 0.62), (0.16, 0.26), (0.86, 0.0), (0.16, -0.26), (0.06, -0.62), (-0.30, -0.34)]
                pts = [c + f * z * 0.07] + [c + e * z * u + g * z * v - f * z * 0.10 * abs(v) for u, v in shape]
                k = b * rnd.uniform(0.86, 1.08)
                h.add(pts, [f] + [unit(f + g * v * 0.5) for u, v in shape], np.minimum([k * 0.80] + [k * 0.70, k * 0.92, k, k * 0.94, k * 1.05, k * 0.94, k, k * 0.92], 1.0), [(0, 1 + j, 1 + (j + 1) % 8) for j in range(8)])
    h.far = [(0.018, np.vstack(old)), (0.10, np.vstack(old[::2]))]
    h.save("ug_ivy")


if __name__ == "__main__":
    for grow in (fern, bush, broad, reeds, spikes, toadstools, ivy):
        grow()
    lump()
    fronds()
    canopy("canopy_a", 3)
    canopy("canopy_b", 8)
    pine_tier()
    snow_pine()
    regrow("mangrove", 6, 0.215, 0.092, -0.55)
    regrow("tr_cypress", 6, 0.33, 0.118, 1.5, core=0.14, wide=0.62)
    regrow("wind_pine", 6, 0.142, 0.050, 0.9, core=0.05, wide=0.58)
