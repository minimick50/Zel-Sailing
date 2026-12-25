# The big set pieces: the Crimson Maw's fittings, the naval gun, the Sky Temple's
# isles and shrine, and Storm Isle (see sdfkit.py).
#   blender -b --python make_finale.py -- --only naval_gun,sky_isle_a
# Slots are dress.gd's: 0 stone, 1 dark stone, 2 moss, 3 wood, 4 dark wood, 5 glow,
# 6 leaf, 7 red, 8 brass, 9 paint, 10 ink, 11 iron, 12 shell, 13 straw, 15 white.
# Ship pieces are in the ship's own metres with y = 0 on the main deck.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_beasts import flat, tone, chunk, moss_on
from make_isles import grain, rough
from make_nature import weather
from sdfkit import _n, write_glb

STONE, DSTONE, MOSS, WOOD, DWOOD, GLOW, LEAF, RED, BRASS_, PAINT, INK, IRON, SHELL, STRAW = range(14)
WHITE_ = 15


# ------------------------------------------------------------------ helpers
class Raw:
    """Crisp joinery built face by face; each piece keeps its own brightness."""

    def __init__(self):
        self.bits = {}

    def tri(self, slot, P, N, T, tone_=1.0):
        self.bits.setdefault(slot, []).append((np.array(P, float), np.array(N, float), np.array(T, int), np.full(len(P), float(tone_))))

    def box(self, slot, c, half, bev=0.012, rot=None, t=1.0, basis=None):
        c, h = np.array(c, float), np.array(half, float)
        M = np.array(basis, float) if basis is not None else (rot_m(rot).T if rot is not None else np.eye(3))
        b = min(bev, h.min() * 0.6)
        P, N, T, at = [], [], [], {}
        for a in range(3):
            for s in (-1, 1):
                n = np.zeros(3)
                n[a] = s
                o = [i for i in range(3) if i != a]
                ids = {}
                for u in (-1, 1):
                    for v in (-1, 1):
                        q = np.zeros(3)
                        q[a] = s * h[a]
                        q[o[0]] = u * (h[o[0]] - b)
                        q[o[1]] = v * (h[o[1]] - b)
                        corner = [0, 0, 0]
                        corner[a], corner[o[0]], corner[o[1]] = s, u, v
                        ids[(u, v)] = len(P)
                        at[(tuple(corner), a)] = len(P)
                        P.append(q)
                        N.append(n)
                T += [(ids[(-1, -1)], ids[(1, -1)], ids[(1, 1)]), (ids[(-1, -1)], ids[(1, 1)], ids[(-1, 1)])]
        if b > 1e-5:
            for a in range(3):
                o = [i for i in range(3) if i != a]
                for u in (-1, 1):
                    for v in (-1, 1):
                        k0, k1 = [0, 0, 0], [0, 0, 0]
                        k0[a], k1[a] = -1, 1
                        for k in (k0, k1):
                            k[o[0]], k[o[1]] = u, v
                        A, B = at[(tuple(k0), o[0])], at[(tuple(k1), o[0])]
                        C, D = at[(tuple(k0), o[1])], at[(tuple(k1), o[1])]
                        T += [(A, B, D), (A, D, C)]
            for x in (-1, 1):
                for y in (-1, 1):
                    for z in (-1, 1):
                        T.append(tuple(at[((x, y, z), a)] for a in range(3)))
        P, N = np.array(P), np.array(N)
        T = self._wind(P, N, np.array(T))
        self.tri(slot, P @ M.T + c, N @ M.T, T, t)

    @staticmethod
    def _wind(P, N, T):
        fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        bad = (fn * N[T].sum(1)).sum(1) < 0
        T = T.copy()
        T[bad] = T[bad][:, ::-1]
        return T

    def sweep(self, slot, path, w, h, side=(1, 0, 0), t=1.0):
        """A squared rail along path; w across `side`, h across the other way."""
        P_ = np.array(path, float)
        tan = np.gradient(P_, axis=0)
        tan /= np.linalg.norm(tan, axis=1)[:, None]
        s = np.array(side, float)
        s = np.repeat(s[None], len(P_), 0) if s.ndim == 1 else s
        s = s - (s * tan).sum(1)[:, None] * tan
        s /= np.linalg.norm(s, axis=1)[:, None]
        up = np.cross(tan, s)
        P, N, T = [], [], []
        for a, n in ((1, s), (-1, s), (1, up), (-1, up)):
            k = len(P)
            m = up if n is s else s
            hw, hm = (w, h) if n is s else (h, w)
            for i in range(len(P_)):
                for e in (-1, 1):
                    P.append(P_[i] + n[i] * a * hw / 2 + m[i] * e * (hm / 2) * 0.86)
                    N.append(n[i] * a)
            for i in range(len(P_) - 1):
                T += [(k + 2 * i, k + 2 * i + 1, k + 2 * i + 3), (k + 2 * i, k + 2 * i + 3, k + 2 * i + 2)]
        m = 2 * len(P_)
        for f, g_ in ((0, 2), (0, 3), (1, 2), (1, 3)):
            sf = 1 if g_ == 2 else 0
            sg = 1 if f == 0 else 0
            for i in range(len(P_) - 1):
                a, b = f * m + 2 * i + sf, f * m + 2 * i + 2 + sf
                c, d = g_ * m + 2 * i + sg, g_ * m + 2 * i + 2 + sg
                T += [(a, b, d), (a, d, c)]
        for i, e in ((0, -1), (len(P_) - 1, 1)):
            k = len(P)
            for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                P.append(P_[i] + s[i] * x * w / 2 * 0.93 + up[i] * y * h / 2 * 0.93)
                N.append(tan[i] * e)
            T += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
        P, N, T = np.array(P), np.array(N), np.array(T)
        self.tri(slot, P, N, self._wind(P, N, T), t)

    def lathe(self, slot, c, prof, segs=8, basis=None, t=1.0):
        """prof: (radius, height) rows, spun about local +y."""
        M = np.array(basis, float) if basis is not None else np.eye(3)
        pr = np.array(prof, float)
        d = np.gradient(pr, axis=0)
        P, N, T = [], [], []
        for i, (r, y) in enumerate(pr):
            n = _n((d[i][1], -d[i][0]))
            for k in range(segs + 1):
                a = k * math.tau / segs
                P.append((math.cos(a) * r, y, math.sin(a) * r))
                N.append((math.cos(a) * n[0], n[1], math.sin(a) * n[0]))
        for i in range(len(pr) - 1):
            for k in range(segs):
                a, b = i * (segs + 1) + k, (i + 1) * (segs + 1) + k
                T += [(a, a + 1, b + 1), (a, b + 1, b)]
        P, N, T = np.array(P), np.array(N), np.array(T)
        self.tri(slot, P @ M.T + np.array(c, float), N @ M.T, self._wind(P, N, T), t)

    def into(self, m):
        for slot, bits in self.bits.items():
            P, N, T, C, k = [], [], [], [], 0
            for p, n, t, c in bits:
                P.append(p)
                N.append(n)
                T.append(t + k)
                C.append(c)
                k += len(p)
            c = np.concatenate(C)
            m.raw(np.vstack(P), np.vstack(N), np.vstack(T), slot, tone=lambda p, c=c: c)
        return m


def crag(a, b, ra, rb, n=6, spin=0.0):
    """A tapering many-sided shard of rock from a to b."""
    a, b = np.array(a, float), np.array(b, float)
    ax = _n(b - a)
    L = np.linalg.norm(b - a)
    u = _n(np.cross(ax, (0.3, 0.1, 1.0)))
    v = np.cross(ax, u)
    q_ = math.tau / n

    def fn(p):
        w = p - a
        y = w @ ax
        x, z = w @ u, w @ v
        t = np.clip(y / L, 0, 1)
        th = np.mod(np.arctan2(z, x) + spin, q_) - q_ / 2
        d = np.hypot(x, z) * np.cos(th) - (ra + (rb - ra) * t)
        return np.maximum(d * 0.9, np.maximum(-y, y - L))
    return F(fn)


def cracks(f, start, heading, length, seed, r0=0.014, step=0.05, fork=0.28, wild=0.55):
    """A branching crack that crawls over the surface of f."""
    g = np.random.default_rng(seed)
    out = []

    def crawl(p, d, left, r):
        while left > 0 and r > 0.0035:
            d = _n(d + g.normal(size=3) * wild)
            q = snap(f, np.array([p + d * step]), 0.3, 8)[0]
            r2 = max(r * 0.955, 0.0032)
            out.append(cap(tuple(p), tuple(q), r, r2))
            if g.random() < fork and left > step * 3:
                side = _n(np.cross(d, grad(f, q[None])[0]))
                crawl(q, _n(d + side * (1 if g.random() < 0.5 else -1) * 1.1), left * 0.55, r * 0.72)
            d = _n(q - p)
            p, r, left = q, r2, left - step
    crawl(snap(f, np.array([start], float), 0.3, 10)[0], np.array(heading, float), length, r0)
    return out


# ------------------------------------------------------------------ the gun
def naval_gun():
    """A long ship's gun. The origin is its trunnions; the muzzle is at z -1.28."""
    m = Model("naval_gun")
    prof = [(0, 0.62), (0.050, 0.615), (0.075, 0.560), (0.060, 0.505), (0.050, 0.480), (0.120, 0.460), (0.225, 0.430), (0.245, 0.395), (0.245, 0.345), (0.232, 0.325), (0.226, 0.0), (0.212, -0.02), (0.205, -0.36), (0.188, -0.38), (0.150, -1.02), (0.152, -1.06), (0.185, -1.16), (0.205, -1.225), (0.200, -1.280), (0, -1.280)]
    tube = rev((0, 0, 0), prof, 0.004).rot((90, 0, 0))
    tube = cut(tube, cyl((0, 0, -1.1), 0.095, 0.30, axis="z"), 0.012)
    m.add(tube, IRON, None, 0.0165, 1500, tone=lambda p: 0.98 + 0.20 * sm(-0.2, 0.25, p[:, 1]))
    m.add(cyl((0, 0, -0.92), 0.097, 0.02, axis="z"), INK, None, 0.0165, 60)
    m.add(cyl((0, -0.04, 0.02), 0.062, 0.335, 0.012, "x"), IRON, None, 0.0150, 260)
    rings = [tor((0, 0, z), r, 0.022, "z") for z, r in ((0.335, 0.238), (-0.01, 0.222), (-0.37, 0.199), (-1.035, 0.153))]
    m.add(U(*rings), BRASS_, None, 0.0125, 1300)
    # Lifting dolphins, a touch hole and the crowned mark of the Redsail.
    dol = [lock([(s * 0.085, 0.165, -0.24), (s * 0.090, 0.262, -0.16), (s * 0.090, 0.262, -0.06), (s * 0.085, 0.180, 0.02)], [0.024, 0.020, 0.020, 0.024], n=10) for s in (-1, 1)]
    m.add(U(*dol, box((0, 0.236, 0.235), (0.040, 0.016, 0.055), 0.008), k=0.01), BRASS_, None, 0.0105, 520)
    m.bake(reach=0.3).save()


