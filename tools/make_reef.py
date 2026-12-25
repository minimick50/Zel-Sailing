"""What grows on the sea bed, and the fish that go about in crowds. Light and dark goes in the points'
colour, for the game to multiply by whatever colour that one is. For the fish, red says which of its two
colours a point has, and green how bright it is. Writes into sculpts/.

    python3 tools/make_reef.py && python3 tools/pack_models.py rf_fan rf_brain rf_stag rf_table rf_tubes rf_anem rf_grass rf_star rf_pebble rf_shell kelp_a kelp_b rf_fish_a rf_fish_b rf_fish_c rf_fish_d
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
import pack_models  # noqa
import make_leaves  # noqa
from make_leaves import Heap, UP, unit, way


class Reef(Heap):
    """Points carry a colour of their own, which the game multiplies by the colour that one is."""

    def __init__(self):
        super().__init__()
        self.K = []

    def put(self, P, T, rgb, N=None):
        """Triangles anticlockwise from outside. Normals off the shape itself, unless you know better."""
        P, T = np.asarray(P, float), np.asarray(T, int)
        if N is None:
            f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
            N = np.zeros_like(P)
            for c in range(3):
                np.add.at(N, T[:, c], f)
        self.add(P, N, 1.0, T)
        rgb = np.asarray(rgb, float)
        if rgb.ndim == 1 and len(rgb) == len(P):
            rgb = np.repeat(rgb[:, None], 3, 1)
        self.K.append(np.broadcast_to(rgb, (len(P), 3)))

    def save(self, name, far=None):
        self.rgb = np.vstack(self.K)
        if far is not None:
            self.far = far
        else:
            P, N, T = np.vstack(self.P), np.vstack(self.N), np.vstack(self.T)
            self.far = pack_models.lods(P, unit(N), np.zeros((len(P), 1), np.uint8), T.astype(np.uint32))
        super().save(name)


def bendy(pts, n):
    """A smooth line through pts, in n steps."""
    p = np.asarray(pts, float)
    q = np.vstack((2 * p[0] - p[1], p, 2 * p[-1] - p[-2]))
    out = []
    for x in np.linspace(0, len(p) - 1, n):
        i = min(int(x), len(p) - 2)
        t = x - i
        a, b, c, d = q[i], q[i + 1], q[i + 2], q[i + 3]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out)


def frames(p):
    """Along, and two ways across, that don't spin round on the way up."""
    t = unit(np.gradient(p, axis=0))
    s = np.cross(t[0], (0.3, 0.1, 1.0))
    S = []
    for d in t:
        s = unit(s - d * (s @ d))
        S.append(s)
    S = np.array(S)
    return t, S, np.cross(t, S)


def rings(C, S, U, R):
    """R: how far out, ring by ring, all the way round. Points, and the skin between them."""
    n, k = R.shape
    a = np.arange(k) / k * 2 * np.pi
    P = C[:, None] + (S[:, None] * np.cos(a)[None, :, None] + U[:, None] * np.sin(a)[None, :, None]) * R[:, :, None]
    i, j = np.meshgrid(np.arange(n - 1), np.arange(k), indexing="ij")
    a_, b_ = i * k + j, i * k + (j + 1) % k
    T = np.concatenate((np.stack((a_, b_, b_ + k), -1).reshape(-1, 3), np.stack((a_, b_ + k, a_ + k), -1).reshape(-1, 3)))
    return P.reshape(-1, 3), T


def pipe(h, pts, radii, k, rgb, round_=True, squash=1.0):
    """A bendy pipe with a round end. rgb: a colour for each step along."""
    p, r = np.asarray(pts, float), np.asarray(radii, float)
    c = np.asarray(rgb, float)
    c = np.repeat(c[:, None], 3, 1) if c.ndim == 1 else c
    t, S, U = frames(p)
    if round_:
        p = np.vstack((p, p[-1] + t[-1] * r[-1] * 0.55))
        S, U, r, c = np.vstack((S, S[-1])), np.vstack((U, U[-1])), np.append(r, r[-1] * 0.74), np.vstack((c, c[-1]))
    P, T = rings(p, S, U * squash, np.repeat(r[:, None], k, 1))
    P = np.vstack((P, p[-1] + t[-1] * r[-1] * (0.45 if round_ else 0.0)))
    m = (len(p) - 1) * k
    T = np.vstack((T, [(m + j, m + (j + 1) % k, len(P) - 1) for j in range(k)]))
    h.put(P, T, np.vstack((np.repeat(c, k, 0), c[-1])))


def ribbon(h, pts, half, rgb, face=(0, 0, 1)):
    """What a pipe comes to from across the reef."""
    p = np.asarray(pts, float)
    s = unit(np.cross(unit(np.gradient(p, axis=0)), face)) * np.asarray(half, float)[:, None]
    P = np.stack((p - s, p + s), 1).reshape(-1, 3)
    T = [f for i in range(len(p) - 1) for f in ((2 * i, 2 * i + 1, 2 * i + 3), (2 * i, 2 * i + 3, 2 * i + 2))]
    h.put(P, T, np.repeat(np.asarray(rgb, float), 2, 0), np.tile(face, (len(P), 1)))


