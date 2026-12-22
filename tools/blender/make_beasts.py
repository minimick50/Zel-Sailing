# Creatures of the isles (see sdfkit.py). Everything faces -z.
#   blender -b --python make_beasts.py -- --only toad,crab
# Slots: 0 hide, 1 belly, 2 darker hide, 3 crust or bone, 4 accent, 5 eye,
# 6 pupil, 7 wood, 8 gold, 9 second accent, 10 dark, 15 white.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import sm, ripple, star, on
from sdfkit import *
from sdfkit import _n

HIDE, BELLY, SHADE, CRUST, ACC, EYE, PUPIL, WOOD, GOLD, ACC2, DARK, WHITE = 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15


def tone(lo, hi, y0, y1):
    return lambda p: lo + (hi - lo) * sm(y0, y1, p[:, 1])


def flat(v):
    return lambda p: v + 0 * p[:, 0]


def aim(n):
    """Euler angles that turn +y toward n."""
    n = _n(n)
    rx = math.degrees(math.asin(max(-1, min(1, n[2]))))
    rz = -math.degrees(math.atan2(n[0], n[1]))
    return (rx, 0, rz)


def barnacle(c, n, r):
    """A little volcano growing along n."""
    n = _n(n)
    c = np.array(c, float)
    cone = cap(tuple(c - n * r * 0.3), tuple(c + n * r * 1.05), r * 0.95, r * 0.52)
    return cut(cone, cap(tuple(c + n * r * 1.1), tuple(c + n * r * 2.2), r * 0.30, r * 0.5), k=r * 0.12)


def crust(f, spots, r0=0.05):
    """Barnacles standing on a surface: spots are (x, y, z, size) looked up from outside."""
    out = []
    for (x, y, z, s) in spots:
        q = snap(f, np.array([[x, y, z]], float), 0.4, 14)[0]
        n = grad(f, q[None])[0]
        out.append(barnacle(q, n, r0 * s))
    return U(*out)


def eyeball(m, c, r, bone, look=(0, 0, -1), slit="h", lid=0.35, lid_slot=HIDE, tilt=14, vox=None, mirror=True):
    """Eye, pupil, glint and a heavy lid."""
    v = vox or r * 0.085
    c = np.array(c, float)
    look = _n(look)
    ball = ell(tuple(c), r)
    m.add(ball, EYE, bone, v * 1.4, 260, mirror=mirror)
    up = np.array([0, 1.0, 0])
    side = _n(np.cross(look, up))
    up = _n(np.cross(side, look))
    a, b = (0.62, 0.20) if slit == "h" else ((0.20, 0.66) if slit == "v" else ((0.42, 0.46) if slit == "o" else (0.32, 0.34)))
    pup = F(lambda p: np.maximum(np.hypot((p - c) @ side / a, (p - c) @ up / b) - r, -((p - c) @ look)))
    m.add(both(ball.grow(r * 0.035), pup), PUPIL, bone, v, 160, mirror=mirror)
    g = c + _n(look * 0.80 + up * 0.42 + side * 0.34) * r
    m.add(ell(tuple(g), r * 0.17), WHITE, bone, v, 70, mirror=mirror)
    if lid is not None:
        s = 1 if c[0] >= 0 else -1
        pl = F(lambda p: (c[1] + lid * r + math.tan(math.radians(tilt)) * (p[:, 0] - c[0]) * s - p[:, 1]))
        m.add(cut(both(ell(tuple(c), r * 1.16), pl, k=r * 0.06), ell(tuple(c), r * 0.9)), lid_slot, bone, v * 1.2, 260, mirror=mirror, tone=flat(0.82))


# ------------------------------------------------------------------ bogtoad
def toad():
    m = Model("toad", {"body": (None, (0, 0.40, 0.05)), "throat": ("body", (0, 0.36, -0.20)),
                       "hind_r": ("body", (0.46, 0.36, 0.30)), "hind_l": ("body", (-0.46, 0.36, 0.30)), "fore_r": ("body", (0.38, 0.34, -0.26)), "fore_l": ("body", (-0.38, 0.34, -0.26))})
    trunk = U(ell((0, 0.47, 0.12), (0.60, 0.40, 0.58)), ell((0, 0.53, -0.20), (0.60, 0.29, 0.40)), k=0.20)
    domes = ell((0.285, 0.780, -0.270), (0.205, 0.205, 0.205)).sym()
    warts = []
    rng = np.random.default_rng(5)
    for k in range(34):
        a, t = k * 2.39996, 0.18 + 0.72 * ((k * 0.618) % 1)
        d = np.array([math.sin(a) * t, math.sqrt(max(0, 1 - t * t)), math.cos(a) * t])
        q = snap(trunk, np.array([(0, 0.47, 0.12) + d * np.array((0.60, 0.42, 0.58))]), 0.3, 8)[0]
        if q[2] > -0.30:
            warts.append(ell(tuple(q), 0.030 + 0.034 * rng.random()))
    hide = U(U(trunk, domes, k=0.075), *warts, k=0.030)
    lip = lock([(-0.585, 0.600, -0.10), (-0.50, 0.545, -0.40), (-0.28, 0.500, -0.545), (0, 0.488, -0.592), (0.28, 0.500, -0.545), (0.50, 0.545, -0.40), (0.585, 0.600, -0.10)], [0.012, 0.017, 0.019, 0.019, 0.019, 0.017, 0.012], n=36)
    m.add(cut(hide, lip, 0.016), HIDE, "body", 0.0165, 2600, tone=tone(0.84, 1.08, 0.2, 0.85))
    m.add(both(lip.grow(0.004), hide.grow(-0.008)), DARK, "body", 0.0100, 420)
    pouch = U(ell((0, 0.330, -0.180), (0.500, 0.200, 0.375)), ell((0, 0.270, 0.10), (0.44, 0.17, 0.44)), k=0.10)
    m.add(both(pouch.plus(lambda p: 0.006 * np.cos(p[:, 0] * 44)), below(0.470, (0, 0.10)), k=0.02), BELLY, lambda p: (lambda t: {"throat": t, "body": 1 - t})(sm(0.02, -0.25, p[:, 2])), 0.0150, 900)
    m.add(ell((0.075, 0.625, -0.565), (0.020, 0.013, 0.022)).sym(), DARK, "body", 0.0080, 120)
    eyeball(m, (0.300, 0.800, -0.325), 0.158, "body", (0.22, 0.02, -1), "h", 0.30, HIDE, -14)
    # Legs with splayed, round-tipped toes.
    def toes(c, r, ln, spread, yaw):
        out = []
        for k in (-1, 0, 1):
            a = math.radians(yaw + k * spread)
            e = np.array(c) + np.array([math.sin(a), 0, -math.cos(a)]) * ln * (1.0 if k == 0 else 0.90)
            out += [cap(c, (e[0], 0.028, e[2]), r, r * 0.62), ell((e[0], 0.030, e[2]), (r * 1.02, r * 0.82, r * 1.02))]
        return U(*out, k=0.012)
    hind = U(ell((0.545, 0.300, 0.290), (0.185, 0.235, 0.320), (-16, 12, 0)), cap((0.640, 0.200, 0.420), (0.660, 0.060, 0.120), 0.085, 0.060), k=0.05)
    m.add(hind, HIDE, "hind_r", 0.0150, 620, mirror=True, tone=tone(0.82, 1.02, 0.05, 0.5))
    m.add(both(toes((0.660, 0.055, 0.120), 0.050, 0.235, 34, 14), above(0.0)), SHADE, "hind_r", 0.0125, 420, mirror=True)
    m.add(U(cap((0.375, 0.360, -0.270), (0.465, 0.200, -0.345), 0.105, 0.075), cap((0.465, 0.200, -0.345), (0.425, 0.055, -0.440), 0.075, 0.052), k=0.03), HIDE, "fore_r", 0.0140, 360, mirror=True, tone=flat(0.92))
    m.add(both(toes((0.425, 0.050, -0.440), 0.042, 0.150, 38, 8), above(0.0)), SHADE, "fore_r", 0.0115, 360, mirror=True)
    # Barnacles and stubby coral down the back.
    m.add(crust(hide, [(0.34, 0.9, 0.22, 1.35), (0.22, 0.95, 0.34, 0.9), (0.42, 0.8, 0.40, 0.95), (-0.26, 0.95, 0.10, 1.2), (-0.38, 0.85, 0.22, 0.85), (-0.30, 0.85, 0.42, 1.25), (-0.16, 0.9, 0.52, 0.8), (0.10, 0.85, 0.60, 1.0), (0.50, 0.65, 0.12, 0.8)], 0.052), CRUST, "body", 0.0100, 1200)
    coral = []
    for k, (z, h) in enumerate(((-0.02, 0.20), (0.19, 0.245), (0.40, 0.185))):
        b = snap(trunk, np.array([[0.02 * (-1) ** k, 0.95, z]]), 0.3, 10)[0]
        tip = b + (0.015, h, 0.075)
        coral += [lock([tuple(b - (0, 0.03, 0)), tuple(b + (0.0, h * 0.5, 0.02)), tuple(tip)], [0.046, 0.034, 0.022], n=8), cap(tuple(b + (0, h * 0.42, 0.018)), tuple(b + (0.075, h * 0.78, 0.045)), 0.026, 0.019), cap(tuple(b + (0, h * 0.55, 0.025)), tuple(b + (-0.070, h * 0.92, 0.060)), 0.024, 0.018)]
    m.add(U(*coral, k=0.014), ACC, "body", 0.0100, 900, tone=tone(0.85, 1.25, 0.85, 1.12))
    m.bake(reach=0.3).save()


