# Weapons, shields and hats (see sdfkit.py). Guns point along -z with the grip
# round the origin; blades run along -z with the edge down; hats sit in the
# space of the hero's head joint.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n
from make_people import sm, BRASS, STEEL, DARK, LEATHER, WHITE, ACCENT

WOOD, WOOD2, GLOW, CLOTH, CLOTH2, GLASS = 0, 1, 2, 3, 4, 5
FWD = (-90, 0, 0)


def curve(pts, n=24):
    return [tuple(p) for p in spline(pts, n)]


def blade_of(spine, edge, half=0.0105, bevel=0.034, x=0.0):
    """A blade from its two outlines in (z, y), ground down to an edge."""
    poly = curve(spine) + curve(edge)[1:-1]
    flat_ = outline(poly, "x")

    def fn(p):
        d = flat_(p)
        t = half * np.clip(-d / bevel, 0, 1) ** 0.75
        return np.maximum(d, np.abs(p[:, 0] - x) - t - 0.0012)
    return F(fn), flat_


def cutlass(name="cutlass", length=1.0, slot_grip=LEATHER):
    m = Model(name)
    L = length
    spine = [(-0.055, 0.020), (-0.30 * L, 0.026), (-0.52 * L, 0.052), (-0.70 * L, 0.094), (-0.875 * L, 0.168)]
    edge = [(-0.875 * L, 0.168), (-0.80 * L, 0.072), (-0.66 * L, 0.0), (-0.46 * L, -0.040), (-0.24 * L, -0.040), (-0.055, -0.024)]
    b, flat_ = blade_of(spine, edge)
    m.add(b, STEEL, vox=0.0062, tris=900, crease=30, tone=lambda p: 0.86 + 0.16 * sm(-0.05, 0.1, p[:, 1]))
    low = outline(curve([(-0.875 * L, 0.168), (-0.80 * L, 0.072), (-0.66 * L, 0.0), (-0.46 * L, -0.040), (-0.24 * L, -0.040), (-0.055, -0.024)]) + [(-0.055, -0.2), (-1.2, -0.2), (-1.2, 0.168)], "x")
    m.add(both(b.grow(0.0016), low.grow(0.0145)), WHITE, vox=0.0055, tris=620, crease=30)
    # Grip, pommel, shell guard with a knuckle bow.
    grip = cap((0, 0, -0.045), (0, -0.004, 0.066), 0.0185, 0.0165).plus(lambda p: -0.0022 * np.sin(p[:, 2] * 260 + p[:, 1] * 30))
    m.add(grip, slot_grip, vox=0.0055, tris=420)
    m.add(U(ell((0, -0.005, 0.082), (0.024, 0.026, 0.02)), ell((0, -0.005, 0.104), 0.010), k=0.006), BRASS, vox=0.0055, tris=220)
    bowl = both(ell((0, -0.012, -0.034), (0.062, 0.078, 0.040)).shell(0.011), F(lambda p: p[:, 2] + 0.040), k=0.004)
    bow = lock([(0, -0.076, -0.044), (0, -0.092, -0.005), (0, -0.074, 0.052), (0, -0.016, 0.084)], [0.013, 0.012, 0.011, 0.008], 0.45, [(0, 1, 0.2), (0, 1, 0), (0, 0.8, -0.6), (0, 0.3, -1)], 16)
    quill = lock([(0, 0.052, -0.046), (0, 0.085, -0.052), (0, 0.102, -0.034)], [0.011, 0.010, 0.012], n=8)
    m.add(U(bowl, bow, quill, k=0.006), BRASS, vox=0.0042, tris=1300)
    ribbon = lock([(0, -0.006, 0.108), (0.014, -0.035, 0.135), (0.008, -0.085, 0.150), (0.022, -0.130, 0.160)], [0.005, 0.014, 0.015, 0.006], 0.25, (1, 0, 0.6), 12) \
        | lock([(0, -0.006, 0.108), (-0.016, -0.030, 0.128), (-0.018, -0.070, 0.136), (-0.010, -0.105, 0.150)], [0.005, 0.013, 0.013, 0.005], 0.25, (-1, 0, 0.6), 12)
    m.add(ribbon, ACCENT, vox=0.0055, tris=420)
    m.bake(reach=0.15).save()


def rapier():
    """The Admiral's: a needle with a basket of gilt wire round the hand. Grip through the origin along z."""
    m = Model("rapier")
    m.add(cap((0, 0, -0.10), (0, 0, -1.16), 0.0135, 0.004), STEEL, vox=0.0050, tris=420, tone=lambda p: 1.05 + 0 * p[:, 0])
    m.add(cap((0, 0, 0.115), (0, 0, -0.075), 0.0165, 0.0150).plus(lambda p: -0.0022 * np.sin(p[:, 2] * 260)), LEATHER, vox=0.0050, tris=360)
    m.add(ell((0, 0, 0.140), (0.027, 0.027, 0.030)), BRASS, vox=0.0055, tris=200)
    basket = [lock([(math.cos(a) * 0.020, math.sin(a) * 0.020, 0.118), (math.cos(a + 0.5) * 0.074, math.sin(a + 0.5) * 0.074, 0.030), (math.cos(a + 1.0) * 0.082, math.sin(a + 1.0) * 0.082, -0.050), (math.cos(a + 1.2) * 0.020, math.sin(a + 1.2) * 0.020, -0.098)], [0.0055, 0.0062, 0.0062, 0.0055], n=16) for a in (1.2, 2.2, 3.2, 4.2, 5.2)]
    m.add(U(*basket), BRASS, vox=0.0048, tris=1100)
    m.add(U(cap((-0.115, 0, -0.092), (0.115, 0, -0.092), 0.0085), ell((0.120, 0, -0.092), 0.0145), ell((-0.120, 0, -0.092), 0.0145), rev((0, 0, -0.090), [(0, -0.006), (0.058, -0.002), (0.060, 0.006), (0, 0.010)], 0.002, FWD)), BRASS, vox=0.0052, tris=560)
    m.bake(reach=0.12).save()


def scabbard():
    """Shares the cutlass origin, so a sheathed sword sits exactly inside it."""
    m = Model("scabbard")
    poly = curve([(-0.050, 0.020), (-0.30, 0.026), (-0.52, 0.052), (-0.70, 0.094), (-0.875, 0.168)]) + curve([(-0.875, 0.168), (-0.80, 0.072), (-0.66, 0.0), (-0.46, -0.040), (-0.24, -0.040), (-0.050, -0.024)])[1:-1]
    flat_ = outline(poly, "x")
    body = F(lambda p: np.hypot(np.maximum(flat_(p) + 0.004, 0), np.maximum(np.abs(p[:, 0]) - 0.006, 0)) + np.minimum(np.maximum(flat_(p) + 0.004, np.abs(p[:, 0]) - 0.006), 0) - 0.0165)
    body = both(body, F(lambda p: p[:, 2] + 0.052), k=0.003)
    m.add(body, LEATHER, vox=0.0068, tris=700, tone=lambda p: 0.82 + 0 * p[:, 0])
    m.add(both(body.grow(0.0055), F(lambda p: np.abs(p[:, 2] + 0.085) - 0.034), k=0.003), BRASS, vox=0.0058, tris=260)
    m.add(both(body.grow(0.0055), F(lambda p: np.abs(p[:, 2] + 0.40) - 0.022), k=0.003), BRASS, vox=0.0058, tris=260)
    m.add(both(body.grow(0.0055), F(lambda p: p[:, 2] + 0.735 - p[:, 1] * 0.5), k=0.003), BRASS, vox=0.0058, tris=360)
    m.add(tor((0, 0.052, -0.085), 0.016, 0.0055, "x") | tor((0, 0.066, -0.40), 0.016, 0.0055, "x"), BRASS, vox=0.0045, tris=360)
    m.bake(reach=0.1).save()


