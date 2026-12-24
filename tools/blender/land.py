# The lie of the land: what shape every isle is, as sums a computer can do quickly. Plain numpy,
# so it can be drawn as a map in seconds (tools/land_map.py) before Blender carves it (make_land.py).
# x is east, z is south, y is up, metres, with the middle of the isle's old green at (0, 0).
#
# The green itself, and the beach round it, are built in the game and stay where they are. This is
# everything beyond: land() is only used where it stands proud of the old round shore.
import copy
import math

import numpy as np

GREEN = 1.86          # how high the greens are
DEEP = -4.9


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def smin(a, b, k):
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0.0, 1.0)
    return b + (a - b) * h - k * h * (1.0 - h)


def n2(x, z, f, seed):
    """Lumpy, about -1 to 1, about 1/f metres across."""
    o = 0.0
    for i, (a, w) in enumerate(((0.7, 0.42), (2.3, 0.33), (4.1, 0.25))):
        k = f * (1.0 + 0.37 * i) * 2 * math.pi
        o = o + w * np.sin(k * (x * math.cos(a + seed) + z * math.sin(a + seed)) + seed * (3.1 + i) + 1.3 * np.sin(k * 0.6 * (x * math.sin(a) - z * math.cos(a)) + seed))
    return o


def seg(x, z, a, b):
    """How far from a line, and how far along it (0 to 1)."""
    dx, dz = b[0] - a[0], b[1] - a[1]
    L = dx * dx + dz * dz
    t = np.clip(((x - a[0]) * dx + (z - a[1]) * dz) / L, 0.0, 1.0) if L > 1e-9 else np.zeros_like(x)
    return np.hypot(x - a[0] - t * dx, z - a[1] - t * dz), t