def toad_crown():
    """The Mother's crown: driftwood gold, slightly too small."""
    m = Model("toad_crown")
    ring = rev((0, 0, 0), [(0.255, -0.060), (0.305, -0.060), (0.325, 0.060), (0.275, 0.060)], 0.008)
    pts = []
    for k in range(7):
        a = k * math.tau / 7
        o = np.array([math.sin(a), 0, -math.cos(a)])
        pts += [cap(tuple(o * 0.300 + (0, 0.03, 0)), tuple(o * 0.345 + (0, 0.225, 0)), 0.052, 0.012), ell(tuple(o * 0.350 + (0, 0.238, 0)), 0.026)]
    m.add(U(ring, *pts, k=0.016), GOLD, None, 0.0105, 1700, tone=tone(0.85, 1.12, -0.05, 0.22))
    m.add(U(*[ell((math.sin(a) * 0.318, 0.0, -math.cos(a) * 0.318), (0.036, 0.040, 0.030)) for a in [k * math.tau / 7 for k in range(7)]]), ACC2, None, 0.0090, 560)
    m.bake(reach=0.15).save()


def storm_crown():
    """The Squall King's: iron spikes round a storm stone."""
    m = Model("storm_crown")
    ring = rev((0, 0, 0), [(0.255, -0.070), (0.315, -0.070), (0.330, 0.050), (0.270, 0.050)], 0.006)
    sp = []
    for k in range(9):
        a = k * math.tau / 9
        o = np.array([math.sin(a), 0, -math.cos(a)])
        h = 0.40 if k % 3 == 0 else (0.24 if k % 3 == 1 else 0.29)
        t = np.array([math.cos(a), 0, math.sin(a)])
        sp.append(lock([tuple(o * 0.295), tuple(o * 0.335 + (0, h * 0.5, 0) + t * 0.018), tuple(o * 0.330 + (0, h, 0) - t * 0.012)], [0.044, 0.030, 0.003], n=8))
    m.add(U(ring, *sp, k=0.012), DARK, None, 0.0100, 1900, tone=tone(0.9, 1.5, -0.05, 0.36))
    m.add(ell((0, 0.0, -0.325), (0.056, 0.070, 0.040)), ACC2, None, 0.0090, 200)
    m.add(tor((0, 0.0, -0.320), 0.066, 0.012, "z", None, (0.86, 1.1)), GOLD, None, 0.0085, 260)
    m.bake(reach=0.15).save()


# ------------------------------------------------------------------ crabs
def crab(king=False):
    J = {"body": (None, (0, 0.45, 0))}
    for s, x in (("r", 1), ("l", -1)):
        J["claw_" + s] = ("body", (x * 0.52, 0.52, -0.34))
        J["pinch_" + s] = ("claw_" + s, (x * 0.80, 0.56, -0.70))
        J["eye_" + s] = ("body", (x * 0.17, 0.76, -0.40))
        for k in range(3):
            J["leg%d_%s" % (k, s)] = ("body", (x * 0.52, 0.42, -0.08 + k * 0.20))
    m = Model("crab_king" if king else "crab", J)
    # A wide shell with a scalloped rim.
    top = ell((0, 0.56, 0.05), (0.76, 0.335, 0.54))
    rim = lambda a: 1.0 + 0.030 * np.cos(a * 13)
    shell_ = F(lambda p: top((p - np.array([0, 0.56, 0.05])) / np.stack((rim(np.arctan2(p[:, 0], -p[:, 2])), np.ones(len(p)), rim(np.arctan2(p[:, 0], -p[:, 2]))), 1) + np.array([0, 0.56, 0.05])))
    bumps = [ell(tuple(snap(top, np.array([[x, 1.0, z]], float), 0.4, 14)[0]), r) for (x, z, r) in ((0, 0.10, 0.10), (0.26, 0.0, 0.085), (-0.26, 0.0, 0.085), (0.20, 0.28, 0.075), (-0.20, 0.28, 0.075), (0.46, 0.12, 0.070), (-0.46, 0.12, 0.070), (0, -0.20, 0.07))]
    carapace = both(U(shell_, *bumps, k=0.07), above(0.500, (0, -0.06)), k=0.03)
    m.add(carapace, HIDE, "body", 0.0155, 2300, tone=tone(0.82, 1.10, 0.5, 0.9))
    under = both(ell((0, 0.50, 0.03), (0.68, 0.235, 0.48)), below(0.520, (0, -0.06)), k=0.03)
    m.add(under, BELLY, "body", 0.0165, 700, tone=flat(0.92))
    m.add(U(*[cap((x, 0.455, -0.395 + abs(x) * 0.22), (x * 0.7, 0.360, -0.430 + abs(x) * 0.2), 0.030, 0.018) for x in (-0.13, -0.045, 0.045, 0.13)], k=0.006), SHADE, "body", 0.0105, 360)
    # Eyes on stalks.
    for s in (1,):
        m.add(lock([(0.165, 0.72, -0.36), (0.180, 0.86, -0.42), (0.195, 0.985, -0.440)], [0.052, 0.040, 0.044], n=10), HIDE, "eye_r", 0.0105, 260, mirror=True)
        eyeball(m, (0.200, 1.075, -0.445), 0.105, "eye_r", (0.10, 0.0, -1), "o" if not king else "h", 0.18 if not king else 0.10, HIDE, -8 if not king else -22)
    # Legs: two bends and a sharp tip.
    for k in range(3):
        z = -0.08 + k * 0.20
        dz = (-0.14, 0.03, 0.22)[k]
        leg = U(cap((0.52, 0.42, z), (0.84, 0.560, z + dz * 0.5), 0.074, 0.058), cap((0.84, 0.560, z + dz * 0.5), (1.02, 0.270, z + dz * 0.9), 0.060, 0.044), k=0.02)
        m.add(leg, HIDE, "leg%d_r" % k, 0.0130, 420, mirror=True, tone=tone(0.80, 1.05, 0.2, 0.6))
        m.add(cap((1.02, 0.285, z + dz * 0.9), (1.075, 0.0, z + dz), 0.044, 0.008), SHADE, "leg%d_r" % k, 0.0105, 200, mirror=True)
    # Claws.
    K = 1.18 if king else 1.0
    arm = U(cap((0.52, 0.52, -0.34), (0.80, 0.50, -0.42), 0.088, 0.078), cap((0.80, 0.50, -0.42), (0.80, 0.55, -0.62), 0.080, 0.092), k=0.03)
    m.add(arm, HIDE, "claw_r", 0.0130, 420, mirror=True, tone=flat(0.90))
    palm = U(ell((0.79, 0.560, -0.78), (0.150 * K, 0.175 * K, 0.215 * K)), lock([(0.84, 0.620, -0.86), (0.86, 0.690, -1.04), (0.76, 0.650, -1.20), (0.66, 0.565, -1.255)], [0.115 * K, 0.095 * K, 0.055 * K, 0.010], n=14), k=0.05)
    m.add(palm, HIDE, "claw_r", 0.0135, 900, mirror=True, tone=tone(0.90, 1.12, 0.4, 0.75))
    m.add(lock([(0.80, 0.500, -0.84), (0.82, 0.420, -0.99), (0.75, 0.435, -1.12), (0.68, 0.505, -1.190)], [0.085 * K, 0.070 * K, 0.043 * K, 0.008], n=12), BELLY, "pinch_r", 0.0120, 420, mirror=True, tone=flat(1.05))
    m.add(U(*[ell((0.79 - 0.03 * k, 0.560 - 0.012 * k + 0.02, -0.98 - 0.075 * k), 0.026) for k in range(3)]), WHITE, "claw_r", 0.0085, 200, mirror=True)
    if king:
        m.add(crust(carapace, [(0.60, 0.75, 0.0, 1.3), (0.52, 0.8, 0.26, 1.0), (0.62, 0.7, 0.18, 0.8), (-0.60, 0.75, 0.02, 1.2), (-0.50, 0.8, 0.30, 1.1), (-0.66, 0.7, 0.16, 0.8), (0.12, 0.85, -0.38, 0.9), (-0.10, 0.9, -0.40, 0.7), (0.34, 0.8, 0.42, 0.9), (-0.34, 0.8, 0.44, 0.9), (0.0, 0.8, 0.52, 1.1), (0.42, 0.9, -0.22, 0.8), (-0.44, 0.9, -0.20, 0.9)], 0.062), CRUST, "body", 0.0115, 1900)
        m.add(crust(palm, [(0.92, 0.72, -0.80, 1.0), (0.88, 0.78, -0.92, 0.8), (0.95, 0.60, -0.90, 0.8)], 0.050), CRUST, "claw_r", 0.0105, 620, mirror=True)
        weed = [lock([(x, 0.42, -0.42 + abs(x) * 0.3), (x * 1.05, 0.25, -0.50 + abs(x) * 0.3), (x * 1.0 + 0.02 * (-1) ** k, 0.10 + abs(x) * 0.2, -0.47 + abs(x) * 0.3)], [0.030, 0.040, 0.006], 0.4, (x, 0, -1), 10) for k, x in enumerate((-0.30, -0.20, -0.10, 0.0, 0.10, 0.20, 0.30))]
        m.add(U(*weed), ACC, "body", 0.0110, 900)
    else:
        m.add(crust(carapace, [(0.48, 0.8, 0.26, 1.0), (0.38, 0.85, 0.34, 0.7), (-0.52, 0.8, 0.12, 0.9)], 0.050), CRUST, "body", 0.0100, 420)
    m.bake(reach=0.35).save()