FEATHER, FEATHER2, SHAFT = 15, 13, 14


def feather(m, base, yaw, length, width, y0=0.0, droop=0.08, tip=0.72, rows=11, roll=0.0):
    """One flat feather lying along +z, swung toward +x by yaw degrees."""
    a = math.radians(yaw)
    d, s_ = np.array([math.sin(a), 0, math.cos(a)]), np.array([math.cos(a), 0, -math.sin(a)])
    t = np.linspace(0, 1, rows)
    w = width * np.where(t < 0.12, 0.25 + t * 4.2, 1.0) * np.sqrt(np.clip(1 - ((t - 0.62) / 0.38).clip(0) ** 2.4, 0, 1))
    w = np.minimum(w, width * (0.72 + 0.4 * t))
    P, N = [], []
    up = np.array([0, 1.0, 0])
    for side in (1, -1):
        for c in (-1, -0.45, 0, 0.45, 1):
            ridge = 0.010 if c == 0 else 0.004 * (1 - abs(c))
            y = y0 - droop * t * t + side * ridge - 0.018 * abs(c) ** 1.5 * width / 0.1 + roll * c * width
            P.append(np.array(base) + d * (t * length)[:, None] + s_ * (w * c * (1 if c < 0 else 1.15))[:, None] + up * y[:, None])
            n = up * side + s_ * c * 0.35 + d * 0.25 * t[:, None] * side
            N.append(np.broadcast_to(n, (rows, 3)) / np.linalg.norm(np.broadcast_to(n, (rows, 3)), axis=1)[:, None])
    P, N = np.vstack(P), np.vstack(N)
    parts = {FEATHER: [], FEATHER2: []}
    for side in (0, 1):
        for c in range(4):
            for r in range(rows - 1):
                i, j = (side * 5 + c) * rows + r, (side * 5 + c + 1) * rows + r
                quad = [(i, j, j + 1), (i, j + 1, i + 1)]
                if side == 0:
                    quad = [q[::-1] for q in quad]
                parts[FEATHER2 if t[r] >= tip else FEATHER] += quad
    for slot, T in parts.items():
        if not T:
            continue
        T = np.array(T)
        used = np.unique(T)
        inv = np.full(len(P), -1)
        inv[used] = np.arange(len(used))
        fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]])
        bad = (fn * N[T].mean(1)).sum(1) < 0
        T[bad] = T[bad][:, ::-1]
        depth = (np.tile(np.repeat(t, 1), 10))[used]
        m.raw(P[used], N[used], inv[T], slot, tone=lambda q, z=depth: 0.84 + 0.2 * z)
    q0, q1 = np.array(base) + up * (y0 + 0.010), np.array(base) + d * length * 0.86 + up * (y0 - droop * 0.74 + 0.010)
    m.add(cap(tuple(q0), tuple(q1), 0.0062, 0.0022), SHAFT, vox=0.006, tris=40)


def glide_wing():
    """The right wing of the feather cape: +x runs out along the arm, +z trails behind."""
    m = Model("glide_wing")
    for k in range(7):
        t = k / 6
        feather(m, (0.52 + 0.56 * t, -0.01 - 0.004 * k, 0.02), 8 + 58 * t ** 1.15, 0.72 + 0.30 * math.sin(t * 2.5), 0.082, 0.0, 0.10 + 0.05 * t, 0.74)
    for k in range(6):
        feather(m, (0.06 + 0.088 * k, 0.004, 0.02), -4 + 2.2 * k, 0.56 + 0.028 * k, 0.078, 0.0, 0.10, 0.80)
    for k in range(10):
        t = k / 9
        feather(m, (0.06 + 1.0 * t, 0.026, 0.0), -3 + 42 * t ** 1.4, 0.34 + 0.08 * math.sin(t * 3.0), 0.070, 0.0, 0.05, 2.0, 8)
    for k in range(11):
        t = k / 10
        feather(m, (0.04 + 1.04 * t, 0.046, -0.02), -2 + 34 * t ** 1.4, 0.19 + 0.03 * math.sin(t * 3.0), 0.060, 0.0, 0.03, 0.55, 7)
    m.add(lock([(0.0, 0.030, 0.0), (0.4, 0.045, -0.02), (0.8, 0.045, -0.015), (1.10, 0.030, 0.02)], [0.030, 0.034, 0.030, 0.018], n=16), LEATHER, vox=0.009, tris=360)
    m.bake(rays=32, reach=0.12, strength=0.7).save()


def lock_works(m, x, y, z, s=1.0):
    """Flint hammer, steel and pan on the side plate."""
    m.add(ext((x + 0.002, y, z), curve([(-0.055 * s, 0.004), (-0.03 * s, 0.020 * s), (0.02 * s, 0.016 * s), (0.062 * s, 0.0), (0.02 * s, -0.016 * s), (-0.03 * s, -0.016 * s), (-0.055 * s, 0.004)], 20)[:-1], 0.006, 0.003, "x"), BRASS, vox=0.0045, tris=240)
    ham = U(lock([(x + 0.012, y + 0.004, z + 0.012 * s), (x + 0.012, y + 0.030 * s, z + 0.030 * s), (x + 0.012, y + 0.058 * s, z + 0.018 * s), (x + 0.010, y + 0.060 * s, z - 0.006 * s)], [0.010 * s, 0.009 * s, 0.009 * s, 0.010 * s], n=12),
            box((x + 0.009, y + 0.062 * s, z - 0.014 * s), (0.009 * s, 0.006 * s, 0.013 * s), 0.003), k=0.004)
    friz = U(box((x + 0.008, y + 0.040 * s, z - 0.040 * s), (0.010 * s, 0.022 * s, 0.005), 0.003, (14, 0, 0)), box((x + 0.008, y + 0.016 * s, z - 0.030 * s), (0.010 * s, 0.006, 0.016 * s), 0.003), k=0.004)
    m.add(ham | friz | ell((x + 0.012, y + 0.004, z + 0.012 * s), 0.011 * s), STEEL, vox=0.0042, tris=560, tone=lambda p: 0.72 + 0 * p[:, 0])


def guard_loop(z0, z1, y, drop, r=0.0065):
    zm = (z0 + z1) / 2
    return lock([(0, y, z0), (0, y - drop * 0.8, z0 + (zm - z0) * 0.3), (0, y - drop, zm), (0, y - drop * 0.8, z1 - (z1 - zm) * 0.3), (0, y, z1)], [r] * 5, 0.5, [(0, 0, 1), (0, 0.6, 0.6), (0, 1, 0), (0, 0.6, -0.6), (0, 0, -1)], 16)