def fan():
    """A sea fan: grown a twig at a time towards wherever there's room, then netted together. About a yard across."""
    rnd = np.random.default_rng(12)
    room = []
    while len(room) < 1500:
        a, r = rnd.uniform(-1.30, 1.30), np.sqrt(rnd.uniform(0.03, 1.0))
        q = (np.sin(a) * r * 0.90, 0.10 + np.cos(a) * r)
        if r < 0.93 + 0.07 * np.cos(a * 5.0 + 1) and (not room or np.linalg.norm(np.array(room) - q, axis=1).min() > 0.021):
            room.append(q)
    room = np.array(room)
    at, up, way_ = [np.array((0.0, -0.05)), np.array((0.0, 0.03)), np.array((0.01, 0.09))], [-1, 0, 1], [np.array((0.0, 1.0))] * 3
    step = 0.030
    for _ in range(140):
        if not len(room):
            break
        A = np.array(at)
        d = np.linalg.norm(room[:, None] - A[None], axis=2)
        near = d.argmin(1)
        pull = {}
        for i, n in enumerate(near):
            if d[i, n] < 0.16:
                pull.setdefault(n, []).append(unit(room[i] - A[n]))
        for n, v in pull.items():
            w = unit(np.sum(v, 0) + way_[n] * 0.7 + rnd.normal(size=2) * 0.05)
            q = A[n] + w * step
            if np.linalg.norm(np.array(at) - q, axis=1).min() > step * 0.55:
                at.append(q)
                up.append(n)
                way_.append(w)
        d = np.linalg.norm(room[:, None] - np.array(at)[None], axis=2).min(1)
        room = room[d > 0.034]
    A = np.array(at)
    kids = [[] for _ in at]
    for i, u in enumerate(up):
        if u >= 0:
            kids[u].append(i)
    load = np.ones(len(A))
    for i in range(len(A) - 1, 0, -1):
        load[up[i]] += load[i]
    rad = np.minimum(0.0050 * load ** 0.30, 0.036)
    far_out = np.linalg.norm(A - (0, 0.1), axis=1)
    flat = lambda q: np.stack((q[:, 0], q[:, 1], 0.11 * np.sin(q[:, 0] * 2.6) + 0.035 * np.sin(q[:, 1] * 5 + q[:, 0] * 3)), 1)
    X = flat(A)
    tone = np.stack((0.62 + 0.38 * np.clip(far_out, 0, 1), 0.52 + 0.48 * np.clip(far_out, 0, 1), 0.66 + 0.34 * np.clip(far_out, 0, 1)), 1)
    chains, todo = [], [(0, None)]
    while todo:
        n, was = todo.pop()
        c = [n] if was is None else [was, n]
        while kids[c[-1]]:
            k = sorted(kids[c[-1]], key=lambda i: -load[i])
            todo += [(i, c[-1]) for i in k[1:]]
            c.append(k[0])
        chains.append(c)
    h = Reef()
    for c in chains:
        r = rad[c].copy()
        if len(c) > 1 and c[0] != 0:
            r[0] = min(r[0], r[1] * 1.25)
        # Twigs don't have corners.
        Y = X[c].copy()
        Y[1:-1] = Y[1:-1] * 0.5 + (Y[:-2] + Y[2:]) * 0.25
        pipe(h, Y, r, 3 if load[c[1]] < 6 else 4 if load[c[1]] < 40 else 6, tone[c], load[c[1]] >= 6)
    # And the net: across from twig to twig wherever they come close.
    join = set()
    D = np.linalg.norm(A[:, None] - A[None], axis=2)
    for i in range(len(A)):
        for j in np.argsort(D[i])[1:9]:
            j = int(j)
            if 0.034 < D[i, j] < 0.060 and up[i] != j and up[j] != i and up[i] != up[j] and (up[i] < 0 or up[up[i]] != j) and (up[j] < 0 or up[up[j]] != i) and rnd.random() < 0.40:
                join.add((min(i, j), max(i, j)))
    for i, j in join:
        pipe(h, [X[i], (X[i] + X[j]) / 2 + (0, 0, 0.004), X[j]], [0.0040] * 3, 3, [tone[i] * 0.9] * 3, False)
    n0 = len(h.T)
    cuts = []
    for wide, least, skip in ((1.5, 1, 2), (2.4, 2, 3), (4.0, 5, 5)):
        a = len(h.T)
        for c in chains:
            c = [q for q in c if load[q] >= least]
            if len(c) > 2:
                c = c[:-1:skip] + [c[-1]]
                if len(c) > 1:
                    ribbon(h, X[c], np.maximum(rad[c] * wide, 0.0062 * wide), tone[c] * 0.97)
        cuts.append(np.vstack(h.T[a:]))
    h.T[n0:] = [np.zeros((0, 3), np.uint32)] * (len(h.T) - n0)
    h.save("rf_fan", list(zip((0.012, 0.030, 0.075), cuts)))