def crab_king():
    crab(True)


def barnacle_plate():
    """An iron-hard cluster with a ring to hook. Origin at its base."""
    m = Model("barnacle_plate")
    base = ell((0, 0.02, 0), (0.74, 0.22, 0.70)).plus(lambda p: 0.018 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 9))
    m.add(both(base, above(-0.14)), CRUST, None, 0.022, 900, tone=flat(0.78))
    bs = [barnacle((0, 0.16, 0), (0, 1, 0), 0.27)]
    for k in range(6):
        a = k * math.tau / 6 + 0.3
        bs.append(barnacle((math.sin(a) * 0.43, 0.13, math.cos(a) * 0.42), (math.sin(a) * 0.45, 1, math.cos(a) * 0.45), 0.150 + 0.045 * (k % 2)))
    f = U(*bs)
    m.add(f.plus(lambda p: 0.007 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 28)), CRUST, None, 0.0165, 2600, tone=tone(0.80, 1.14, 0.1, 0.6))
    m.add(tor((0, 0.62, 0), 0.205, 0.045, "z"), GOLD, None, 0.0165, 700)
    m.add(U(tor((0, 0.42, 0), 0.10, 0.035, "x"), cyl((0, 0.36, 0), 0.14, 0.03, 0.01), k=0.02), DARK, None, 0.0165, 420, tone=flat(2.2))
    m.bake(reach=0.4).save()


# ------------------------------------------------------------------ shellback
def shellback():
    J = {"body": (None, (0, 0.55, 0.1)), "head": ("body", (0, 0.62, -0.62)), "case_r": ("body", (0.05, 1.10, -0.40)), "case_l": ("body", (-0.05, 1.10, -0.40))}
    for s, x in (("r", 1), ("l", -1)):
        for k in range(3):
            J["leg%d_%s" % (k, s)] = ("body", (x * 0.52, 0.42, -0.36 + k * 0.42))
    m = Model("shellback", J)
    dome = ell((0, 0.68, 0.18), (0.80, 0.62, 0.98))
    case = dome.plus(lambda p: -0.016 * np.cos(np.arctan2(np.abs(p[:, 0]), np.maximum(p[:, 1] - 0.68, 0.001)) * 12.0) * sm(1.15, 0.7, p[:, 2]))
    half = both(both(case, above(0.62, (0, 0.03)), k=0.05), F(lambda p: 0.012 - p[:, 0]), k=0.022)
    m.add(half, HIDE, "case_r", 0.0190, 1700, mirror=True, tone=tone(0.80, 1.14, 0.6, 1.3))
    spots = [ell(tuple(snap(dome, np.array([[x, 1.3, z]], float), 0.5, 14)[0]), (r, r * 0.8, r)) for (x, z, r) in ((0.30, -0.10, 0.115), (0.42, 0.34, 0.135), (0.22, 0.70, 0.105))]
    m.add(both(U(*spots), F(lambda p: 0.03 - p[:, 0])), GOLD, "case_r", 0.0150, 420, mirror=True)
    m.add(both(ell((0, 0.58, 0.16), (0.72, 0.36, 0.90)), below(0.645, (0, 0.03)), k=0.04), BELLY, "body", 0.0200, 900, tone=flat(0.86))
    thorax = U(ell((0, 0.70, -0.52), (0.62, 0.46, 0.34)), ell((0, 0.98, -0.50), (0.30, 0.18, 0.24)), k=0.08)
    m.add(thorax, SHADE, "body", 0.0170, 900, tone=tone(0.85, 1.12, 0.4, 1.1))
    # Head: a bone plate and a great forked horn.
    plate = U(ell((0, 0.60, -0.92), (0.44, 0.33, 0.28)), ell((0, 0.80, -0.96), (0.24, 0.17, 0.17)), k=0.08)
    m.add(plate, CRUST, "head", 0.0155, 900, tone=tone(0.80, 1.08, 0.35, 0.95))
    horn = U(lock([(0, 0.80, -0.98), (0, 0.98, -1.24), (0, 1.26, -1.42), (0, 1.52, -1.40)], [0.150, 0.118, 0.080, 0.012], n=16), lock([(0, 1.12, -1.36), (0.10, 1.28, -1.52), (0.20, 1.46, -1.55)], [0.070, 0.054, 0.010], n=10).sym(), k=0.04).plus(lambda p: 0.0055 * np.cos((p[:, 1] - p[:, 2] * 0.7) * 72))
    m.add(horn, WHITE, "head", 0.0150, 1200, tone=tone(0.74, 1.06, 0.8, 1.4))
    m.add(lock([(0.13, 0.40, -1.06), (0.24, 0.36, -1.24), (0.17, 0.35, -1.38), (0.04, 0.37, -1.42)], [0.070, 0.056, 0.036, 0.006], n=12), DARK, "head", 0.0130, 360, mirror=True, tone=flat(1.6))
    eyeball(m, (0.300, 0.680, -1.090), 0.092, "head", (0.45, 0.05, -1), "o", 0.12, CRUST, -22)
    m.add(lock([(0.20, 0.84, -1.04), (0.40, 1.02, -1.16), (0.56, 1.03, -1.32)], [0.024, 0.018, 0.022], n=10), DARK, "head", 0.0110, 260, mirror=True, tone=flat(1.6))
    for k in range(3):
        z, dz = -0.36 + k * 0.42, (-0.20, 0.04, 0.26)[k]
        leg = U(cap((0.50, 0.42, z), (0.92, 0.560, z + dz * 0.5), 0.098, 0.072), cap((0.92, 0.560, z + dz * 0.5), (1.06, 0.100, z + dz), 0.070, 0.044), k=0.025)
        m.add(leg, SHADE, "leg%d_r" % k, 0.0150, 460, mirror=True, tone=flat(0.86))
        m.add(U(cap((1.06, 0.110, z + dz), (1.18, 0.022, z + dz - 0.06), 0.040, 0.012), cap((1.06, 0.110, z + dz), (1.18, 0.022, z + dz + 0.05), 0.040, 0.012), k=0.01), DARK, "leg%d_r" % k, 0.0120, 220, mirror=True, tone=flat(1.5))
    m.bake(reach=0.4).save()


# ------------------------------------------------------------------ mossguard
def chunk(c, half, seed, r=0.06, rough=0.020, rot=None):
    """A weathered block: rounded box with chipped, faceted faces."""
    g = np.random.default_rng(seed)
    f = box(c, half, r, rot)
    for _ in range(7):
        n = _n(g.normal(size=3))
        d = float(np.abs(n) @ np.array(half)) * (0.80 + 0.13 * g.random())
        f = both(f, F(lambda p, n=n, d=d: (p - np.array(c)) @ n - d), k=0.02)
    ph = g.random(3) * 6
    return f.plus(lambda p: rough * 0.35 * (np.sin(p[:, 0] * 17 + ph[0]) * np.sin(p[:, 1] * 15 + ph[1]) * np.sin(p[:, 2] * 16 + ph[2])))


def moss_on(f, y, depth=0.045, drip=0.07, seed=0.0):
    """Moss lying over the top of a shape with drips down its sides."""
    edge = lambda p: y - drip * (0.5 + 0.5 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5 + seed)) * (0.6 + 0.4 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 11 + seed * 2))
    return cut(both(f.grow(depth).plus(lambda p: -0.012 * np.sin(p[:, 0] * 40) * np.sin(p[:, 2] * 40 + 1)), F(lambda p: edge(p) - p[:, 1]), k=0.03), f.grow(-0.02))