def flintlock():
    m = Model("flintlock")
    y = 0.088
    stock = lock([(0, -0.088, 0.066), (0, -0.030, 0.026), (0, 0.030, -0.004), (0, 0.058, -0.07), (0, 0.062, -0.18), (0, 0.064, -0.33)], [0.024, 0.021, 0.026, 0.029, 0.025, 0.018], 0.78, (1, 0, 0), 20)
    m.add(stock, WOOD, vox=0.0055, tris=900, tone=lambda p: 0.9 + 0.2 * sm(-0.1, 0.06, p[:, 1]))
    barrel = rev((0, y, -0.02), [(0, 0), (0.0255, 0), (0.0245, 0.15), (0.0205, 0.36), (0.0205, 0.392), (0.027, 0.400), (0.0275, 0.424), (0.0215, 0.430), (0.0135, 0.430), (0.0135, 0.38), (0, 0.38)], 0.0012, FWD)
    m.add(barrel, STEEL, vox=0.0052, tris=700, tone=lambda p: 0.80 + 0 * p[:, 0])
    m.add(cyl((0, y, -0.434), 0.0128, 0.012, axis="z"), DARK, vox=0.004, tris=60)
    bands = U(*[both(U(barrel, stock).grow(0.0045), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.011), k=0.003) for z in (-0.145, -0.300)])
    butt = both(U(ell((0, -0.098, 0.072), (0.029, 0.030, 0.029)), stock.grow(0.003), k=0.01), F(lambda p: p[:, 1] + 0.074 + (p[:, 2] - 0.06) * -0.5), k=0.003)
    m.add(bands, BRASS, vox=0.0048, tris=420)
    m.add(butt, BRASS, vox=0.0052, tris=220)
    m.add(U(guard_loop(-0.075, 0.004, 0.036, 0.050), lock([(0, 0.036, -0.034), (0, 0.016, -0.030), (0, 0.004, -0.038)], [0.005, 0.0045, 0.004], n=6)), BRASS, vox=0.0042, tris=420)
    m.add(cap((0, 0.036, -0.09), (0, 0.040, -0.36), 0.0062, 0.0062) | ell((0, 0.040, -0.366), 0.0095), WOOD2, vox=0.0045, tris=200)
    lock_works(m, 0.024, y - 0.006, -0.055)
    m.add(box((0, y + 0.029, -0.42), (0.003, 0.007, 0.010), 0.002), BRASS, vox=0.004, tris=60)
    m.bake(reach=0.12).save()


def blunderbuss():
    m = Model("blunderbuss")
    y = 0.092
    stock = U(lock([(0, -0.082, 0.250), (0, -0.040, 0.150), (0, 0.005, 0.040), (0, 0.050, -0.04), (0, 0.060, -0.16), (0, 0.062, -0.34)], [0.042, 0.034, 0.027, 0.034, 0.032, 0.024], 0.72, (1, 0, 0), 20),
              ell((0, -0.082, 0.252), (0.030, 0.058, 0.030)), k=0.02)
    m.add(stock, WOOD, vox=0.0065, tris=1000, tone=lambda p: 0.88 + 0.2 * sm(-0.1, 0.06, p[:, 1]))
    butt = both(stock.grow(0.004), F(lambda p: 0.248 - p[:, 2]), k=0.004)
    m.add(butt, BRASS, vox=0.0055, tris=260)
    prof = [(0, 0), (0.033, 0), (0.035, 0.05), (0.030, 0.12), (0.029, 0.24), (0.034, 0.36), (0.050, 0.455), (0.082, 0.530), (0.088, 0.540), (0.090, 0.556), (0.080, 0.562), (0.070, 0.545), (0.040, 0.46), (0.020, 0.38), (0, 0.38)]
    horn = rev((0, y, -0.02), prof, 0.0015, FWD)
    m.add(horn, BRASS, vox=0.0065, tris=1300, tone=lambda p: 0.84 + 0.22 * sm(-0.3, -0.56, p[:, 2]))
    m.add(cyl((0, y, -0.42), 0.034, 0.014, axis="z"), DARK, vox=0.006, tris=80)
    rings = U(*[tor((0, y, z), r, 0.0085, "z") for z, r in ((-0.07, 0.036), (-0.245, 0.0315), (-0.385, 0.038))])
    m.add(rings, STEEL, vox=0.005, tris=700, tone=lambda p: 0.7 + 0 * p[:, 0])
    straps = U(*[both(U(horn, stock).grow(0.005), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.012), k=0.003) for z in (-0.155, -0.315)])
    m.add(straps, DARK, vox=0.0055, tris=420, tone=lambda p: 1.3 + 0 * p[:, 0])
    m.add(U(guard_loop(-0.085, 0.010, 0.030, 0.056), lock([(0, 0.032, -0.036), (0, 0.010, -0.032), (0, -0.004, -0.040)], [0.0055, 0.005, 0.0045], n=6)), BRASS, vox=0.0045, tris=420)
    lock_works(m, 0.031, y - 0.008, -0.060, 1.12)
    m.bake(reach=0.16).save()


def crossbow():
    m = Model("crossbow")
    # Tiller with a carved cheek, a grip and a grooved top.
    body = lock([(0, -0.028, 0.265), (0, 0.010, 0.150), (0, 0.040, 0.02), (0, 0.046, -0.12), (0, 0.046, -0.30), (0, 0.044, -0.415)], [0.036, 0.028, 0.030, 0.030, 0.027, 0.024], 0.72, (1, 0, 0), 20)
    grip = lock([(0, -0.082, 0.048), (0, -0.030, 0.020), (0, 0.030, 0.0)], [0.019, 0.019, 0.024], 0.82, (1, 0, 0), 10)
    tiller = U(body, grip, ell((0, -0.034, 0.262), (0.024, 0.056, 0.024)), k=0.016)
    tiller = both(tiller, below(0.066), k=0.004)
    m.add(tiller, WOOD, vox=0.0062, tris=1100, tone=lambda p: 0.88 + 0.2 * sm(-0.08, 0.06, p[:, 1]))
    m.add(both(tiller.grow(0.004), F(lambda p: 0.258 - p[:, 2]), k=0.004), BRASS, vox=0.0055, tris=240)
    rail = box((0, 0.070, -0.20), (0.0125, 0.006, 0.205), 0.004) - cyl((0, 0.079, -0.2), 0.007, 0.3, axis="z")
    m.add(rail, WOOD2, vox=0.0048, tris=260)
    # Laminated recurve prod.
    limb = lock([(0, 0.046, -0.400), (0.11, 0.048, -0.408), (0.235, 0.052, -0.372), (0.335, 0.056, -0.296), (0.378, 0.058, -0.262), (0.412, 0.060, -0.276)], [0.026, 0.026, 0.023, 0.018, 0.013, 0.010], 0.42, [(0, 0, 1), (0, 0, 1), (-0.35, 0, 1), (-0.7, 0, 1), (-0.5, 0, 1), (0.3, 0, 1)], 20)
    m.add(limb, WOOD2, vox=0.0058, tris=560, mirror=True)
    wraps = U(*[both(limb.grow(0.0045), F(lambda p, x=x: np.abs(p[:, 0] - x) - 0.013), k=0.003) for x in (0.095, 0.265, 0.372)])
    m.add(wraps, ACCENT, vox=0.005, tris=420, mirror=True)
    lash = U(*[tor((0, 0.046, -0.400 + dz), 0.034, 0.0065, "z", (0, a, 0), (0.95, 1.0)) for dz, a in ((-0.004, 28), (0.004, -28), (0.0, 0))])
    m.add(lash, CLOTH, vox=0.005, tris=700)
    m.add(tor((0, 0.046, -0.452), 0.040, 0.0065, "y"), STEEL, vox=0.005, tris=420, tone=lambda p: 0.75 + 0 * p[:, 0])
    # String drawn to the nut, bolt on the rail.
    m.add(cap((0.392, 0.062, -0.268), (0.006, 0.080, -0.055), 0.0038), WHITE, vox=0.0042, tris=120, mirror=True)
    m.add(cyl((0, 0.070, -0.050), 0.018, 0.010, 0.003, "x"), BRASS, vox=0.0045, tris=140)
    m.add(cap((0, 0.083, -0.050), (0, 0.083, -0.435), 0.0062), WOOD, vox=0.0048, tris=120, tone=lambda p: 1.4 + 0 * p[:, 0])
    head = rev((0, 0.083, -0.425), [(0, 0), (0.008, 0), (0.017, 0.018), (0.0, 0.066)], 0.001, FWD, (1.0, 0.45))
    m.add(head, STEEL, vox=0.0042, tris=160)
    fl = U(*[box((0, 0.083, -0.085), (0.0022, 0.016, 0.026), 0.002, (0, 0, a)).move((0, 0, 0)) for a in (0,)]) | box((0.012, 0.088, -0.085), (0.013, 0.0022, 0.026), 0.002, (0, 0, 20)) | box((-0.012, 0.088, -0.085), (0.013, 0.0022, 0.026), 0.002, (0, 0, -20))
    m.add(fl, ACCENT, vox=0.004, tris=220)
    lever = lock([(0, 0.022, -0.060), (0, -0.010, -0.040), (0, -0.018, 0.0), (0, -0.030, 0.10)], [0.006, 0.0065, 0.006, 0.007], n=10)
    m.add(lever, STEEL, vox=0.0045, tris=220, tone=lambda p: 0.75 + 0 * p[:, 0])
    m.add(U(*[ell((s * 0.0205, 0.044, z), (0.006, 0.010, 0.010)) for s in (-1, 1) for z in (-0.02, -0.14, -0.26)]), BRASS, vox=0.0042, tris=300)
    m.bake(reach=0.15).save()


