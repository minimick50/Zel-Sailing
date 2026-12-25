"""The stones round the Coilwater: slate, stood on end, and worn smooth in a spiral where something's been going round and
round them. One still has its old skin on. And what's left of a mast when
the rest of it's gone over the side. In metres, with the sea at nought. Writes into sculpts/.

    python3 tools/make_fangs.py && python3 tools/pack_models.py coil_fang_a coil_fang_b coil_fang_c coil_stub mast_stump warn_buoy warn_bell mark_buoy
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_leaves import unit  # noqa
from make_reef import bendy, frames  # noqa
from make_shrooms import TAU, Sculpt, grid, lump, sm  # noqa

ROCK, WEED, SKIN, SHELL = 0, 3, 5, 12


TALL = ([-0.3, 0.0, 0.10, 0.45, 0.80, 0.94, 1.0], [1.45, 1.22, 1.0, 0.74, 0.46, 0.26, 0.10])
LOW = ([-1.2, 0.0, 0.45, 0.80, 1.0], [1.60, 1.15, 0.95, 0.72, 0.46])


def fang(name, seed, H, w, bend, pitch, turns, sides=7, skin=False, prof=TALL, coarse=(0.075, 0.30)):
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(seed)
        # Beds of slate, each with its own idea of where the edges are.
        beds, y = [], -2.6
        while y < H:
            deep = g.uniform(0.55, 1.75) * (1.0 if y < H * 0.6 else 0.7)
            beds.append((y, min(y + deep, H), g.uniform(-0.22, 0.22), g.uniform(0.76, 1.14, sides), g.uniform(0.90, 1.10), g.uniform(-0.09, 0.09, 2)))
            y += deep
        k = [84, 28, 12][lod]
        a = np.arange(k) / k * TAU
        ys = []
        for b in beds:
            n = max(int((b[1] - b[0]) / [0.16, 0.60, 1.3][lod]), 1)
            e = 0.025 if lod == 0 else 0.0
            ys += [(q, b) for q in np.linspace(b[0] + e, b[1] - e, n + 1)[: None if lod == 0 else -1]]
        ys.append((H, beds[-1]))
        spine = bendy([(0, -2.6, 0), (bend[0] * 0.10, H * 0.25, bend[1] * 0.10), (bend[0] * 0.42, H * 0.62, bend[1] * 0.42), (bend[0], H, bend[1])], 60)
        P, slot, ao, pale, floor_ = [], [], [], [], []
        way = np.arange(sides) / sides * TAU + g.uniform(-0.16, 0.16, sides)
        phase = g.uniform(0, 1)
        for y, b in ys:
            u = np.clip(y / H, 0, 1)
            fat = w * np.interp(y / H, *prof)
            out = 1.0 / np.maximum(np.cos((a[:, None] - way[None, :] - b[2] + np.pi) % TAU - np.pi), 0.10) * b[3][None, :]
            r = np.minimum(out.min(1), 1.32) * fat * b[4]
            r = r * (1 + 0.030 * lump(a * 2 + y * 1.3, seed + 3, 5)) + 0.05 * lump(a * 5 - y * 2.1, seed + 9, 4) * (lod < 2)
            # Where it's been.
            near = (y / pitch - a / TAU + phase) % 1.0
            d = np.minimum(near, 1 - near) * pitch
            on = sm(0.4, 1.0, y) * sm(turns * pitch + 0.6, turns * pitch - 0.8, y)
            gr = sm(0.52, 0.22, d / (pitch * 0.5)) * on
            lip = np.exp(-((d / (pitch * 0.5) - 0.58) / 0.09) ** 2) * on
            smooth = fat * (0.84 + 0.02 * np.cos(a - 1.0))
            r = r * (1 - gr) + np.minimum(smooth, r) * gr + lip * 0.035 * fat
            c = np.array([np.interp(y, spine[:, 1], spine[:, q]) for q in (0, 2)]) + b[5] * w * 0.5
            P.append(np.stack((c[0] + np.sin(a) * r, np.full(k, y) + 0.05 * lump(a * 3, seed + 21) * (lod == 0), c[1] + np.cos(a) * r), 1))
            slot.append(np.full(k, ROCK))
            edge = sm(0.0, 0.10, y - b[0]) * sm(0.0, 0.07, b[1] - y) if lod == 0 else 1.0
            ao.append((0.62 + 0.38 * edge) * (1 - 0.40 * np.exp(-((d / (pitch * 0.5) - 0.44) / 0.08) ** 2) * on) * np.interp(y, [-2.6, 0.2, 1.1], [0.36, 0.46, 1.0]))
            pale.append(np.interp(u, [0, 1], [0.94, 1.08]) * b[4] * (1 + 0.42 * gr + 0.12 * lip) * (1 + 0.05 * lump(a * 4 + y, seed + 5)))
        P.append(np.array([[P[-1][:, 0].mean(), H + 0.18 * w, P[-1][:, 2].mean()]]))
        m = len(ys)
        T = np.vstack((grid((m, k), shut=True), [((m - 1) * k + i, (m - 1) * k + (i + 1) % k, m * k) for i in range(k)]))
        P = np.vstack(P)
        slot, ao, pale = np.append(np.concatenate(slot), ROCK), np.append(np.concatenate(ao), 1.0), np.append(np.concatenate(pale), 1.05)
        rgb = np.stack(((slot * 16 + 8) / 255.0, np.clip(ao, 0, 1), np.clip(pale * 128 / 255.0, 0, 1)), 1)
        h.runs[lod].append(len(h.T))
        # Seen from further off it's all edges, so there every face gets its own points.
        f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        f = unit(f)
        if lod == 0:
            whole = np.zeros_like(P)
            for c in range(3):
                np.add.at(whole, T[:, c], f)
            h.put(P, T, rgb, whole)
        else:
            h.put(P[T].reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), rgb[T].reshape(-1, 3), np.repeat(f, 3, 0))

        def skin_at(ang, y):
            """Out of the middle at that height, that way: the point on the stone."""
            i = np.argmin([abs(q[0] - y) for q in ys])
            j = int(round(ang / TAU * k)) % k
            return P[i * k + j]
        if lod == 2:
            continue
        # Barnacles, in patches, where it's wet half the day.
        for _ in range(9 if lod == 0 else 5):
            ang, yy = g.uniform(0, TAU), g.uniform(0.0, 1.5)
            for _ in range(int(g.uniform(9, 22)) if lod == 0 else 4):
                an, yb = ang + g.normal(0, 0.16), yy + g.normal(0, 0.22)
                p = skin_at(an % TAU, yb)
                o = unit(np.array((np.sin(an), 0.15, np.cos(an))))
                s1 = unit(np.cross(o, (0, 1, 0)))
                s2 = np.cross(o, s1)
                r = g.uniform(0.045, 0.105) * (1.0 if lod == 0 else 1.9)
                n = 7 if lod == 0 else 5
                c = np.arange(n) / n * TAU
                ring = lambda rr, up: p + o * up + (s1[None] * np.cos(c)[:, None] + s2[None] * np.sin(c)[:, None]) * rr
                B = np.vstack((ring(r, -0.03), ring(r * 0.52, r * 1.0), ring(r * 0.30, r * 0.62)))
                h.lay(B, grid((3, n), shut=True), SHELL, np.repeat([0.70, 1.0, 0.30], n), g.uniform(0.88, 1.08))
        # Weed, hanging off it all round.
        for i in range(46 if lod == 0 else 20):
            ang = g.uniform(0, TAU)
            y0, L, wide = g.uniform(0.35, 1.15), g.uniform(0.7, 1.6), g.uniform(0.07, 0.16) * (1 if lod == 0 else 1.6)
            n = 6 if lod == 0 else 3
            t = np.linspace(0, 1, n)
            o = np.array((np.sin(ang), 0, np.cos(ang)))
            side = np.array((np.cos(ang), 0, -np.sin(ang)))
            top = skin_at(ang, y0)
            foot = skin_at(ang, max(y0 - L, -2.4))
            line = top + (foot - top) * t[:, None] + o * (0.05 + 0.16 * np.sin(t * np.pi * 0.8))[:, None] + side * (0.10 * np.sin(t * 5 + i))[:, None]
            half = wide * np.interp(t, [0, 0.15, 0.6, 1.0], [0.35, 1.0, 0.9, 0.25])
            E = np.vstack((line - side * half[:, None], line + side * half[:, None]))
            h.lay(E, grid((2, n)), WEED, np.tile(np.interp(t, [0, 1], [1.0, 0.55]), 2), g.uniform(0.80, 1.15), np.tile(o + (0, 0.3, 0), (2 * n, 1)))
        if skin:
            # It got too big for this one, and left it here. It goes most of the way round, and the end's come loose.
            n, m_ = (70, 7) if lod == 0 else (26, 3)
            t = np.linspace(0, 1, n)
            ang = TAU * (0.10 + 1.45 * t)
            yy = pitch * (ang / TAU - phase + 1.0)
            loose = sm(0.80, 1.0, t)
            across = np.linspace(-1, 1, m_)
            E, L_, W_ = [], [], []
            for q, an, y1, lo in zip(t, ang, yy, loose):
                p = skin_at(an % TAU, y1)
                o = np.array((np.sin(an), 0, np.cos(an)))
                c = p + o * (0.07 + lo * 0.9) - np.array((0, lo * 1.3, 0))
                wd = pitch * 0.17 * np.interp(q, [0, 0.06, 0.8, 1.0], [0.15, 1.0, 0.9, 0.30]) * (1 + 0.10 * np.sin(q * 60) * (lod == 0))
                rag = 0.05 * g.normal(size=m_) * (np.abs(across) > 0.9) * (lod == 0)
                E.append(c + np.outer(across * wd + rag, (0, 1, 0)) + np.outer(0.05 * (1 - across ** 2) + 0.03 * np.cos(across * 6 + q * 90) * (lod == 0), o))
                L_.append(0.80 + 0.20 * np.cos(across * 7 + (int(q * n) % 2) * np.pi) if lod == 0 else np.full(m_, 0.9))
                W_.append(1.06 - 0.22 * np.abs(across))
            E = np.vstack(E)
            for turn in (False, True):
                h.lay(E, grid((n, m_), turn=turn), SKIN, np.concatenate(L_) * (1.0 if turn else 0.7), np.concatenate(W_))
    h.done(name, coarse)



def mast_stump():
    """0 the outside of it, 1 the inside, 2 iron, 3 rope. It lets go a splinter at a time, so that's how it ends."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(7)
        k = [36, 18, 9][lod]
        a = np.arange(k) / k * TAU
        ring = lambda r, y: np.stack((np.sin(a) * r, np.broadcast_to(y, (k,)), np.cos(a) * r), 1)
        # How high it is, going round: long on the side it went over, short on the other, and torn all the way.
        tear = 0.98 + 0.30 * np.cos(a - 0.6) + 0.16 * lump(a * 3, 4, 5) * (lod < 2) + (0.13 * g.uniform(-1, 1, k) if lod == 0 else 0)
        grain = 1 + 0.018 * np.cos(a * 12) * (lod == 0)
        P = np.vstack((ring(0.43 * grain, 0.0), ring(0.41 * grain, 0.40), ring(0.395 * grain, 0.72), ring(0.385 * grain, tear)))
        h.lay(P, grid((4, k), shut=True), 0, np.repeat([0.55, 0.92, 0.98, 1.0], k), np.repeat([0.9, 1.0, 1.0, 1.12], k) * (1 + 0.10 * np.tile(np.cos(a * 12), 4)))
        # The pale bit in the middle.
        Q = np.vstack((ring(0.385 * grain, tear), ring(0.24, tear - 0.10 - 0.10 * np.cos(a * 5)), ring(0.10, 0.92 + 0.10 * np.cos(a * 3)), [[0, 0.98, 0]]))
        T = np.vstack((grid((3, k), shut=True), [(2 * k + i, 2 * k + (i + 1) % k, 3 * k) for i in range(k)]))
        h.lay(Q, T, 1, np.append(np.repeat([1.0, 0.72, 0.60], k), 0.7), np.append(np.repeat([1.10, 0.98, 0.92], k), 0.95))
        if lod == 2:
            continue
        for i in range(24 if lod == 0 else 10):
            # Splinters: three-cornered, and they don't agree about which way is up.
            ang, r0 = g.uniform(0, TAU), 0.37 * g.uniform(0.1, 1.0) ** 0.5
            y0 = 0.86 + 0.26 * np.cos(ang - 0.6) * r0 / 0.37
            L = g.uniform(0.22, 0.75) * (1.25 if np.cos(ang - 0.6) > 0.2 else 0.7)
            o = np.array((np.sin(ang), 0, np.cos(ang)))
            c = o * r0 + (0, y0 - 0.12, 0)
            tip = c + (0, L, 0) + o * L * g.uniform(-0.02, 0.34) + g.normal(0, 0.03, 3)
            sd = unit(np.cross(o, (0, 1, 0)))
            wd = g.uniform(0.022, 0.058)
            mid = (c + tip) / 2 + o * 0.015
            V = np.array([c + o * wd, c - o * wd * 0.6 + sd * wd, c - o * wd * 0.6 - sd * wd, mid + o * wd * 0.62, mid - o * wd * 0.4 + sd * wd * 0.7, mid - o * wd * 0.4 - sd * wd * 0.7, tip])
            h.lay(V, [(0, 3, 1), (1, 3, 4), (1, 4, 2), (2, 4, 5), (2, 5, 0), (0, 5, 3), (3, 6, 4), (4, 6, 5), (5, 6, 3)], int(g.random() < 0.72), [0.7, 0.6, 0.6, 0.95, 0.9, 0.9, 1.0], g.uniform(0.9, 1.15))
        for y in (0.16, 0.58):
            B = np.vstack((ring(0.425, y - 0.055), ring(0.452, y - 0.045), ring(0.452, y + 0.045), ring(0.41, y + 0.055)))
            h.lay(B, grid((4, k), shut=True), 2, np.repeat([0.5, 0.9, 1.0, 0.9], k), 1.0)
        # What was holding it up, and isn't.
        for i in range(5):
            ang = 0.4 + i * TAU / 5
            pts = [(np.sin(ang) * 0.43, 0.62, np.cos(ang) * 0.43), (np.sin(ang + 0.2) * 0.56, 0.36, np.cos(ang + 0.2) * 0.56), (np.sin(ang + 0.3) * 0.74, 0.04, np.cos(ang + 0.3) * 0.74), (np.sin(ang + 0.7) * (1.0 + 0.12 * i), 0.035, np.cos(ang + 0.7) * (1.0 + 0.12 * i))]
            n, m = (12, 6) if lod == 0 else (6, 4)
            line = bendy(pts, n)
            _, A, B2 = frames(line)
            c = np.arange(m) / m * TAU
            V = (line[:, None] + (A[:, None] * np.cos(c)[None, :, None] + B2[:, None] * np.sin(c)[None, :, None]) * 0.026).reshape(-1, 3)
            h.lay(V, grid((n, m), shut=True, turn=True), 3, 0.9, 1.0)
    h.done("mast_stump", (0.012, 0.06))



