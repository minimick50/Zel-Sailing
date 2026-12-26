"""What you play with indoors, seen from a yard off: Jem's dartboard and Hobb's oven. Colours by number as in the rooms
(PAINT in scripts/indoors.gd). Writes into sculpts/.

    python3 tools/make_games.py && python3 tools/pack_models.py rm_dartboard rm_oven
"""
import os
import sys

import numpy as np

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_boat import UP_, Boat  # noqa
from make_leaves import unit  # noqa
from make_shrooms import TAU, grid  # noqa

WOOD, DWOOD, LINEN, STONE, IRON, BRASS, RED, GREEN, GLOW, BLACK = 0, 1, 4, 5, 6, 7, 9, 10, 13, 15


class Piece(Boat):
    def done(self, name, coarse):
        super(Boat, self).done(name, coarse)

    def brick(self, c, size, R, slot, pale, bev=0.012):
        """The front of one, its edges worn, and a bit of its sides. There's nothing behind it that anybody'll see."""
        w, t, d = np.asarray(size) / 2
        q = np.array([(-1, -1), (1, -1), (1, 1), (-1, 1)], float)
        put = lambda k, z, s=1.0: self.lay(np.asarray(k) @ np.asarray(R).T + c, z, slot, s, pale)
        front = np.array([(x * (w - bev), y * (t - bev), d) for x, y in q])
        put(front, [(0, 1, 2), (0, 2, 3)])
        rim = np.array([(x * w, y * t, d - bev) for x, y in q])
        side = np.array([(x * w, y * t, d - 0.05) for x, y in q])
        for i in range(4):
            j = (i + 1) % 4
            put([front[i], rim[i], rim[j], front[j]], [(0, 1, 2), (0, 2, 3)], 0.93)
            if self.level == 0:
                put([rim[i], side[i], side[j], rim[j]], [(0, 1, 2), (0, 2, 3)], np.array([0.85, 0.5, 0.5, 0.85]))


# ---------------------------------------------------------------- the board

RINGS = (0.036, 0.080, 0.148, 0.174, 0.268, 0.297)      # parlour.gd's worth() goes by these