def gale_blaster():
    # A bottled squall: glass bulb, coils, a brass horn and a wind-up fan.
    m = Model("gale_blaster")
    y = 0.098
    grip = lock([(0, -0.092, 0.058), (0, -0.036, 0.022), (0, 0.030, -0.006), (0, 0.060, -0.05)], [0.022, 0.021, 0.028, 0.026], 0.8, (1, 0, 0), 14)
    m.add(grip, WOOD, vox=0.0055, tris=560)
    m.add(both(U(ell((0, -0.100, 0.064), (0.027, 0.026, 0.027)), grip.grow(0.003), k=0.01), below(-0.078, (0, 0.3)), k=0.003), BRASS, vox=0.0052, tris=200)
    cradle = both(rev((0, y, 0.035), [(0, 0), (0.048, 0.0), (0.058, 0.02), (0.058, 0.06), (0.066, 0.075), (0.066, 0.09), (0.03, 0.09), (0.03, 0.02), (0, 0.02)], 0.0015, FWD), F(lambda p: p[:, 2] - 0.2))
    m.add(cradle, BRASS, vox=0.0058, tris=700)
    bulb = ell((0, y, -0.100), (0.056, 0.056, 0.072))
    m.add(bulb, GLASS, vox=0.007, tris=420)
    coils = []
    for k in range(3):
        coils.append(tor((0, y, -0.062 - 0.040 * k), 0.056 - 0.006 * abs(k - 1) * 1.0, 0.0062, "z"))
    ribs = U(*[lock([(math.cos(a) * 0.058, y + math.sin(a) * 0.058, -0.045), (math.cos(a) * 0.066, y + math.sin(a) * 0.066, -0.100), (math.cos(a) * 0.044, y + math.sin(a) * 0.044, -0.160)], [0.0065, 0.0062, 0.0065], n=10) for a in (0.785, 2.356, 3.927, 5.498)])
    m.add(U(*coils), GLOW, vox=0.005, tris=760)
    m.add(ribs, BRASS, vox=0.005, tris=520)
    horn = rev((0, y, -0.150), [(0.020, 0), (0.048, 0.0), (0.048, 0.022), (0.030, 0.034), (0.024, 0.10), (0.028, 0.17), (0.050, 0.235), (0.054, 0.246), (0.046, 0.252), (0.034, 0.23), (0.017, 0.16), (0.014, 0.08)], 0.0015, FWD)
    m.add(horn, BRASS, vox=0.0058, tris=820, tone=lambda p: 0.86 + 0.2 * sm(-0.25, -0.4, p[:, 2]))
    m.add(tor((0, y, -0.262), 0.028, 0.006, "z") | tor((0, y, -0.232), 0.0265, 0.006, "z"), STEEL, vox=0.005, tris=380, tone=lambda p: 0.75 + 0 * p[:, 0])
    m.add(cyl((0, y, -0.335), 0.020, 0.012, axis="z"), GLOW, vox=0.005, tris=80)
    m.add(U(guard_loop(-0.080, 0.004, 0.040, 0.052), lock([(0, 0.040, -0.036), (0, 0.018, -0.032), (0, 0.006, -0.040)], [0.005, 0.0045, 0.004], n=6)), BRASS, vox=0.0045, tris=420)
    # Pressure gauge on top.
    m.add(cyl((0, y + 0.078, -0.015), 0.020, 0.010, 0.004, "z", (-30, 0, 0)) | cap((0, y + 0.045, -0.012), (0, y + 0.070, -0.012), 0.007), BRASS, vox=0.0045, tris=260)
    m.add(cyl((0, y + 0.0835, -0.0055), 0.0150, 0.0022, 0.001, "z", (-30, 0, 0)), WHITE, vox=0.0038, tris=80)
    m.bake(reach=0.13).save()
    # The fan that spins behind the bulb; it turns about z through its origin.
    f = Model("gale_fan")
    blades = []
    for k in range(5):
        a = k / 5 * math.tau
        d, t = np.array([math.cos(a), math.sin(a), 0]), np.array([-math.sin(a), math.cos(a), 0])
        pts = [tuple(d * 0.008), tuple(d * 0.026 + t * 0.004), tuple(d * 0.044 + t * 0.012)]
        blades.append(lock(pts, [0.008, 0.0145, 0.010], 0.36, tuple(t * 0.55 + np.array([0, 0, 1.0])), 8))
    f.add(U(U(*blades), cyl((0, 0, 0), 0.011, 0.011, 0.004, "z"), k=0.004), BRASS, vox=0.003, tris=900)
    f.bake(reach=0.06).save()