def sphere(n):
    g = (1 + 5 ** 0.5) / 2
    V = [unit(np.array(v, float)) for v in [(-1, g, 0), (1, g, 0), (-1, -g, 0), (1, -g, 0), (0, -1, g), (0, 1, g), (0, -1, -g), (0, 1, -g), (g, 0, -1), (g, 0, 1), (-g, 0, -1), (-g, 0, 1)]]
    T = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]
    for _ in range(n):
        seen, Q = {}, []

        def half(a, b):
            k = (min(a, b), max(a, b))
            if k not in seen:
                seen[k] = len(V)
                V.append(unit((V[a] + V[b]) / 2))
            return seen[k]
        for a, b, c in T:
            x, y, z = half(a, b), half(b, c), half(c, a)
            Q += [(a, x, z), (b, y, x), (c, z, y), (x, y, z)]
        T = Q
    return np.array(V), T


def brain():
    """The winding's grown, not drawn: each bit wants to be like what's next to it, and not like what's a bit further on."""
    V, T = sphere(4)
    T = np.array(T)
    rnd = np.random.default_rng(6)
    d = np.arccos(np.clip(V @ V.T, -1, 1))
    near, wide = np.exp(-(d / 0.105) ** 2), np.exp(-(d / 0.185) ** 2)
    near, wide = near / near.sum(1, keepdims=True), wide / wide.sum(1, keepdims=True)
    u = rnd.normal(size=len(V))
    for _ in range(60):
        u = np.tanh(5.0 * (near @ u - wide @ u) + 0.35 * u)
    u = u / np.abs(u).max()
    soft = np.exp(-(d / 0.055) ** 2)
    u = (soft / soft.sum(1, keepdims=True)) @ u
    u = np.clip(u / np.quantile(np.abs(u), 0.8), -1, 1)
    r = 1 + 0.07 * np.sin(V[:, 0] * 3 + 1) + 0.05 * np.sin(V[:, 2] * 4 + V[:, 1] * 2) + 0.038 * u
    P = V * r[:, None] * np.array([0.5, 0.40, 0.5]) + UP * 0.22
    keep = T[P[T, 1].max(1) > -0.06]
    lit = 0.5 + 0.5 * u
    foot = 0.72 + 0.28 * np.clip((P[:, 1] + 0.05) / 0.35, 0, 1)
    h = Reef()
    h.put(P, keep, np.stack((0.46 + 0.54 * lit, 0.44 + 0.56 * lit, 0.58 + 0.42 * lit), 1) * foot[:, None])
    h.save("rf_brain")


def stag():
    """Antlers. Paler at the ends, where it's growing."""
    rnd = np.random.default_rng(9)
    h = Reef()

    def limb(at, d, L, r, left):
        e = at + d * L * 0.55 + rnd.normal(size=3) * 0.02
        f = e + unit(d + UP * 0.30 + rnd.normal(size=3) * 0.14) * L * 0.5
        m = 6 if left else 5
        t = np.linspace(0, 1, m)
        a, b = {2: (0.56, 0.72), 1: (0.70, 0.86), 0: (0.84, 1.0)}[left]
        lit = a + (b - a) * t
        pipe(h, bendy([at, e, f], m), r * (1 - (0.30 if left else 0.45) * t) * (1 + 0.06 * np.sin(t * 9 + r * 400)), 7 if left else 6, np.stack((lit, lit * (0.92 + 0.08 * t), 0.92 * lit + 0.08), 1))
        if left:
            for q in range(3):
                s = unit(np.cross(d, rnd.normal(size=3)))
                limb([f, e, at + (e - at) * 0.7][q], unit(d * 0.75 + s * 0.75 + UP * 0.32), L * rnd.uniform(0.50, 0.72), r * 0.66, left - 1)
    for i in range(7):
        a = i * 2.399
        limb(way(a) * 0.05 - UP * 0.03, unit(way(a) * 0.75 + UP * rnd.uniform(0.6, 1.1)), rnd.uniform(0.34, 0.46), 0.050, 1 if i > 2 else 2 if i == 0 else 1)
    h.save("rf_stag")