def dartboard():
    """Twelve beds, tens and fives, because Jem can't be doing with the rest. The middle of it's nought and it faces -z."""
    h = Piece()
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(3)
        k = [96, 84, 22][lod]
        F = np.array((0, 0, -1.0))
        # The surround, turned out of one piece of something black.
        h.lathe([(0.300, 0.0), (0.385, 0.0), (0.400, 0.012), (0.400, 0.040), (0.392, 0.050), (0.312, 0.050), (0.302, 0.046), (0.300, 0.040)], k, BLACK, [0.6, 0.6, 0.9, 1, 1, 1, 0.7, 0.5], 1.9, (0, 0, 0), F)
        z = -0.0450
        face = lambda r, a, up=0.0: np.stack((r * np.sin(a), r * np.cos(a), np.full(np.shape(a), z - up)), -1)

        def bed(r0, r1, a0, a1, slot, pale, rows, cols):
            R = np.linspace(r0, r1, rows)
            A = np.linspace(a0, a1, cols)
            P = np.array([face(r, A) for r in R])
            # It's the ends of a lot of grass, packed tight, and people have been throwing things at it for years.
            wear = 1.0 + (g.normal(0, 0.055, (rows, cols)) if lod == 0 else 0.0)
            h.strip(P, slot, 1.0, pale * wear, turn=True, both=False)

        n = [7, 4, 2][lod]
        for s in range(12):
            a0, a1 = (s - 0.5) * TAU / 12, (s + 0.5) * TAU / 12
            white = s % 2 == 0
            for r0, r1, rows in ((RINGS[1], RINGS[2], 5), (RINGS[3], RINGS[4], 6)):
                bed(r0, r1, a0, a1, LINEN if white else BLACK, 0.98 if white else 1.75, rows if lod == 0 else 2, n)
            for r0, r1 in ((RINGS[2], RINGS[3]), (RINGS[4], RINGS[5])):
                bed(r0, r1, a0, a1, RED if white else GREEN, 1.0 if white else 1.05, 2, n)
            # What it's worth, in wire.
            if lod < 2:
                a = s * TAU / 12
                c = face(np.array(0.344), np.array(a), 0.010)
                out, side = np.array((np.sin(a), np.cos(a), 0)), np.array((-np.cos(a), np.sin(a), 0))
                if out[1] < -0.3:
                    out, side = -out, -side
                w = 0.0030
                pt = lambda x, y: c + side * x + out * y
                if white:
                    h.bar([pt(-0.016, -0.020), pt(-0.016, 0.020)], w * 1.5, w * 1.5, F, LINEN, 1.0, 1.0, 0.2)
                    t = np.linspace(0, TAU, 15 if lod == 0 else 8)
                    h.bar([pt(0.012 + 0.012 * np.cos(q), 0.020 * np.sin(q)) for q in t], w * 1.5, w * 1.5, F, LINEN, 1.0, 1.0, 0.2, ends=False)
                else:
                    t = np.linspace(2.0, -2.3, 10 if lod == 0 else 5)
                    h.bar([pt(0.011, 0.020), pt(-0.010, 0.020), pt(-0.011, 0.003)] + [pt(0.013 * np.cos(q) - 0.001, -0.007 + 0.013 * np.sin(q)) for q in t], w * 1.5, w * 1.5, F, LINEN, 1.0, 1.0, 0.2)
        t = np.linspace(0, TAU, k // 2 + 1)
        for r0, r1, slot in ((RINGS[0], RINGS[1], GREEN), (0.0005, RINGS[0], RED)):
            R = np.linspace(r0, r1, 3)
            h.strip(np.array([face(r, t) for r in R]), slot, 1.0, 1.0, turn=True, both=False)
        # The wire. It's what they bounce off.
        if lod < 2:
            for r in RINGS:
                h.ring((0, 0, z - 0.0018), r, 0.0017 if lod == 0 else 0.0022, F, IRON, k, 5, 1.0, 2.6)
            for s in range(12):
                a = (s + 0.5) * TAU / 12
                h.tube([face(np.array(RINGS[1]), np.array(a), 0.0018), face(np.array(RINGS[5] + 0.010), np.array(a), 0.0018)], 0.0016, 5, IRON, 1.0, 2.6)
        if lod == 0:
            # Where they've been. Mostly the bottom left.
            for _ in range(150):
                r, a = abs(g.normal(0, 0.12)) + 0.01, g.uniform(0, TAU)
                if r > 0.288 or min(abs(r - q) for q in RINGS) < 0.005:
                    continue
                c = face(np.array(r), np.array(a), 0.0006) + np.array((-0.02, -0.02, 0)) * (r < 0.2)
                q = np.arange(5) / 5 * TAU
                P = np.vstack((c + np.stack((np.cos(q), np.sin(q), 0 * q), 1) * g.uniform(0.0014, 0.0024), [c]))
                h.lay(P, [(i, (i + 1) % 5, 5) for i in range(5)][::-1] if False else np.array([((i + 1) % 5, i, 5) for i in range(5)]), BLACK, 1.0, 0.9)
            # A hook, a chain, and the bit of card that stops it wobbling.
            h.lathe([(0.012, 0.0), (0.016, 0.004), (0.016, 0.014), (0.001, 0.018)], 10, BRASS, [0.7, 1, 1, 1], 1.0, (0, 0.415, 0.0), F)
            h.block((0.10, -0.402, -0.010), (0.055, 0.016, 0.020), LINEN, 0.9, 0.001)
    h.done("rm_dartboard", (0.0022, 0.012))


# ---------------------------------------------------------------- the oven

C, E = np.array((0, 0.90, -0.62)), np.array((0.98, 1.02, 0.80))
MOUTH, ARCH, SILL = 0.375, 0.385, 1.02            # how wide the hole is each way, how tall over the sill, and where the arch springs


def in_mouth(p, grow=0.0):
    x, y = abs(p[0]), p[1]
    return p[2] < -0.62 and ((y < SILL and x < MOUTH + grow and y > 0.90) or (y >= SILL and np.hypot(x, y - SILL) < MOUTH + grow))


def oven():
    """Brick, round, and hot enough that nobody's ever measured it twice. Nought's the floor; the mouth's at -z."""
    h = Piece()
    BH, BL = 0.105, 0.235
    for h.level in range(3):
        lod = h.level
        g = np.random.default_rng(8)
        joint = 0.016
        soot = lambda p: 1.0 - 0.62 * np.exp(-(p[0] / 0.30) ** 2) * np.clip((p[1] - 1.40) / 0.06, 0, 1) * np.exp(-np.clip(p[1] - 1.40, 0, 9) / 0.26) * (p[2] < -0.7)

        def brick(c, n, up, size, pale=1.0):
            n, up = unit(n), unit(up)
            side = np.cross(up, n)
            R = np.stack((side, up, n), 1)
            h.brick(c, size, R, RED, pale * g.uniform(0.80, 1.16) * soot(c))

        # The bottom half: a box of bricks, and somewhere to keep the logs.
        X, Z0, Z1, top = 1.02, -1.24, 0.0, 0.84
        rows = int(round(top / BH))
        rh = top / rows
        log = lambda x, y: abs(x) < 0.36 and y < 0.60 and (y < 0.34 or np.hypot(x, (y - 0.34) * 1.35) < 0.36)
        if lod < 2:
            for r in range(rows):
                y = (r + 0.5) * rh
                odd = 0.5 * (r % 2)
                for i in range(-6, 7):
                    x = (i + odd) * BL
                    x0, x1 = max(x - BL / 2, -X), min(x + BL / 2, X)
                    if x1 - x0 < 0.05 or log((x0 + x1) / 2, y):
                        continue
                    brick(np.array(((x0 + x1) / 2, y, Z0 + 0.05)), (0, 0, -1.0), UP_, (x1 - x0 - joint, rh - joint, 0.10))
                for s in (1, -1):
                    for i in range(7):
                        z = Z0 + (i + 0.5 - odd) * BL
                        z0, z1 = max(z - BL / 2, Z0), min(z + BL / 2, Z1)
                        if z1 - z0 < 0.05:
                            continue
                        brick(np.array((s * (X - 0.05), y, (z0 + z1) / 2)), (s, 0, 0), UP_, (z1 - z0 - joint, rh - joint, 0.10))
        # What's between them. The front's in three bits, round the log hole.
        for x0, x1, y0, y1 in ((-X + 0.012, -0.37, 0, top), (0.37, X - 0.012, 0, top), (-0.37, 0.37, 0.60, top)):
            h.block(((x0 + x1) / 2, (y0 + y1) / 2, (Z0 + Z1) / 2 + 0.006), (x1 - x0, y1 - y0, Z1 - Z0 - 0.012), STONE if lod < 2 else RED, 1.05 if lod < 2 else 0.95, 0.0)
        h.block((0, 0.30, -0.45), (0.76, 0.60, 0.06), BLACK, 1.0, 0.0)
        # A lintel over the logs, burnt at one end, and the logs.
        h.block((0, 0.63, Z0 + 0.035), (0.92, 0.085, 0.13), DWOOD, 1.0, 0.012)
        for x, y, r, tint in ((-0.25, 0.10, 0.095, 1.0), (-0.055, 0.095, 0.090, 0.9), (0.135, 0.10, 0.096, 1.08), (0.300, 0.075, 0.066, 0.95), (-0.155, 0.255, 0.086, 1.05), (0.035, 0.262, 0.092, 0.94), (0.215, 0.250, 0.080, 1.0), (-0.055, 0.415, 0.082, 1.0), (0.12, 0.415, 0.078, 1.1)):
            z = Z0 + 0.09 + g.uniform(-0.03, 0.03)
            h.lathe([(r, -0.60), (r * 1.02, -0.3), (r, 0.0), (r * 0.93, 0.004)], 14, DWOOD, [0.5, 0.7, 1, 0.9], 1.15 * tint, (x, y, z), (0, 0, -1))
            h.lathe([(r * 0.93, 0.004), (r * 0.62, 0.006), (r * 0.60, 0.004), (r * 0.30, 0.006), (r * 0.28, 0.004), (0.001, 0.006)], 14, WOOD, [0.9, 1, 0.84, 1, 0.84, 1], 1.25 * tint, (x, y, z), (0, 0, -1))

        # The top half: what's behind the bricks, with the mouth left out of it.
        n, m = [(64, 26), (32, 13), (14, 7)][lod]
        at = lambda a, b, out=0.0: C + (E + out) * np.array((np.cos(b) * np.sin(a), np.sin(b), -np.cos(b) * np.cos(a)))
        P = np.array([[at(TAU * i / n, 0.5 * np.pi * j / m, -0.012) for j in range(m + 1)] for i in range(n + 1)])
        P[:, 0, 1] = 0.80
        keep = []
        flat = P.reshape(-1, 3)
        hole = np.array([in_mouth(p, 0.03) for p in flat])
        for i in range(n):
            for j in range(m):
                q = (i * (m + 1) + j, (i + 1) * (m + 1) + j, (i + 1) * (m + 1) + j + 1, i * (m + 1) + j + 1)
                if sum(hole[k] for k in q) >= (1 if lod < 2 else 3):
                    continue
                keep += [(q[0], q[1], q[2]), (q[0], q[2], q[3])]
        h.lay(flat, np.array(keep)[:, ::-1], STONE if lod < 2 else RED, 1.0, 1.05 if lod < 2 else 0.95)
        if lod < 2:
            # And the bricks, going round and up, a few less each time.
            b, r = 0.045, 0
            while b < 1.50:
                here = C + E * np.array((0, np.sin(b), -np.cos(b)))
                step = BH / np.hypot(E[1] * np.cos(b), 0.89 * np.sin(b))
                round_ = TAU * np.sqrt((E[0] ** 2 + E[2] ** 2) / 2) * np.cos(b)
                k = max(int(round(round_ / BL)), 4)
                for i in range(k):
                    a = (i + 0.5 * (r % 2)) * TAU / k
                    c = at(a, b)
                    if in_mouth(c, 0.12) or (c[2] > -0.02 and b < 1.0):
                        continue
                    nrm = unit((c - C) / E ** 2)
                    long_ = np.linalg.norm(at(a + np.pi / k, b) - at(a - np.pi / k, b))
                    brick(c - nrm * 0.045, nrm, UP_ - nrm * nrm[1], (long_ - joint, BH - joint, 0.10))
                b += step
                r += 1
            h.lathe([(0.20, -0.02), (0.13, 0.012), (0.001, 0.02)], 10, RED, 1.0, 0.9, C + (0, E[1] - 0.012, 0))

        # Down the throat of it: soot, and then not soot.
        k = [22, 12, 7][lod]
        arc = [np.array((s * MOUTH, y, 0)) for s, y in ((1, 0.96),)] + [np.array((MOUTH * np.cos(q), SILL + MOUTH * np.sin(q), 0)) for q in np.linspace(0, np.pi, k)] + [np.array((-MOUTH, 0.96, 0))]
        zs = np.array([-1.37, -1.20, -0.95, -0.70, -0.42])
        R = np.array([[p + (0, 0, z) for p in arc] for z in zs])
        warm = np.array([0.55, 0.40, 0.42, 0.62, 0.80])[:, None] * np.ones(len(arc))
        h.strip(R, RED, 1.0, warm, turn=True, both=False)
        back = np.array([[(p[0] * q, SILL + (p[1] - SILL) * q if p[1] > SILL else 0.96 + (p[1] - 0.96), -0.42) for p in arc] for q in (1.0, 0.55, 0.02)])
        h.strip(back, RED, 1.0, np.array([0.70, 0.95, 1.15])[:, None] * np.ones(len(arc)), turn=True, both=False)
        # What's left of last night, and what's not finished yet.
        if lod < 2:
            for i in range(46 if lod == 0 else 16):
                r = g.uniform(0.022, 0.046)
                p = np.array((np.clip(g.normal(0, 0.16), -0.33, 0.33), 0.965 + r * 0.45, -0.56 - abs(g.normal(0, 0.055))))
                hot = g.uniform() < 0.42
                h.lathe([(0.001, -r), (r * 0.8, -r * 0.5), (r, 0.1 * r), (r * 0.6, r * 0.75), (0.001, r * 0.9)], 6, GLOW if hot else BLACK, 1.0, g.uniform(0.45, 0.85) if hot else 1.5, p, unit(g.normal(0, 1, 3)))
        # The stones round the mouth. The one at the top's got the date on it. It's the wrong date.
        count = 13
        for i, q in enumerate(np.linspace(-0.06, np.pi + 0.06, count)):
            key = i == count // 2
            rr = MOUTH + 0.088 + (0.018 if key else 0)
            c = np.array((rr * np.cos(q), SILL + rr * np.sin(q), -1.405 - (0.022 if key else g.uniform(0, 0.010))))
            up = np.array((np.cos(q), np.sin(q), 0))
            side = np.array((np.sin(q), -np.cos(q), 0))
            wide = 0.5 * np.pi * (rr * 2) / count * (1.12 if key else 1.0)
            h.block(c, (wide - 0.012, 0.175 + (0.045 if key else g.uniform(-0.012, 0.012)), 0.19), STONE, g.uniform(0.84, 1.04), 0.016, R=np.stack((side, up, (0, 0, 1.0)), 1))
        for s in (1, -1):
            h.block((s * (MOUTH + 0.095), 0.985, -1.40), (0.185, 0.080, 0.19), STONE, 0.95, 0.012)
        # What you put things down on. It's got a dip in it, from things being put down.
        h.block((0, 0.915, -1.40), (1.34, 0.075, 0.40), STONE, 1.02, 0.022)
        h.block((0, 0.950, -0.95), (0.76, 0.024, 1.10), STONE, 0.62, 0.0)
        for s in (1, -1):
            h.block((s * 0.50, 0.815, -1.33), (0.13, 0.13, 0.20), STONE, 0.92, 0.018)
        if lod == 0:
            h.bar([(-0.60, 0.905, -1.612), (0.60, 0.905, -1.612)], 0.022, 0.012, (0, 0, -1), IRON, 1.0, 1.1, 0.4)
            for x in (-0.60, 0.60):
                h.tube([(x, 0.905, -1.585), (x, 0.905, -1.622)], 0.015, 7, IRON, 1.0, 1.1)
            # A cloth over the rail, and a chalk line for every batch since Tuesday.
            u, v = np.meshgrid(np.linspace(0, 1, 9), np.linspace(-1, 1, 11), indexing="ij")
            fold = 0.010 * np.sin(u * 11 + 1.0)
            Q = np.stack((-0.50 + 0.22 * u + 0.012 * v, 0.918 - 0.30 * np.abs(v) ** 1.0 * np.where(v > 0, 1.0, 0.55), -1.628 - 0.012 * (1 - np.abs(v)) + 0.020 * (v < 0) * -1 * 0 + np.where(v > 0, -0.004, 0.022) + fold * np.abs(v)), -1)
            for off, t in ((0.0, False), (0.004, True)):
                h.strip(Q + (0, 0, off), LINEN, 1.0, 0.98 - 0.25 * ((u * 8).astype(int) % 4 == 1), turn=t, both=False)
            for i in range(9):
                x = 0.52 + 0.026 * (i % 5) + 0.16 * (i // 5)
                if i % 5 == 4:
                    h.bar([(x - 0.118, 0.72, Z0 - 0.004), (x - 0.012, 0.77, Z0 - 0.004)], 0.006, 0.002, (0, 0, -1), LINEN, 1.0, 1.0, 0.0)
                else:
                    h.bar([(x, 0.715, Z0 - 0.004), (x + 0.004, 0.775, Z0 - 0.004)], 0.006, 0.002, (0, 0, -1), LINEN, 1.0, 1.0, 0.0)
        # And up the chimney.
        cx, cz, half = 0.0, -0.50, 0.21
        h.block((cx, 2.36, cz), (half * 2 - 0.02, 1.24, half * 2 - 0.02), STONE if lod < 2 else RED, 1.05 if lod < 2 else 0.95, 0.0)
        if lod < 2:
            for r in range(12):
                y = 1.79 + (r + 0.5) * 0.102
                for q in range(4):
                    t = q * np.pi / 2
                    nrm, side = np.array((np.sin(t), 0, np.cos(t))), np.array((np.cos(t), 0, -np.sin(t)))
                    for x0, x1 in (((-half, 0.03), (0.03, half)) if (r + q) % 2 else ((-half, -0.05), (-0.05, half))):
                        brick(np.array((cx, y, cz)) + nrm * (half - 0.045) + side * (x0 + x1) / 2, nrm, UP_, (x1 - x0 - joint, 0.102 - joint, 0.10))
    h.done("rm_oven", (0.012, 0.050))


if __name__ == "__main__":
    only = sys.argv[1:]
    for f in [f for f in (dartboard, oven) if not only or f.__name__ in only]:
        f()