def buckler():
    # Faces -y (away from the forearm), strapped at the origin.
    m = Model("buckler")
    dome = ell((0, 0.52, 0), 0.60)
    disc = both(dome.shell(0.022), cyl((0, 0, 0), 0.284, 0.3))
    planks = disc.plus(lambda p: 0.0035 * np.exp(-(((p[:, 0] + 0.29) % 0.098 - 0.049) / 0.0045) ** 2))
    m.add(planks, CLOTH, vox=0.0085, tris=1200)
    ring2 = both(dome.grow(0.005).shell(0.03), F(lambda p: np.abs(np.hypot(p[:, 0], p[:, 2]) - 0.170) - 0.012), k=0.004) & below(0.2)
    m.add(ring2, CLOTH2, vox=0.0075, tris=640)
    rim_y = 0.52 - math.sqrt(0.60 ** 2 - 0.292 ** 2)
    m.add(tor((0, rim_y + 0.010, 0), 0.290, 0.0225), BRASS, vox=0.0085, tris=900)
    boss = U(ell((0, -0.074, 0), (0.078, 0.052, 0.078)), cyl((0, -0.074, 0), 0.094, 0.010, 0.006), ell((0, -0.125, 0), 0.018), k=0.012)
    m.add(boss, BRASS, vox=0.0075, tris=520)
    riv = []
    for k in range(8):
        a = k / 8 * math.tau + 0.39
        r = 0.236
        riv.append(ell((math.cos(a) * r, 0.52 - math.sqrt(0.60 ** 2 - r * r) - 0.004, math.sin(a) * r), 0.0135))
    m.add(U(*riv), STEEL, vox=0.006, tris=480)
    m.add(lock([(-0.11, -0.02, 0.0), (-0.06, 0.055, 0.0), (0.06, 0.055, 0.0), (0.11, -0.02, 0.0)], [0.028, 0.026, 0.026, 0.028], 0.3, (0, 1, 0), 12), LEATHER, vox=0.007, tris=260)
    m.bake(reach=0.2).save()


def musket():
    # The Wreckers' long gun: grip at the origin, barrel far forward.
    m = Model("musket")
    y = 0.085
    stock = U(lock([(0, -0.105, 0.360), (0, -0.060, 0.220), (0, -0.005, 0.050), (0, 0.045, -0.04), (0, 0.055, -0.30), (0, 0.058, -0.86)], [0.044, 0.036, 0.026, 0.032, 0.027, 0.020], 0.70, (1, 0, 0), 24), ell((0, -0.108, 0.362), (0.029, 0.064, 0.028)), k=0.02)
    m.add(stock, WOOD, vox=0.0075, tris=1000, tone=lambda p: 0.9 + 0.2 * sm(-0.1, 0.06, p[:, 1]))
    m.add(both(stock.grow(0.004), F(lambda p: 0.352 - p[:, 2]), k=0.004), STEEL, vox=0.006, tris=240)
    barrel = rev((0, y, -0.02), [(0, 0), (0.026, 0), (0.024, 0.3), (0.0185, 1.10), (0.0185, 1.14), (0.0245, 1.148), (0.0245, 1.172), (0.0115, 1.176), (0.0115, 1.12), (0, 1.12)], 0.001, FWD)
    m.add(barrel, STEEL, vox=0.0068, tris=760, tone=lambda p: 0.62 + 0 * p[:, 0])
    m.add(U(*[both(U(barrel, stock).grow(0.005), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.012), k=0.003) for z in (-0.28, -0.56, -0.82)]), BRASS, vox=0.0058, tris=520)
    m.add(U(guard_loop(-0.085, 0.010, 0.026, 0.054), lock([(0, 0.030, -0.036), (0, 0.010, -0.032), (0, -0.004, -0.040)], [0.0055, 0.005, 0.0045], n=6)), BRASS, vox=0.0048, tris=380)
    lock_works(m, 0.027, y - 0.006, -0.060, 1.1)
    wrapc = both(U(barrel, stock).grow(0.008), F(lambda p: np.abs(p[:, 2] + 0.42) - 0.050), k=0.006).plus(lambda p: -0.002 * np.sin(p[:, 2] * 240 + p[:, 0] * 60))
    m.add(wrapc, CLOTH, vox=0.0058, tris=520)
    m.bake(reach=0.14).save()


# ------------------------------------------------------------------ whatever was nearest the door
def pan():
    # A frying pan. It's got a dent in it, and it's about to have another.
    m = Model("pan")
    m.add(lock([(0, 0, 0.09), (0, 0.002, -0.05), (0, 0.004, -0.30)], [0.017, 0.015, 0.010], 0.6, (0, 1, 0), 12), WOOD2, vox=0.006, tris=240)
    bowl = both(ell((0, 0.030, -0.47), (0.185, 0.085, 0.185)).shell(0.014), F(lambda p: p[:, 1] - 0.030), k=0.004)
    m.add(U(bowl, tor((0, 0.030, -0.47), 0.183, 0.010), cap((0, 0.004, -0.27), (0, 0.022, -0.31), 0.012), k=0.004), DARK, vox=0.0075, tris=900, tone=lambda p: 1.9 + 0 * p[:, 0], crease=34)
    m.bake(reach=0.15).save()


def broom():
    # For sweeping up. It isn't fussy what.
    m = Model("broom")
    m.add(cap((0, 0, 0.42), (0, 0, -0.62), 0.015, 0.014), WOOD, vox=0.007, tris=260)
    g = np.random.default_rng(5)
    st = [cap((g.uniform(-0.03, 0.03), g.uniform(-0.03, 0.03), -0.60), (g.uniform(-0.11, 0.11), g.uniform(-0.07, 0.07), g.uniform(-0.98, -0.90)), 0.012, 0.007) for _ in range(26)]
    m.add(U(*st, k=0.004), CLOTH2, vox=0.0085, tris=1100, tone=clumps(st, 0.2, 3, 0.82))
    m.add(U(*[tor((0, 0, z), 0.042, 0.009, "z") for z in (-0.63, -0.66, -0.69)]), ACCENT, vox=0.007, tris=420)
    m.bake(reach=0.12).save()


def oar():
    # There's only the one.
    m = Model("oar")
    m.add(cap((0, 0, 0.45), (0, 0, -0.95), 0.019, 0.016), WOOD, vox=0.008, tris=280)
    blade = box((0, 0, -1.18), (0.075, 0.011, 0.26), 0.010).plus(lambda p: 0.02 * (np.abs(p[:, 0]) / 0.075) ** 2)
    m.add(blade, CLOTH, vox=0.009, tris=320)
    m.add(cap((0, 0, 0.42), (0, 0, 0.30), 0.024), LEATHER, vox=0.008, tris=160)
    m.bake(reach=0.12).save()


# ------------------------------------------------------------------ hats
HEAD = (0, 1.40, 0.01)
CROWN = (0, 1.735, 0.025)
TILT = (9, 0, 0)


def _hat(name):
    return Model(name, origin=HEAD)


def _seat(f, tip=TILT):
    return f.rot(tip, (0, 1.85, 0.02))