def mossguard():
    m = Model("mossguard", {"body": (None, (0, 0.80, 0)), "head": ("body", (0, 1.72, -0.06)), "club": ("body", (0.68, 1.50, 0)), "guard": ("body", (-0.66, 1.40, 0)),
                            "leg_r": ("body", (0.28, 0.72, 0)), "leg_l": ("body", (-0.28, 0.72, 0))})
    chest = U(chunk((0, 1.27, 0), (0.60, 0.40, 0.42), 3, 0.10), chunk((0, 0.92, 0.01), (0.44, 0.24, 0.34), 8, 0.08), k=0.03)
    rune = F(lambda p: np.minimum(np.abs(np.hypot(p[:, 0], p[:, 1] - 1.27) - 0.135) - 0.020, np.minimum(np.maximum(np.abs(p[:, 0]) - 0.019, np.abs(p[:, 1] - 1.27) - 0.235), np.hypot(p[:, 0], p[:, 1] - 1.27) - 0.052)))
    m.add(cut(chest, both(chest.grow(0.03) - chest.grow(-0.022), both(rune, front(-0.1))), 0.006), HIDE, "body", 0.0165, 2600, tone=tone(0.78, 1.08, 0.7, 1.6))
    m.add(both(both(chest.grow(-0.014) - chest.grow(-0.045), rune), front(-0.1)), ACC2, "body", 0.0120, 620)
    m.add(moss_on(chest, 1.56, 0.050, 0.16, 0.6), BELLY, "body", 0.0165, 1500, tone=tone(0.80, 1.16, 1.35, 1.72))
    # Vines round the waist, mushrooms and a flower on the shoulder.
    m.add(both(chest.grow(0.034), F(lambda p: np.abs(p[:, 1] - 0.965 - 0.045 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 5)) - 0.024), k=0.01), WOOD, "body", 0.0145, 800)
    leafs = []
    for k in range(9):
        a = k * math.tau / 9
        o = np.array([math.sin(a), 0, math.cos(a)])
        q = hit(chest.grow(0.034), np.array((0, 0.965 + 0.045 * math.sin(a * 5), 0)) + o, -o)
        leafs.append(lock([tuple(q), tuple(q + o * 0.05 + (0, -0.05, 0)), tuple(q + o * 0.045 + (0, -0.12, 0))], [0.012, 0.045, 0.004], 0.35, tuple(o), 8))
    m.add(U(*leafs), BELLY, "body", 0.0120, 760, tone=flat(1.18))
    for (x, y, z, r) in ((0.40, 1.70, 0.18, 0.085), (0.29, 1.72, 0.26, 0.060), (0.49, 1.66, 0.05, 0.052)):
        m.add(cap((x, y - 0.03, z), (x, y + r * 0.9, z), r * 0.34, r * 0.28), WHITE, "body", 0.0100, 120)
        m.add(both(ell((x, y + r * 0.85, z), (r, r * 0.78, r)), above(y + r * 0.80)), ACC, "body", 0.0100, 220)
    # Head: a cap of moss, a brow, two lit eyes.
    skull = U(chunk((0, 1.98, -0.10), (0.33, 0.27, 0.30), 12, 0.09, 0.014), chunk((0, 2.045, -0.37), (0.30, 0.055, 0.085), 5, 0.03, 0.010), chunk((0, 1.83, -0.34), (0.19, 0.090, 0.10), 4, 0.04, 0.010), k=0.03)
    sock = ell((0.135, 1.950, -0.405), (0.075, 0.050, 0.090)).sym()
    m.add(cut(skull, sock, 0.012), HIDE, "head", 0.0140, 1500, tone=tone(0.84, 1.10, 1.75, 2.2))
    m.add(ell((0.135, 1.948, -0.365), (0.058, 0.038, 0.040)), EYE, "head", 0.0090, 200, mirror=True)
    m.add(moss_on(skull, 2.13, 0.045, 0.09, 2.0), BELLY, "head", 0.0140, 900, tone=tone(0.84, 1.16, 2.0, 2.26))
    sprout = [lock([(0.02, 2.24, -0.02), (0.02 + s * 0.05, 2.36, -0.02), (0.02 + s * 0.16, 2.42, -0.03)], [0.012, 0.012 + 0.030, 0.004], 0.4, (0, 1, 0.3), 10) for s in (1, -1)]
    m.add(U(*sprout), BELLY, "head", 0.0100, 260, tone=flat(1.35))
    # Legs.
    leg = U(chunk((0.29, 0.52, 0), (0.185, 0.24, 0.20), 21, 0.07), chunk((0.30, 0.17, -0.05), (0.235, 0.17, 0.285), 23, 0.08), k=0.02)
    m.add(leg, HIDE, "leg_r", 0.0165, 900, mirror=True, tone=tone(0.72, 0.98, 0.0, 0.7))
    m.add(moss_on(chunk((0.30, 0.17, -0.05), (0.235, 0.17, 0.285), 23, 0.08), 0.30, 0.028, 0.06, 3.0), BELLY, "leg_r", 0.0145, 520, mirror=True, tone=flat(0.90))
    # Arms: stacked blocks; the right one holds a maul.
    for s, bone, seed in ((1, "club", 31), (-1, "guard", 37)):
        x = 0.74 * s
        up = U(chunk((x, 1.45, 0), (0.205, 0.195, 0.215), seed, 0.08), chunk((x + 0.015 * s, 1.12, -0.01), (0.150, 0.175, 0.155), seed + 1, 0.06), chunk((x + 0.02 * s, 0.80, -0.03), (0.200, 0.170, 0.205), seed + 2, 0.07), k=0.018)
        m.add(up, HIDE, bone, 0.0165, 1300, group="arm" + bone, tone=tone(0.80, 1.08, 0.7, 1.6))
        m.add(moss_on(chunk((x, 1.45, 0), (0.205, 0.195, 0.215), seed, 0.08), 1.56, 0.045, 0.12, seed), BELLY, bone, 0.0150, 620, group="arm" + bone, tone=flat(1.05))
    hx, hy = 0.755, 0.76
    m.add(lock([(hx, hy, 0.30), (hx + 0.01, hy, -0.10), (hx - 0.01, hy + 0.01, -0.55), (hx, hy, -0.80)], [0.066, 0.056, 0.060, 0.070], n=16).plus(lambda p: -0.005 * np.sin(p[:, 2] * 40 + p[:, 0] * 60)), WOOD, "club", 0.0140, 520, group="armclub")
    maul = chunk((hx, hy, -0.98), (0.255, 0.270, 0.285), 44, 0.08)
    m.add(maul, SHADE, "club", 0.0170, 900, group="armclub", tone=tone(0.80, 1.10, 0.5, 1.0))
    m.add(both(maul.grow(0.018), F(lambda p: np.abs(p[:, 2] + 0.98) - 0.055), k=0.01), DARK, "club", 0.0150, 460, group="armclub", tone=flat(2.0))
    m.bake(reach=0.5).save()


def moss_shield():
    """Round, plank-built, iron-rimmed. Faces -z, centre at the origin."""
    m = Model("moss_shield")
    disc = cyl((0, 0, 0), 0.86, 0.062, 0.02, "z").plus(lambda p: 0.0 * p[:, 0])
    dish = lambda f: f.warp(lambda p: np.stack((p[:, 0], p[:, 1], p[:, 2] + 0.10 * (1 - np.hypot(p[:, 0], p[:, 1]) ** 2)), 1))
    planks = [dish(both(disc, F(lambda p, x=x: np.abs(p[:, 0] - x) - 0.130), k=0.012)) for x in np.arange(-3, 4) * 0.272]
    m.add(U(*planks), WOOD, None, 0.0165, 2000, tone=clumps(planks, 0.14, 4, 0.98, lambda p: 0.05 * np.sin(p[:, 1] * 26 + p[:, 0] * 31)), crease=40)
    m.add(dish(tor((0, 0, 0), 0.850, 0.062, "z")), DARK, None, 0.0165, 1300, tone=flat(2.3))
    m.add(dish(both(cyl((0, 0, -0.050), 0.80, 0.035, 0.01, "z"), F(lambda p: np.abs(p[:, 1] - 0.0) - 0.065), k=0.01)), DARK, None, 0.0165, 520, tone=flat(2.1))
    m.add(both(ell((0, 0, -0.16), (0.20, 0.20, 0.14)), front(-0.10)), GOLD, None, 0.0145, 460)
    m.add(U(*[ell((math.sin(a) * 0.70, math.cos(a) * 0.70, -0.125), 0.036) for a in [k * math.tau / 12 for k in range(12)]]), GOLD, None, 0.0120, 620)
    m.add(both(both(dish(disc.grow(0.030)), F(lambda p: 0.46 + 0.10 * np.sin(p[:, 0] * 9) + 0.05 * np.sin(p[:, 0] * 21) - p[:, 1])), front(0.05)), BELLY, None, 0.0165, 760)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ snapfin