def gun_carriage():
    """Its truck carriage; the trunnions sit at (0, 0.75, 0) and the wheels on y 0."""
    m = Model("gun_carriage")
    side = [(-0.62, 0.20), (-0.62, 0.52), (-0.42, 0.56), (-0.30, 0.74), (0.12, 0.74), (0.16, 0.60), (0.36, 0.58), (0.38, 0.45), (0.58, 0.43), (0.60, 0.30), (0.80, 0.28), (0.82, 0.16), (0.40, 0.17), (0.20, 0.25), (-0.10, 0.25), (-0.28, 0.17)]
    cheek = cut(ext((0.285, 0, 0), side, 0.055, 0.012, "x"), cyl((0.285, 0.73, 0.02), 0.075, 0.1, axis="x")).sym()
    m.add(grain(cheek, 0.003, 60.0), RED, None, 0.0155, 1100, tone=tone(0.80, 1.05, 0.1, 0.75))
    bed = U(box((0, 0.235, 0.12), (0.26, 0.035, 0.58), 0.01), box((0, 0.40, -0.46), (0.25, 0.10, 0.05), 0.01), box((0, 0.155, -0.40), (0.42, 0.055, 0.065), 0.01), box((0, 0.155, 0.52), (0.42, 0.055, 0.065), 0.01), ext((0, 0.34, 0.40), [(-0.24, -0.08), (0.26, -0.08), (0.26, 0.10)], 0.12, 0.008, "x"))
    m.add(bed, DWOOD, None, 0.0165, 700)
    wh = [cyl((0.425, 0.155, z), 0.155, 0.050, 0.012, "x") for z in (-0.40, 0.52)]
    m.add(U(*wh).sym(), WOOD, None, 0.0155, 900, tone=flat(0.86))
    m.add(U(*[tor((0.425, 0.155, z), 0.150, 0.017, "x") for z in (-0.40, 0.52)], *[cyl((0.480, 0.155, z), 0.035, 0.018, 0.006, "x") for z in (-0.40, 0.52)]).sym(), IRON, None, 0.0120, 1000)
    straps = U(*[box((0.285, y, z), (0.063, h, w), 0.004) for y, z, h, w in ((0.50, -0.50, 0.07, 0.022), (0.44, 0.27, 0.15, 0.022), (0.765, 0.02, 0.018, 0.13))])
    m.add(straps.sym(), IRON, None, 0.0110, 520)
    # The breeching rope, slack behind the breech and made fast at both sides.
    rope = lock([(0.36, 0.42, -0.36), (0.44, 0.34, 0.20), (0.34, 0.36, 0.72), (0.0, 0.46, 0.86), (-0.34, 0.36, 0.72), (-0.44, 0.34, 0.20), (-0.36, 0.42, -0.36)], [0.026] * 7, n=30)
    m.add(rope.plus(lambda p: 0.004 * np.sin((p[:, 0] + p[:, 2] + p[:, 1]) * 90)), STRAW, None, 0.0125, 800)
    m.bake(reach=0.35, ground=0.0).save()


# ------------------------------------------------------------------ the Maw
def _half(y):
    if y > 0.32:
        return max(0.5 * (1 - ((y - 0.32) / 0.18) ** 2) ** 0.5 if y < 0.5 else 0.0, 0.02)
    return 0.5 - 0.06 * ((-0.35 - y) / 0.15) ** 2 if y < -0.35 else 0.5


def _deck_h(y):
    return 0.5 + 0.1 * max(0.0, (y - 0.15) / 0.35) ** 2 + 0.05 * max(0.0, (-0.25 - y) / 0.25) ** 2


def _keel_h(y):
    return -0.5 + 0.55 * max(0.0, (y - 0.25) / 0.25) ** 2 + 0.12 * max(0.0, (-0.3 - y) / 0.2) ** 2


def hull_at(z, u, off=0.0):
    """A point on the Maw's side (+x) at ship z; u runs 0 keel to 1 deck edge. Also its outward normal."""
    y = -(z + 1.6) / 27.0

    def at(v):
        th = v * math.pi / 2
        zt, zb = _deck_h(y), _keel_h(y)
        return np.array((_half(y) * math.sin(th) ** 0.55 * 7.0, (zb + (zt - zb) * (1 - math.cos(th)) ** 0.8) * 4.6 - 2.3, z))
    a, b = at(max(u - 0.02, 0.0)), at(min(u + 0.02, 1.0))
    t = _n(b - a)
    n = np.array((t[1], -t[0], 0.0))
    n = n if n[0] > 0 else -n
    return at(u) + n * off, n, t


def _hull_u(z, y):
    lo, hi = 0.05, 1.0
    for _ in range(30):
        mid = (lo + hi) / 2
        if hull_at(z, mid)[0][1] < y:
            lo = mid
        else:
            hi = mid
    return lo