def straw_hat():
    m = _hat("hat_straw")
    y = 1.845
    weave = lambda p: -0.0042 * np.sin(np.hypot(p[:, 0], p[:, 2] - 0.02) * 118)
    wave = lambda a, r: 0.055 * sm(0.30, 0.56, r) * np.cos(a * 2 + 0.5) - 0.05 * sm(0.32, 0.56, r) - 0.014 * sm(0.4, 0.56, r) * np.cos(a * 5)
    brim = rev((0, y, 0.02), [(0.26, -0.010), (0.545, -0.010), (0.556, 0.002), (0.545, 0.014), (0.26, 0.014)], 0.005, None, (1, 1.04), wave).plus(weave)
    dent = lambda a, r: -0.050 * np.exp(-(r * np.sin(a) / 0.060) ** 2) * sm(0.24, 0.10, r)
    crown = rev((0, y, 0.02), [(0.0, 0.240), (0.17, 0.236), (0.236, 0.208), (0.275, 0.13), (0.312, 0.0), (0.282, 0.0), (0.245, 0.12), (0.20, 0.180), (0.14, 0.200), (0.0, 0.204)], 0.005, None, (1, 1.04), dent).plus(lambda p: -0.0042 * np.sin(p[:, 1] * 165) * sm(2.06, 2.0, p[:, 1]))
    m.add(_seat(U(brim, crown, k=0.012)), CLOTH, vox=0.0088, tris=5200, crease=60, tone=lambda p: 0.90 + 0.14 * sm(1.80, 2.05, p[:, 1]))
    m.add(_seat(both(rev((0, y, 0.02), [(0.30, 0.012), (0.3195, 0.012), (0.302, 0.072), (0.285, 0.072)], 0.004, None, (1, 1.04)), band(0, 9))), ACCENT, vox=0.0085, tris=620)
    m.add(_seat(U(ell((0.318, y + 0.045, 0.05), (0.02, 0.03, 0.03)), lock([(0.318, y + 0.045, 0.05), (0.345, y + 0.02, 0.10), (0.36, y - 0.02, 0.15)], [0.012, 0.028, 0.02], 0.3, (1, 0, 0), 8), lock([(0.318, y + 0.045, 0.05), (0.34, y + 0.005, 0.03), (0.352, y - 0.03, 0.055)], [0.012, 0.025, 0.018], 0.3, (1, 0, 0), 8), k=0.006)), ACCENT, vox=0.0075, tris=320)
    m.bake(reach=0.25).save()


def sailor_cap():
    m = _hat("hat_sailor")
    y = 1.835
    puff = rev((0, y, 0.02), [(0, 0.175), (0.16, 0.176), (0.315, 0.158), (0.372, 0.122), (0.366, 0.088), (0.30, 0.052), (0.288, 0.04), (0, 0.04)], 0.014, (6, 0, 4), (1, 1.04))
    m.add(_seat(puff), WHITE, vox=0.0105, tris=1500, crease=60)
    m.add(_seat(rev((0, y, 0.02), [(0.24, -0.028), (0.312, -0.028), (0.304, 0.058), (0.24, 0.058)], 0.005, None, (1, 1.04))), CLOTH, vox=0.0085, tris=900)
    m.add(_seat(tor((0, y + 0.050, 0.02), 0.311, 0.0085, "y", None, (1, 1.04)) | tor((0, y - 0.020, 0.02), 0.317, 0.0085, "y", None, (1, 1.04))), BRASS, vox=0.007, tris=900)
    peak = both(rev((0, y - 0.018, -0.03), [(0.22, 0.004), (0.385, -0.036), (0.392, -0.030), (0.384, -0.022), (0.22, 0.018)], 0.003, None, (0.92, 1.0)), front(-0.145), k=0.01)
    m.add(_seat(peak), DARK, vox=0.0085, tris=520)
    z = -0.292
    a = U(cap((0, y + 0.034, z), (0, y - 0.012, z), 0.0055), cap((-0.016, y + 0.022, z), (0.016, y + 0.022, z), 0.0048), tor((0, y + 0.041, z), 0.0085, 0.0038, "z"),
          lock([(-0.026, y + 0.004, z), (-0.014, y - 0.012, z), (0, y - 0.016, z), (0.014, y - 0.012, z), (0.026, y + 0.004, z)], [0.004, 0.0058, 0.0058, 0.0058, 0.004], n=12), k=0.002)
    m.add(_seat(a), BRASS, vox=0.004, tris=420)
    m.bake(reach=0.25).save()


def tricorn(name="hat_tricorn", feather=True):
    m = _hat(name)
    y = 1.835
    # Brim turned up on three sides; corners at the front and the back quarters.
    lift = lambda a, r: 0.215 * sm(0.285, 0.46, r) * (0.5 - 0.5 * np.cos(a * 3)) ** 0.8 - 0.012 * sm(0.3, 0.5, r)
    rad = lambda a: 0.90 + 0.16 * np.cos(a * 3)

    def brim_of(r0, r1, t0, t1, rr=0.004):
        def fn(p):
            q = p - np.array([0, y, 0.02])
            a = np.arctan2(q[:, 0], -q[:, 2])
            r = np.hypot(q[:, 0], q[:, 2])
            rs = np.where(r > 0.28, 0.28 + (r - 0.28) / rad(a), r)
            return _p2(rs, q[:, 1] - lift(a, rs), [(r0, t0), (r1, t0), (r1, t1), (r0, t1)]) * 0.62 - rr
        return F(fn)
    from sdfkit import _poly2 as _p2
    m.add(_seat(brim_of(0.26, 0.50, -0.012, 0.016)), CLOTH, vox=0.0085, tris=3000, crease=60)
    m.add(_seat(brim_of(0.486, 0.512, -0.018, 0.022)), BRASS, vox=0.0075, tris=1500, crease=60)
    crown = rev((0, y, 0.02), [(0, 0.205), (0.15, 0.200), (0.232, 0.172), (0.275, 0.09), (0.302, 0.0), (0, 0.0)], 0.006, None, (1, 1.04))
    m.add(_seat(crown), CLOTH, vox=0.0115, tris=620, tone=lambda p: 1.1 + 0 * p[:, 0])
    m.add(_seat(rev((0, y, 0.02), [(0.25, 0.020), (0.306, 0.020), (0.294, 0.062), (0.25, 0.062)], 0.004, None, (1, 1.04))), ACCENT, vox=0.0085, tris=420)
    if feather:
        quill = lock([(0.245, y + 0.09, 0.05), (0.30, y + 0.24, 0.12), (0.27, y + 0.36, 0.26), (0.18, y + 0.385, 0.40)], [0.018, 0.052, 0.058, 0.012], 0.22, [(1, 0.1, 0.3), (1, 0.3, 0.2), (0.8, 0.7, 0), (0.5, 1, 0)], 18)
        m.add(_seat(quill.plus(lambda p: 0.004 * np.sin((p[:, 1] * 1.0 - p[:, 2] * 1.2) * 90))), WHITE, vox=0.0085, tris=720)
    m.bake(reach=0.25).save()


def _on_ring(f, a, y, up=0.0):
    """A point on a tilted head ring, a radians round from the front."""
    o = np.array([math.sin(a), 0, -math.cos(a)])
    yy = y + up + 0.040 * math.cos(a)
    q = hit(f, np.array([0, yy, 0.025]) + o * 0.8, -o)
    return np.array([q[0], y + up - 0.14 * q[2], q[2]])


def ember_circlet():
    m = _hat("hat_ember")
    y = 1.872
    skin_ = ell(CROWN, (0.272, 0.262, 0.275)).grow(0.052)
    ring_ = both(skin_.shell(0.024), band(y - 0.032, y + 0.030, (0, -0.14)), k=0.006)
    m.add(ring_, DARK, vox=0.0075, tris=1300, crease=60, tone=lambda p: 1.6 + 0 * p[:, 0])
    fl, gem = [], []
    for k in range(7):
        a = (k - 3) * 0.44
        c = _on_ring(skin_, a, y, 0.022) - np.array([math.sin(a), 0, -math.cos(a)]) * 0.012
        h = 0.15 - 0.018 * abs(k - 3)
        o = np.array([math.sin(a), 0, -math.cos(a)])
        t = np.array([math.cos(a), 0, math.sin(a)])
        fl.append(lock([tuple(c - np.array([0, 0.03, 0])), tuple(c + np.array([0, h * 0.35, 0]) + t * 0.014), tuple(c + np.array([0, h * 0.72, 0]) - t * 0.012 + o * 0.01), tuple(c + np.array([0, h, 0]) + t * 0.008 + o * 0.02)], [0.024, 0.034, 0.020, 0.003], 0.45, tuple(o), 12))
        gem.append(ell(tuple(_on_ring(skin_, a, y, -0.004)), (0.015, 0.019, 0.015)))
    m.add(U(*fl), GLOW, vox=0.0075, tris=1100, tone=lambda p: 0.8 + 0.5 * sm(y, y + 0.16, p[:, 1]))
    m.add(U(*gem), ACCENT, vox=0.006, tris=420)
    m.bake(reach=0.12).save()