def snapfin():
    """Built around the waterline: y = 0 is the surface, back and fin above it."""
    m = Model("snapfin", {"body": (None, (0, -0.35, 0)), "jaw": ("body", (0, -0.50, -0.95)), "tail": ("body", (0, -0.32, 0.55)), "fluke": ("tail", (0, -0.30, 1.15)),
                          "flip_r": ("body", (0.46, -0.50, -0.30)), "flip_l": ("body", (-0.46, -0.50, -0.30))})
    P = [(0, -0.38, -1.60), (0, -0.34, -1.15), (0, -0.32, -0.45), (0, -0.32, 0.30), (0, -0.30, 0.95), (0, -0.28, 1.45)]
    R = [0.10, 0.36, 0.56, 0.48, 0.26, 0.09]
    trunk = lock(P, R, n=26)
    trunk = trunk.scale((0.92, 1.0, 1.0), (0, -0.32, 0))
    swim = lambda p: (lambda a, b: {"body": 1 - a, "tail": a * (1 - b), "fluke": a * b})(sm(0.15, 0.85, p[:, 2]), sm(0.95, 1.35, p[:, 2]))
    mouth = F(lambda p: np.maximum(np.abs(p[:, 1] + 0.505 + 0.10 * (p[:, 2] + 1.6)) - 0.022 - 0.05 * sm(-0.9, -1.6, p[:, 2]), p[:, 2] + 0.92))
    gills = U(*[box((0.50, -0.36, -0.52 + k * 0.10), (0.12, 0.130 - 0.012 * k, 0.011), 0.004, (18, 0, 0)) for k in range(4)]).sym()
    m.add(cut(both(trunk, F(lambda p: -(p[:, 1] + 0.505 + 0.10 * (p[:, 2] + 1.6)) - 0.9 * sm(-0.98, -0.86, p[:, 2]))), gills), HIDE, swim, 0.0175, 2000, tone=tone(0.72, 1.10, -0.7, 0.2))
    m.add(both(trunk.grow(0.006), F(lambda p: p[:, 1] + 0.47 + 0.05 * np.sin(p[:, 2] * 6) - 0.05 * sm(0.5, 1.2, p[:, 2]) + 0.9 * sm(-0.86, -0.98, p[:, 2]))), BELLY, swim, 0.0165, 1000)
    lower = both(lock([(0, -0.52, -0.88), (0, -0.60, -1.15), (0, -0.60, -1.44), (0, -0.565, -1.62)], [0.300, 0.255, 0.160, 0.050], 0.62, (0, 1, 0), 14), below(-0.505))
    m.add(lower, BELLY, "jaw", 0.0150, 620, tone=flat(0.94))
    m.add(both(trunk.grow(-0.035), box((0, -0.50, -1.10), (0.4, 0.06, 0.45))), ACC, "body", 0.0160, 300)
    up_, dn_ = [], []
    for k in range(7):
        t = k / 6
        x, z = 0.325 - 0.235 * t ** 1.6, -0.98 - 0.56 * t
        up_.append(cap((x, -0.500 - 0.02 * t, z), (x * 0.97, -0.605 - 0.01 * t, z - 0.015), 0.030, 0.004))
        dn_.append(cap((x * 0.90, -0.545, z + 0.035), (x * 0.90, -0.450, z + 0.022), 0.026, 0.004))
    m.add(U(*up_).sym(), WHITE, "body", 0.0090, 760)
    m.add(U(*dn_).sym(), WHITE, "jaw", 0.0090, 700)
    # A great hooked fin with notches, a crest behind it.
    fin = ext((0, 0, 0), [(-0.36, -0.06), (-0.20, 0.34), (0.04, 0.72), (0.34, 0.95), (0.58, 0.98), (0.44, 0.82), (0.36, 0.64), (0.44, 0.60), (0.34, 0.40), (0.42, 0.30), (0.38, 0.10), (0.52, -0.06)], 0.034, 0.028, "x")
    m.add(fin.plus(lambda p: 0.006 * np.cos((p[:, 2] * 0.8 - p[:, 1] * 0.35) * 46)), SHADE, "body", 0.0140, 1100, tone=tone(0.88, 1.18, 0.0, 0.95))
    m.add(U(*[lock([(0, 0.02 - 0.05 * k, 0.68 + 0.17 * k), (0, 0.17 - 0.055 * k, 0.78 + 0.17 * k), (0, 0.20 - 0.055 * k, 0.88 + 0.17 * k)], [0.055, 0.038, 0.006], 0.4, (1, 0, 0), 8) for k in range(4)]), SHADE, "tail", 0.0125, 460, tone=flat(1.1))
    fl = lock([(0, -0.28, 1.30), (0, 0.02, 1.62), (0, 0.36, 1.98)], [0.10, 0.150, 0.010], 0.22, (1, 0, 0), 12) | lock([(0, -0.28, 1.30), (0, -0.50, 1.55), (0, -0.72, 1.76)], [0.09, 0.120, 0.008], 0.22, (1, 0, 0), 12)
    m.add(fl, SHADE, "fluke", 0.0140, 620, tone=flat(1.05))
    m.add(lock([(0.44, -0.52, -0.32), (0.78, -0.62, -0.12), (1.06, -0.74, 0.18)], [0.13, 0.150, 0.010], 0.22, (0.2, 1, 0), 12), SHADE, "flip_r", 0.0145, 460, mirror=True)
    m.add(U(*[lock([(0.30, 0.13 - 0.03 * k, -0.35 + 0.22 * k), (0.40, 0.045 - 0.03 * k, -0.28 + 0.22 * k), (0.47, -0.10 - 0.02 * k, -0.22 + 0.20 * k)], [0.012, 0.042, 0.010], 0.5, (0.8, 0.6, 0), 8) for k in range(4)]), ACC2, swim, 0.0120, 560, mirror=True)
    eyeball(m, (0.315, -0.200, -1.120), 0.080, "body", (0.80, 0.25, -0.55), "v", 0.25, SHADE, -24)
    m.bake(reach=0.4).save()