def _planks(r, g, x0, x1, z0, z1, y, w, width=None, t0=1.0, slot=WOOD):
    """Boards running fore and aft with staggered butts and trenail heads."""
    n = max(1, int(round((x1 - x0) / w)))
    w = (x1 - x0) / n
    for i in range(n):
        a, b = x0 + i * w, x0 + (i + 1) * w
        z = z0 - g.random() * 2.6
        while z < z1:
            e = z + 2.6 + g.random() * 1.6
            s0, s1 = max(z, z0), min(e, z1)
            z = e
            if width is not None:
                # Follow the taper of the hull.
                cx = max(abs(a), abs(b))
                while s0 < s1 and width(s0) < cx:
                    s0 += 0.1
            if s1 - s0 < 0.25:
                continue
            t = t0 * (0.90 + 0.22 * g.random())
            gp, dp = 0.012, 0.022
            top = [(a + gp, y, s0 + gp), (b - gp, y, s0 + gp), (b - gp, y, s1 - gp), (a + gp, y, s1 - gp)]
            low = [(a, y - dp, s0), (b, y - dp, s0), (b, y - dp, s1), (a, y - dp, s1)]
            P = np.array(top + low, float)
            N = np.array([(0, 1, 0)] * 4 + [_n((sx, 0.9, sz * 0.4)) for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
            T = [(0, 1, 2), (0, 2, 3)] + [q for k in range(4) for q in ((k, (k + 1) % 4, 4 + (k + 1) % 4), (k, 4 + (k + 1) % 4, 4 + k))]
            r.tri(slot, P, N, Raw._wind(P, N, np.array(T)), t)
            for zz in (s0 + 0.09, s1 - 0.09):
                for xx in (a + w * 0.27, b - w * 0.27):
                    q = np.array([(xx - 0.013, y + 0.002, zz - 0.013), (xx + 0.013, y + 0.002, zz - 0.013), (xx + 0.013, y + 0.002, zz + 0.013), (xx - 0.013, y + 0.002, zz + 0.013)])
                    r.tri(INK, q, np.tile((0, 1.0, 0), (4, 1)), Raw._wind(q, np.tile((0, 1.0, 0), (4, 1)), np.array([(0, 1, 2), (0, 2, 3)])), 2.0)


def _grating(r, x, z, hx, hz, y):
    r.box(INK, (x, y + 0.004, z), (hx, 0.002, hz), 0.0)
    n, k = int(hx * 2 / 0.16), int(hz * 2 / 0.16)
    for i in range(1, n):
        r.box(DWOOD, (x - hx + i * 2 * hx / n, y + 0.020, z), (0.026, 0.016, hz), 0.006, t=1.10)
    for i in range(1, k):
        r.box(DWOOD, (x, y + 0.026, z - hz + i * 2 * hz / k), (hx, 0.012, 0.022), 0.005, t=1.0)
    for s in (-1, 1):
        r.box(DWOOD, (x + s * (hx + 0.05), y + 0.020, z), (0.065, 0.034, hz + 0.11), 0.016, t=1.25)
        r.box(DWOOD, (x, y + 0.020, z + s * (hz + 0.05)), (hx, 0.034, 0.065), 0.016, t=1.25)


def maw_deck():
    m = Model("maw_deck")
    r = Raw()
    g = np.random.default_rng(8)
    under = lambda y, x, z0, z1: r.box(INK, (0, y - 0.045, (z0 + z1) / 2), (x, 0.01, (z1 - z0) / 2), 0.0)
    under(0.03, 3.05, -10.8, 6.45)
    _planks(r, g, 0.13, 2.98, -10.76, 6.42, 0.030, 0.238)
    _planks(r, g, -2.98, -0.13, -10.76, 6.42, 0.030, 0.238)
    _planks(r, g, -0.13, 0.13, -10.76, 6.42, 0.036, 0.26, t0=0.80)
    _grating(r, 0, 3.6, 0.95, 1.15, 0.030)
    _grating(r, 0, -8.7, 0.70, 0.75, 0.030)
    # Quarterdeck and foredeck.
    under(0.83, 3.05, 6.40, 11.75)
    _planks(r, g, -2.98, 2.98, 6.46, 11.75, 0.830, 0.238)
    wide = lambda z: _half(-(z + 1.6) / 27.0) * 7.0 - 0.25
    y0 = 0.34
    P = [(s * max(wide(z), 0.02), y0 - 0.03, z) for z in np.linspace(-14.9, -10.75, 9) for s in (-1, 1)]
    T = [q for i in range(8) for q in ((2 * i, 2 * i + 1, 2 * i + 3), (2 * i, 2 * i + 3, 2 * i + 2))]
    P, N = np.array(P), np.tile((0, 1.0, 0), (18, 1))
    r.tri(INK, P, N, Raw._wind(P, N, np.array(T)))
    _planks(r, g, -3.09, 3.09, -14.85, -10.75, y0, 0.238, wide)
    r.into(m).bake(reach=0.10, strength=0.8).save()


def _baluster(r, x, y0, y1, z, t=1.0):
    h = y1 - y0
    r.lathe(DWOOD, (x, y0, z), [(0.050, 0), (0.030, 0.18 * h), (0.056, 0.46 * h), (0.028, 0.80 * h), (0.046, h)], 6, t=t)


GUNS = {1: (-5.0, 3.0), -1: (-1.0,)}


def maw_trim():
    """Everything that hangs on her hull: wales, gold lines, gunports, rails and stem."""
    m = Model("maw_trim")
    r = Raw()
    zs = np.concatenate((np.linspace(11.7, -9.5, 14), np.linspace(-10.2, -14.9, 12)))
    for s in (1, -1):
        sd = np.array((s, 1, 1))
        run = lambda u, off: [hull_at(z, u, off)[0] * sd for z in zs]
        side = lambda u: [hull_at(z, u)[1] * sd for z in zs]
        r.sweep(BRASS_, run(0.832, 0.05), 0.09, 0.085, side(0.832))
        r.sweep(DWOOD, run(0.640, 0.05), 0.13, 0.20, side(0.640), 0.85)
        r.sweep(DWOOD, run(0.520, 0.05), 0.12, 0.17, side(0.520), 0.78)
        # Gunports, their lids propped on a crack of furnace light.
        for z in (8.3, 5.7, 3.1, 0.5, -2.1, -4.7, -7.3):
            u = _hull_u(z, -1.46)
            p, n, t = hull_at(z, u)
            n, t = n * sd, t * sd
            ax = np.array((0, 0, 1.0))
            B = np.stack((ax, t, n), 1)
            r.box(GLOW, p + n * 0.05, (0.29, 0.27, 0.02), 0.0, basis=B, t=0.85)
            for q in (-1, 1):
                r.box(DWOOD, p + n * 0.07 + ax * 0.34 * q, (0.055, 0.36, 0.055), 0.015, basis=B, t=1.15)
                r.box(DWOOD, p + n * 0.07 + t * 0.32 * q, (0.38, 0.055, 0.055), 0.015, basis=B, t=1.15)
            a = math.radians(33)
            t2, n2 = _n(t * math.cos(a) - n * math.sin(a)), _n(n * math.cos(a) + t * math.sin(a))
            B2 = np.stack((ax, t2, n2), 1)
            hinge = p + n * 0.13 + t * 0.30
            c = hinge - t2 * 0.31
            r.box(RED, c, (0.31, 0.31, 0.035), 0.014, basis=B2)
            for q in (-1, 1):
                r.box(BRASS_, c + ax * 0.17 * q + n2 * 0.035 + t2 * 0.06, (0.028, 0.24, 0.012), 0.005, basis=B2)
            r.box(BRASS_, c - t2 * 0.20 + n2 * 0.035, (0.07, 0.03, 0.014), 0.006, basis=B2)
        # Bulwark cap on turned posts, left open over each gun.
        x = 3.36
        free = [z for z in np.linspace(-10.3, 5.9, 26) if all(abs(z - q) > 0.44 for q in GUNS[s])]
        lift = lambda z: 0.64 + 0.46 * max(0.0, (-(z + 1.6) / 27.0 - 0.15) / 0.35) ** 2
        for z in free:
            _baluster(r, s * x, lift(z) - 0.02, 0.96, z, 1.15)
        r.sweep(WOOD, [(s * x, 1.0, z) for z in np.linspace(6.5, -10.8, 9)], 0.30, 0.09, (1, 0, 0), 0.92)
        r.sweep(DWOOD, [(s * 3.12, 0.085, z) for z in np.linspace(6.5, -10.8, 6)], 0.20, 0.15, (1, 0, 0), 1.0)
        r.sweep(DWOOD, [(s * 3.12, 0.90, z) for z in np.linspace(6.6, 11.4, 4)], 0.20, 0.13, (1, 0, 0), 1.0)
        # Quarterdeck: a red panelled bulwark a step higher, with its own rail.
        r.box(RED, (s * 3.34, 0.92, 9.15), (0.085, 0.36, 2.62), 0.02)
        for z in np.linspace(6.62, 11.68, 6):
            r.box(DWOOD, (s * 3.35, 0.95, z), (0.125, 0.42, 0.085), 0.02, t=1.1)
        for z in np.linspace(7.13, 11.17, 5):
            r.lathe(BRASS_, (s * 3.44, 0.92, z), [(0.0, -0.02), (0.15, -0.015), (0.16, 0.0), (0.12, 0.02), (0.10, 0.012), (0.05, 0.03), (0, 0.045)], 10, basis=np.stack(((0, 0, 1.0), (s, 0, 0), (0, 1.0, 0)), 1))
        r.sweep(BRASS_, [(s * 3.36, 1.30, z) for z in (6.45, 9.1, 11.85)], 0.30, 0.07)
        for z in np.linspace(6.75, 11.3, 10):
            _baluster(r, s * 3.36, 1.32, 1.76, z, 1.15)
        r.sweep(WOOD, [(s * 3.36, 1.80, z) for z in (6.45, 9.1, 11.9)], 0.30, 0.09, (1, 0, 0), 0.92)
        r.lathe(BRASS_, (s * 3.36, 1.84, 6.62), [(0.09, 0), (0.05, 0.05), (0.11, 0.16), (0.10, 0.24), (0.03, 0.33), (0, 0.35)], 9)
        r.lathe(BRASS_, (s * 3.36, 1.04, -10.75), [(0.09, 0), (0.05, 0.05), (0.11, 0.16), (0.10, 0.24), (0.03, 0.33), (0, 0.35)], 9)
        # Channels and deadeyes where the shrouds come down.
        for zm in (-6.5, 0.5):
            r.box(DWOOD, (s * 3.66, 0.52, zm), (0.17, 0.045, 1.55), 0.015, t=1.0)
            for dz in (-1.2, 0.0, 1.2):
                r.lathe(DWOOD, (s * 3.42, 1.10, zm + dz), [(0, -0.09), (0.06, -0.07), (0.075, 0.0), (0.06, 0.07), (0, 0.09)], 8, t=1.3)
    # The break of the quarterdeck.
    r.box(DWOOD, (0, 0.42, 6.40), (3.05, 0.40, 0.03), 0.01, t=0.95)
    for x in np.linspace(-2.45, 2.45, 6):
        r.box(RED, (x, 0.42, 6.365), (0.40, 0.27, 0.025), 0.018)
        o = 0.13
        r.box(BRASS_, (x, 0.42, 6.335), (o, o, 0.012), 0.006, rot=(0, 0, 45))
    r.box(BRASS_, (0, 0.79, 6.37), (3.08, 0.045, 0.075), 0.02)
    r.box(DWOOD, (0, 0.06, 6.35), (3.05, 0.06, 0.06), 0.02)
    # The break of the foredeck and its rail.
    r.box(DWOOD, (0, 0.18, -10.80), (3.10, 0.20, 0.05), 0.015)
    for x in np.linspace(-3.0, 3.0, 13):
        _baluster(r, x, 0.36, 0.96, -10.80, 1.15)
    r.sweep(WOOD, [(-3.3, 1.0, -10.8), (0, 1.0, -10.8), (3.3, 1.0, -10.8)], 0.24, 0.09, (0, 0, 1), 0.92)
    # The stem, which also closes the seam where her two sides meet.
    stem = [(0, _keel_h(y) * 4.6 - 2.3 + 0.05, -y * 27.0 - 1.6 - 0.02) for y in np.linspace(0.20, 0.498, 14)] + [(0, y, -15.14) for y in (-1.6, -0.9, -0.2, 0.5, 1.1)]
    r.sweep(DWOOD, stem, 0.34, 0.42, (1, 0, 0), 0.8)
    r.into(m).bake(reach=0.45).save()


def maw_stern():
    """Her transom, facing +z: three lit windows, a gallery, and a gilded skull and anchors. y 0 is
    the main deck and z 0 the end of the hull; sculpted small and scaled up 2.3 in game."""
    K = 1 / 2.3
    m = Model("maw_stern")
    A = lambda f, slot, vox=0.040, tris=800, t=None, box_=None: m.add(f.scale(K), slot, None, vox * K, tris, tone=(lambda p, t=t: t(p / K)) if t else None, lo=None if box_ is None else tuple(np.array(box_[0]) * K), hi=None if box_ is None else tuple(np.array(box_[1]) * K))
    half = [(0, -2.75), (2.30, -2.75), (2.72, -2.2), (3.02, -1.2), (3.22, 0.0), (3.42, 0.9), (3.50, 1.86), (3.20, 1.95), (2.70, 1.98), (2.05, 2.16), (1.45, 2.62), (0.80, 3.00), (0, 3.12)]
    full = half + [(-x, y) for x, y in reversed(half[1:-1])]
    wins = [(-1.72, 0.95), (0.0, 1.12), (1.72, 0.95)]

    def arch(cx, h, grow, z0, z1):
        w = 0.50
        a = box((cx, -0.95 + h / 2 - 0.10, (z0 + z1) / 2), (w + grow, h / 2 + 0.10 + grow, (z1 - z0) / 2))
        b = cyl((cx, -0.95 + h, (z0 + z1) / 2), w + grow, (z1 - z0) / 2, axis="z")
        return a | b
    board = ext((0, 0, 0.13), full, 0.13, 0.03)
    board = board.plus(lambda p: 0.018 * (np.abs(np.sin(p[:, 1] * math.pi / 0.30)) < 0.10))
    holes = U(*[arch(c, h, 0.0, -0.2, 0.4) for c, h in wins])
    A(cut(board, holes), DWOOD, 0.046, 2400, lambda p: 0.90 + 0.10 * np.sin(np.floor(p[:, 1] / 0.30) * 2.3), ((-3.7, -2.9, -0.1), (3.7, 3.3, 0.4)))
    A(U(*[arch(c, h, 0.02, 0.04, 0.10) for c, h in wins]), GLOW, 0.040, 420, lambda p: 0.72 + 0.34 * sm(1.0, -1.0, p[:, 1]))
    bars = []
    for c, h in wins:
        bars += [box((c + dx, -0.4, 0.13), (0.024, 1.1, 0.035)) for dx in (-0.17, 0.17)] + [box((c, y, 0.13), (0.52, 0.024, 0.035)) for y in (-0.62, -0.22, 0.18)]
    A(both(U(*bars), U(*[arch(c, h, 0.02, 0.0, 0.3) for c, h in wins])), DWOOD, 0.032, 900)
    fr = U(*[cut(arch(c, h, 0.13, 0.20, 0.36), arch(c, h, 0.0, 0.0, 0.6)) for c, h in wins])
    A(fr.grow(-0.005), BRASS_, 0.034, 1300)
    A(U(*[ell((c, -0.95 + h + 0.60, 0.34), (0.13, 0.15, 0.10)) for c, h in wins], *[box((c, -1.14, 0.36), (0.68, 0.05, 0.14), 0.03) for c, h in wins]), BRASS_, 0.036, 520)
    # Red friezes above and below, edged in gold.
    inside = lambda g: outline(full).grow(-g)
    A(both(both(box((0, 0.98, 0.26), (4, 0.30, 0.05)), inside(0.12)), box((0, 0, 0), (9, 9, 0.31), 0.0)), RED, 0.040, 300)
    A(both(U(box((0, 1.34, 0.30), (4, 0.050, 0.08), 0.03), box((0, 0.63, 0.30), (4, 0.050, 0.08), 0.03)), inside(0.04)), BRASS_, 0.034, 500)
    rim = both(cut(outline(full).grow(0.06), outline(full).grow(-0.10)), F(lambda p: np.abs(p[:, 2] - 0.25) - 0.10))
    A(both(rim, above(0.60)), BRASS_, 0.036, 1500, None, ((-3.8, 0.4, 0.0), (3.8, 3.4, 0.5)))
    # The gallery under the windows.
    ga = lambda p: 0.62 - 0.045 * p[:, 0] ** 2
    slab_ = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - 2.86, p[:, 2] - 0.26 - ga(p)), np.maximum(-p[:, 2], np.abs(p[:, 1] + 1.98) - 0.085)))
    A(slab_, DWOOD, 0.040, 420, flat(1.15))
    A(both(slab_.grow(0.035), band(-2.02, -1.94)), BRASS_, 0.036, 600)
    bal = [cap((x, -1.92, 0.24 + 0.62 - 0.045 * x * x - 0.05), (x, -1.40, 0.24 + 0.62 - 0.045 * x * x - 0.05), 0.050, 0.036) for x in np.linspace(-2.74, 2.74, 19)]
    bal += [cap((s * 2.76, -1.92, z), (s * 2.76, -1.40, z), 0.050, 0.036) for s in (-1, 1) for z in (0.32,)]
    A(U(*bal), WOOD, 0.036, 1300)
    top = lock([(-2.78, -1.36, 0.22), (-2.80, -1.36, 0.50), (-1.6, -1.36, 0.70), (0, -1.36, 0.82), (1.6, -1.36, 0.70), (2.80, -1.36, 0.50), (2.78, -1.36, 0.22)], [0.062] * 7, n=30)
    A(top, BRASS_, 0.036, 700)
    # Carved knees holding it up, and long scrolls down the corners.
    knee = [lock([(x, -2.95, 0.22), (x, -2.55, 0.42), (x, -2.10, 0.74 - 0.045 * x * x)], [0.05, 0.09, 0.10], n=10) for x in (-2.0, -0.7, 0.7, 2.0)]
    A(U(*knee), BRASS_, 0.038, 700)

    def scroll(s):
        pts = [(s * (3.22 + 0.10 * math.sin(k * 0.8)), 1.45 - 0.36 * k, 0.30) for k in range(8)]
        sp = [(s * (3.20 - 0.24 + 0.24 * math.cos(a) * (1 - a / 9)), 1.62 + 0.24 * math.sin(a) * (1 - a / 9), 0.32) for a in np.linspace(0, 6.6, 12)]
        return U(lock(pts, [0.11, 0.10, 0.12, 0.09, 0.11, 0.08, 0.08, 0.03], n=24), lock(sp, [0.10, 0.085, 0.07, 0.05], n=22), k=0.04)
    A(scroll(1) | scroll(-1), BRASS_, 0.036, 1700)
    # The crest.
    cy_ = 2.16
    an = []
    for s in (-1, 1):
        a = lock([(-0.62 * s, cy_ - 0.62, 0.40), (0, cy_ - 0.02, 0.36), (0.66 * s, cy_ + 0.62, 0.40)], [0.060, 0.060, 0.050], n=6)
        o = np.array((-0.62 * s, cy_ - 0.62, 0.40))
        fl = lock([tuple(o + (-0.16 * s, 0.38, 0)), tuple(o + (-0.14 * s, 0.08, 0.03)), tuple(o), tuple(o + (0.10 * s, -0.12, 0.03)), tuple(o + (0.40 * s, -0.12, 0))], [0.03, 0.062, 0.075, 0.062, 0.03], n=16)
        st_ = cap(tuple(np.array((0.44 * s, cy_ + 0.42, 0.38)) + (0.17 * s, -0.17, 0)), tuple(np.array((0.44 * s, cy_ + 0.42, 0.38)) - (0.17 * s, -0.17, 0)), 0.042)
        ri = tor((0.74 * s, cy_ + 0.70, 0.40), 0.085, 0.030, "z")
        an += [a, fl, st_, ri]
    A(U(*an, k=0.02), BRASS_, 0.032, 2000, flat(0.86))
    sk = U(ell((0, cy_ + 0.12, 0.42), (0.44, 0.43, 0.30)), ell((0, cy_ - 0.22, 0.47), (0.27, 0.19, 0.22)), ell((0.24, cy_ - 0.06, 0.55), (0.13, 0.09, 0.12)).sym(), k=0.09)
    eyes = U(ell((0.165, cy_ + 0.06, 0.70), (0.115, 0.125, 0.16), (0, 0, -8)).sym(), lock([(0, cy_ - 0.04, 0.72), (0.04, cy_ - 0.15, 0.72)], [0.02, 0.05], n=4).sym())
    teeth = U(*[box((x, cy_ - 0.36, 0.66), (0.012, 0.09, 0.14)) for x in (-0.15, -0.075, 0, 0.075, 0.15)])
    A(cut(cut(sk, eyes, 0.03), teeth, 0.01), BRASS_, 0.026, 2400, lambda p: 1.02 + 0.12 * sm(cy_ - 0.2, cy_ + 0.5, p[:, 1]))
    A(both(eyes, sk.grow(-0.05)), RED, 0.030, 260, flat(1.1))
    # Rudder.
    A(both(ext((0, -3.6, 0.22), [(-0.16, -1.2), (0.16, -1.2), (0.16, 0.7), (-0.16, 0.7)], 0.20, 0.03), above(-4.7)), DWOOD, 0.050, 200, flat(0.8), ((-0.4, -4.9, -0.2), (0.4, -2.7, 0.7)))
    m.bake(reach=0.35).save()