def gale_crown():
    m = _hat("hat_gale")
    y = 1.876
    base_ = ell(CROWN, (0.272, 0.262, 0.275)).grow(0.056)
    ring_ = both(base_.shell(0.024), band(y - 0.034, y + 0.030, (0, -0.14)), k=0.006)
    m.add(ring_, BRASS, vox=0.0075, tris=1200, crease=60)
    curls = []
    for k in range(9):
        a = (k - 4) / 9 * math.tau
        big = 1.0 - 0.10 * abs(k - 4)
        o = np.array([math.sin(a), 0, -math.cos(a)])
        t = np.array([math.cos(a), 0, math.sin(a)]) * (1 if k >= 4 else -1)
        c = _on_ring(base_, a, y, 0.022) - o * 0.012
        up = np.array([0, 1.0, 0])
        h = 0.155 * big
        P = [c - up * 0.02, c + up * h * 0.55 + t * 0.012, c + up * h * 1.0 + t * 0.040, c + up * h * 0.92 + t * 0.074, c + up * h * 0.70 + t * 0.066, c + up * h * 0.72 + t * 0.046]
        curls.append(lock([tuple(q) for q in P], [0.020, 0.0165, 0.0135, 0.011, 0.0095, 0.008], 0.75, tuple(o), 20))
    m.add(U(*curls), BRASS, vox=0.0068, tris=2400, tone=lambda p: 0.9 + 0.2 * sm(y, y + 0.17, p[:, 1]))
    g = _on_ring(base_, 0.0, y, 0.004)
    m.add(ell(tuple(g + np.array([0, 0, -0.006])), (0.027, 0.036, 0.018)), GLOW, vox=0.006, tris=180)
    m.add(tor(tuple(g), 0.033, 0.0075, "z", None, (0.86, 1.12)), BRASS, vox=0.0055, tris=320)
    m.add(U(*[ell(tuple(_on_ring(base_, i * 0.42, y, 0.0)), 0.0125) for i in range(-7, 8) if i]), WHITE, vox=0.0055, tris=700)
    m.bake(reach=0.12).save()


def horned_helm():
    """After the Rime Jarl's: ringed iron, a gold brow and two great horns."""
    m = _hat("hat_horned")
    skull = ell(CROWN, (0.272, 0.262, 0.275)).grow(0.052)
    y = 1.835
    dome = both(skull, above(y - 0.035, (0, -0.10)), k=0.008)
    m.add(cut(dome, skull.grow(-0.030)), STEEL, vox=0.0092, tris=1300, tone=tone_(0.82, 1.08, 1.80, 2.02))
    m.add(cut(both(skull.grow(0.013), band(y - 0.040, y + 0.014, (0, -0.10)), k=0.005), skull.grow(-0.010)), BRASS, vox=0.0080, tris=900)
    m.add(cut(both(skull.grow(0.013), F(lambda p: np.abs(p[:, 0]) - 0.024)) & above(y), skull.grow(-0.010)), BRASS, vox=0.0080, tris=520)
    m.add(cut(both(skull.grow(0.010), F(lambda p: np.abs(p[:, 2] - 0.025) - 0.020)) & above(y), skull.grow(-0.010)), BRASS, vox=0.0080, tris=520, tone=lambda p: 0.9 + 0 * p[:, 0])
    m.add(U(*[ell(tuple(_on_ring(skull.grow(0.013), i * 0.52, y - 0.012, 0.0)), 0.0125) for i in range(-5, 7)]), STEEL, vox=0.0058, tris=560, tone=lambda p: 1.2 + 0 * p[:, 0])
    horn = lock([(0.285, y + 0.035, 0.020), (0.435, y + 0.060, 0.010), (0.545, y + 0.190, -0.030), (0.535, y + 0.375, -0.105)], [0.066, 0.060, 0.040, 0.004], n=20).plus(lambda p: 0.0045 * np.cos((p[:, 0] + p[:, 1] * 1.4) * 78))
    m.add(horn, WHITE, vox=0.0092, tris=760, mirror=True, tone=lambda p: 0.66 + 0.40 * sm(y + 0.05, y + 0.34, p[:, 1]))
    m.add(tor((0.300, y + 0.036, 0.018), 0.064, 0.014, "x", (0, 0, 9)), BRASS, vox=0.0075, tris=320, mirror=True)
    m.bake(reach=0.2).save()


def wolf_hood():
    """A rimewolf's pelt worn hood-fashion: ears up, snout over the brow, paws tied in front."""
    m = _hat("hat_wolf")
    skull = ell(CROWN, (0.272, 0.262, 0.275)).grow(0.050)
    hood = U(skull, ell((0, 1.62, 0.120), (0.300, 0.300, 0.250)), k=0.08)
    face = ell((0, 1.640, -0.300), (0.262, 0.235, 0.330))
    shape_ = cut(cut(hood, skull.grow(-0.030) | ell((0, 1.58, 0.05), (0.262, 0.330, 0.262))), face, 0.012)
    shape_ = both(shape_, above(1.395 + 0.0, (0, 0.10)))
    shag = lambda p: -0.009 * np.abs(np.sin(p[:, 0] * 52 + 1.7 * np.sin(p[:, 1] * 24))) * (0.5 + 0.5 * np.sin(p[:, 1] * 36 + p[:, 2] * 44))
    m.add(shape_.plus(shag), CLOTH, vox=0.0110, tris=2600, tone=tone_(0.80, 1.06, 1.45, 2.0))
    g = np.random.default_rng(3)
    ruff = []
    for k in range(19):
        a = math.radians(38 + k * 284 / 18)
        o = np.array([math.sin(a), 0, -math.cos(a)])
        q = np.array([math.sin(a) * 0.275, 1.445 + 0.03 * math.cos(a), 0.085 - math.cos(a) * 0.235])
        l = 0.12 + 0.05 * g.random()
        ruff.append(lock([tuple(q + (0, 0.05, 0)), tuple(q + o * 0.040 + (0, -l * 0.4, 0)), tuple(q + o * 0.022 + (0, -l, 0))], [0.040, 0.048, 0.004], 0.5, tuple(o), 8))
    m.add(U(*ruff, k=0.010), CLOTH2, vox=0.0105, tris=1500, tone=clumps(ruff, 0.12, 4, 0.98))
    snout = U(ell((0, 1.980, -0.170), (0.150, 0.080, 0.150)), lock([(0, 1.965, -0.250), (0, 1.925, -0.370), (0, 1.900, -0.435)], [0.090, 0.068, 0.045], 0.75, (0, 1, 0), 9), k=0.05)
    m.add(snout, CLOTH, vox=0.0095, tris=700, tone=lambda p: 1.05 + 0 * p[:, 0])
    m.add(ell((0, 1.912, -0.478), (0.034, 0.027, 0.026)), DARK, vox=0.0065, tris=140)
    m.add(U(*[cap((s_ * x, 1.878, z), (s_ * x, 1.835, z - 0.010), 0.012, 0.002) for s_ in (1, -1) for x, z in ((0.030, -0.440), (0.052, -0.390), (0.066, -0.335))]), WHITE, vox=0.0055, tris=320)
    m.add(lock([(0.055, 1.998, -0.275), (0.092, 2.005, -0.245), (0.122, 1.985, -0.205)], [0.007, 0.012, 0.005], n=8).sym(), DARK, vox=0.0060, tris=200)
    ear = cut(lock([(0.150, 2.000, -0.030), (0.195, 2.120, -0.010), (0.220, 2.215, 0.020)], [0.078, 0.060, 0.005], 0.5, (0.2, 0, -1), 10), lock([(0.150, 2.030, -0.075), (0.192, 2.110, -0.055), (0.212, 2.165, -0.030)], [0.046, 0.034, 0.004], 0.5, (0.2, 0, -1), 8), k=0.01)
    m.add(ear, CLOTH, vox=0.0088, tris=360, mirror=True, tone=lambda p: 0.92 + 0 * p[:, 0])
    m.bake(reach=0.2).save()