class Isle:
    def __init__(self, key, at, r, seed, k=5.0, rough=1.0):
        self.key, self.at, self.r, self.seed, self.k, self.rough = key, at, r, seed, k, rough
        self.masses, self.cuts, self.hills, self.cliffs, self.paths, self.stacks, self.arches = [], [], [], [], [], [], []
        self.wood, self.meadow, self.steps, self.low = 1.0, 1.0, 0.0, 0.0
        self.look = (0.0, 0.0)
        self.pools, self.rivers, self.tunnels, self.forests = [], [], [], []
        self.quarters = []
        self.vox, self.most = (0.62, 11500) if r > 7 else (0.42, 11500)
        self.keep = []                # bearings left as they were: (degrees, how far either side)
        self.skirt = 7.5 if r > 11 else (5.0 if r > 7 else 1.6)

    # what it's made of
    def mass(self, a, b, ra, rb=None):
        self.masses.append((a, b, ra, ra if rb is None else rb))
        return self

    def arc(self, c, R, a0, a1, w, n=7, w1=None):
        """A bent mass: from bearing a0 to a1 (degrees, 0 east, 90 south) round c."""
        p = [(c[0] + R * math.cos(math.radians(a)), c[1] + R * math.sin(math.radians(a))) for a in np.linspace(a0, a1, n)]
        ws = np.linspace(w, w if w1 is None else w1, n)
        for i in range(n - 1):
            self.mass(p[i], p[i + 1], ws[i], ws[i + 1])
        return self

    def cut(self, a, b, ra, rb=None):
        self.cuts.append((a, b, ra, ra if rb is None else rb))
        return self

    def hill(self, a, b, H, r, top=0.35, face=None, sharp=1.0, H1=None):
        """A ridge from a to b, H high (to H1). top: how much of it is flat. face: (dx, dz, how much) makes that side steep."""
        self.hills.append((a, b, H, H if H1 is None else H1, r, top, face, sharp))
        return self

    def cliff(self, a, b, r):
        """The shore within r of this line drops straight into the sea."""
        self.cliffs.append((a, b, r))
        return self

    def path(self, pts, w=1.5):
        """A way up: (x, z, y) points. Corners are cut, the way feet cut them."""
        for _ in range(2):
            on = [pts[0]]
            for p, q in zip(pts[:-1], pts[1:]):
                on += [tuple(a * 0.75 + b * 0.25 for a, b in zip(p, q)), tuple(a * 0.25 + b * 0.75 for a, b in zip(p, q))]
            pts = on + [pts[-1]]
        self.paths.append((pts, w))
        return self

    def quarter(self, at, r, y, way, neck=5.0, w=1.6, to=None, crown=1.5, turn=35.0):
        """Somewhere to live: a level terrace, r across the middle to the edge and y high, built out
        from the green, and (x, z, y) points of the way up to it. It can be longer one way (to), and
        there's a smaller terrace at the back of it, crown higher, that slopes on the side you come up.
        Nothing that was already growing moves."""
        self.paths_, self.paths = self.paths, []
        self.path(list(way) + [(at[0], at[1], y)], w)
        d = np.array(to or at, float) - np.array(way[0][:2], float)
        a = math.atan2(d[1], d[0]) + math.radians(turn)
        c = (0.5 * (at[0] + (to or at)[0]) + math.cos(a) * r * 0.52, 0.5 * (at[1] + (to or at)[1]) + math.sin(a) * r * 0.52, r * 0.44, y + crown, a) if crown else None
        self.quarters.append((at, r, y, self.paths[0], neck, to or at, c))
        self.paths = self.paths_ + self.paths
        del self.paths_
        return self

    def bare(self):
        """The isle before anybody built out from it."""
        b = copy.copy(self)
        b.paths = [p for p in self.paths if all(p is not q[3] for q in self.quarters)]
        b.quarters = []
        return b

    def pool(self, x, z, r, y, deep=1.0):
        """Still water, r across the middle to the edge, its top at y."""
        self.pools.append((x, z, r, y, deep))
        return self

    def river(self, pts, w=2.0):
        """(x, z, y) points, y being the top of the water. Where it's steep it falls."""
        self.rivers.append((pts, w))
        return self

    def tunnel(self, pts, r=3.0):
        """Right through the rock. (x, z, y) points along the floor."""
        self.tunnels.append((pts, r))
        return self

    def forest(self, x, z, r):
        self.forests.append((x, z, r))
        return self

    def stack(self, x, z, r, h, grass=True):
        self.stacks.append((x, z, r, h, grass))
        return self

    def arch(self, a, b, h, w):
        """A rock bridge from a to b, h high in the middle, w thick."""
        self.arches.append((a, b, h, w))
        return self

    # the sums
    def out(self, x, z):
        """How far out to sea: under 0 on land. Returns that, and how much of it is new land."""
        old = np.hypot(x, z) - self.r * 1.06
        w = (1.35 * n2(x, z, 0.055, self.seed) + 0.75 * n2(x, z, 0.14, self.seed + 2.0) + 0.3 * n2(x, z, 0.35, self.seed + 4.0)) * self.rough
        # The old shore was round. Now it wanders, except where people land.
        th = np.arctan2(z, x)
        g = 0.55 + 0.5 * np.sin(th * 2.0 + self.seed * 1.7) + 0.36 * np.sin(th * 3.0 + self.seed * 2.9) + 0.26 * np.sin(th * 5.0 + self.seed * 0.7) + 0.13 * np.sin(th * 9.0 + self.seed)
        for deg, wide in self.keep:
            off = np.abs((th - math.radians(deg) + math.pi) % (2 * math.pi) - math.pi)
            g = g * sm(math.radians(wide), math.radians(wide + 24), off) - 0.6 * (1.0 - sm(math.radians(wide), math.radians(wide + 24), off))
        d = np.hypot(x, z) - self.r * 1.06 - self.skirt * g
        for a, b, ra, rb in self.masses:
            q, t = seg(x, z, a, b)
            d = smin(d, q - (ra + (rb - ra) * t), self.k * 0.7)
        for at, r, y, way, neck, to, crown in self.quarters:
            q, t = seg(x, z, way[0][0][:2], at)
            d = smin(d, q - (neck + (r + 4.2 - neck) * sm(0.2, 0.85, t)), self.k * 0.7)
            if to != at:
                d = smin(d, seg(x, z, at, to)[0] - r - 4.2, self.k * 0.7)
        d = d + w * sm(-2.0, 6.0, old)
        # Wherever a path goes, there's ground under it.
        for pts, pw in self.paths:
            for p, q_ in zip(pts[:-1], pts[1:]):
                q, t = seg(x, z, p, q_)
                d = smin(d, q - (pw + 1.7 + 0.5 * n2(x, z, 0.12, self.seed + 15.0)), 1.6)
        for deg, wide in self.keep:
            off = np.abs((th - math.radians(deg) + math.pi) % (2 * math.pi) - math.pi)
            near = (1.0 - sm(math.radians(wide * 0.8), math.radians(wide * 0.8 + 14), off)) * (1.0 - sm(self.r * 1.5, self.r * 1.9, np.hypot(x, z)))
            d = d + 7.0 * near
        for a, b, ra, rb in self.cuts:
            q, t = seg(x, z, a, b)
            d = -smin(-d, q - (ra + (rb - ra) * t) + w * 0.6, 2.5)
        D = smin(old, d, self.k)
        return D, sm(0.05, 1.3, old - D)

    def rise(self, x, z, y=None):
        """What stands above the green."""
        H = np.zeros_like(x)
        for a, b, h0, h1, r, top, face, sharp in self.hills:
            q, t = seg(x, z, a, b)
            rr = r * (1.0 + 0.13 * n2(x, z, 0.09, self.seed + 7.0) + 0.05 * n2(x, z, 0.25, self.seed + 8.0))
            if face:
                f = np.array(face[:2], float)
                f /= np.linalg.norm(f)
                cx, cz = a[0] + t * (b[0] - a[0]), a[1] + t * (b[1] - a[1])
                dot = ((x - cx) * f[0] + (z - cz) * f[1]) / np.maximum(q, 0.4)
                rr = rr * (1.0 - face[2] * sm(-0.2, 0.9, dot))
            if y is not None:
                # The steep parts of a hill are broken up the same way.
                bed = y / 1.75 + 0.45 * n2(x, z, 0.022, self.seed + 1.0)
                i0 = np.floor(bed)
                k = sm(0.72, 1.0, bed - i0)
                j0, j1 = np.sin(i0 * 12.9898 + self.seed * 7.7), np.sin((i0 + 1) * 12.9898 + self.seed * 7.7)
                b = np.round(1.6 * n2(x + 2.0 * i0, z, 0.10, self.seed + 14.0)) / 1.6
                q = q - (0.45 * (j0 * (1 - k) + j1 * k) + 0.45 * b) * sm(2.4, 4.2, y)
            u = np.clip((q / np.maximum(rr, 0.1) - top) / (1.0 - top), 0.0, 1.0)
            h = (h0 + (h1 - h0) * t) * (1.0 - sm(0.0, 1.0, u)) ** sharp
            H = np.maximum(H, h) + 0.25 * np.minimum(H, h) * sm(0.0, 3.0, np.minimum(H, h)) * 0.4
        if self.steps > 0.0:
            u = H / self.steps + 0.10 * n2(x, z, 0.12, self.seed + 9.0)
            f = u - np.floor(u)
            H = np.where(H > 0.3, self.steps * (np.floor(u) + sm(0.60, 0.98, f) + 0.10 * (f - 0.5)), H)
        else:
            H = H * (1.0 + 0.05 * n2(x, z, 0.16, self.seed + 5.0)) + 0.16 * n2(x, z, 0.11, self.seed + 6.0) * sm(0.6, 3.0, H)
        return np.maximum(H, 0.0)

    def sheer(self, x, z):
        c = np.zeros_like(x)
        for a, b, r in self.cliffs:
            q, _ = seg(x, z, a, b)
            c = np.maximum(c, 1.0 - sm(r * 0.35, r, q))
        return c

    def way(self, x, z):
        """The paths: how much of one is here, and how high it runs."""
        W, Y = np.zeros_like(x), np.zeros_like(x)
        for pts, w in self.paths:
            best = np.full_like(x, 1e9)
            y = np.zeros_like(x)
            for p, q in zip(pts[:-1], pts[1:]):
                d, t = seg(x, z, p, q)
                near = d < best
                best = np.where(near, d, best)
                y = np.where(near, p[2] + (q[2] - p[2]) * t, y)
            best = best + 0.25 * n2(x, z, 0.3, self.seed + 3.0)
            k = 1.0 - sm(w * 0.8, w * 0.8 + 1.9, best)
            Y = np.where(k > W, y, Y)
            W = np.maximum(W, k)
        return W, Y

    def top(self, x, z, y=None):
        """The ground's height. Give y as well and cliffs come out in ledges."""
        D, new = self.out(x, z)
        s = -D
        c = self.sheer(x, z)
        old = np.hypot(x, z)
        rise = self.rise(x, z, y) * sm(self.r * 0.78, self.r * 0.98, old)
        if y is not None:
            # Beds of rock, each sticking out or cut back by its own amount, broken into blocks along the face.
            bed = y / 1.75 + 0.45 * n2(x, z, 0.022, self.seed + 1.0)
            i0 = np.floor(bed)
            f = sm(0.72, 1.0, bed - i0)
            jut = lambda i: np.sin(i * 12.9898 + self.seed * 7.7) * 0.62
            block = lambda i: np.round(1.6 * n2(x + 3.1 * i, z - 2.3 * i, 0.115, self.seed + 11.0)) / 1.6
            out_ = (jut(i0) + 0.75 * block(i0)) * (1.0 - f) + (jut(i0 + 1) + 0.75 * block(i0 + 1)) * f
            s = s + c * (out_ + 0.8 * n2(x, z, 0.055, self.seed + 12.0)) * sm(-3.0, 1.0, y)
        s = s * (1.0 + 0.75 * sm(-0.1, 0.8, n2(x, z, 0.045, self.seed + 13.0)) * new)     # some beaches are wide, some hardly there
        beach = np.interp(s, (-8.0, 0.0, 2.7, 4.0, 5.4), (DEEP, 0.0, 0.74, GREEN - 0.10, GREEN + self.low * 0.0))
        beach = np.where(s > 2.7, 0.74 + (beach - 0.74) * (1.0 - self.low), beach)
        full = GREEN - self.low * (GREEN - 0.98)
        lo = beach + rise * sm(3.6, 9.5, s)
        hi = DEEP + (full + rise - DEEP) * sm(-1.5, 0.9, s)
        h = lo + (hi - lo) * c
        for at, r, up, way, neck, to, crown in self.quarters:
            jag = 1.25 * n2(x, z, 0.070, self.seed + 21.0) + 0.45 * n2(x, z, 0.21, self.seed + 22.0)
            q = seg(x, z, at, to)[0] + jag
            k = (1.0 - sm(r, r + 1.5, q)) * sm(self.r * 0.80, self.r * 1.0, old)
            flat = up + 0.05 * n2(x, z, 0.14, self.seed + 23.0)
            if crown:
                cx, cz, cr, cy, ca = crown
                q = np.hypot(x - cx, z - cz)
                # Steep at the back, and a slope to walk up at the front.
                front = sm(0.35, 0.85, -((x - cx) * math.cos(ca) + (z - cz) * math.sin(ca)) / np.maximum(q, 0.3))
                flat = flat + (cy - up) * (1.0 - sm(cr, cr + 1.2 + 3.0 * front, q + jag * 0.4))
            h = h + (flat - h) * k * sm(0.4, 1.6, s)
        W, Y = self.way(x, z)
        h = h + (Y - h) * W * sm(0.4, 1.6, s)
        for px, pz, pr, py, deep in self.pools:
            q = np.hypot(x - px, z - pz) + 0.7 * n2(x, z, 0.10, self.seed + 16.0)
            bed = py - deep + (deep + 0.45) * sm(pr * 0.62, pr * 1.08, q)
            k = 1.0 - sm(pr * 1.05, pr * 1.45, q)
            h = h + (bed - h) * k
        for pts, w in self.rivers:
            best, y = np.full_like(x, 1e9), np.zeros_like(x)
            for p, q_ in zip(pts[:-1], pts[1:]):
                d, t = seg(x, z, p, q_)
                near = d < best
                best = np.where(near, d, best)
                y = np.where(near, p[2] + (q_[2] - p[2]) * t, y)
            best = best + 0.35 * n2(x, z, 0.14, self.seed + 17.0)
            bed = y - 0.55 + 0.95 * sm(w * 0.45, w * 1.0, best) + np.maximum(best - w, 0.0) * 1.1
            k = 1.0 - sm(w * 1.0, w * 1.0 + 3.2, best)
            h = np.where(k > 0, h + (np.minimum(h, bed) - h) * k, h)
        # Under the edge of the green, and out from under the old beach where there's nothing new.
        h = np.where(old < self.r * 0.745, np.minimum(h, 1.80), h)
        return h - 0.55 * (1.0 - new)

    def was(self, x, z):
        """The old round isle's surface."""
        d, r = np.hypot(x, z), self.r
        return np.interp(d, (r * 0.72, r * 0.92, r, r * 1.45, r * 1.46), (1.86, 0.62, 0.68, -4.3, DEEP - 1))

    def box(self, pad=9.0):
        w = self.r * 1.06 + self.skirt * 1.75
        X, Z = [-w, w], [-w, w]
        for a, b, ra, rb in self.masses:
            X += [a[0] - ra, a[0] + ra, b[0] - rb, b[0] + rb]
            Z += [a[1] - ra, a[1] + ra, b[1] - rb, b[1] + rb]
        for at, r, y, way, neck, to, crown in self.quarters:
            for p in (at, to):
                X += [p[0] - r - 5, p[0] + r + 5]
                Z += [p[1] - r - 5, p[1] + r + 5]
        for x, z, r, h, g in self.stacks:
            X += [x - r, x + r]
            Z += [z - r, z + r]
        for a, b, h, w in self.arches:
            X += [a[0], b[0]]
            Z += [a[1], b[1]]
        return min(X) - pad, min(Z) - pad, max(X) + pad, max(Z) + pad


ISLES = {}


def isle(key, at, r, seed, **kw):
    i = ISLES[key] = Isle(key, at, r, seed, **kw)
    return i