def tube(h, pts, r, k, slot, shade=0.95, pale=1.0, n=None):
    line = np.asarray(pts, float) if n is None else bendy(pts, n)
    _, A, B = frames(line)
    c = np.arange(k) / k * TAU
    rr = np.broadcast_to(np.asarray(r, float), (len(line),))[:, None, None]
    V = (line[:, None] + (A[:, None] * np.cos(c)[None, :, None] + B[:, None] * np.sin(c)[None, :, None]) * rr).reshape(-1, 3)
    h.lay(V, grid((len(line), k), shut=True, turn=True), slot, shade, pale)


def turned(h, prof, k, slot, shade, pale=1.0, at=(0, 0, 0), wob=None):
    """Out of a lathe: how far out and how high, from the bottom."""
    a = np.arange(k) / k * TAU
    P = np.concatenate([np.stack((np.sin(a) * q[0] * (1 if wob is None else wob(a, q[1])), np.full(k, q[1]), np.cos(a) * q[0] * (1 if wob is None else wob(a, q[1]))), 1) for q in prof]) + at
    h.lay(P, grid((len(prof), k), shut=True), slot, np.repeat(shade, k) if np.ndim(shade) else shade, np.repeat(pale, k) if np.ndim(pale) else pale)


def slab(h, mid, size, slot, pale=1.0, bev=0.012, skew=None):
    """A bit of wood with its edges knocked off."""
    x, y, z = np.asarray(size, float) / 2
    b = max(bev, 1e-4)
    ends = lambda x_, d: [(x_, sy * (y - d - (b if turn else 0)), sz * (z - d - (0 if turn else b))) for sy, sz, turn in ((1, 1, 0), (1, 1, 1), (1, -1, 1), (1, -1, 0), (-1, -1, 0), (-1, -1, 1), (-1, 1, 1), (-1, 1, 0))]
    P = np.array(ends(-x, b) + ends(-x + b, 0) + ends(x - b, 0) + ends(x, b) + [(-x, 0, 0), (x, 0, 0)])
    T = np.vstack((grid((4, 8), shut=True), [(32, (q + 1) % 8, q) for q in range(8)], [(33, 24 + q, 24 + (q + 1) % 8) for q in range(8)]))
    f = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
    if (f * P[T].mean(1)).sum() < 0:
        T = T[:, ::-1]
    if skew is not None:
        P = skew(P)
    f = unit(np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]))
    h.lay((P + mid)[T].reshape(-1, 3), np.arange(len(T) * 3).reshape(-1, 3), slot, 0.96, pale, np.repeat(f, 3, 0))