def bowler():
    """Won off an otter. Small, round and far too smart."""
    m = _hat("hat_bowler")
    y = 1.885
    crown = U(both(ell((0, y + 0.030, 0.012), (0.232, 0.225, 0.236)), above(y), k=0.012), rev((0, y, 0.012), [(0, -0.008), (0.226, -0.008), (0.226, 0.020), (0, 0.020)], 0.004), k=0.012)
    m.add(cut(crown, ell((0, y - 0.02, 0.012), (0.205, 0.205, 0.210))), CLOTH, vox=0.0092, tris=1100, tone=tone_(0.82, 1.12, y, y + 0.25))
    brim = rev((0, y, 0.012), [(0.205, -0.008), (0.330, 0.012), (0.356, 0.040), (0.348, 0.054), (0.322, 0.030), (0.205, 0.014)], 0.004)
    m.add(brim, CLOTH, vox=0.0092, tris=1000, tone=lambda p: 0.92 + 0 * p[:, 0])
    m.add(rev((0, y, 0.012), [(0.21, 0.014), (0.240, 0.014), (0.240, 0.066), (0.21, 0.066)], 0.003), ACCENT, vox=0.0080, tris=620)
    m.add(U(ell((0.236, y + 0.042, -0.02), (0.018, 0.030, 0.036)), ell((0.240, y + 0.040, 0.045), (0.016, 0.024, 0.032)), ell((0.246, y + 0.041, 0.012), 0.014)), ACCENT, vox=0.0070, tris=260)
    m.bake(reach=0.2).save()


def bicorne():
    """An admiral's, surrendered brim first."""
    m = _hat("hat_bicorne")
    y = 1.880

    def front_(p):
        x, h = np.abs(p[:, 0]), p[:, 1] - y
        top = 0.255 * np.sqrt(np.clip(1 - (x / 0.50) ** 1.7, 0, 1)) + 0.02
        return np.maximum(np.maximum(h - top, 0.055 * (x / 0.45) ** 2 - h) * 0.75, x - 0.47)

    hat = F(lambda p: np.maximum(front_(p), np.abs(p[:, 2] - 0.012) - (0.300 - 0.80 * np.maximum(p[:, 1] - y, 0.0)) * np.sqrt(np.clip(1 - (p[:, 0] / 0.47) ** 2, 0.02, 1))))
    hat = cut(hat, ell((0, y - 0.05, 0.012), (0.212, 0.190, 0.220)), 0.01)
    box_ = dict(lo=(-0.55, y - 0.06, -0.34), hi=(0.55, y + 0.36, 0.36))
    m.add(hat, CLOTH, vox=0.0105, tris=1700, tone=tone_(0.84, 1.12, y, y + 0.28), **box_)
    trim = both(hat.grow(0.009), F(lambda p: np.abs(front_(p) + 0.006) - 0.012)) & F(lambda p: y + 0.03 - p[:, 1])
    m.add(trim, BRASS, vox=0.0085, tris=1000, **box_)
    m.add(ell((0.115, y + 0.150, -0.185), (0.046, 0.046, 0.016), (-36, 0, 0)), ACCENT, vox=0.0070, tris=240)
    m.add(ell((0.115, y + 0.154, -0.198), (0.022, 0.022, 0.012), (-36, 0, 0)), WHITE, vox=0.0058, tris=140)
    m.bake(reach=0.2).save()


def hat_diver():
    """Copper, four windows, and a smell of rubber."""
    m = _hat("hat_diver")
    c = (0, 1.795, 0.005)
    ball = ell(c, (0.345, 0.345, 0.350))
    face_ = cyl((0, 1.775, -0.36), 0.205, 0.22, 0.01, "z")
    side = cyl((0.36, 1.80, 0.0), 0.120, 0.16, 0.01, "x").sym()
    shell_ = cut(cut(both(ball - ball.grow(-0.022), above(1.555)), face_), side)
    m.add(shell_, BRASS, vox=0.0120, tris=2600, tone=tone_(0.78, 1.12, 1.55, 2.12))
    m.add(U(tor((0, 1.775, -0.300), 0.215, 0.026, "z"), tor((0.335, 1.80, 0.0), 0.128, 0.018, "x").sym(), rev((0, 1.555, 0.005), [(0.225, -0.030), (0.315, -0.030), (0.345, 0.0), (0.318, 0.026), (0.270, 0.026)], 0.006)), STEEL, vox=0.0095, tris=1700)
    m.add(both(U(*[cap((0.352, 1.80 - 0.11, z), (0.352, 1.80 + 0.11, z), 0.0085) for z in (-0.045, 0.045)], *[cap((0.352, y, -0.11), (0.352, y, 0.11), 0.0085) for y in (1.755, 1.845)]).sym(), F(lambda p: -1 + 0 * p[:, 0])), BRASS, vox=0.0075, tris=700)
    m.add(U(*[ell((math.sin(a) * 0.238, 1.775 + math.cos(a) * 0.238, -0.306), 0.015) for a in np.linspace(0, math.tau, 9)[:-1]], *[ell((math.sin(a) * 0.318, 1.560, 0.005 + math.cos(a) * 0.318), 0.017) for a in np.linspace(0, math.tau, 13)[:-1]]), BRASS, vox=0.0075, tris=900, tone=lambda p: 1.2 + 0 * p[:, 0])
    m.add(U(lock([(0.0, 2.12, 0.10), (0.0, 2.20, 0.16), (0.0, 2.19, 0.27), (0.0, 2.08, 0.36)], [0.034, 0.034, 0.032, 0.036], n=12), cyl((0, 2.145, 0.0), 0.050, 0.020, 0.006)), STEEL, vox=0.0095, tris=420)
    m.bake(reach=0.2).save()


def tone_(lo, hi, y0, y1):
    return lambda p: lo + (hi - lo) * sm(y0, y1, p[:, 1])


GEAR = (horned_helm, wolf_hood, bowler, bicorne, hat_diver, rapier, cutlass, scabbard, glide_wing, flintlock, blunderbuss, crossbow, gale_blaster, buckler, musket, pan, broom, oar, straw_hat, sailor_cap, tricorn, ember_circlet, gale_crown)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in GEAR:
            f()
    print("GEAR DONE")