def _billow(x, z):
    belly = (1 - (2 * x) ** 2) * (1 - (2 * z) ** 2 * 0.7) * 0.14 * (1.15 - z * 0.3)
    foot = (1 - (2 * x) ** 2) * 0.05 * max(0.0, -z * 2) ** 2
    return np.array((x, z - foot, -belly))


def _sail_n(x, z):
    e = 0.01
    return _n(np.cross(_billow(x + e, z) - _billow(x - e, z), _billow(x, z + e) - _billow(x, z - e)))


def maw_sail():
    """The big sail with its foot shot to rags. Same frame and UVs as sail_billow."""
    N_, M_ = 48, 14
    rip = lambda x: max([0.0] + [d * max(0.0, 1 - abs(x - c) / w) for c, d, w in ((-0.33, 0.26, 0.035), (-0.12, 0.10, 0.05), (0.09, 0.19, 0.030), (0.31, 0.13, 0.055), (0.45, 0.24, 0.04))])
    rag = lambda x: 0.022 + 0.018 * math.sin(x * 61) + 0.014 * math.sin(x * 113 + 1) + rip(x)
    P, N, UV, T = [], [], [], []
    for i in range(N_ + 1):
        x = i / N_ - 0.5
        lo = -0.5 + max(rag(x), 0.0)
        for j in range(M_ + 1):
            z = lo + (0.5 - lo) * (j / M_)
            P.append(_billow(x, z))
            N.append(_sail_n(x, z))
            UV.append((x + 0.5, 0.5 - z))
    for i in range(N_):
        for j in range(M_):
            a, b = i * (M_ + 1) + j, (i + 1) * (M_ + 1) + j
            T += [(a, b, b + 1), (a, b + 1, a + 1)]
    P, N, UV = np.array(P), np.array(N), np.array(UV)
    C = np.full((len(P), 4), 255, np.uint8)
    write_glb(os.path.join(OUT, "maw_sail.glb"), "maw_sail", P, N, np.array(T), C, UV, None, None, {})
    print("  maw_sail: %d verts" % len(P))