# ------------------------------------------------------------------ birds
def bird(name, hawk=False):
    """About a metre long; the hawk is scaled up in the game."""
    J = {"body": (None, (0, 0, 0)), "head": ("body", (0, 0.10, -0.34)), "jaw": ("head", (0, 0.10, -0.50)), "tail": ("body", (0, 0.03, 0.42)),
         "foot_r": ("body", (0.12, -0.20, 0.12)), "foot_l": ("body", (-0.12, -0.20, 0.12))}
    W = 1.45 if hawk else 1.0
    for s, x in (("r", 1), ("l", -1)):
        J["wing_" + s] = ("body", (x * 0.20, 0.10, -0.04))
        J["tip_" + s] = ("wing_" + s, (x * (0.20 + 0.42 * W), 0.13, -0.10))
    m = Model(name, J)
    trunk = U(ell((0, 0.0, 0.02), (0.250, 0.230, 0.420), (-6, 0, 0)), ell((0, 0.09, -0.32), (0.175, 0.170, 0.190)), k=0.12)
    neck = lambda p: (lambda t: {"head": t, "body": 1 - t})(sm(-0.14, -0.30, p[:, 2]))
    ruffle = lambda p: -0.006 * np.sin(p[:, 2] * 52 + 2.0 * np.sin(np.arctan2(p[:, 0], p[:, 1]) * 5))
    m.add(trunk.plus(ruffle), HIDE, neck, 0.0105, 1600, tone=tone(0.80, 1.08, -0.2, 0.25))
    m.add(both(trunk.grow(0.007).plus(ruffle), below(-0.045, (0, -0.30)), k=0.01), BELLY, neck, 0.0105, 800)
    # Pale mask, hooked beak that opens, stern eyes.
    face_ = both(ell((0, 0.09, -0.32), (0.175, 0.170, 0.190)).grow(0.010), F(lambda p: p[:, 2] + 0.355 + 0.20 * np.abs(p[:, 1] - 0.09)), k=0.01)
    m.add(face_, WHITE, "head", 0.0090, 460)
    beak = lock([(0, 0.105, -0.470), (0, 0.105, -0.580), (0, 0.062, -0.670), (0, -0.018, -0.700)], [0.070, 0.056, 0.034, 0.006], 0.80, (1, 0, 0), 14)
    m.add(both(beak, above(0.055, (0, 0.30))) | both(beak, F(lambda p: p[:, 2] + 0.635)), GOLD, "head", 0.0080, 420)
    m.add(lock([(0, 0.045, -0.460), (0, 0.030, -0.560), (0, 0.020, -0.625)], [0.045, 0.032, 0.008], 0.6, (0, 1, 0), 9), GOLD, "jaw", 0.0080, 200, tone=flat(0.82))
    eyeball(m, (0.098, 0.155, -0.425), 0.046, "head", (0.55, 0.05, -1), "s", 0.42, SHADE, -20, vox=0.0052)
    n_crest = 5 if hawk else 3
    crest = []
    for k in range(n_crest):
        a = (k - (n_crest - 1) / 2) * 0.42
        h = (0.34 if hawk else 0.17) * (1 - 0.12 * abs(k - (n_crest - 1) / 2))
        crest.append(lock([(math.sin(a) * 0.05, 0.235, -0.330), (math.sin(a) * 0.12, 0.27 + h * 0.45, -0.250), (math.sin(a) * 0.20, 0.26 + h * 0.72, -0.130 + h * 0.25)], [0.018, 0.034, 0.004], 0.4, (math.cos(a), 0.2, 0), 10))
    m.add(U(*crest), ACC if hawk else SHADE, "head", 0.0085, 700, tone=flat(1.1))
    if hawk:
        ruff = [lock([(math.sin(a) * 0.15, 0.09 + math.cos(a) * 0.15, -0.225), (math.sin(a) * 0.225, 0.06 + math.cos(a) * 0.225, -0.150), (math.sin(a) * 0.245, 0.03 + math.cos(a) * 0.245, -0.030)], [0.030, 0.058, 0.006], 0.45, (math.sin(a), math.cos(a), 0), 8) for a in np.linspace(0, math.tau, 13)[:-1]]
        m.add(U(*ruff, k=0.006), WHITE, neck, 0.0095, 1200, tone=clumps(ruff, 0.08, 3, 0.96))
    # Wings: a solid leading edge and separate feathers. Laid out flat.
    x0, xm, xt = 0.20, 0.20 + 0.42 * W, 0.20 + 0.98 * W
    bend_ = lambda p: (lambda t: {"tip_r": t, "wing_r": 1 - t})(sm(xm - 0.07, xm + 0.07, p[:, 0]))
    lead = lock([(x0 - 0.03, 0.100, -0.04), (xm, 0.130, -0.150), (xt - 0.12, 0.110, -0.075), (xt + 0.02, 0.105, 0.055)], [0.080, 0.064, 0.040, 0.010], 0.62, (0, 1, 0), 20)
    m.add(lead, HIDE, bend_, 0.0100, 760, mirror=True, group="wing", tone=flat(1.0))
    fe, cov, tips = [], [], []
    n = 13
    for k in range(n):
        t = k / (n - 1)
        x = x0 + 0.02 + (xt - x0 - 0.06) * t
        z = np.interp(x, [x0, xm, xt - 0.12, xt], [-0.02, -0.12, -0.05, 0.03])
        yaw = 0.05 + 1.02 * t ** 1.9
        ln = 0.36 + 0.16 * math.sin(t * 2.6) * W ** 0.5 + 0.06 * t
        d = np.array([math.sin(yaw), 0, math.cos(yaw)])
        y = 0.095 - 0.003 * (k % 2)
        f = lock([(x, y, z), tuple(np.array((x, y - 0.006, z)) + d * ln * 0.55), tuple(np.array((x, y - 0.014, z)) + d * ln)], [0.034, 0.052 * W ** 0.6, 0.016], 0.17, (0, 1, 0), 9)
        fe.append(f)
        tips.append(both(f.grow(0.0025), F(lambda p, o=np.array((x, y, z)), d=d, ln=ln: ln * 0.74 - (p - o) @ d)))
        if k < n - 1:
            cov.append(lock([(x + 0.02, y + 0.022, z), tuple(np.array((x + 0.02, y + 0.020, z)) + d * ln * 0.28), tuple(np.array((x + 0.02, y + 0.012, z)) + d * ln * 0.50)], [0.030, 0.046 * W ** 0.6, 0.014], 0.22, (0, 1, 0), 8))
    m.add(U(*fe), SHADE, bend_, 0.0100, 2000, mirror=True, group="wing", tone=clumps(fe, 0.10, 3, 1.0))
    m.add(U(*tips), WHITE if hawk else BELLY, bend_, 0.0085, 900, mirror=True, group="wing")
    m.add(U(*cov), HIDE, bend_, 0.0095, 1000, mirror=True, group="wing", tone=clumps(cov, 0.10, 4, 1.10))
    if hawk:
        bolt = ext((xm - 0.02, 0, -0.02), [(-0.16, 0.16), (0.02, 0.02), (-0.05, 0.02), (0.13, -0.13), (0.05, 0.05), (0.11, 0.05)], 0.030, 0.003, "y")
        m.add(bolt.move((0, 0.128, 0.05)), ACC, bend_, 0.0085, 300, mirror=True, group="wing")
    tl = [lock([(x * 0.4, 0.02, 0.36), (x * 1.6, 0.02, 0.58), (x * 2.6, 0.015, 0.80 - abs(x) * 0.8)], [0.040, 0.060, 0.022], 0.16, (0, 1, 0), 9) for x in (-0.085, -0.045, 0.0, 0.045, 0.085)]
    m.add(U(*tl), SHADE, "tail", 0.0095, 760, tone=clumps(tl, 0.12, 3, 1.0))
    if hawk:
        m.add(U(*[both(f.grow(0.003), F(lambda p: 0.66 - p[:, 2])) for f in tl]), ACC, "tail", 0.0085, 420)
    foot = U(cap((0.115, -0.16, 0.14), (0.125, -0.28, 0.12), 0.030, 0.016), *[cap((0.125, -0.28, 0.12), (0.125 + 0.05 * k, -0.325, 0.03 if k else 0.005), 0.015, 0.006) for k in (-1, 0, 1)], cap((0.125, -0.28, 0.12), (0.125, -0.32, 0.20), 0.014, 0.005), k=0.006)
    m.add(foot, GOLD, "foot_r", 0.0085, 360, mirror=True)
    m.bake(reach=0.25).save()


def divebird():
    bird("divebird")


def thunderhawk():
    bird("thunderhawk", True)


# ------------------------------------------------------------------ Tidecoil (half size)
def coil_scales(f, step=0.115, amp=0.010, along=2):
    return f.plus(lambda p: -amp * np.abs(np.sin(p[:, along] * math.pi / step + np.arctan2(p[:, 0], p[:, 1]) * 4)) + amp * 0.5)


def tidecoil_head():
    m = Model("tidecoil_head", {"skull": (None, (0, 0, 0)), "jaw": ("skull", (0, -0.22, 0.14)), "frill_r": ("skull", (0.40, 0.10, 0.30)), "frill_l": ("skull", (-0.40, 0.10, 0.30))})
    sk = U(ell((0, 0.04, 0.12), (0.52, 0.46, 0.60)), ell((0, 0.0, -0.55), (0.40, 0.30, 0.56)), ell((0, 0.05, -1.00), (0.27, 0.19, 0.24)), k=0.16)
    brow = lock([(0.14, 0.34, -0.72), (0.33, 0.37, -0.44), (0.47, 0.30, -0.10)], [0.050, 0.095, 0.050], n=10).sym()
    nose = ell((0.12, 0.17, -1.09), (0.075, 0.060, 0.085)).sym()
    top = U(sk, brow, nose, k=0.06)
    gum = above(-0.115, (0, -0.02))
    m.add(cut(coil_scales(both(top, gum, k=0.03), 0.14, 0.010), ell((0.125, 0.195, -1.165), (0.030, 0.022, 0.030)).sym(), 0.01), HIDE, "skull", 0.0190, 2600, tone=tone(0.80, 1.12, -0.15, 0.5))
    m.add(both(sk.grow(-0.03), F(lambda p: np.abs(p[:, 1] + 0.15) - 0.05)), ACC2, "skull", 0.0200, 420, tone=flat(0.7))
    jw = lock([(0, -0.22, 0.10), (0, -0.30, -0.35), (0, -0.28, -0.80), (0, -0.215, -1.13)], [0.40, 0.34, 0.24, 0.10], 0.62, (0, 1, 0), 16)
    m.add(both(jw, below(-0.165), k=0.02).plus(lambda p: 0.006 * np.cos(p[:, 2] * 42)), BELLY, "jaw", 0.0185, 1000, tone=tone(0.80, 1.05, -0.5, -0.2))
    up_, dn_ = [], []
    for k in range(9):
        t = k / 8
        x, z = 0.385 - 0.215 * t ** 1.5, -0.24 - 0.90 * t
        L = 0.20 if k in (7, 4) else 0.115
        up_.append(lock([(x, -0.100, z), (x * 1.02, -0.13 - L * 0.5, z - 0.012), (x * 0.96, -0.13 - L, z + 0.012)], [0.036, 0.028, 0.003], n=6))
        dn_.append(lock([(x * 0.84, -0.185, z + 0.05), (x * 0.86, -0.13, z + 0.04), (x * 0.82, -0.065, z + 0.05)], [0.030, 0.022, 0.003], n=6))
    m.add(U(*up_).sym(), WHITE, "skull", 0.0115, 1000)
    m.add(U(*dn_).sym(), WHITE, "jaw", 0.0110, 800)
    eyeball(m, (0.365, 0.200, -0.420), 0.120, "skull", (0.72, 0.10, -0.75), "v", 0.18, HIDE, -20)
    # Webbed frills and a crest.
    rays, web = [], []
    base = np.array((0.42, 0.10, 0.26))
    for k in range(6):
        a = math.radians(-46 + k * 27)
        e = base + np.array((0.52 * math.cos(a) * 0.72, 0.86 * math.sin(a) * 0.86 + 0.02, 0.42 + 0.12 * math.cos(a)))
        rays.append(lock([tuple(base), tuple(base * 0.45 + e * 0.55 + (0.05, 0.02, -0.05)), tuple(e)], [0.034, 0.026, 0.004], n=9))
        web.append(e)
    m.add(U(*rays), ACC, "frill_r", 0.0130, 900, mirror=True, tone=flat(0.80))
    fans = []
    for a_, b_ in zip(web, web[1:]):
        mid = (a_ + b_) / 2 * 0.86 + base * 0.14
        n = _n(np.cross(a_ - base, b_ - base))
        tri = F(lambda p, n=n, a_=a_, b_=b_, mid=mid: np.maximum(np.abs((p - base) @ n) - 0.007, np.maximum.reduce([(p - base) @ np.cross(_n(a_ - base), n) * (1 if np.dot(np.cross(_n(a_ - base), n), b_ - base) < 0 else -1), (p - base) @ np.cross(_n(b_ - base), n) * (1 if np.dot(np.cross(_n(b_ - base), n), a_ - base) < 0 else -1), np.linalg.norm(p - base, axis=1) - np.linalg.norm(mid - base)])))
        fans.append(tri)
    m.add(U(*fans), ACC, "frill_r", 0.0120, 1300, mirror=True, tone=lambda p: 1.0 + 0.35 * sm(0.2, 0.7, np.linalg.norm(p - base * np.array([1, 1, 1]), axis=1)))
    cr = [lock([(0, 0.38 - 0.02 * k, -0.22 + 0.17 * k), (0, 0.62 - 0.03 * k, -0.10 + 0.18 * k), (0, 0.74 - 0.045 * k, 0.08 + 0.19 * k)], [0.070, 0.055, 0.006], 0.42, (1, 0, 0), 9) for k in range(5)]
    m.add(U(*cr), ACC, "skull", 0.0140, 760, tone=tone(0.80, 1.25, 0.35, 0.75))
    wh = lock([(0.24, 0.02, -1.08), (0.42, -0.02, -1.22), (0.55, -0.16, -1.14), (0.62, -0.32, -0.96)], [0.030, 0.022, 0.015, 0.006], n=14)
    m.add(wh, ACC2, "skull", 0.0120, 260, mirror=True)
    m.bake(reach=0.5).save()