def table():
    """A plate on a stalk, its edge gone wavy, and its top all little fingers."""
    rnd = np.random.default_rng(41)
    h = Reef()

    def plate(mid, big, seed, tufts):
        k = 40
        a = np.arange(k) / k * 2 * np.pi
        wob = lambda q: 1 + 0.09 * np.sin(q * 3 + seed) + 0.05 * np.sin(q * 7 + seed * 2)
        lift = lambda r, q: 0.09 * r * r + 0.030 * np.sin(q * 5 + seed) * r * r
        P, C = [], []
        for r, y, c in ((0.02, 0.0, 0.70), (0.35, 0.0, 0.76), (0.70, 0.0, 0.84), (0.94, 0.0, 0.94), (1.0, -0.018, 1.0), (0.97, -0.045, 0.74), (0.60, -0.075, 0.48), (0.16, -0.15, 0.42)):
            P.append(np.stack((np.cos(a) * r * wob(a) * big, y + lift(r, a), -np.sin(a) * r * wob(a) * big), 1) + mid)
            C.append(np.full(k, c))
        P, C = np.vstack(P), np.concatenate(C)
        n = 8
        T = [f for i in range(n - 1) for j in range(k) for f in ((i * k + j, i * k + k + j, i * k + k + (j + 1) % k), (i * k + j, i * k + k + (j + 1) % k, i * k + (j + 1) % k))]
        h.put(P, T, np.stack((C, C * 0.96, 0.9 * C + 0.1), 1))
        for i in range(tufts):
            r, q = np.sqrt((i + 0.6) / tufts) * 0.95, i * 2.399 + rnd.uniform(-0.2, 0.2)
            o = mid + np.array((np.cos(q) * r * wob(q) * big, lift(r, q) - 0.01, -np.sin(q) * r * wob(q) * big))
            d = unit(UP + np.array((np.cos(q), 0, -np.sin(q))) * (0.15 + 0.9 * r ** 3) + rnd.normal(size=3) * 0.12)
            L = rnd.uniform(0.045, 0.085) * (1.1 - 0.3 * r)
            pipe(h, [o, o + d * L * 0.6, o + d * L], [0.021, 0.017, 0.011], 5, [0.72, 0.90, 1.0])
    plate(np.array((0.0, 0.40, 0.0)), 0.70, 1.0, 130)
    plate(np.array((0.17, 0.60, -0.12)), 0.36, 4.0, 46)
    pipe(h, bendy([(0, -0.06, 0), (0.03, 0.14, 0.01), (0.0, 0.33, 0)], 6), [0.17, 0.12, 0.095, 0.09, 0.11, 0.17], 12, np.linspace(0.50, 0.62, 6), False)
    pipe(h, bendy([(0.10, 0.36, -0.05), (0.15, 0.48, -0.10), (0.17, 0.56, -0.12)], 4), [0.08, 0.06, 0.055, 0.09], 9, [0.66] * 4, False)
    h.save("rf_table")


def tubes():
    """Chimneys, ribbed, with a rolled lip and a proper hole down the middle."""
    rnd = np.random.default_rng(2)
    h = Reef()
    k = 20
    for i in range(8):
        a, r = i * 2.399, 0.045 + 0.050 * i
        o, H, w = way(a) * r - UP * 0.04, (0.98, 0.74, 0.58, 0.84, 0.44, 0.62, 0.30, 0.22)[i], rnd.uniform(0.080, 0.112) * (0.75 if i > 5 else 1.0)
        lean = way(a) * 0.20 * H
        line = bendy([o, o + lean * 0.25 + UP * H * 0.5, o + lean + UP * H], 9)
        t, S, U = frames(line)
        z = np.linspace(0, 1, 9)
        wall = w * (0.74 + 0.40 * z ** 1.5 + 0.055 * np.sin(z * 11 + i * 2))
        q = np.arange(k) / k * 2 * np.pi
        rib = 1 + 0.055 * np.cos(q * 10)[None, :] * np.clip(1.15 - z, 0.15, 1)[:, None]
        top, T_ = line[-1], t[-1]
        # Up the outside, over the lip, and down the inside.
        C = np.vstack((line, top + T_ * w * 0.13, top + T_ * w * 0.15, top + T_ * w * 0.03, top - T_ * H * 0.12, top - T_ * H * 0.34))
        R = np.vstack((wall[:, None] * rib, [[wall[-1] * m] * k for m in (1.03, 0.90, 0.76, 0.66, 0.52)]))
        S, U = np.vstack((S, [S[-1]] * 5)), np.vstack((U, [U[-1]] * 5))
        P, T = rings(C, S, U, R)
        P = np.vstack((P, C[-1]))
        m = (len(C) - 1) * k
        T = np.vstack((T, [(m + j, m + (j + 1) % k, len(P) - 1) for j in range(k)]))
        lit = np.concatenate((0.52 + 0.44 * z, [1.0, 1.0, 0.74, 0.34, 0.16]))[:, None] * np.vstack([1 - 0.14 * (0.5 - 0.5 * np.cos(q * 10))] * 9 + [np.ones(k)] * 5)
        lit = np.append(lit.ravel(), 0.12)
        h.put(P, T, np.stack((lit, lit * (0.86 + 0.14 * lit), 0.84 * lit + 0.16 * np.minimum(lit * 1.5, 1.0)), 1))
    h.save("rf_tubes")