def warn_buoy():
    """0 iron, 1 paint, 2 white, 3 weed, 4 wood, 5 the lamp, 12 barnacles. Something's had a bite of it."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(3)
        k = [40, 20, 10][lod]
        bump = (lambda a, y: 1 + 0.012 * np.cos(a * 6 + y * 3) * (lod < 2)) if lod < 2 else None
        turned(h, [(0.30, -1.25), (0.72, -1.05), (0.98, -0.45), (1.06, -0.05)], k, 0, [0.35, 0.40, 0.45, 0.55], 0.9, wob=bump)
        turned(h, [(1.06, -0.05), (1.08, 0.18), (1.06, 0.34)], k, 2, [0.62, 0.90, 0.96], [0.92, 1.0, 1.0], wob=bump)
        turned(h, [(1.06, 0.34), (1.02, 0.60), (0.90, 0.78), (0.70, 0.86), (0.001, 0.90)], k, 1, [0.92, 1.0, 1.0, 0.96, 0.80], 1.0, wob=bump)
        if lod < 2:
            for y, r in ((0.34, 1.075), (-0.05, 1.075)):
                turned(h, [(r - 0.02, y - 0.045), (r + 0.03, y - 0.035), (r + 0.03, y + 0.035), (r - 0.02, y + 0.045)], k, 0, [0.6, 0.9, 1.0, 0.9])
            n = 22 if lod == 0 else 11
            for i in range(n):
                a = i / n * TAU
                for y, r in ((0.34, 1.105), (0.70, 0.985)):
                    o = np.array((np.sin(a), 0.0 if y < 0.5 else 0.7, np.cos(a)))
                    c = np.array((np.sin(a) * r, y, np.cos(a) * r))
                    s1 = np.array((np.cos(a), 0, -np.sin(a)))
                    s2 = np.cross(unit(o), s1)
                    q = 0.028 if lod == 0 else 0.036
                    m = 6 if lod == 0 else 4
                    b = np.arange(m) / m * TAU
                    B = np.vstack([c + (s1[None] * np.cos(b)[:, None] + s2[None] * np.sin(b)[:, None]) * q, [c + unit(o) * q * 0.8]])
                    T = [(j, (j + 1) % m, m) for j in range(m)]
                    f = np.cross(B[1] - B[0], B[m] - B[0]) @ o
                    h.lay(B, T if f > 0 else [t[::-1] for t in T], 0, 1.0, 1.15)
        # Four legs, and what stops them being four sticks.
        top, foot = 0.24, 0.62
        legs = [np.array((np.sin(a), 0, np.cos(a))) for a in np.arange(4) * TAU / 4 + TAU / 8]
        at = lambda o, y: o * np.interp(y, [0.80, 2.90], [foot, top]) + (0, y, 0)
        kk = [8, 5, 4][lod]
        for o in legs:
            tube(h, [at(o, 0.76), at(o, 1.8), at(o, 2.92)], 0.045, kk, 0)
        for y in (1.32, 2.90):
            for i in range(4):
                tube(h, [at(legs[i], y), at(legs[(i + 1) % 4], y)], 0.032, kk, 0, 0.9)
        if lod < 2:
            for i in range(4):
                tube(h, [at(legs[i], 0.86), at(legs[(i + 1) % 4], 1.30)], 0.018, 4, 0, 0.85)
                tube(h, [at(legs[(i + 1) % 4], 0.86), at(legs[i], 1.30)], 0.018, 4, 0, 0.85)
        # The lamp, in a cage, with a lid on.
        turned(h, [(0.001, 2.88), (0.30, 2.90), (0.30, 2.96), (0.16, 2.98)], [16, 10, 6][lod], 0, [0.5, 0.8, 1.0, 0.9])
        turned(h, [(0.13, 2.97), (0.17, 3.06), (0.17, 3.24), (0.12, 3.34)], [16, 10, 6][lod], 5, 1.0)
        turned(h, [(0.27, 3.32), (0.25, 3.36), (0.10, 3.50), (0.035, 3.56), (0.045, 3.62), (0.001, 3.66)], [16, 10, 6][lod], 1, [0.7, 1.0, 1.0, 0.9, 1.0, 1.0])
        turned(h, [(0.001, 3.31), (0.27, 3.32)][::-1], [16, 10, 6][lod], 0, 0.4)
        if lod < 2:
            for i in range(6):
                a = i / 6 * TAU
                o = np.array((np.sin(a), 0, np.cos(a)))
                tube(h, [o * 0.24 + (0, 2.95, 0), o * 0.255 + (0, 3.14, 0), o * 0.24 + (0, 3.33, 0)], 0.012, 4, 0)
        # A board on each side, three planks, and there's a piece out of the corner. It isn't rot.
        for side in (1, -1):
            for j, (y, wide, off) in enumerate(((1.62, 1.72, 0.02), (1.95, 1.80, -0.03), (2.28, 1.70, 0.04))):
                z = np.interp(y, [0.80, 2.90], [foot, top]) * 0.7071 + 0.085
                x0, x1 = off - wide / 2, off + wide / 2
                if side == 1 and j == 2:
                    x1 -= 0.46
                if side == 1 and j == 1:
                    x1 -= 0.20
                slab(h, ((x0 + x1) / 2 * side, y, z * side), (x1 - x0, 0.31, 0.055), 4, g.uniform(0.90, 1.10), 0.014 if lod == 0 else 0.0)
                if side == 1 and j > 0 and lod < 2:
                    # Teeth.
                    for q in range(4):
                        yy = y - 0.13 + q * 0.087
                        L = g.uniform(0.05, 0.13)
                        V = np.array([(x1 - 0.01, yy - 0.040, z - 0.026), (x1 - 0.01, yy + 0.040, z - 0.026), (x1 - 0.01, yy + 0.040, z + 0.026), (x1 - 0.01, yy - 0.040, z + 0.026), (x1 + L, yy + 0.01, z)])
                        h.lay(V, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], 4, [0.8, 0.8, 0.8, 0.8, 1.0], 1.30)
            for x in (-0.36, 0.36):
                z = np.interp(1.95, [0.80, 2.90], [foot, top]) * 0.7071 + 0.03
                slab(h, (x * side, 1.95, z * side), (0.07, 0.98, 0.05), 0, 1.0, 0.0, skew=lambda P, s_=side: P + np.outer(P[:, 1], (0, 0, -0.128 * s_)))
        # What it's hung about with.
        if lod < 2:
            tube(h, [(0.94, 0.30, 0.42), (1.16, -0.10, 0.55), (1.12, -0.70, 0.60), (0.96, -1.40, 0.70)], 0.035, 5, 0, 0.7, n=8)
            for _ in range(24 if lod == 0 else 12):
                a, L = g.uniform(0, TAU), g.uniform(0.35, 0.9)
                n = 5 if lod == 0 else 3
                t = np.linspace(0, 1, n)
                o, sd = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a)))
                line = o * np.interp(0.02 - L * t, [-1.05, -0.45, -0.05, 0.1], [0.72, 0.98, 1.06, 1.08])[:, None] + (0, 1, 0) * (0.02 - L * t)[:, None] + o * (0.03 + 0.10 * np.sin(t * 2.4))[:, None]
                w = g.uniform(0.04, 0.09) * np.interp(t, [0, 0.2, 1], [0.4, 1, 0.3])
                h.lay(np.vstack((line - sd * w[:, None], line + sd * w[:, None])), grid((2, n)), 3, np.tile(np.interp(t, [0, 1], [1.0, 0.55]), 2), g.uniform(0.8, 1.15), np.tile(o + (0, 0.3, 0), (2 * n, 1)))
            for _ in range(60 if lod == 0 else 16):
                a, y = g.normal(0.9, 0.5) + (3.0 if g.random() < 0.4 else 0), g.uniform(-0.3, 0.12)
                o = np.array((np.sin(a), 0, np.cos(a)))
                sd = np.array((np.cos(a), 0, -np.sin(a)))
                c = o * np.interp(y, [-0.45, -0.05, 0.18], [0.98, 1.06, 1.08]) + (0, y, 0)
                r, m = g.uniform(0.022, 0.046) * (1 if lod == 0 else 1.8), 6 if lod == 0 else 4
                b = np.arange(m) / m * TAU
                ring = lambda rr, up: c + o * up + (sd[None] * np.cos(b)[:, None] + np.outer(np.sin(b), (0, 1, 0))) * rr
                h.lay(np.vstack((ring(r, -0.01), ring(r * 0.5, r))), grid((2, m), shut=True), 12, np.repeat([0.7, 1.0], m), 1.0)
    h.done("warn_buoy", (0.016, 0.08))


def warn_bell():
    """Hung from its own top, so it can swing. 0 iron, 6 brass."""
    h = Sculpt()
    for h.level in range(3):
        k = [28, 16, 8][h.level]
        turned(h, [(0.245, -0.47), (0.262, -0.44), (0.235, -0.38), (0.185, -0.26), (0.160, -0.14), (0.120, -0.07), (0.045, -0.045), (0.001, -0.04)], k, 6, [1.0, 1.0, 0.94, 0.96, 1.0, 1.0, 0.9, 0.8])
        turned(h, [(0.245, -0.47), (0.215, -0.455), (0.165, -0.26), (0.120, -0.10), (0.001, -0.08)][::-1], k, 6, [0.15, 0.2, 0.3, 0.45, 0.8])
        tube(h, [(0, 0.02, 0), (0, -0.05, 0)], 0.03, 5, 0)
        tube(h, [(0, -0.08, 0), (0.02, -0.30, 0), (0.03, -0.50, 0)], [0.014, 0.014, 0.018], 5, 0)
        turned(h, [(0.001, -0.565), (0.036, -0.545), (0.045, -0.52), (0.036, -0.49), (0.001, -0.475)], [10, 6, 5][h.level], 0, 0.9, at=(0.03, 0, 0))
    h.done("warn_bell", (0.006, 0.03))



def mark_buoy():
    """What says there's a harbour here, or that this is where it goes. Same paints as the other one, and 9's rope.
    There's a stick up the middle for a flag or a lamp, and it stops at two metres and a bit."""
    h = Sculpt()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(12)
        k = [32, 16, 9][lod]
        dent = (lambda a, y: 1 + 0.014 * np.cos(a * 5 + y * 4) - 0.05 * np.exp(-(((a - 2.2 + np.pi) % TAU - np.pi) / 0.35) ** 2 - ((y - 0.30) / 0.16) ** 2)) if lod < 2 else None
        turned(h, [(0.22, -0.72), (0.46, -0.58), (0.60, -0.20), (0.62, 0.02)], k, 0, [0.35, 0.4, 0.48, 0.6], 0.9, wob=dent)
        turned(h, [(0.62, 0.02), (0.63, 0.14), (0.62, 0.26)], k, 2, [0.66, 0.94, 0.98], [0.9, 1.0, 1.0], wob=dent)
        turned(h, [(0.62, 0.26), (0.61, 0.40), (0.52, 0.52), (0.30, 0.78), (0.13, 1.00), (0.10, 1.04)], k, 1, [0.92, 1.0, 1.0, 1.0, 0.98, 0.9], wob=dent)
        turned(h, [(0.12, 1.02), (0.155, 1.04), (0.155, 1.10), (0.06, 1.13)], [14, 9, 6][lod], 0, [0.6, 0.95, 1.0, 0.9])
        tube(h, [(0, 1.05, 0), (0.004, 1.7, 0.004), (0, 2.20, 0)], [0.046, 0.042, 0.036], [8, 5, 4][lod], 4, 0.95)
        if lod == 2:
            continue
        for y, r_ in ((0.26, 0.615), (0.02, 0.612)):
            turned(h, [(r_ - 0.01, y - 0.030), (r_ + 0.024, y - 0.022), (r_ + 0.024, y + 0.022), (r_ - 0.01, y + 0.030)], k, 0, [0.6, 0.9, 1.0, 0.9])
        # Something to get hold of with a hook, and a rope round it for anybody who's fallen in.
        for q in range(2):
            a0 = 0.6 + q * np.pi
            c = np.array((np.sin(a0) * 0.42, 0.64, np.cos(a0) * 0.42))
            o = np.array((np.sin(a0), 0.85, np.cos(a0)))
            sd = np.array((np.cos(a0), 0, -np.sin(a0)))
            t = np.linspace(0, np.pi, 9 if lod == 0 else 5)
            tube(h, c + np.outer(np.cos(t) * 0.11, sd) + np.outer(np.sin(t) * 0.13, unit(o)), 0.020, 6 if lod == 0 else 4, 0, 1.0, 1.1)
        n = 6
        for i in range(n):
            t = np.linspace(0, 1, 9 if lod == 0 else 4)
            a = (i + t) / n * TAU
            y = 0.40 - 0.13 * np.sin(t * np.pi)
            rr = 0.645 + 0.012 * np.sin(t * np.pi)
            tube(h, np.stack((np.sin(a) * rr, y, np.cos(a) * rr), 1), 0.020 if lod == 0 else 0.026, 6 if lod == 0 else 4, 9, 0.95)
            a0 = i / n * TAU
            bolt = np.array((np.sin(a0), 0, np.cos(a0)))
            tube(h, [bolt * 0.60 + (0, 0.40, 0), bolt * 0.685 + (0, 0.40, 0)], 0.026, 6 if lod == 0 else 4, 0)
        for _ in range(16 if lod == 0 else 8):
            a, L = g.uniform(0, TAU), g.uniform(0.22, 0.6)
            m = 5 if lod == 0 else 3
            t = np.linspace(0, 1, m)
            o, sd = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a)))
            line = o * np.interp(0.04 - L * t, [-0.58, -0.20, 0.02], [0.46, 0.60, 0.62])[:, None] + (0, 1, 0) * (0.04 - L * t)[:, None] + o * (0.02 + 0.07 * np.sin(t * 2.4))[:, None]
            w = g.uniform(0.028, 0.060) * np.interp(t, [0, 0.2, 1], [0.4, 1, 0.3])
            h.lay(np.vstack((line - sd * w[:, None], line + sd * w[:, None])), grid((2, m)), 3, np.tile(np.interp(t, [0, 1], [1.0, 0.55]), 2), g.uniform(0.8, 1.15), np.tile(o + (0, 0.3, 0), (2 * m, 1)))
        for _ in range(40 if lod == 0 else 10):
            a, y = g.normal(4.4, 0.6), g.uniform(-0.22, 0.12)
            o, sd = np.array((np.sin(a), 0, np.cos(a))), np.array((np.cos(a), 0, -np.sin(a)))
            c = o * np.interp(y, [-0.20, 0.02, 0.14], [0.60, 0.62, 0.63]) + (0, y, 0)
            q, m = g.uniform(0.014, 0.032) * (1 if lod == 0 else 1.8), 6 if lod == 0 else 4
            b = np.arange(m) / m * TAU
            ring = lambda rr, up: c + o * up + (sd[None] * np.cos(b)[:, None] + np.outer(np.sin(b), (0, 1, 0))) * rr
            h.lay(np.vstack((ring(q, -0.01), ring(q * 0.5, q))), grid((2, m), shut=True), 12, np.repeat([0.7, 1.0], m), 1.0)
    h.done("mark_buoy", (0.010, 0.05))


CAST = {
    "a": lambda: fang("coil_fang_a", 5, 10.4, 2.55, (2.1, 0.6), 3.5, 2.35),
    "b": lambda: fang("coil_fang_b", 12, 8.6, 2.90, (-1.4, 1.5), 3.3, 2.0, sides=6, skin=True),
    "c": lambda: fang("coil_fang_c", 23, 12.2, 2.30, (0.7, -2.6), 3.7, 2.8, sides=6),
    "stub": lambda: fang("coil_stub", 31, 2.3, 1.75, (0.3, 0.2), 1.9, 0.0, sides=6, prof=LOW),
    "mast": mast_stump,
    "buoy": warn_buoy,
    "bell": warn_bell,
    "mark": mark_buoy,
}
if __name__ == "__main__":
    for k in sys.argv[1:] or CAST:
        CAST[k]()