def tidecoil_neck():
    """One bead of the neck, radius about half a metre."""
    m = Model("tidecoil_neck")
    b = ell((0, 0, 0), (0.50, 0.50, 0.50))
    m.add(coil_scales(b, 0.13, 0.013, 1), HIDE, None, 0.0190, 1100, tone=lambda p: 0.92 + 0.14 * sm(-0.1, 0.4, p[:, 2]))
    m.add(both(b.grow(0.014).plus(lambda p: 0.008 * np.cos(p[:, 1] * 40)), F(lambda p: p[:, 2] + 0.20 + 0.5 * np.abs(p[:, 0])), k=0.02), BELLY, None, 0.0175, 420)
    m.add(lock([(0, 0.02, 0.44), (0, 0.16, 0.60), (0, 0.34, 0.68)], [0.110, 0.080, 0.006], 0.42, (1, 0, 0), 9), ACC, None, 0.0150, 260)
    m.bake(reach=0.3).save()


def tidecoil_hump():
    """An arch of body that rolls through the surface (runs along z)."""
    m = Model("tidecoil_hump")
    pts = [(0, -0.75, -1.40), (0, 0.10, -1.22), (0, 0.68, -0.68), (0, 0.86, 0.0), (0, 0.68, 0.68), (0, 0.10, 1.22), (0, -0.55, 1.40)]
    b = lock(pts, [0.44, 0.47, 0.48, 0.48, 0.46, 0.42, 0.38], n=30)
    arc = lambda p: np.arctan2(p[:, 2], p[:, 1] + 0.4)
    m.add(b.plus(lambda p: -0.014 * np.abs(np.sin(arc(p) * 12 + np.arctan2(p[:, 0], 0.4) * 2))), HIDE, None, 0.0260, 2300, tone=tone(0.74, 1.10, -0.3, 1.2))
    m.add(both(lock(pts, [0.44, 0.47, 0.48, 0.48, 0.46, 0.42, 0.38], n=30).grow(0.030), F(lambda p: np.hypot(p[:, 2], p[:, 1] + 0.4) - 1.02), k=0.02), BELLY, None, 0.0260, 600, tone=flat(0.9))
    fins = []
    for a in np.linspace(-1.05, 1.05, 8):
        o = np.array((0, math.cos(a), math.sin(a)))
        c = np.array((0, -0.4, 0)) + o * (1.66 - 0.10 * abs(a))
        t = np.array((0, -math.sin(a), math.cos(a)))
        fins.append(lock([tuple(c - o * 0.08), tuple(c + o * 0.16 + t * 0.07), tuple(c + o * 0.30 + t * 0.20)], [0.120, 0.085, 0.008], 0.36, (1, 0, 0), 8))
    m.add(U(*fins), ACC, None, 0.0190, 900, tone=flat(1.08))
    m.bake(reach=0.5).save()


# ------------------------------------------------------------------ whale (one fifth size)
def whale():
    m = Model("whale", {"body": (None, (0, 0, 0)), "tail": ("body", (0, 0.02, 0.62)), "fluke": ("tail", (0, 0.06, 1.26)), "jaw": ("body", (0, -0.12, -0.30)),
                        "flip_r": ("body", (0.36, -0.16, -0.42)), "flip_l": ("body", (-0.36, -0.16, -0.42))})
    trunk = U(lock([(0, 0.0, -1.10), (0, 0.02, -0.75), (0, 0.02, -0.20), (0, 0.02, 0.40), (0, 0.05, 0.95), (0, 0.07, 1.38)], [0.26, 0.40, 0.45, 0.36, 0.17, 0.07], n=26), ell((0, 0.05, -1.02), (0.30, 0.22, 0.32)), k=0.10)
    swim = lambda p: (lambda a, b: {"body": 1 - a, "tail": a * (1 - b), "fluke": a * b})(sm(0.30, 0.90, p[:, 2]), sm(1.05, 1.38, p[:, 2]))
    line = lambda p: -0.075 + 0.055 * sm(-0.6, -1.3, p[:, 2]) - 0.05 * sm(-0.3, 0.8, p[:, 2])
    knobs = [ell((x, 0.235 - 0.05 * abs(x) * 6, z), 0.020) for (x, z) in ((0.0, -1.18), (0.06, -1.10), (-0.06, -1.10), (0.10, -1.00), (-0.10, -1.00), (0.0, -1.02), (0.13, -1.12), (-0.13, -1.12))]
    hump = lock([(0, 0.32, 0.36), (0, 0.46, 0.52), (0, 0.44, 0.66)], [0.10, 0.060, 0.008], 0.5, (1, 0, 0), 9)
    ridge = [ell((0, 0.30 - 0.055 * k, 0.76 + 0.12 * k), (0.030, 0.028, 0.045)) for k in range(5)]
    m.add(both(U(U(trunk, hump, k=0.05), *knobs, *ridge, k=0.018), F(lambda p: line(p) - p[:, 1]), k=0.012), HIDE, swim, 0.0175, 2600, tone=tone(0.78, 1.08, -0.1, 0.45))
    groove = lambda p: 0.012 * np.abs(np.sin(np.arctan2(p[:, 0], -(p[:, 1] - 0.05)) * 13)) * sm(0.45, 0.1, p[:, 2])
    lowskin = lambda p: (lambda j: {"jaw": j, "body": (1 - j) * swim(p)["body"], "tail": (1 - j) * swim(p)["tail"], "fluke": (1 - j) * swim(p)["fluke"]})(0.75 * sm(-0.30, -0.85, p[:, 2]))
    m.add(both(U(trunk, ell((0, -0.12, -0.72), (0.36, 0.30, 0.52)), k=0.10).plus(groove), F(lambda p: p[:, 1] - line(p) + 0.006), k=0.012), BELLY, lowskin, 0.0160, 2200, tone=tone(0.80, 1.05, -0.45, -0.05))
    m.add(lock([(0.34, -0.17, -0.44), (0.60, -0.24, -0.36), (0.88, -0.28, -0.14), (1.06, -0.26, 0.10)], [0.085, 0.120, 0.095, 0.010], 0.26, (0.15, 1, 0.05), 18).plus(lambda p: -0.006 * np.sin(p[:, 0] * 46)), HIDE, "flip_r", 0.0150, 760, mirror=True, tone=flat(0.88))
    fl = [lock([(0, 0.07, 1.32), (s * 0.22, 0.09, 1.44), (s * 0.50, 0.11, 1.56), (s * 0.70, 0.13, 1.74)], [0.060, 0.120, 0.090, 0.006], 0.22, (0, 1, 0), 16) for s in (1, -1)]
    m.add(U(*fl, k=0.02), HIDE, "fluke", 0.0150, 900, tone=flat(0.92))
    m.add(crust(trunk, [(0.28, 0.2, -1.0, 1.0), (0.24, 0.26, -0.90, 0.7), (-0.30, 0.18, -0.95, 0.9), (-0.22, 0.28, -0.80, 0.8), (0.30, 0.22, -0.72, 0.6), (0.12, 0.42, -0.35, 0.8), (0.18, 0.40, -0.25, 0.6), (-0.14, 0.42, 0.10, 0.7)], 0.026), CRUST, "body", 0.0070, 900)
    m.add(ell((0.360, -0.015, -0.80), (0.020, 0.030, 0.034)), DARK, "body", 0.0080, 120, mirror=True)
    m.add(ell((0.378, 0.000, -0.810), 0.0085), WHITE, "body", 0.0045, 60, mirror=True)
    m.add(both(ell((0.352, -0.010, -0.80), (0.030, 0.050, 0.055)), F(lambda p: 0.012 - p[:, 1] + 0.12 * (p[:, 2] + 0.8))), HIDE, "body", 0.0090, 160, mirror=True, tone=flat(0.80))
    m.add(ell((0.022, 0.462, -0.480), (0.010, 0.008, 0.026)), DARK, "body", 0.0050, 80, mirror=True)
    m.bake(reach=0.4).save()