def anemone():
    """A stout foot and a great deal of hair, each one with a bobble on."""
    rnd = np.random.default_rng(17)
    h = Reef()
    pipe(h, [(0, -0.05, 0), (0, 0.03, 0), (0, 0.10, 0), (0, 0.16, 0), (0, 0.20, 0)], [0.27, 0.215, 0.20, 0.235, 0.27], 18, [0.44, 0.50, 0.58, 0.66, 0.60], False)
    for i in range(78):
        r, a = 0.265 * np.sqrt((i + 0.5) / 78), i * 2.399
        o = way(a) * r + UP * 0.18
        d = unit(way(a) * (0.20 + r * 3.8) + UP * 0.95 + rnd.normal(size=3) * 0.16)
        L = rnd.uniform(0.20, 0.33)
        side = np.cross(d, UP) * rnd.uniform(-0.25, 0.25)
        p = bendy([o, o + (d + side) * L * 0.5, o + (d + side) * L * 0.8 + UP * L * 0.18], 5)
        pipe(h, p, [0.021, 0.018, 0.015, 0.017, 0.024], 5, [(0.58, 0.54, 0.66), (0.70, 0.68, 0.76), (0.82, 0.80, 0.86), (0.92, 0.92, 0.94), (1.0, 1.0, 1.0)])
    h.save("rf_anem")


def grass():
    rnd = np.random.default_rng(19)
    h = Reef()
    for i in range(22):
        a = i * 2.399
        o, d = way(a) * 0.19 * np.sqrt(rnd.random()), way(a + rnd.uniform(-1, 1))
        H, turn = rnd.uniform(0.32, 0.78), rnd.uniform(-0.9, 0.9)
        P, B = [], []
        for k in range(6):
            q = k / 5
            z = np.arctan2(d[2], d[0]) + np.pi / 2 + turn * q
            m = o + d * 0.20 * q * q * (0.4 + H) + UP * H * (q - 0.10 * q * q) - UP * 0.03
            w = 0.026 * (0.62 + 0.9 * q * (1 - q)) * (1 - q ** 4)
            P += [m - way(z) * w, m + way(z) * w]
            B += [0.42 + 0.58 * q] * 2
        h.put(P, [f for k in range(5) for f in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))], np.stack((B, np.minimum(np.array(B) * 1.04, 1), np.array(B) * 0.9), 1), [unit(d * 0.4 + UP * 0.7)] * 12)
    h.save("rf_grass")