def maw_patches():
    """Canvas patches with big stitches, lying on both faces of that sail."""
    m = Model("maw_patches")
    r = Raw()
    for cx, cz, w, h, a, slot in ((-0.31, 0.27, 0.075, 0.060, 9, STRAW), (0.33, 0.06, 0.060, 0.085, -7, DWOOD), (0.24, 0.33, 0.050, 0.045, 14, SHELL), (-0.36, -0.07, 0.055, 0.060, -12, DWOOD), (0.02, -0.30, 0.085, 0.040, 5, STRAW)):
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        for f in (-1, 1):
            def on_(u, v, lift):
                x, z = cx + (u * w * ca - v * h * sa), cz + (u * w * sa + v * h * ca) * 1.32
                n = _sail_n(x, z)
                n = n if n[2] * f > 0 else -n
                return _billow(x, z) + np.array((0, 0, f * lift)), n
            K_ = 5
            P, N = zip(*[on_(2 * i / K_ - 1 + 0.03 * math.sin(j * 7 + i * 3), 2 * j / K_ - 1 + 0.03 * math.sin(i * 5 + j), 0.006) for i in range(K_ + 1) for j in range(K_ + 1)])
            T = [q for i in range(K_) for j in range(K_) for q in ((i * (K_ + 1) + j, (i + 1) * (K_ + 1) + j, (i + 1) * (K_ + 1) + j + 1), (i * (K_ + 1) + j, (i + 1) * (K_ + 1) + j + 1, i * (K_ + 1) + j + 1))]
            r.tri(slot, P, N, Raw._wind(np.array(P), np.array(N), np.array(T)))
            for e in range(4):
                for k in range(5):
                    c = -0.8 + 0.4 * k
                    d = ((c, 0.92), (c, -0.92), (0.92, c), (-0.92, c))[e]
                    l_, t_ = (0.04, 0.15) if e < 2 else (0.15, 0.04)
                    q = [on_(d[0] + x * l_, d[1] + y * t_, 0.009) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                    P, N = np.array([v[0] for v in q]), np.array([v[1] for v in q])
                    r.tri(INK, P, N, Raw._wind(P, N, np.array([(0, 1, 2), (0, 2, 3)])), 1.6)
    r.into(m).save()


def rope_coil():
    m = Model("rope_coil")
    pts = []
    for k in range(76):
        a = k * 0.42
        lay = k / 76.0
        pts.append((math.cos(a) * (0.36 - 0.05 * math.sin(lay * 9)), 0.045 + 0.20 * lay, math.sin(a) * (0.36 - 0.05 * math.sin(lay * 9))))
    pts += [(0.30, 0.20, 0.42), (0.52, 0.05, 0.50), (0.70, 0.04, 0.30)]
    f = lock(pts, [0.047] * 8, n=150)
    m.add(f.plus(lambda p: 0.005 * np.sin(np.arctan2(p[:, 2], p[:, 0]) * 46 + p[:, 1] * 60)), STRAW, None, 0.0170, 2200, tone=lambda p: 0.94 + 0.07 * np.sin(p[:, 1] * 70))
    m.bake(reach=0.25, ground=0.0).save()


def captains_table():
    """Redmane's table: a chart pinned with a dagger, a lamp, a tankard and his winnings."""
    m = Model("captains_table")
    m.add(grain(box((0, 0.76, 0), (0.92, 0.040, 0.46), 0.016), 0.004, 44.0, 2), WOOD, None, 0.0180, 420)
    legs = [rev((x, 0, z), [(0, 0), (0.055, 0), (0.060, 0.08), (0.032, 0.14), (0.062, 0.36), (0.036, 0.60), (0.060, 0.66), (0.060, 0.74), (0, 0.74)], 0.004) for x in (-0.76, 0.76) for z in (-0.33, 0.33)]
    m.add(U(*legs, box((0, 0.13, 0), (0.76, 0.028, 0.030), 0.01), box((0, 0.68, 0), (0.80, 0.055, 0.36), 0.012)), DWOOD, None, 0.0170, 1300, tone=flat(1.15))
    chart = F(lambda p: np.maximum(np.abs(p[:, 1] - 0.812 - 0.030 * sm(0.34, 0.50, np.abs(p[:, 0] + 0.10)) - 0.004 * np.sin(p[:, 2] * 14)) - 0.006, np.maximum(np.abs(p[:, 0] + 0.10) - 0.50, np.abs(p[:, 2]) - 0.32)))
    m.add(chart, SHELL, None, 0.0110, 700)
    P = lambda x, z: (x - 0.10, 0.823, z)
    route = [cap(P(*a), P(*b), 0.007) for a, b in (((-0.34, 0.20), (-0.26, 0.10)), ((-0.20, 0.05), (-0.10, 0.04)), ((-0.02, 0.05), (0.06, -0.02)), ((0.10, -0.07), (0.16, -0.14)))]
    m.add(U(*route, cap(P(0.18, -0.24), P(0.26, -0.16), 0.010), cap(P(0.26, -0.24), P(0.18, -0.16), 0.010)), RED, None, 0.0085, 420)
    m.add(U(ell(P(-0.16, -0.14), (0.10, 0.010, 0.07)), ell(P(0.02, 0.20), (0.08, 0.010, 0.05)), ell(P(0.30, 0.10), (0.06, 0.010, 0.09))), PAINT, None, 0.0090, 260)
    m.add(U(cap((0.14, 0.80, -0.20), (0.18, 0.98, -0.23), 0.004, 0.018), k=0.0), IRON, None, 0.0085, 200, tone=flat(2.2))
    m.add(U(cap((0.155, 0.985, -0.29), (0.205, 0.985, -0.17), 0.013), cap((0.18, 0.99, -0.23), (0.200, 1.10, -0.245), 0.017), ell((0.203, 1.115, -0.247), 0.024)), BRASS_, None, 0.0090, 360)
    m.add(U(rev((0.62, 0.80, 0.18), [(0, 0), (0.085, 0), (0.075, 0.18), (0, 0.18)], 0.004), tor((0.71, 0.89, 0.18), 0.050, 0.013, "z")), WOOD, None, 0.0110, 420, tone=flat(0.8))
    m.add(tor((0.62, 0.84, 0.18), 0.084, 0.009) | tor((0.62, 0.95, 0.18), 0.079, 0.009), IRON, None, 0.0085, 420)
    coins = [cyl((0.52 + 0.075 * (k % 3) - 0.02 * (k // 3), 0.812 + 0.010 * h, -0.10 - 0.075 * (k // 3)), 0.034, 0.009, 0.003) for k in range(8) for h in range(0, 2 + 2 * (k * 5 % 4), 2)]
    m.add(U(*coins), BRASS_, None, 0.0090, 900)
    m.add(U(rev((-0.72, 0.80, 0.16), [(0, 0), (0.095, 0), (0.095, 0.020), (0.045, 0.035), (0.045, 0.055), (0, 0.055)], 0.003), rev((-0.72, 1.06, 0.16), [(0, 0.10), (0.022, 0.085), (0.085, 0.0), (0.070, -0.012), (0, -0.012)], 0.003), *[cap((-0.72 + 0.065 * math.cos(a), 0.83, 0.16 + 0.065 * math.sin(a)), (-0.72 + 0.065 * math.cos(a), 1.05, 0.16 + 0.065 * math.sin(a)), 0.008) for a in (0.5, 2.6, 4.7)]), IRON, None, 0.0100, 900)
    m.add(ell((-0.72, 0.93, 0.16), (0.045, 0.080, 0.045)), GLOW, None, 0.0110, 160)
    m.bake(reach=0.4, ground=0.0).save()


# ------------------------------------------------------------------ the Sky Temple
def _isle(name, seed, spires, lean=(0.0, 0.0), deep=1.25, crystals=5):
    """A chunk torn out of the sea bed: unit radius at the top (y 0), spires hanging below."""
    m = Model(name)
    g = np.random.default_rng(seed)
    ph = g.random(6) * 6
    core = crag((0, 0.02, 0), (lean[0] * 0.5, -deep * 0.62, lean[1] * 0.5), 0.93, 0.30, 9, g.random())
    parts = [core]
    for k, (a, rad, L, w) in enumerate(spires):
        c = np.array((math.cos(a) * rad, -0.02, math.sin(a) * rad))
        tip = np.array((math.cos(a) * rad * 0.80 + lean[0] * L, -L, math.sin(a) * rad * 0.80 + lean[1] * L))
        mid = c + (tip - c) * 0.55 + g.normal(size=3) * (0.05, 0, 0.05)
        parts.append(U(crag(c, mid, w, w * 0.62, 6 + k % 2, g.random() * 3), crag(mid + (0, 0.05, 0), tip, w * 0.56, 0.015, 5, g.random() * 3)))
    # Boulders wedged under the lip.
    for k in range(13):
        a = k * math.tau / 13 + g.random() * 0.25
        r = 0.78 + 0.12 * g.random()
        parts.append(chunk((math.cos(a) * r, -0.12 - 0.13 * g.random(), math.sin(a) * r), (0.15 + 0.08 * g.random(), 0.09 + 0.07 * g.random(), 0.14 + 0.06 * g.random()), seed * 31 + k, 0.03, 0.02, (g.random() * 24 - 12, -math.degrees(a), g.random() * 20 - 10)))
    f = U(*parts, k=0.045)
    # Beds of stone: each juts a little over the one below it, tilted like the old sea floor.
    bed = lambda p: (p[:, 1] + 0.10 * p[:, 0] - 0.06 * p[:, 2] + 0.018 * np.sin(p[:, 0] * 7 + ph[0]) + 0.018 * np.sin(p[:, 2] * 8 + ph[1])) * 6.4
    def ledge(p):
        q = bed(p)
        fr = q - np.floor(q)
        return -0.046 * (sm(0.0, 0.20, fr) * (1 - 0.65 * fr)) - 0.014 * np.sin(np.floor(q) * 2.7 + ph[2])
    f = f.plus(ledge)
    f = f.plus(lambda p: 0.012 * np.sin(p[:, 0] * 23 + ph[3]) * np.sin(p[:, 1] * 17) * np.sin(p[:, 2] * 21 + ph[4]))
    f = both(both(f, below(-0.035)), F(lambda p: (np.hypot(p[:, 0], p[:, 2]) - 1.015) * 0.9), k=0.02)
    lo, hi = (-1.35, -2.25, -1.35), (1.35, 0.08, 1.35)
    m.add(f, STONE, None, 0.0290, 6400, lo=lo, hi=hi, tone=lambda p: 0.74 + 0.30 * sm(-1.6, -0.1, p[:, 1]) + 0.10 * np.sin(np.floor(bed(p)) * 1.9 + ph[5]), crease=30)
    m.add(both(moss_on(f, -0.125, 0.030, 0.20, seed), F(lambda p: 0.80 - np.hypot(p[:, 0], p[:, 2]))), MOSS, None, 0.0220, 4400, lo=lo, hi=hi)
    # Seams of old light, and the crystals they feed.
    seams = []
    for k in range(4):
        a = k * math.tau / 4 + seed
        seams += cracks(f, (math.cos(a) * 0.9, -0.30, math.sin(a) * 0.9), (-math.sin(a) * 0.7, -0.6, math.cos(a) * 0.7), 1.05, seed * 7 + k, 0.017, 0.075, 0.26, 0.42)
    m.add(both(U(*seams), F(lambda p: np.abs(f(p)) - 0.03)), GLOW, None, 0.0165, 2400, lo=lo, hi=hi)
    cr = []
    for k in range(crystals):
        a = k * 2.4 + seed
        b = snap(f, np.array([(math.cos(a) * 0.72, -0.42 - 0.13 * k, math.sin(a) * 0.72)]), 0.4, 14)[0]
        out = _n(b * (1, 0, 1) + (0, -0.55, 0))
        for j in range(3):
            d = _n(out + g.normal(size=3) * 0.35)
            L = 0.10 + 0.13 * g.random()
            cr.append(U(crag(b - d * 0.03, b + d * L, 0.026, 0.030, 6, j), crag(b + d * L, b + d * (L + 0.05), 0.030, 0.002, 6, j)))
    m.add(U(*cr), GLOW, None, 0.0135, 1100, lo=lo, hi=hi, tone=flat(1.1), crease=20)
    # Roots left dangling where the rest of the island used to be.
    ro = []
    for k in range(12):
        a = k * math.tau / 12 + g.random() * 0.4
        r = 0.90 + 0.08 * g.random()
        L = 0.22 + 0.30 * g.random()
        ro.append(lock([(math.cos(a) * r, -0.03, math.sin(a) * r), (math.cos(a) * (r + 0.07), -L * 0.4, math.sin(a) * (r + 0.07)), (math.cos(a + 0.07) * (r + 0.02), -L, math.sin(a + 0.07) * (r + 0.02))], [0.017, 0.012, 0.003], n=8))
    m.add(U(*ro), DWOOD, None, 0.0135, 1100, lo=lo, hi=hi)
    m.bake(reach=0.5, strength=0.8).save()


def sky_isle_a():
    _isle("sky_isle_a", 3, [(0.3, 0.46, 1.95, 0.46), (2.2, 0.55, 1.10, 0.40), (3.6, 0.50, 1.45, 0.42), (5.0, 0.58, 0.85, 0.36)], (0.10, 0.04))


def sky_isle_b():
    _isle("sky_isle_b", 11, [(1.0, 0.50, 1.25, 0.42), (2.5, 0.42, 1.80, 0.44), (4.1, 0.56, 0.95, 0.38), (5.5, 0.52, 1.50, 0.40), (0.0, 0.62, 0.70, 0.32)], (-0.06, 0.10))


def sky_isle_c():
    _isle("sky_isle_c", 19, [(0.7, 0.60, 1.05, 0.36), (1.9, 0.55, 1.35, 0.36), (3.0, 0.30, 1.75, 0.42), (4.2, 0.62, 1.15, 0.36), (5.4, 0.58, 0.80, 0.36)], (0.04, -0.06), 1.35, 7)


def sky_rock():
    """A boulder that kept its turf. One unit across; the flat of it is at y 0."""
    m = Model("sky_rock")
    f = U(crag((0, 0.0, 0), (0.05, -0.85, 0.02), 0.46, 0.03, 7, 0.4), crag((-0.16, -0.02, 0.10), (-0.20, -0.55, 0.12), 0.30, 0.02, 6, 1.0), chunk((0.20, -0.13, -0.14), (0.24, 0.13, 0.20), 4, 0.03, 0.02, (8, 20, -6)), k=0.04)
    f = f.plus(lambda p: -0.024 * np.abs(np.sin(p[:, 1] * 15 + p[:, 0] * 3)) - 0.008 * np.sin(p[:, 0] * 25) * np.sin(p[:, 2] * 27))
    f, bed, r = weather(lambda p, f=f: f(p), 5, 4, 3, 10, 0.55, 0.014)
    f = both(f, below(-0.01))
    beds = r.uniform(0.88, 1.08, 5)
    m.add(f, STONE, None, 0.0135, 5400, tone=lambda p: tone(0.76, 1.06, -0.8, 0)(p) * beds[bed(p)[1]], crease=30)
    turf = lambda p: -0.010 * np.abs(np.sin(p[:, 0] * 31 + p[:, 2] * 9) * np.sin(p[:, 2] * 34 + p[:, 1] * 12)) - 0.006 * np.sin(p[:, 0] * 57) * np.sin(p[:, 2] * 61)
    m.add(moss_on(f, -0.085, 0.045, 0.15, 2.0).plus(turf), LEAF, None, 0.0130, 4200, tone=lambda p: 0.90 + 0.16 * np.sin(p[:, 0] * 19 + 1) * np.sin(p[:, 2] * 23))
    m.add(U(*cracks(f, (0.4, -0.2, 0.1), (0, -1, 0.4), 0.55, 5, 0.012, 0.05)), GLOW, None, 0.0125, 420)
    m.bake(reach=0.4).save()


def wind_pine():
    """A pine that has leaned away from the same wind all its life (towards +x)."""
    m = Model("wind_pine")
    sp = [(0, -0.12, 0), (-0.10, 0.45, 0.02), (0.06, 0.95, -0.03), (0.46, 1.38, 0.0), (0.98, 1.62, 0.04)]
    br = [lock([(-0.02, 0.72, 0), (0.24, 0.86, 0.22), (0.56, 0.93, 0.34)], [0.055, 0.040, 0.020], n=8), lock([(0.20, 1.14, 0), (0.40, 1.16, -0.24), (0.78, 1.24, -0.36)], [0.050, 0.038, 0.018], n=8), lock([(-0.06, 0.55, 0), (-0.26, 0.74, -0.10), (-0.32, 0.96, -0.12)], [0.040, 0.026, 0.012], n=8)]
    roots = [lock([(0, 0.10, 0), (math.cos(a) * 0.18, 0.0, math.sin(a) * 0.18), (math.cos(a) * 0.34, -0.10, math.sin(a) * 0.34)], [0.08, 0.05, 0.02], n=7) for a in (0.4, 1.9, 3.3, 4.8)]
    m.add(grain(U(lock(sp, [0.125, 0.105, 0.085, 0.060, 0.030], n=22), *br, *roots, k=0.03), 0.008, 34.0), DWOOD, None, 0.0190, 1500, tone=tone(0.95, 1.25, 0, 1.6))
    pads = [((0.98, 1.74, 0.04), (0.50, 0.17, 0.36)), ((0.52, 1.56, 0.02), (0.38, 0.17, 0.32)), ((0.66, 1.02, 0.36), (0.38, 0.13, 0.28)), ((0.90, 1.32, -0.36), (0.40, 0.14, 0.28)), ((-0.28, 1.02, -0.12), (0.22, 0.11, 0.18)), ((1.42, 1.60, 0.08), (0.26, 0.10, 0.20))]
    f = U(*[both(ell(c, r, (0, 0, -9)), above(c[1] - r[1] * 0.42), k=0.05) for c, r in pads])
    f = f.plus(lambda p: -0.032 * np.abs(np.sin(p[:, 0] * 11 + p[:, 1] * 5) * np.sin(p[:, 2] * 12 + 1)) - 0.014 * np.sin(p[:, 0] * 31) * np.sin(p[:, 2] * 29 + 2))
    m.add(f, LEAF, None, 0.0240, 3000, tone=lambda p: 0.80 + 0.30 * sm(0.9, 1.9, p[:, 1]) + 0.05 * np.sin(p[:, 0] * 9))
    m.bake(reach=0.5).save()


def _feather(p0, p1, p2, w, face=(0, 0, 1)):
    f = lock([p0, p1, p2], [w * 0.62, w, w * 0.86, w * 0.18], 0.34, face, 16)
    return f


def _wing(s, seed, cut_at=9.9):
    fs = []
    for k in range(6):
        a = math.radians(24 + 11.5 * k)
        L = 0.98 + 0.155 * k
        p0 = np.array((s * 0.07, 1.36 + 0.035 * k, 0.012 * (k % 2)))
        d = np.array((math.cos(a) * s, math.sin(a), 0))
        up = np.array((-math.sin(a) * s * 0.0, 1.0, 0))
        fs.append(_feather(tuple(p0), tuple(p0 + d * L * 0.52 - up * 0.07), tuple(p0 + d * L + up * 0.10), 0.128))
    # The leading edge, thick as an arm.
    lead = lock([(s * 0.02, 1.20, -0.02), (s * 0.24, 1.72, -0.03), (s * 0.42, 2.30, -0.02), (s * 0.40, 2.92, 0.0)], [0.15, 0.125, 0.095, 0.022], 0.62, (0, 0, 1), 20)
    return fs + [lead]


def _pylon(name, broken):
    """A carved wind-pillar with upswept stone wings. Half size; faces -z."""
    m = Model(name)
    g = np.random.default_rng(6)
    base = U(chunk((0, 0.07, 0), (0.285, 0.10, 0.285), 2, 0.02, 0.008), chunk((0, 0.21, 0), (0.235, 0.05, 0.235), 3, 0.015, 0.006))
    shaft = loft([(0.24, 0.185, 0.185, 0, 3.2), (0.9, 0.155, 0.155, 0, 3.0), (1.30, 0.165, 0.165, 0, 3.0)], 0.02, 3.0, fold=lambda a, y: -0.009 * np.abs(np.cos(a * 6)))
    capital = U(rev((0, 1.24, 0), [(0, -0.05), (0.175, -0.05), (0.205, 0.02), (0.195, 0.07), (0, 0.07)], 0.008), ell((0, 1.42, 0), (0.17, 0.17, 0.15)), k=0.03)
    left, right = _wing(-1, 1), _wing(1, 2)
    if broken:
        stop = F(lambda p: (p[:, 0] - 0.34 + 0.35 * (p[:, 1] - 1.7) + 0.05 * np.sin(p[:, 1] * 19) + 0.04 * np.sin(p[:, 2] * 23)))
        right = [both(f, stop) for f in right]
    f = U(U(*left), U(*right), k=0.02)
    f = U(base, shaft, capital, f, k=0.025)
    f = rough(f, 0.010, 11.0, 1.0)
    f = both(f, above(-0.06))
    lo, hi = (-1.75, -0.08, -0.36), (1.75, 3.05, 0.36)
    m.add(f, STONE, None, 0.0230, 5200 if not broken else 4600, lo=lo, hi=hi, tone=lambda p: 0.80 + 0.26 * sm(0.0, 2.6, p[:, 1]) + 0.05 * np.sin(np.hypot(p[:, 0], p[:, 1] - 1.4) * 24))
    m.add(moss_on(both(f, below(0.6)), 0.215, 0.022, 0.12, 3.0), MOSS, None, 0.0220, 700, lo=(-0.5, -0.1, -0.5), hi=(0.5, 0.6, 0.5))
    # A gust mark cut down the front, still lit, and a bronze collar.
    mk = [lock([(0, 0.40, -0.17), (0.035, 0.62, -0.17), (-0.035, 0.84, -0.17), (0, 1.08, -0.17)], [0.018, 0.022, 0.022, 0.012], n=16), cap((-0.07, 0.52, -0.17), (-0.02, 0.60, -0.17), 0.012), cap((0.07, 0.76, -0.17), (0.02, 0.84, -0.17), 0.012), ell((0, 1.44, -0.150), (0.052, 0.052, 0.04))]
    m.add(both(U(*mk), F(lambda p: p[:, 2])), GLOW, None, 0.0125, 700)
    m.add(tor((0, 1.18, 0), 0.178, 0.022, "y") | tor((0, 0.285, 0), 0.196, 0.020, "y") | tor((0, 1.44, -0.150), 0.070, 0.014, "z"), BRASS_, None, 0.0135, 900)
    if broken:
        bits = [chunk((0.42, 0.04, 0.05), (0.17, 0.09, 0.12), 21, 0.02, 0.01, (10, 30, 14)), chunk((0.30, 0.0, -0.30), (0.09, 0.07, 0.10), 22, 0.02, 0.01, (0, 60, 0))]
        fe = _feather((0.40, 0.05, 0.42), (0.80, 0.10, 0.30), (1.20, 0.03, 0.34), 0.13, (0.1, 1, 0.1))
        m.add(both(U(*bits, fe), above(-0.06)), STONE, None, 0.0210, 800, tone=flat(0.92))
    m.bake(reach=0.45, ground=0.0).save()


def wing_pylon():
    _pylon("wing_pylon", False)


def wing_broken():
    _pylon("wing_broken", True)


def sky_dais():
    """The landing stone: a compass of brass let into a round of worn slabs. Scaled 2.4 in game."""
    m = Model("sky_dais")
    top = 0.4 / 2.4
    joint = lambda p: 0.010 * (np.minimum(np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 8)) * np.hypot(p[:, 0], p[:, 2]), 1) < 0.030) * (np.hypot(p[:, 0], p[:, 2]) > 0.72) + 0.010 * (np.abs(np.hypot(p[:, 0], p[:, 2]) - 0.72) < 0.012)
    drum = rev((0, 0, 0), [(0, -0.10), (1.40, -0.10), (1.40, 0.055), (1.355, 0.070), (1.355, 0.095), (1.385, 0.110), (1.385, top - 0.012), (1.372, top), (0, top)], 0.003)
    m.add(rough(drum.plus(joint), 0.006, 6.0, 2.0), STONE, None, 0.0240, 3800, lo=(-1.5, -0.12, -1.5), hi=(1.5, 0.3, 1.5), tone=lambda p: 0.92 + 0.07 * np.sin(np.floor(np.arctan2(p[:, 0], p[:, 2]) * 8 / math.pi) * 2.1) + 0.05 * (np.hypot(p[:, 0], p[:, 2]) < 0.72))
    kerb = [chunk((math.cos(a) * 1.56, -0.035, math.sin(a) * 1.56), (0.125, 0.065, 0.225), 40 + k, 0.02, 0.008, (0, -math.degrees(a), 0)) for k, a in enumerate(np.linspace(0, math.tau, 19)[:-1]) if k not in (4, 11, 12)]
    m.add(U(*kerb), DSTONE, None, 0.0230, 2400, lo=(-1.8, -0.12, -1.8), hi=(1.8, 0.1, 1.8), tone=flat(1.35))

    def spike(a, r1, w, r0=0.13):
        c, s = math.sin(a), -math.cos(a)
        o = lambda r, x: (c * r - s * x, s * r + c * x)
        return [o(r0, 0), o(0.30, w), o(r1, 0), o(0.30, -w)]
    long_ = U(*[ext((0, top, 0), spike(k * math.tau / 4, 1.22, 0.088), 0.009, 0.002, "y") for k in range(4)])
    short = U(*[ext((0, top, 0), spike(k * math.tau / 4 + math.pi / 4, 0.92, 0.066), 0.008, 0.002, "y") for k in range(4)])
    m.add(long_, BRASS_, None, 0.0150, 700, lo=(-1.3, top - 0.03, -1.3), hi=(1.3, top + 0.04, 1.3))
    m.add(short, PAINT, None, 0.0150, 600, lo=(-1.3, top - 0.03, -1.3), hi=(1.3, top + 0.04, 1.3))
    ring = lambda R, w, h=0.007: rev((0, top, 0), [(R - w, -0.01), (R + w, -0.01), (R + w, h), (R - w, h)], 0.0)
    m.add(ring(1.045, 0.020) | ring(0.125, 0.020), GLOW, None, 0.0145, 1100, lo=(-1.3, top - 0.03, -1.3), hi=(1.3, top + 0.04, 1.3))
    ticks = [box((math.sin(a) * 1.29, top, math.cos(a) * 1.29), (0.010 if k % 4 else 0.020, 0.008, 0.045), 0.002, (0, math.degrees(a), 0)) for k, a in enumerate(np.linspace(0, math.tau, 33)[:-1])]
    m.add(U(*ticks, ring(0.66, 0.012), cyl((0, top, 0), 0.085, 0.012, 0.003)), BRASS_, None, 0.0145, 1500, lo=(-1.4, top - 0.03, -1.4), hi=(1.4, top + 0.04, 1.4))
    m.bake(reach=0.25, ground=-0.02).save()


def wind_bell():
    """Hangs from its hook at the origin, with a slip of tin to catch the wind."""
    m = Model("wind_bell")
    m.add(U(tor((0, -0.05, 0), 0.045, 0.011, "z"), rev((0, -0.42, 0), [(0, 0.33), (0.045, 0.33), (0.075, 0.27), (0.115, 0.22), (0.135, 0.08), (0.185, -0.03), (0.190, -0.055), (0.165, -0.055), (0.118, 0.07), (0.098, 0.19), (0.03, 0.25), (0, 0.25)], 0.005)), BRASS_, None, 0.0125, 1100, tone=tone(0.86, 1.10, -0.5, -0.1))
    m.add(tor((0, -0.385, 0), 0.150, 0.010) | tor((0, -0.215, 0), 0.119, 0.008), PAINT, None, 0.0095, 600)
    m.add(U(cap((0, -0.18, 0), (0, -0.74, 0), 0.007), ell((0, -0.46, 0), 0.045)), DWOOD, None, 0.0095, 260)
    m.add(ext((0, -0.86, 0), [(0, 0.14), (0.060, 0.05), (0.066, -0.05), (0, -0.20), (-0.066, -0.05), (-0.060, 0.05)], 0.008, 0.004), PAINT, None, 0.0100, 220)
    m.bake(reach=0.2).save()


def storm_nest():
    """The Thunderhawk's nest: masts and spars it has carried off, some of them struck. About 2.6 across."""
    m = Model("storm_nest")
    g = np.random.default_rng(9)
    tw, bu = [], []
    for k in range(58):
        a = g.random() * math.tau
        r = 0.88 + 0.26 * g.random()
        y = 0.06 + 0.46 * g.random()
        d = 0.42 + 0.35 * g.random()
        r2 = r + 0.10 + 0.22 * g.random()
        A_, B_ = (math.cos(a) * r, y, math.sin(a) * r), (math.cos(a + d) * r2, y + 0.16 * (g.random() - 0.25), math.sin(a + d) * r2)
        (bu if k % 4 == 0 else tw).append(cap(A_, B_, 0.050 + 0.018 * g.random(), 0.026))
    for k in range(7):
        a = k * math.tau / 7 + 0.3
        tw.append(cap((math.cos(a) * 0.9, 0.2, math.sin(a) * 0.9), (math.cos(a) * (1.35 + 0.1 * g.random()), 0.78 + 0.35 * g.random(), math.sin(a) * 1.35), 0.055, 0.012))
    m.add(grain(U(*tw), 0.005, 40.0), WOOD, None, 0.0230, 4200, tone=clumps(tw, 0.20, 2, 0.92))
    m.add(U(*bu), INK, None, 0.0230, 1500, tone=flat(1.8))
    m.add(rev((0, 0, 0), [(0, -0.1), (0.92, -0.1), (1.06, 0.30), (0.88, 0.40), (0.62, 0.17), (0, 0.10)], 0.02), STRAW, None, 0.0330, 600, tone=lambda p: 0.80 + 0.10 * np.sin(p[:, 0] * 31) * np.sin(p[:, 2] * 27))
    m.add(U(*[ell((x, 0.30, z), (0.17, 0.22, 0.17), (12, 0, r)) for x, z, r in ((-0.20, 0.10, 18), (0.22, 0.16, -14), (0.02, -0.24, 5))]), PAINT, None, 0.0190, 700, tone=lambda p: 1.25 + 0.35 * (np.sin(p[:, 0] * 41) * np.sin(p[:, 1] * 37) * np.sin(p[:, 2] * 43) > 0.45))
    m.bake(reach=0.45).save()


# ------------------------------------------------------------------ Storm Isle
def _spire(name, seed, n, stub=False):
    """Leaning basalt bound in rusty chain with a lightning rod on top. About 3.1 tall (2 for the stub)."""
    m = Model(name)
    g = np.random.default_rng(seed)
    cols, H = [], []
    spots = [(0, 0)] + [(math.cos(a) * 0.255, math.sin(a) * 0.255) for a in np.linspace(0, math.tau, 7)[:-1]] + [(math.cos(a) * 0.445, math.sin(a) * 0.445) for a in np.linspace(0.52, 0.52 + math.tau, 7)[:-1]]
    for k, (x, z) in enumerate(spots[:n]):
        d = math.hypot(x, z)
        h = 2.75 if k == 0 else (2.42 - d * 2.0 - 0.75 * g.random() if k < 7 else 0.35 + 0.75 * g.random())
        if stub:
            h = min(h * 0.52 + 0.1 * g.random(), 1.35)
        q = np.array((x, -0.25, z))
        a = np.array((x * 0.86 + 0.02 * g.normal(), h, z * 0.86))
        f = crag(q, a, 0.142, 0.126, 6, 0.0)
        # Each breaks off on its own slant, and is notched where blocks parted.
        nn = _n((g.normal() * 0.35, 1, g.normal() * 0.35))
        f = both(f, F(lambda p, a=a, nn=nn, h=h: (p - a) @ nn + 0.07))
        cols.append(f.plus(lambda p, h=h: 0.010 * (np.abs(np.sin(p[:, 1] * 7.5 + h * 5)) < 0.07)))
        H.append(h)
    f = U(*cols)
    lo, hi = (-0.75, -0.25, -0.75), (0.75, 3.3, 0.75)
    m.add(f, DSTONE, None, 0.0205, 4200, lo=lo, hi=hi, tone=clumps(cols, 0.16, 3, 0.96, lambda p: 0.30 * sm(0.3, 2.6, p[:, 1])), crease=25)
    if not stub:
        links = []
        for y0, y1, turns in ((0.62, 0.95, 1.15), (1.35, 1.62, 1.0)):
            N_ = int(17 * turns)
            for k in range(N_ + 1):
                a = k / N_ * turns * math.tau + y0 * 3
                y = y0 + (y1 - y0) * k / N_ - 0.05 * abs(math.sin(k * 0.9))
                rr = 0.75
                p = np.array((math.cos(a), 0, math.sin(a)))
                s = hit(f, (p[0] * rr, y, p[2] * rr), -p, 0.8)
                c = s + p * 0.022
                t = np.array((-math.sin(a), 0.12, math.cos(a)))
                links.append((c, _n(t), p, k % 2))
        ch = []
        for c, t, o, flip in links:
            up = _n(np.cross(t, o))
            wide = _n(up + o * 0.45) if flip else _n(o * 0.9 - up * 0.5)
            L = 0.060
            ch.append(U(*[cap(tuple(c + t * L * a0 + wide * 0.036 * b0), tuple(c + t * L * a1 + wide * 0.036 * b1), 0.017) for (a0, b0), (a1, b1) in (((-1, -0.6), (-0.5, -1)), ((-0.5, -1), (0.5, -1)), ((0.5, -1), (1, -0.6)), ((1, -0.6), (1, 0.6)), ((1, 0.6), (0.5, 1)), ((0.5, 1), (-0.5, 1)), ((-0.5, 1), (-1, 0.6)), ((-1, 0.6), (-1, -0.6)))]))
        half = len(ch) // 2
        for q in (ch[:half], ch[half:]):
            m.add(U(*q), RED, None, 0.0125, 2000, lo=(-0.75, 0.4, -0.75), hi=(0.75, 1.9, 0.75), tone=lambda p: 0.95 + 0.18 * np.sin(p[:, 0] * 31) * np.sin(p[:, 1] * 27))
        y = 2.62
        m.add(U(cap((0, y, 0), (0.02, y + 0.52, 0), 0.022, 0.010), tor((0, y + 0.12, 0), 0.050, 0.013), cap((-0.13, y + 0.26, 0), (0.15, y + 0.30, 0), 0.012), cap((0.01, y + 0.24, -0.13), (0.01, y + 0.30, 0.13), 0.012), k=0.006), IRON, None, 0.0115, 620, tone=flat(1.35))
        m.add(ell((0.02, y + 0.555, 0), 0.042), GLOW, None, 0.0115, 140)
    m.bake(reach=0.5, ground=0.0).save()


def storm_spire_a():
    _spire("storm_spire_a", 4, 11)


def storm_spire_b():
    _spire("storm_spire_b", 9, 9)


def storm_stub():
    _spire("storm_stub", 14, 10, True)


def storm_wreck():
    """The fore half of a ship that tried the storm: ribs, a broken mast, a rag of sail. The bow
    points to -z and is thrown up on the rocks. About three units long; scaled 4 in game."""
    m = Model("storm_wreck")

    def wide(z):
        t = np.clip((z + 1.45) / 1.15, 0, 1)
        return 0.62 * np.sqrt(1 - (1 - t) ** 2.0) + 0.015

    def hull_(g):
        def fn(p):
            x, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
            w = wide(z) + g
            keel = 0.55 * np.clip((-z - 0.75) / 0.7, 0, 1) ** 2.2
            t = np.clip((y - keel) / (0.98 - keel), 0.001, 1)
            half = w * np.minimum(t * 1.02, 1) ** 0.42
            d = (x - half) * 0.75
            return np.maximum(np.maximum(d, keel - g - y), np.maximum(y - 0.98 - 0.16 * np.clip(-z - 0.5, 0, 1) ** 1.5, np.maximum(-1.46 - g - z, z - 1.30)))
        return F(fn)
    skin = cut(hull_(0.0), hull_(-0.050).plus(lambda p: -0.2 * (p[:, 1] - 0.95 > 0)))
    skin = skin.plus(lambda p: 0.010 * (np.abs(np.sin(p[:, 1] * 27)) < 0.13))
    # Stove in: planks end raggedly aft, and there is a hole in her side.
    row = lambda p: np.floor(p[:, 1] * 27 / math.pi)
    ragged = F(lambda p: p[:, 2] - 0.42 - 0.34 * np.sin(row(p) * 2.7 + np.sign(p[:, 0])) - 0.12 * np.sin(row(p) * 5.1))
    skin = both(skin, ragged)
    skin = cut(skin, chunk((0.58, 0.52, -0.42), (0.24, 0.20, 0.30), 12, 0.02, 0.05, (0, 0, 20)), k=0.01)
    lo, hi = (-0.9, -0.3, -1.6), (0.9, 1.4, 1.6)
    tilt = lambda f: f.rot((17, 0, -13), (0, 0.2, 0))
    lo2, hi2 = (-1.25, -0.75, -1.85), (1.25, 1.95, 1.85)
    pl = lambda p: 0.86 + 0.16 * np.sin(np.floor((p @ rot_m((17, 0, -13)))[:, 1] * 27 / math.pi) * 2.3)
    m.add(tilt(skin), WOOD, None, 0.0260, 4200, lo=lo2, hi=hi2, tone=pl)
    ribs = []
    for k in range(8):
        z = -0.72 + 0.26 * k
        w = float(wide(np.array([z]))[0]) - 0.045
        broke = 1.0 - (0.35 if k in (3, 6) else 0.0)
        for s in (-1, 1):
            pts = [(0, 0.06, z), (s * w * 0.62, 0.16, z), (s * w * 0.93, 0.45, z), (s * w, (1.08 + 0.10 * math.sin(k * 3 + s)) * broke, z)]
            ribs.append(lock(pts, [0.050, 0.045, 0.040, 0.030], n=12))
    keel = lock([(0, 1.36, -1.52), (0, 0.80, -1.50), (0, 0.32, -1.18), (0, 0.03, -0.70), (0, 0.0, 0.1), (0, 0.0, 1.30)], [0.050, 0.060, 0.060, 0.060, 0.060, 0.045], n=26)
    beams = [cap((-0.55, 0.88, z), (0.55, 0.88, z), 0.034) for z in (-0.62, -0.10, 0.42)]
    rail = lock([(0.60, 1.02, 0.35), (0.60, 1.03, -0.4), (0.42, 1.10, -1.05), (0, 1.20, -1.46), (-0.42, 1.10, -1.05), (-0.60, 1.03, -0.4), (-0.60, 1.02, -0.05)], [0.040] * 7, n=30)
    m.add(tilt(U(*ribs, keel, *beams, rail, k=0.012)), DWOOD, None, 0.0210, 4200, lo=lo2, hi=hi2, tone=flat(1.05))
    # The mast snapped but still held by its stays, a yard hanging off it.
    mast = lock([(0, 0.1, -0.35), (0.10, 1.35, -0.30), (0.24, 2.60, -0.18)], [0.062, 0.054, 0.040], n=12)
    spl = [cap((0.23, 2.56, -0.18), (0.23 + dx, 2.78 + dy, -0.17 + dz), 0.022, 0.004) for dx, dy, dz in ((0.03, 0.10, 0.0), (-0.02, 0.02, 0.02), (0.05, -0.04, -0.03))]
    yard = cap((-0.62, 1.78, -0.36), (0.88, 2.36, -0.16), 0.034, 0.024)
    nest_ = cut(rev((0.215, 2.22, -0.20), [(0.05, -0.02), (0.13, 0.0), (0.16, 0.15), (0.05, 0.15)], 0.006), rev((0.215, 2.25, -0.20), [(0, 0), (0.12, 0.0), (0.145, 0.2), (0, 0.2)], 0.0))
    m.add(U(mast, *spl, yard, nest_, k=0.008), DWOOD, None, 0.0190, 2000, lo=(-0.9, 0, -0.8), hi=(1.1, 3.1, 0.3), tone=flat(1.2))
    for a, b in (((0.22, 2.3, -0.19), (0.10, 1.12, -1.80)), ((0.22, 2.3, -0.19), (-0.72, 0.70, 0.30)), ((0.22, 2.3, -0.19), (0.76, 1.05, -0.20))):
        m.add(cap(a, b, 0.010), STRAW, None, 0.0180, 120, lo=tuple(np.minimum(a, b) - 0.05), hi=tuple(np.maximum(a, b) + 0.05), tone=flat(0.7))
    # What is left of the sail.
    for x0, w0, l_, sw in ((-0.42, 0.17, 0.92, 0.10), (-0.10, 0.13, 0.62, -0.06), (0.46, 0.20, 1.05, 0.16), (0.74, 0.09, 0.50, 0.02)):
        y0 = 1.78 + (x0 + 0.62) / 1.5 * 0.58
        m.ribbon([(x0, y0, -0.34 + (x0 + 0.62) / 1.5 * 0.20), (x0 + sw * 0.3, y0 - l_ * 0.4, -0.52), (x0 + sw * 0.7, y0 - l_ * 0.75, -0.40), (x0 + sw, y0 - l_, -0.50)], [w0, w0 * 0.92, w0 * 0.55, 0.012], (0, 0.1, 1), SHELL, None, 0.012, 12, tone=lambda p: 0.82 + 0.05 * np.sin(p[:, 0] * 40))
    m.bake(reach=0.5).save()


def king_veins():
    """The storm splitting the Squall King's hide. Same frame as the bogtoad, hung on its body joint."""
    m = Model("king_veins", origin=(0, 0.40, 0.05))
    trunk = U(ell((0, 0.47, 0.12), (0.60, 0.40, 0.58)), ell((0, 0.53, -0.20), (0.60, 0.29, 0.40)), k=0.20)
    domes = ell((0.285, 0.780, -0.270), (0.205, 0.205, 0.205)).sym()
    f = U(trunk, domes, k=0.075).grow(0.006)
    c = []
    for k, (x, z, hx, hz, L) in enumerate(((0.10, 0.10, 0.9, 0.35, 0.95), (-0.10, 0.10, -0.9, 0.30, 0.95), (0.04, 0.25, 0.35, 1, 0.80), (-0.05, 0.25, -0.45, 1, 0.80), (0.12, -0.04, 1, -0.5, 0.75), (-0.12, -0.04, -1, -0.5, 0.75), (0.02, 0.18, 0.05, 1, 0.70))):
        c += cracks(f, (x, 0.95, z), (hx, 0.0, hz), L, 60 + k, 0.022, 0.050, 0.30, 0.45)
    m.add(both(U(*c), above(0.34)), 9, None, 0.0105, 5200, tone=tone(0.85, 1.25, 0.35, 0.9))
    m.save()


CAST = (naval_gun, gun_carriage, maw_deck, maw_trim, maw_stern, maw_sail, maw_patches, rope_coil, captains_table, sky_isle_a, sky_isle_b, sky_isle_c, sky_rock, wind_pine, wing_pylon, wing_broken, sky_dais, wind_bell, storm_nest, storm_spire_a, storm_spire_b, storm_stub, storm_wreck, king_veins)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("FINALE DONE")