def dolphin():
    m = Model("dolphin", {"body": (None, (0, 0, 0)), "tail": ("body", (0, 0.02, 0.45)), "fluke": ("tail", (0, 0.02, 0.98)), "jaw": ("body", (0, -0.06, -0.82)),
                          "flip_r": ("body", (0.24, -0.16, -0.30)), "flip_l": ("body", (-0.24, -0.16, -0.30))})
    trunk = U(lock([(0, 0.02, -0.86), (0, 0.03, -0.55), (0, 0.02, -0.10), (0, 0.02, 0.35), (0, 0.03, 0.80), (0, 0.04, 1.12)], [0.17, 0.255, 0.300, 0.235, 0.110, 0.048], n=24), ell((0, 0.055, -0.78), (0.175, 0.165, 0.200)), k=0.08)
    beak = lock([(0, -0.030, -0.88), (0, -0.045, -1.04), (0, -0.045, -1.18)], [0.085, 0.060, 0.036], 0.8, (0, 1, 0), 10)
    swim = lambda p: (lambda a, b: {"body": 1 - a, "tail": a * (1 - b), "fluke": a * b})(sm(0.25, 0.70, p[:, 2]), sm(0.80, 1.08, p[:, 2]))
    top = U(trunk, beak, k=0.045)
    fin = lock([(0, 0.24, -0.06), (0, 0.42, 0.10), (0, 0.55, 0.28)], [0.160, 0.110, 0.008], 0.24, (1, 0, 0), 10)
    lip = above(-0.052, (0, 0.03))
    m.add(both(U(top, fin, k=0.05), F(lambda p: np.where(p[:, 2] < -0.84, lip(p), -1)), k=0.008), HIDE, swim, 0.0125, 1900, tone=tone(0.80, 1.08, -0.2, 0.3))
    side = F(lambda p: p[:, 1] + 0.075 - 0.085 * np.sin(p[:, 2] * 3.2 + 1.9) - 0.03)
    m.add(both(both(top.grow(0.005), side), F(lambda p: np.where(p[:, 2] < -0.84, lip(p), -1))), BELLY, swim, 0.0120, 1100)
    m.add(both(beak.grow(0.003), below(-0.058, (0, 0.03))), BELLY, "jaw", 0.0100, 260, tone=flat(0.95))
    m.add(lock([(0.22, -0.15, -0.34), (0.40, -0.26, -0.20), (0.50, -0.34, -0.02)], [0.085, 0.080, 0.006], 0.26, (0.3, 1, 0), 10), SHADE, "flip_r", 0.0105, 300, mirror=True)
    fl = [lock([(0, 0.04, 1.06), (s * 0.16, 0.045, 1.14), (s * 0.36, 0.05, 1.30)], [0.055, 0.085, 0.005], 0.24, (0, 1, 0), 10) for s in (1, -1)]
    m.add(U(*fl, k=0.012), SHADE, "fluke", 0.0105, 420)
    m.add(ell((0.166, 0.040, -0.800), (0.018, 0.024, 0.024)), DARK, "body", 0.0060, 100, mirror=True)
    m.add(ell((0.180, 0.050, -0.808), 0.0075), WHITE, "body", 0.0040, 50, mirror=True)
    m.bake(reach=0.3).save()


def dummy():
    """A straw sailor on a post, much patched. Rocks about y = 0.5."""
    m = Model("dummy")
    m.add(cap((0, -0.5, 0), (0, 0.2, 0), 0.075, 0.070).plus(lambda p: -0.004 * np.sin(p[:, 1] * 50 + p[:, 0] * 80)), WOOD, None, 0.0125, 260)
    straw = lambda p: -0.008 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 17 + np.sin(p[:, 1] * 22) * 0.6))
    trunk = loft([(0.02, 0.250, 0.230), (0.22, 0.330, 0.290), (0.50, 0.335, 0.285), (0.74, 0.270, 0.230), (0.86, 0.13, 0.12)], 0.02, 2.0)
    m.add(trunk.plus(straw), BELLY, None, 0.0130, 1500, tone=tone(0.80, 1.05, 0.0, 0.8))
    m.add(cap((-0.62, 0.64, 0), (0.62, 0.66, 0), 0.058, 0.054).plus(lambda p: -0.004 * np.sin(p[:, 0] * 50)), WOOD, None, 0.0120, 320)
    for s in (1, -1):
        tuft_ = [lock([(s * 0.52, 0.65, 0), (s * (0.66 + 0.04 * (k % 3)), 0.65 + 0.05 * math.sin(k * 1.05), 0.05 * math.cos(k * 1.05)), (s * (0.74 + 0.04 * (k % 2)), 0.65 + 0.10 * math.sin(k * 1.05), 0.10 * math.cos(k * 1.05))], [0.045, 0.032, 0.005], n=6) for k in range(6)]
        m.add(U(*tuft_), BELLY, None, 0.0105, 420, tone=flat(1.08))
        m.add(tor((s * 0.55, 0.65, 0), 0.066, 0.014, "x"), CRUST, None, 0.0090, 220)
    head = ell((0, 1.115, 0), (0.275, 0.285, 0.265)).plus(lambda p: -0.006 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 13)))
    m.add(head, CRUST, None, 0.0125, 760, tone=tone(0.86, 1.05, 0.9, 1.3))
    m.add(tor((0, 0.868, 0), 0.150, 0.026, "y").plus(lambda p: -0.004 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 24)), WOOD, None, 0.0100, 420, tone=flat(1.4))
    z = lambda x, y: hit(head, (x, y, -0.8), (0, 0, 1))
    cross = []
    for s in (1, -1):
        for d in (1, -1):
            a, b = z(s * 0.105 - 0.035, 1.150 - d * 0.035), z(s * 0.105 + 0.035, 1.150 + d * 0.035)
            cross.append(cap(tuple(a), tuple(b), 0.0125))
    mouth = [z(x, 1.010 + 0.022 * (k % 2)) for k, x in enumerate(np.linspace(-0.11, 0.11, 7))]
    m.add(U(*cross, *[cap(tuple(a), tuple(b), 0.0095) for a, b in zip(mouth, mouth[1:])]), DARK, None, 0.0065, 760)
    # A dented tricorn, a red sash and a painted target.
    y = 1.285
    m.add(rev((0, y, 0), [(0, 0.12), (0.17, 0.115), (0.215, 0.04), (0.235, 0.0), (0, 0)], 0.008, (6, 0, -7)), ACC2, None, 0.0110, 420)
    m.add(rev((0, y, 0), [(0.20, -0.010), (0.40, -0.012), (0.405, 0.004), (0.20, 0.014)], 0.004, (6, 0, -7), (1, 1), lambda a, r: 0.150 * sm(0.24, 0.40, r) * (0.5 - 0.5 * np.cos(a * 3))), ACC2, None, 0.0105, 1100, crease=60, tone=flat(0.88))
    m.add(both(trunk.grow(0.014), F(lambda p: np.abs(p[:, 1] - 0.20 - 0.14 * p[:, 0]) - 0.045), k=0.006), ACC, None, 0.0115, 620)
    ringq = lambda r0, r1: both(both(trunk.grow(0.010), F(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 1] - 0.50) - r1, r0 - np.hypot(p[:, 0], p[:, 1] - 0.50)))), front(-0.05))
    m.add(ringq(0.115, 0.160), ACC, None, 0.0095, 460)
    m.add(ringq(-1.0, 0.060), ACC, None, 0.0095, 200)
    patch = both(trunk.grow(0.010), box((-0.20, 0.30, 0.20), (0.075, 0.070, 0.15), 0.004, (0, 0, 12)))
    m.add(patch, HIDE, None, 0.0100, 160)
    m.bake(reach=0.35).save()


CAST = (dolphin, dummy, toad, toad_crown, storm_crown, crab, crab_king, barnacle_plate, shellback, mossguard, moss_shield, snapfin, divebird, thunderhawk, tidecoil_head, tidecoil_neck, tidecoil_hump, whale)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("BEASTS DONE")