def star():
    """Five arms, and a row of beads down each."""
    h = Reef()
    across = np.array((0.0, 0.09, 0.19, 0.31, 0.48, 0.72))
    c = np.tile(np.concatenate((across, [1.0], -across[:0:-1])), 5)
    k, m = len(c), 8
    a = (np.repeat(np.arange(5), k // 5) + np.where(np.tile(np.arange(k // 5), 5) > 5, 1, 0) * (c < 1.0) + np.where(c == 1.0, 0.5, c * 0.5)) / 5 * 2 * np.pi
    c = np.abs(c)          # nought down the middle of an arm
    edge = (0.42 ** -4.0 + (np.sin(c * np.pi / 5) / 0.075) ** 4.0) ** -0.25
    P, C = [], []
    for i in range(m):
        q = i / (m - 1)
        r = edge * q
        up = 0.100 * (1 - 0.45 * np.clip(r / 0.42, 0, 1)) * np.sqrt(np.clip(1 - q ** 2.4, 0, 1)) + 0.010 * np.cos(r * 95) * np.exp(-(c / 0.12) ** 2) * (q < 0.95)
        P.append(np.stack((np.cos(a) * r, up + 0.004, -np.sin(a) * r), 1))
        C.append(0.72 + 0.28 * np.exp(-(c / 0.14) ** 2) * (0.70 + 0.30 * np.cos(r * 95)))
    T = [f for i in range(m - 1) for j in range(k) for f in ((i * k + j, i * k + k + j, i * k + k + (j + 1) % k), (i * k + j, i * k + k + (j + 1) % k, i * k + (j + 1) % k))]
    C = np.concatenate(C)
    h.put(np.vstack(P), T, np.stack((C, C * 0.95, C * 0.92), 1))
    h.save("rf_star")


def bits():
    """What's lying about: a pebble, and half of something's house."""
    V, T = sphere(2)
    h = Reef()
    lump = 1 + 0.10 * np.sin(V[:, 0] * 3.1 + 1) + 0.08 * np.sin(V[:, 2] * 4.3 + V[:, 1] * 2)
    h.put(V * lump[:, None] * np.array([0.5, 0.27, 0.42]) + UP * 0.10, T, 0.72 + 0.28 * np.clip(V[:, 1] + 0.2, 0, 1) + 0.05 * np.sin(V[:, 0] * 14 + V[:, 1] * 9))
    h.save("rf_pebble")
    h = Reef()
    k, m = 23, 7
    P, C = [], []
    for i in range(m):
        q = i / (m - 1)
        for j in range(k):
            t = j / (k - 1) - 0.5
            a = t * 2.5
            rib = np.cos(j * np.pi)
            r = (0.04 + 0.80 * q) * (1.0 + 0.035 * rib * q) * (1 - 0.10 * (2 * t) ** 4)
            P.append((np.sin(a) * r * 0.70, 0.02 + 0.25 * np.sin(np.clip(1 - q, 0, 1) ** 0.8 * np.pi * 0.72 + 0.10) * (1 - 0.45 * (2 * t) ** 2) * (0.25 + 0.75 * min(q * 3, 1)) + 0.016 * rib * q, 0.36 - np.cos(a) * r))
            C.append((0.80 + 0.12 * rib) * (0.90 + 0.10 * np.cos(q * 17)))
    T = [f for i in range(m - 1) for j in range(k - 1) for f in ((i * k + j, i * k + j + 1, i * k + k + j + 1), (i * k + j, i * k + k + j + 1, i * k + k + j))]
    C = np.array(C) / 0.92
    h.put(P, T, np.stack((np.minimum(C, 1), np.minimum(C, 1) * 0.96, np.minimum(C, 1) * 0.95), 1))
    # The hinge's got ears.
    h.put([(-0.16, 0.05, 0.40), (0.16, 0.05, 0.40), (0.13, 0.07, 0.24), (-0.13, 0.07, 0.24)], [(0, 1, 2), (0, 2, 3)], [0.86] * 4)
    h.save("rf_shell")


def kelp(name, seed, n, high):
    """Long straps with ruffled edges, each on a float of its own, going whichever way the water is. Painted by slot, not by point."""
    g = np.random.default_rng(seed)
    STALK, LEAF, POD = 2, 6, 13
    paint = lambda slot, shade, bright: np.stack((np.full(np.shape(bright), (slot + 0.5) / 16), np.broadcast_to(shade, np.shape(bright)), np.asarray(bright) * 0.5), 1)
    h = Reef()
    lines, straps = [], []
    for k in range(n):
        a, r = k * 2.4 + g.random(), 0.10 + 0.22 * g.random()
        H, ph = high * (0.70 + 0.30 * g.random()), g.random() * 6
        t = np.linspace(0, 1, 26)
        line = np.stack((np.cos(a) * r + 0.16 * np.sin(t * 4.2 + ph), t * H - 0.03, np.sin(a) * r + 0.13 * np.cos(t * 3.6 + ph)), 1)
        lines.append((line, np.interp(t, (0, 0.7, 1), (0.027, 0.018, 0.005))))
        z = 0.13
        i = 0
        while z < 0.985:
            q = line[0] + 0
            q = np.array([np.interp(z, t, line[:, c]) for c in range(3)])
            b = i * 2.39 + ph + g.uniform(-0.3, 0.3)
            straps.append((q, b, (0.92 - 0.34 * z) * g.uniform(0.80, 1.15), g.uniform(0.062, 0.084) * (1.12 - 0.35 * z), g.random() * 6, z))
            z += 0.062 * g.uniform(0.8, 1.2) * (1.0 - 0.40 * z)
            i += 1

    def strap(one, m, ruffle, fat):
        q, b, L, w, ph, z = one
        t = np.linspace(0, 1, m)
        d, s = np.array((np.cos(b), 0, np.sin(b))), np.array((-np.sin(b), 0.0, np.cos(b)))
        o = q + d * 0.07 + UP * 0.03
        # Up off the float, over, and a bit of a trail.
        mid = o + d * (L * (0.80 * t - 0.10 * t * t))[:, None] + UP * (L * (0.80 * t - 0.72 * t * t + 0.05 * np.sin(t * 7 + ph)))[:, None] + s * (L * 0.10 * np.sin(t * 5 + ph))[:, None]
        along = unit(np.gradient(mid, axis=0))
        nrm = unit(np.cross(s, along))
        nrm = nrm * np.sign(nrm[:, 1:2] + 1e-9)
        half = w * fat * np.clip(np.sin(np.clip(t * 1.10 + 0.10, 0, 1) ** 0.75 * np.pi), 0.0, 1) ** 0.62
        half[-1] = 0.002
        edge = lambda sgn: mid + s * (sgn * half)[:, None] + nrm * (ruffle * (half * 0.42 * np.sin(t * 13 + ph + sgn * 1.3) - half * 0.20))[:, None]
        P = np.stack((edge(-1), mid, edge(1)), 1).reshape(-1, 3)
        T = np.array([f for i in range(m - 1) for c in (0, 1) for f in ((3 * i + c, 3 * i + c + 1, 3 * i + c + 4), (3 * i + c, 3 * i + c + 4, 3 * i + c + 3))])
        f = np.cross(P[T[0][1]] - P[T[0][0]], P[T[0][2]] - P[T[0][0]])
        if f @ nrm[0] < 0:
            T = T[:, ::-1]
        lit = (0.78 + 0.36 * z) * np.stack((0.98 + 0.12 * t, 0.80 + 0.12 * t, 0.98 + 0.12 * t), 1).ravel()
        for flip in (False, True):
            h.put(P, T[:, ::-1] if flip else T, paint(LEAF, 0.72 + 0.28 * z, lit * (0.84 if flip else 1.0)))

    def stalk(line, r, k):
        z = np.linspace(0, 1, len(line))
        pipe(h, line, r, k, paint(STALK, 0.70 + 0.30 * z, 0.74 + 0.40 * z), False)

    for line, r in lines:
        stalk(line, r, 7)
    for one in straps:
        strap(one, 17, 1.0, 1.0)
        q, b, z = one[0], one[1], one[5]
        d = np.array((np.cos(b), 0.45, np.sin(b)))
        pipe(h, [q, q + d * 0.024, q + d * 0.046, q + d * 0.070, q + d * 0.094], [0.007, 0.018, 0.026, 0.021, 0.008], 6, paint(POD, 0.72 + 0.28 * z, np.full(5, 0.98)), False)
    n0 = len(h.T)
    cuts = []
    for k, step, m, fat, skip in ((4, 2, 5, 1.10, 1), (3, 4, 3, 1.35, 1), (3, 8, 3, 2.1, 2)):
        a = len(h.T)
        for line, r in lines:
            keep = list(range(0, len(line) - 1, step)) + [len(line) - 1]
            stalk(line[keep], r[keep] * (0.6 + 0.4 * fat), k)
        for one in straps[::skip]:
            strap(one, m, 0.4, fat)
        cuts.append(np.vstack(h.T[a:]))
    h.T[n0:] = [np.zeros((0, 3), np.uint32)] * (len(h.T) - n0)
    h.save(name, list(zip((0.012, 0.030, 0.085), cuts)))


def kelps():
    kelp("kelp_a", 4, 3, 3.1)
    kelp("kelp_b", 9, 2, 2.0)


# ---------------------------------------------------------------- fish. Nose at -z, about a foot long.

class Fish(Heap):
    """Two colours: `two` says how much of the second."""

    def __init__(self):
        super().__init__()
        self.W = []

    def put(self, P, N, two, lit, T):
        self.add(P, N, lit, T)
        self.W.append(np.broadcast_to(np.asarray(two, float), (len(P),)))

    def save(self, name):
        two = np.concatenate(self.W)
        lit = np.concatenate(self.C)
        self.rgb = np.stack((two, lit, np.zeros(len(lit))), 1)
        super().save(name)


def fish(name, side, wide, two, fins, tail, L=0.34):
    """side: how tall above and below at each step from nose to tail; two(t, y) paints it."""
    f = Fish()
    n, k = 14, 12
    line = bendy(np.column_stack((side, wide)), n)
    P, W, B = [], [], []
    a = np.arange(k) / k * 2 * np.pi
    for i in range(n):
        t = i / (n - 1)
        up, dn, w = np.maximum(line[i], 0.003)
        y = np.sin(a) * np.where(np.sin(a) > 0, up, dn)
        P.append(np.stack((np.cos(a) * w * (1 - 0.18 * np.sin(a) ** 2), y, np.full(k, (t - 0.5) * L)), 1))
        W += [two(t, q) for q in np.sin(a)]
        # Darker on top, pale underneath, and a mark where the gill shuts.
        B.append(0.84 - 0.14 * np.sin(a) + 0.02 - (0.16 if abs(t - 0.27) < 0.03 else 0.0) * (np.abs(np.sin(a)) < 0.75))
    P = np.vstack((np.vstack(P), [(0, line[0][0] * 0.1, -0.53 * L)]))
    T = [q for i in range(n - 1) for j in range(k) for q in ((i * k + j, i * k + (j + 1) % k, i * k + k + (j + 1) % k), (i * k + j, i * k + k + (j + 1) % k, i * k + k + j))] + [(n * k, (j + 1) % k, j) for j in range(k)]
    T = np.array(T)
    fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    N = np.zeros_like(P)
    for c in range(3):
        np.add.at(N, T[:, c], fn)
    f.put(P, N, W + [W[0]], np.append(np.concatenate(B), 0.9), T)
    for pts, w in list(fins) + [(tail, None)]:
        # Rays: from the root out to the edge, one light and one dark.
        q = np.array([(0, y, z * L) for z, y in pts], float)
        rim = np.vstack([q[i] + (q[i + 1] - q[i]) * u for i in range(1, len(q) - 1) for u in (0, 0.25, 0.5, 0.75)] + [q[-1]])
        rim = rim + np.where(np.arange(len(rim)) % 2 == 0, 0.012, -0.012)[:, None] * (rim - q[0])
        mid = q[0] + (rim - q[0]) * 0.55
        m = len(rim)
        pts3 = np.vstack((q[:1], mid, rim))
        lit = np.concatenate(([0.74], 0.86 - 0.08 * (np.arange(m) % 2), 1.0 - 0.20 * (np.arange(m) % 2)))
        tri = [(0, 1 + i, 2 + i) for i in range(m - 1)] + [x for i in range(m - 1) for x in ((1 + i, 1 + m + i, 2 + m + i), (1 + i, 2 + m + i, 2 + i))]
        for s in (1, -1):
            f.put(pts3 + np.array((0.0015 * s, 0, 0)), [(s, 0.2, 0)] * len(pts3), 1.0 if w is None else w, lit, tri if s > 0 else [(a_, c_, b_) for a_, b_, c_ in tri])
    ring = np.arange(8) / 8 * 2 * np.pi
    for s in (1, -1):
        # An eye that's round: white, and black, and looking at you.
        up, dn, w = bendy(np.column_stack((side, wide)), 101)[16]
        e = np.array((s * w * 0.90, up * 0.30, (0.16 - 0.5) * L))
        for size, out, two_, lit in ((0.0165, 0.0035, 0.0, 1.35), (0.0095, 0.0062, 0.0, 0.05)):
            o = np.stack((np.zeros(8), np.sin(ring), np.cos(ring)), 1) * size
            f.put(np.vstack(([e + (s * (out + size * 0.25), 0, 0)], e + o + (s * out * 0.55, 0, 0))), [(s, 0.25, 0)] + [(s, np.sin(q), np.cos(q)) for q in ring], two_, min(lit, 1.0), [(0, 1 + i, 1 + (i + 1) % 8) if s < 0 else (0, 1 + (i + 1) % 8, 1 + i) for i in range(8)])
        up, dn, w = bendy(np.column_stack((side, wide)), 101)[38]
        c = np.array((s * w * 0.95, -0.010, -0.12 * L))
        P_ = np.array([c, c + (s * 0.040, 0.016, 0.040), c + (s * 0.052, 0.002, 0.060), c + (s * 0.044, -0.018, 0.066), c + (s * 0.022, -0.030, 0.052)])
        for tri in ([(0, 1, 2), (0, 2, 3), (0, 3, 4)], [(0, 2, 1), (0, 3, 2), (0, 4, 3)]):
            f.put(P_, [(s * 0.3, 1, 0)] * 5, 1.0, [0.78, 1.0, 0.84, 1.0, 0.86], tri)
    P, N, T = np.vstack(f.P), np.vstack(f.N), np.vstack(f.T)
    f.far = pack_models.lods(P, unit(N), np.zeros((len(P), 1), np.uint8), T.astype(np.uint32))
    f.save(name)


def fishes():
    # A round flat one with a stripe through its eye.
    fish("rf_fish_a", [(0.012, 0.012), (0.072, 0.060), (0.112, 0.100), (0.104, 0.096), (0.060, 0.056), (0.020, 0.020)], [0.008, 0.026, 0.034, 0.030, 0.018, 0.006],
         lambda t, y: 1.0 if 0.15 < t < 0.25 or t > 0.75 else 0.0, [([(-0.20, 0.09), (0.02, 0.165), (0.34, 0.10), (0.36, 0.05)], 1.0), ([(-0.10, -0.085), (0.34, -0.05), (0.32, -0.10), (0.05, -0.150)], 1.0)], [(0.47, 0.0), (0.68, 0.085), (0.63, 0.0), (0.68, -0.085)])
    # A tall one, all fins.
    fish("rf_fish_b", [(0.012, 0.012), (0.080, 0.070), (0.128, 0.122), (0.112, 0.110), (0.050, 0.050), (0.018, 0.018)], [0.007, 0.022, 0.027, 0.023, 0.014, 0.005],
         lambda t, y: 1.0 if 0.35 < t < 0.45 or 0.75 < t < 0.85 or t < 0.05 else 0.0, [([(-0.12, 0.11), (0.42, 0.30), (0.34, 0.20), (0.34, 0.045)], 1.0), ([(-0.12, -0.105), (0.34, -0.045), (0.34, -0.19), (0.42, -0.28)], 1.0)], [(0.47, 0.0), (0.66, 0.062), (0.62, 0.0), (0.66, -0.062)], 0.32)
    # A thin quick silver one.
    fish("rf_fish_c", [(0.008, 0.008), (0.030, 0.030), (0.040, 0.044), (0.036, 0.040), (0.020, 0.022), (0.009, 0.009)], [0.006, 0.020, 0.026, 0.024, 0.013, 0.004],
         lambda t, y: 1.0 if y > 0.35 else 0.0, [([(0.0, 0.035), (0.10, 0.072), (0.18, 0.032)], 1.0), ([(0.12, -0.036), (0.24, -0.030), (0.22, -0.058)], 0.0)], [(0.47, 0.0), (0.68, 0.062), (0.58, 0.0), (0.68, -0.062)], 0.36)
    # A stout one with bands round it. Lives in something that stings.
    fish("rf_fish_d", [(0.018, 0.016), (0.058, 0.052), (0.078, 0.072), (0.074, 0.070), (0.046, 0.044), (0.024, 0.024)], [0.014, 0.036, 0.044, 0.040, 0.026, 0.010],
         lambda t, y: 1.0 if 0.18 < t < 0.24 or 0.55 < t < 0.65 or 0.95 < t else 0.0, [([(-0.14, 0.070), (0.02, 0.112), (0.12, 0.085), (0.24, 0.10), (0.32, 0.045)], 0.0), ([(0.06, -0.065), (0.32, -0.042), (0.24, -0.090)], 0.0)], [(0.45, 0.0), (0.60, 0.060), (0.66, 0.0), (0.60, -0.060)], 0.26)


if __name__ == "__main__":
    for grow in (fan, brain, stag, table, tubes, anemone, grass, star, bits, kelps, fishes):
        grow()
