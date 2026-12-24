# Sculpts the cast (see sdfkit.py). Run from this folder:
#   blender -b --python make_people.py              builds everyone
#   blender -b --python make_people.py -- --only hero
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from sdfkit import *
from sdfkit import _n
import figure

# Palette slots shared by every figure (scripts/people.gd supplies the colours).
SKIN, HAIR, COAT, TRIM, SHIRT, PANTS, BOOT, LEATHER, BRASS, ACCENT, DARK, STEEL, TOP, EXTRA, EXTRA2, WHITE = range(16)


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def body_joints(sh=(0.262, 1.225), elbow=1.03, hand=0.775, wrist_x=0.292, hip=(0.13, 0.74), knee=0.41, neck=1.40, chest=0.95, hips=0.78, extra=None):
    j = {"hips": (None, (0, hips, 0)), "chest": ("hips", (0, chest, 0)), "head": ("chest", (0, neck, 0.01))}
    for s, x in (("l", -1), ("r", 1)):
        j["arm_" + s] = ("chest", (x * sh[0], sh[1], 0))
        j["fore_" + s] = ("arm_" + s, (x * (sh[0] * 0.25 + wrist_x * 0.75), elbow, 0))
        j["hand_" + s] = ("fore_" + s, (x * wrist_x, hand + 0.075, 0))
        j["leg_" + s] = ("hips", (x * hip[0], hip[1], 0))
        j["shin_" + s] = ("leg_" + s, (x * hip[0], knee, 0))
    for k, v in (extra or {}).items():
        j[k] = v
    return j


def fist(c, side_out=1.0, s=1.0):
    """A hand closed round a grip that runs along z through c. Palm faces -x."""
    cx, cy, cz = c

    def P(x, y, z):
        return (cx + x * s, cy + y * s, cz + z * s)
    parts = [ell(P(0.008, 0.045, 0.0), (0.036 * s, 0.046 * s, 0.048 * s)), cap(P(0.004, 0.115, 0), P(0.004, 0.06, 0), 0.036 * s, 0.04 * s)]
    palm = U(*parts, k=0.02 * s)
    fingers = []
    for i, z in enumerate((-0.038, -0.013, 0.012, 0.036)):
        r = (0.0165, 0.0175, 0.0168, 0.0145)[i] * s
        fingers.append(lock([P(0.034, 0.028, z), P(0.04, -0.012, z), P(0.012, -0.036, z), P(-0.024, -0.024, z), P(-0.03, 0.006, z)], [r, r, r, r * 0.95, r * 0.8], n=12))
    thumb = lock([P(-0.004, 0.065, -0.036), P(-0.024, 0.03, -0.062), P(-0.026, -0.002, -0.05)], [0.02 * s, 0.018 * s, 0.013 * s], n=8)
    return U(U(palm, *fingers, k=0.007 * s), thumb, k=0.01 * s)


def open_hand(c, s=1.0, spread=0.0, curl=0.35):
    """A relaxed hand hanging down, palm toward -x."""
    cx, cy, cz = c

    def P(x, y, z):
        return (cx + x * s, cy + y * s, cz + z * s)
    palm = U(ell(P(0.004, 0.035, 0.0), (0.028 * s, 0.05 * s, 0.045 * s)), cap(P(0.004, 0.11, 0), P(0.004, 0.06, 0), 0.034 * s, 0.036 * s), k=0.02 * s)
    fs = []
    for i, z in enumerate((-0.034, -0.012, 0.011, 0.032)):
        r = (0.0155, 0.0165, 0.016, 0.014)[i] * s
        ln = (0.062, 0.07, 0.066, 0.052)[i]
        fs.append(lock([P(0.004, 0.0, z), P(0.004 - ln * curl * 0.35, -ln * 0.55, z * (1 + spread)), P(-ln * curl, -ln, z * (1 + spread * 1.6))], [r, r, r * 0.8], n=8))
    thumb = lock([P(-0.004, 0.055, -0.034), P(-0.016, 0.012, -0.066), P(-0.02, -0.02, -0.066)], [0.019 * s, 0.017 * s, 0.013 * s], n=8)
    return U(U(palm, *fs, k=0.008 * s), thumb, k=0.012 * s)


def flip(f):
    """The -x twin of a field."""
    return F(lambda p: f(p * np.array([-1.0, 1, 1])))


def creases(at, amp=0.006, tall=0.07, seed=0.0):
    """Cloth where it bends: ridges that run across, wander, and give up."""
    def fn(p):
        a = np.arctan2(p[:, 0] - at[0], p[:, 2] - at[2])
        y = p[:, 1] - at[1]
        w = y * 92 + 1.9 * np.sin(a + seed) + 0.8 * np.sin(2 * a + seed * 1.7)
        return -amp * np.maximum(np.sin(w), -0.35) * np.exp(-(y / tall) ** 2) * (0.62 + 0.38 * np.sin(a * 1.0 + 1.3 + seed))
    return fn


def arms(m, sh=(0.262, 1.225), el=(0.286, 1.03), wr=(0.292, 0.90), r=(0.088, 0.074, 0.078), slot=COAT, tris=900, wrinkle=0.007, vox=0.0115, end=None):
    """A pair of sleeves (or bare arms) from shoulder to wrist."""
    top = ell((sh[0] - 0.036, sh[1] - 0.040, 0), (r[0] * 0.98, r[0] * 0.84, r[0] * 0.98), (0, 0, -30))
    if wrinkle:
        f = U(cap((sh[0] - 0.006, sh[1] - 0.060, 0), (el[0], el[1] + 0.012, 0.004), r[0] * 0.90, r[1]), cap((el[0], el[1] + 0.012, 0.004), (wr[0], wr[1], 0), r[1], r[2]), top, k=0.035)
        f = f.plus(creases((el[0], el[1] + 0.012, 0), wrinkle * 1.15, 0.062)).plus(creases((sh[0], sh[1] - 0.075, 0), wrinkle * 0.7, 0.045, 2.0)).plus(creases((wr[0], wr[1] + 0.035, 0), wrinkle * 0.8, 0.035, 4.0))
    else:
        # Bare: there's a biceps in it, and a forearm that's done some rowing.
        f = U(cap((sh[0], sh[1] - 0.02, 0), (el[0], el[1] + 0.012, 0.004), r[0] * 0.80, r[1] * 0.84), cap((el[0], el[1] + 0.012, 0.004), (wr[0], wr[1], 0), r[1] * 0.84, r[2] * 0.70), top.grow(-r[0] * 0.10), k=0.03)
        mid = ((sh[0] + el[0]) / 2, (sh[1] + el[1]) / 2 - 0.006)
        f = U(f, ell((mid[0], mid[1], -r[0] * 0.26), (r[0] * 0.72, 0.074, r[0] * 0.62)), ell((mid[0] + 0.004, mid[1] + 0.012, r[0] * 0.30), (r[0] * 0.70, 0.070, r[0] * 0.56)), k=0.022)
        f = U(f, ell((el[0] + 0.010, el[1] - 0.045, 0.0), (r[1] * 0.98, 0.066, r[1] * 0.92)), k=0.028)
    if end is not None:
        f = both(f, above(end), k=0.008)
    m.add(f, slot, bend("arm_r", "fore_r", el[1], 0.05), vox, tris, mirror=True, group="arm")
    return f


def hands(m, c=(0.292, 0.775), right="fist", left="open", s=1.0, slot=SKIN, tris=1100, wrist=True, glove=None):
    """glove: a slot for the palm and the back; the fingers stay out of it."""
    make = {"fist": lambda: fist((c[0], c[1], 0), s=s), "loose": lambda: U(fist((c[0], c[1], 0), s=s), cap((c[0] + 0.004, c[1] - 0.002, -0.03 * s), (c[0] + 0.004, c[1] - 0.002, 0.03 * s), 0.026 * s), k=0.012),
            "open": lambda: open_hand((c[0], c[1] + 0.012, 0), s=s)}
    for side, kind in (("r", right), ("l", left)):
        if kind is None:
            continue
        f = make[kind]()
        m.add(f if side == "r" else flip(f), slot, "hand_" + side, 0.0062 * s, tris, group="arm")
        if glove is not None:
            g = both(f.grow(0.0045), above(c[1] + (0.018 if kind == "open" else 0.012), (0.0, 0.0)), k=0.003)
            m.add(g if side == "r" else flip(g), glove, "hand_" + side, 0.0070 * s, 620, group="arm")


def boots(m, x=0.13, knee=0.41, s=1.0, top=0.44, slot=BOOT, cuff=True, sole=DARK, strap=True, mirror=True):
    """Tall folded boots standing on y = 0."""
    def Y(y):
        return y * s
    shaft = U(cap((x, top, 0.004), (x, Y(0.15), 0.016), 0.099 * s, 0.077 * s), ell((x, Y(0.13) + (top - Y(0.13)) * 0.62, 0.026 * s), (0.088 * s, 0.085, 0.090 * s)), k=0.03)
    heel_ = ell((x, Y(0.072), 0.046 * s), (0.066 * s, 0.068 * s, 0.066 * s))
    instep = ell((x + 0.003, Y(0.090), -0.040 * s), (0.068 * s, 0.066 * s, 0.108 * s), (14, 0, 0))
    ball = ell((x + 0.007, Y(0.056), -0.128 * s), (0.080 * s, 0.050 * s, 0.086 * s))
    toe = ell((x + 0.004, Y(0.052), -0.182 * s), (0.064 * s, 0.045 * s, 0.058 * s))
    foot = U(U(ball, toe, k=0.04 * s), instep, heel_, k=0.045 * s)
    ankle = ell((x, Y(0.14), 0.022 * s), (0.068 * s, 0.09 * s, 0.073 * s))
    crease = lambda p: 0.0065 * s * np.exp(-((p[:, 1] - Y(0.180) - 0.38 * p[:, 2]) / 0.010) ** 2) + 0.0055 * s * np.exp(-((p[:, 1] - Y(0.222) - 0.22 * p[:, 2]) / 0.011) ** 2) + 0.0045 * s * np.exp(-((p[:, 1] - Y(0.262) + 0.10 * p[:, 2]) / 0.012) ** 2)
    leather = U(U(shaft, ankle, k=0.05 * s), foot, k=0.05 * s)
    whole = both(both(leather.plus(crease), above(0.020 * s)), below(top), k=0.01)
    m.add(whole, slot, "shin_r", 0.0110, 1000, mirror=mirror, tone=lambda p: 0.80 + 0.26 * sm(0.0, 0.3 * s, p[:, 1]))
    # A toecap, a welt and a heel you could hear coming.
    capd = both(leather.grow(0.005), F(lambda p: p[:, 2] + 0.142 * s + 0.35 * np.maximum(p[:, 1] - 0.03, 0)), k=0.004)
    m.add(both(capd, above(0.024 * s)), slot, "shin_r", 0.0085, 260, mirror=mirror, tone=lambda p: 1.10 + 0 * p[:, 0])
    under = foot.grow(0.011 * s)
    heel = both(ell((x, 0.03 * s, 0.050 * s), (0.068 * s, 0.09 * s, 0.062 * s)), band(-0.001, 0.040 * s), k=0.004)
    m.add(both(both(under, band(0.010 * s, 0.032 * s), k=0.004) | heel, above(0.0)), sole, "shin_r", 0.0090, 420, mirror=mirror)
    if cuff:
        prof = [(0.082 * s, top - 0.080), (0.106 * s, top - 0.088), (0.124 * s, top - 0.02), (0.129 * s, top + 0.010), (0.121 * s, top + 0.020), (0.098 * s, top + 0.012)]
        ring = rev((x, 0, 0.004), prof, 0.006, wave=lambda a, r: 0.010 * np.cos(a * 2 + 0.5) - 0.018 * np.exp(-((a) / 0.35) ** 2))
        m.add(ring, slot, "shin_r", 0.0095, 420, mirror=mirror, tone=lambda p: 1.20 + 0 * p[:, 0])
    if strap:
        for y0, tip in ((0.128, -0.30), (0.246, 0.04)):
            st = both(U(U(shaft, ankle, k=0.05 * s), foot, k=0.05 * s).grow(0.0075), band(Y(y0), Y(y0 + 0.030), (0, tip)), k=0.004)
            m.add(st, LEATHER, "shin_r", 0.0092, 240, mirror=mirror)
            q = hit(st, (x + 0.35, Y(y0 + 0.022), -0.2), (-0.85, 0, 0.5))
            hoop = cut(box(q, (0.017, 0.021, 0.010), 0.005, (0, -55, 0)), box(q, (0.008, 0.011, 0.05), 0.003, (0, -55, 0)), k=0.002)
            m.add(hoop, BRASS, "shin_r", 0.0060, 140, mirror=mirror)


def legs(m, x=0.13, knee=0.41, hip=0.78, r0=0.128, r1=0.108, slot=PANTS, baggy=0.012, end=0.36, mirror=True):
    leg = U(cap((x * 0.86, hip, 0.005), (x, knee + 0.02, -0.004), r0, r1), cap((x, knee + 0.02, -0.004), (x, end, 0.0), r1, r1 * 0.86), k=0.03)
    leg = U(leg, ell((x * 0.94, (hip + knee) / 2 + 0.03, -0.020), (r0 * 0.90, 0.13, r0 * 0.92)), k=0.03)
    leg = leg.plus(creases((x, knee + 0.055, 0), baggy * 0.85, 0.075, 1.0)).plus(creases((x * 0.9, hip - 0.06, 0), baggy * 0.55, 0.05, 3.1))
    m.add(leg, slot, bend("leg_r", "shin_r", knee, 0.06), 0.0130, 760, mirror=mirror)


def face_uv(cy):
    return (0.0, cy)


def strand(C, R, path, radii, flat=0.5, n=14):
    """A hair lock laid over an ellipsoid head: path rows (azimuth from the front
    toward +x in degrees, elevation in degrees, distance as a multiple of R)."""
    pts, out = [], []
    for (az, el, k) in path:
        a, e = math.radians(az), math.radians(el)
        d = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
        pts.append(np.array(C) + d * np.array(R) * k)
        out.append(d)
    return lock(pts, radii, flat, out, n)


def head_shape(cy=1.70, w=1.0, jaw=1.0, chin=1.0, cheek=1.0, nose=1.0, nose_w=1.0, nose_up=0.0, neck=(1.33, 0.084), ears=True, long=1.0, **more):
    """The bare head: the eyes sit at y = cy. All of it's in figure.py."""
    said = dict(w=w, jaw=jaw, chin=chin, cheek=cheek, nose=nose, nose_w=nose_w, nose_up=nose_up, neck=neck, ears=ears, long=long, **more)
    known = dict(figure.FACES.get(WHO[0], {}))
    if nose <= 0:
        known.pop("nose", None)
    said.update(known)
    return figure.head(cy, **said)


def add_head(m, f, cy, tris=5200, lo=1.30, slot=SKIN):
    neck = lambda p: {"head": sm(lo + 0.05, lo + 0.14, p[:, 1]), "chest": 1 - sm(lo + 0.05, lo + 0.14, p[:, 1])}
    m.add(f, slot, neck, 0.0068, tris, face=f.face, lo=(-0.42, lo - 0.02, -0.45), hi=(0.42, cy + 0.42, 0.42))


WHO = [""]


def person(name, joints):
    """Somebody. What shape they are is in figure.BUILDS."""
    WHO[0] = name
    return Model(name, joints, build=figure.BUILDS[name])


def buttons(m, f, pts, r=0.017, slot=BRASS, bone="chest", direction=(0, 0, 1)):
    fs = []
    for (x, y) in pts:
        q = hit(f, (x, y, -0.8), direction)
        n = grad(f, q[None])[0]
        n /= np.linalg.norm(n)
        fs.append(ell(q + n * r * 0.25, r))
    m.add(U(*fs), slot, bone, 0.006, 60 * len(fs))


def buckle(m, f, y, w=0.05, h=0.042, bone="hips", x=0.0, slot=BRASS):
    q = hit(f, (x, y, -0.8), (0, 0, 1))
    c = (x, y, q[2] - 0.004)
    frame = cut(box(c, (w, h, 0.012), 0.01), box(c, (w * 0.62, h * 0.55, 0.05), 0.006), k=0.004)
    prong = box((x + w * 0.25, y, q[2] - 0.012), (w * 0.62, 0.007, 0.007), 0.005)
    m.add(frame | prong, slot, bone, 0.006, 260)


def spectacles(m, cy, x=0.108, r=0.060, tube=0.0075, z=-0.290, slot=BRASS, drop=0.0, tris=900):
    """Round wire glasses: two rims, a bridge and arms back to the ears."""
    y = cy + drop
    rims = tor((x, y, z), r, tube, "z", (0, -14, 0)).sym()
    over = lock([(-x + r * 0.92, y + 0.010, z - 0.006), (0, y + 0.024, z - 0.016), (x - r * 0.92, y + 0.010, z - 0.006)], [tube] * 3, n=8)
    arm = lock([(x + r * 0.96, y + 0.012, z + 0.016), (0.252, cy + 0.020, -0.12), (0.276, cy + 0.026, 0.02)], [tube * 0.9] * 3, n=8).sym()
    m.add(U(rims, over, arm, k=0.003), slot, "head", 0.0065, tris)


def braid(pts, r, n=9, side=(1, 0, 0), thin_to=0.62):
    """Plaited lobes along a path that mostly hangs down."""
    P = spline(pts, n)
    side = np.array(side, float)
    out = []
    for i in range(n):
        s = 1 if i % 2 else -1
        k = 1 - (1 - thin_to) * (i / (n - 1)) ** 1.5
        out.append(ell(P[i] + side * s * r * 0.34 * k, (r * 0.70 * k, r * 1.02 * k, r * 0.72 * k), (0, 0, s * 40)))
    return out


def ripple(f, c, n, amp, lo=-9.0, hi=9.0):
    """Flutes running down a round shape: fringe, pleats, ribbing."""
    def fn(p):
        a = np.arctan2(p[:, 0] - c[0], -(p[:, 2] - c[2]))
        return amp * np.cos(a * n) * ((p[:, 1] > lo) & (p[:, 1] < hi))
    return f.plus(fn)


def star(c, r, half=0.006, points=5, inner=0.45, spin=0.0, rot=None):
    pts = []
    for i in range(points * 2):
        a = math.pi * i / points + spin
        q = r if i % 2 == 0 else r * inner
        pts.append((math.sin(a) * q, math.cos(a) * q))
    return ext(c, pts, half, 0.002, "z", rot)


def on(f, x, y, start=-0.9, direction=(0, 0, 1)):
    """A point on the front of a shape, straight ahead of (x, y)."""
    return hit(f, (x, y, start), direction)


# ------------------------------------------------------------------ hero
def coat_skin(leg=0.62, tail=0.62, top=0.86, low=0.56, up=(0.80, 0.93)):
    """Weights for a coat skirt: the sides follow the thighs, the back the tail joint."""
    def fn(p):
        t = sm(top, low, p[:, 1])
        side = sm(-0.10, 0.10, p[:, 0])
        back = sm(-0.02, 0.12, p[:, 2])
        lw = t * leg * (1 - 0.55 * back)
        tw = t * tail * back
        u = sm(up[0], up[1], p[:, 1])
        rest = np.maximum(1 - lw - tw, 0)
        return {"leg_r": lw * side, "leg_l": lw * (1 - side), "tail": tw, "chest": rest * u, "hips": rest * (1 - u)}
    return fn


def hero():
    """Somebody who's been out in it: a long coat with its sleeves turned back, a waistcoat that's seen
    better days, a neckerchief, half a pair of gloves, and hair that's been tied up out of the way."""
    m = person("hero", body_joints(extra={"tail": ("hips", (0, 0.86, 0.10)), "knot": ("head", (0, 1.80, 0.31))}))
    # The coat. Cut in at the waist, let out below it, open down the front and split up the back.
    fold = lambda a, y: 0.017 * sm(0.84, 0.46, y) * (np.cos(a * 7 + 0.4) + 0.55 * np.cos(a * 12 + 2.0)) + 0.004 * sm(0.80, 0.90, y) * sm(1.02, 0.92, y) * np.cos(a * 16)
    rows = [(0.44, 0.330, 0.300, 0.040), (0.58, 0.300, 0.262, 0.030), (0.74, 0.258, 0.212, 0.015), (0.865, 0.216, 0.166, 0.004),
            (0.96, 0.222, 0.168, 0.0), (1.08, 0.254, 0.184, 0.0), (1.18, 0.268, 0.178, 0.004), (1.255, 0.244, 0.154, 0.010), (1.315, 0.186, 0.126, 0.012), (1.365, 0.118, 0.100, 0.014)]
    solid = loft(rows, 0.02, 2.25, fold)
    gap = lambda y: np.where(y > 0.88, 0.070 + 0.050 * sm(0.94, 1.32, y), 0.070 + 0.125 * sm(0.88, 0.46, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.045 * sm(0.80, 0.44, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.79)))
    skirt = coat_skin(low=0.50)
    seam = lambda p: 0.0035 * np.exp(-((np.abs(np.arctan2(p[:, 0], -p[:, 2])) - 2.35) / 0.030) ** 2) + 0.0035 * np.exp(-((np.abs(np.arctan2(p[:, 0], -p[:, 2])) - 1.42) / 0.026) ** 2)
    drag = lambda p: -0.0045 * np.sin(p[:, 1] * 85 + np.abs(p[:, 0]) * 46) * np.exp(-((p[:, 1] - 0.955) / 0.05) ** 2)
    cloth = solid.plus(seam).plus(drag)
    m.add(cut(cut(cloth.shell(0.028), opening, 0.010), vent, 0.008), COAT, skirt, 0.0110, 3400, tone=lambda p: 0.80 + 0.24 * sm(0.44, 1.2, p[:, 1]))
    hem = both(cut(cut(solid.grow(0.004).shell(0.036), opening, 0.005), vent, 0.005), band(0.468, 0.484), k=0.002)
    m.add(hem, TRIM, skirt, 0.0095, 620, tone=lambda p: 0.92 + 0 * p[:, 0])
    m.add(both(cut(cut(solid.grow(-0.020).shell(0.018), opening, 0.006), vent, 0.006), below(0.85)), DARK, skirt, 0.0125, 460)
    # Lapels, and the edge of the front all the way down.
    lap = both(both(solid.grow(0.013), outline([(0.072, 0.985), (0.112, 1.295), (0.160, 1.345), (0.205, 1.262), (0.158, 1.238), (0.172, 1.196), (0.096, 1.02)]).sym(), k=0.004), front(-0.02))
    m.add(cut(lap, solid.grow(-0.02)), TRIM, "chest", 0.0080, 900, crease=30)
    edge = F(lambda p: np.abs(np.abs(p[:, 0]) - gap(p[:, 1]) - 0.012) - 0.006)
    m.add(both(both(both(solid.grow(0.005), edge, k=0.003), below(0.83)), front(-0.04)), TRIM, skirt, 0.0085, 460, tone=lambda p: 0.92 + 0 * p[:, 0])
    buttons(m, solid.grow(0.004), [(s * x, y) for s in (-1, 1) for (x, y) in ((0.196, 1.130), (0.172, 1.050), (0.148, 0.970))], 0.0145)
    flap = both(both(solid.grow(0.013), outline([(0.150, 0.690), (0.262, 0.705), (0.256, 0.765), (0.202, 0.778), (0.146, 0.752)]).sym(), k=0.004), front(-0.02))
    m.add(cut(flap, solid.grow(-0.02)), COAT, skirt, 0.0085, 460, crease=30, tone=lambda p: 1.12 + 0 * p[:, 0])
    buttons(m, solid.grow(0.013), [(s * 0.203, 0.722) for s in (-1, 1)], 0.0120, bone=skirt)
    # A half belt across the back, and two buttons that don't do anything.
    half = both(both(solid.grow(0.011), band(0.925, 0.962), k=0.004), F(lambda p: 0.045 - p[:, 2]))
    m.add(both(half, F(lambda p: np.abs(p[:, 0]) - 0.15)), COAT, "chest", 0.0095, 240, tone=lambda p: 1.14 + 0 * p[:, 0])
    m.add(ell((0.105, 0.944, 0.148), 0.0145).sym(), BRASS, "chest", 0.0070, 120)
    # One good shoulder strap.
    m.add(both(both(solid.grow(0.024), outline([(-0.215, 1.0), (-0.155, 1.0), (-0.155, 1.5), (-0.215, 1.5)])), both(above(1.20), F(lambda p: np.abs(p[:, 2]) - 0.030)), k=0.004), LEATHER, "chest", 0.0085, 260)
    # Collar, stood up at the back, turned over at the front.
    col = loft([(1.285, 0.172, 0.132, 0.018), (1.34, 0.158, 0.134, 0.022), (1.395, 0.172, 0.154, 0.030), (1.445, 0.196, 0.180, 0.040)], 0.004, 2.0)
    mouth = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.080 - 0.80 * np.maximum(p[:, 1] - 1.32, 0), p[:, 2] - 0.05))
    m.add(cut(col.shell(0.024), mouth, 0.012), COAT, "chest", 0.0095, 700)
    m.add(cut(both(col.grow(-0.016).shell(0.018), above(1.345)), mouth.grow(0.010), 0.008), TRIM, "chest", 0.0095, 420)
    # Waistcoat, buttoned to about where the buttons run out.
    vest = loft([(0.800, 0.196, 0.150), (0.90, 0.192, 0.146), (0.98, 0.198, 0.148), (1.10, 0.224, 0.160), (1.20, 0.230, 0.156, 0.002), (1.29, 0.170, 0.122, 0.01), (1.335, 0.110, 0.098, 0.012)], 0.02, 2.25)
    vee = outline([(0, 1.075), (0.082, 1.42), (-0.082, 1.42)])
    points = outline([(-0.30, 0.86), (-0.10, 0.80), (-0.045, 0.765), (0.0, 0.815), (0.045, 0.765), (0.10, 0.80), (0.30, 0.86), (0.30, 1.5), (-0.30, 1.5)])
    pull = lambda p: -0.0040 * np.sin(p[:, 1] * 74 + np.abs(p[:, 0]) * 30) * np.exp(-((np.abs(p[:, 0])) / 0.10) ** 2) * sm(0.86, 0.93, p[:, 1]) * sm(1.08, 1.0, p[:, 1])
    m.add(cut(both(vest.plus(pull), points, 0.004), both(vee, front(0.0)), 0.006), EXTRA, "chest", 0.0100, 1100)
    placket = both(both(vest.grow(0.0055), F(lambda p: np.abs(p[:, 0] - 0.004) - 0.013), k=0.003), both(band(0.80, 1.085), front(0.0)))
    m.add(placket, EXTRA, "chest", 0.0080, 200, tone=lambda p: 1.14 + 0 * p[:, 0])
    buttons(m, vest.grow(0.006), [(0.004, y) for y in (0.945, 0.990, 1.035)], 0.0100)
    # Shirt, open at the neck, and what's under it.
    shirt = loft([(0.84, 0.172, 0.130), (0.98, 0.184, 0.136), (1.10, 0.212, 0.150), (1.22, 0.215, 0.143, 0.004), (1.30, 0.155, 0.113, 0.01), (1.350, 0.112, 0.100, 0.012)], 0.02, 2.2)
    ruck = lambda p: -0.0045 * np.sin(p[:, 0] * 120 + p[:, 1] * 24) * sm(1.05, 1.12, p[:, 1])
    slit = outline([(0, 1.150), (0.040, 1.42), (-0.040, 1.42)])
    m.add(cut(shirt.plus(ruck), both(slit, front(0.0)), 0.006), SHIRT, "chest", 0.0110, 700)
    m.add(shirt.grow(-0.010), SKIN, "chest", 0.013, 300)
    wing = ext((0.080, 1.318, -0.108), [(-0.044, 0.046), (0.046, 0.054), (0.054, -0.010), (0.010, -0.070), (-0.030, -0.010)], 0.008, 0.004, "z", (-34, -30, 8))
    m.add(wing, SHIRT, "chest", 0.0070, 240, mirror=True, crease=25)
    # A neckerchief, tied by somebody in a hurry.
    loop = tor((0, 1.352, -0.004), 0.132, 0.027, "y", (13, 0, 0), (1.0, 0.90)).plus(lambda p: -0.0055 * np.sin(np.arctan2(p[:, 0], -p[:, 2]) * 9 + p[:, 1] * 70))
    m.add(loop, ACCENT, "chest", 0.0085, 760)
    m.add(ell((0.012, 1.300, -0.146), (0.028, 0.024, 0.022), (0, 0, 14)), ACCENT, "chest", 0.0080, 160)
    m.ribbon([(0.018, 1.300, -0.150), (0.044, 1.255, -0.176), (0.062, 1.190, -0.186), (0.054, 1.130, -0.190)], [0.012, 0.030, 0.038, 0.016], (0.15, 0.1, -1), ACCENT, "chest", 0.012, 10)
    m.ribbon([(0.004, 1.300, -0.150), (-0.018, 1.262, -0.176), (-0.030, 1.215, -0.186), (-0.052, 1.172, -0.190)], [0.012, 0.026, 0.030, 0.012], (-0.15, 0.1, -1), ACCENT, "chest", 0.012, 10)
    # Two belts: one to hold things up, one to hold things.
    waist = solid.grow(0.001)
    belt = both(waist.grow(0.016), band(0.842, 0.898), k=0.005)
    m.add(belt, LEATHER, "hips", 0.0100, 760)
    buckle(m, belt, 0.870, 0.044, 0.038)
    low = both(solid.grow(0.020), strip((0.30, 1.0, 0.02), 0.782, 0.0175), k=0.005)
    m.add(both(low, band(0.66, 0.90)), LEATHER, skirt, 0.0100, 760, tone=lambda p: 0.78 + 0 * p[:, 0])
    nrm = _n((0.62, 1.0, 0.0))
    off = float(np.dot(nrm, (0.02, 1.075, 0)))
    strap = both(both(waist.grow(0.016), strip((0.62, 1.0, 0.0), off, 0.024), k=0.005), band(0.86, 1.33))
    m.add(cut(strap, solid.grow(-0.030)), LEATHER, "chest", 0.0095, 820, tone=lambda p: 0.86 + 0 * p[:, 0])
    ch, cp = [], []
    for t in (-0.105, -0.055, -0.005):
        x, y = 0.02 + t, 1.075 - 0.62 * t
        q = hit(strap, (x, y, -0.8), (0, 0, 1))
        ch.append(cap((x, y - 0.034, q[2] - 0.010), (x, y + 0.022, q[2] - 0.010), 0.0140, 0.0132))
        cp.append(cyl((x, y + 0.034, q[2] - 0.010), 0.0150, 0.009, 0.004))
    m.add(U(*ch), BOOT, "chest", 0.0065, 330, tone=lambda p: 1.5 + 0 * p[:, 0])
    m.add(U(*cp), BRASS, "chest", 0.006, 200)
    # A bag that's been on a lot of boats.
    bag = box((0.272, 0.742, 0.055), (0.046, 0.080, 0.088), 0.030, (0, 0, 9)).plus(lambda p: -0.004 * np.sin(p[:, 1] * 60 + p[:, 2] * 25))
    m.add(bag, LEATHER, "hips", 0.0100, 520, tone=lambda p: 1.10 + 0 * p[:, 0])
    m.add(both(bag.grow(0.008), above(0.742, (0.12, 0.0)), k=0.006), BOOT, "hips", 0.0092, 380, tone=lambda p: 1.30 + 0 * p[:, 0])
    m.add(box((0.326, 0.740, 0.055), (0.012, 0.022, 0.016), 0.007, (0, 0, 9)), BRASS, "hips", 0.006, 100)
    # Trousers and boots.
    m.add(ell((0, 0.80, 0.0), (0.196, 0.13, 0.150)), PANTS, "hips", 0.016, 300)
    legs(m, r0=0.122, r1=0.100)
    boots(m, top=0.46)
    # Sleeves turned back twice, with the lining showing.
    ax = 0.292
    arms(m, wr=(0.292, 0.93), wrinkle=0.008)
    m.add(rev((ax, 0, 0), [(0.066, 0.905), (0.094, 0.898), (0.107, 0.975), (0.099, 0.985), (0.078, 0.965)], 0.005, wave=lambda a, r: 0.006 * np.sin(a * 2 + 1.0)), TRIM, "fore_r", 0.0088, 420, mirror=True, group="arm")
    m.add(ell((ax + 0.100, 0.945, -0.022), 0.0120) | ell((ax + 0.100, 0.945, 0.024), 0.0120), BRASS, "fore_r", 0.006, 100, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.034, 0.868), (0.066, 0.862), (0.070, 0.915), (0.042, 0.915)], 0.005, wave=lambda a, r: 0.005 * np.sin(a * 5)), SHIRT, "fore_r", 0.0080, 260, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.030, 0.832), (0.047, 0.830), (0.050, 0.868), (0.036, 0.872)], 0.005), LEATHER, "fore_r", 0.0075, 200, mirror=True, group="arm")
    hands(m, glove=LEATHER)
    # The head.
    cy = 1.675
    add_head(m, head_shape(cy, jaw=1.04, chin=1.24, cheek=0.96, nose=0.98, bone=1.08, lips=1.05), cy)
    C, R = (0, cy + 0.06, 0.025), (0.272, 0.262, 0.275)
    dome = ell(C, R)
    m.add(both(dome.grow(0.014), above(1.690, (0, -0.95)), k=0.02), HAIR, "head", 0.0115, 800, tone=lambda p: 0.72 + 0 * p[:, 0])
    # The bandana goes round it all.
    ring = both(dome.grow(0.030), band(1.792, 1.862, (0, -0.22)), k=0.006).plus(lambda p: -0.003 * np.sin(p[:, 1] * 160 + p[:, 0] * 22))
    m.add(cut(ring, dome.grow(-0.01)), ACCENT, "head", 0.0100, 900)
    m.add(ell((0.0, 1.778, 0.332), (0.044, 0.034, 0.030)), ACCENT, "head", 0.009, 160)
    m.ribbon([(0.005, 1.778, 0.34), (0.045, 1.72, 0.40), (0.05, 1.60, 0.43), (0.085, 1.47, 0.46), (0.10, 1.40, 0.50)], [0.012, 0.036, 0.040, 0.044, 0.030], (0.25, 0.45, 1), ACCENT, "knot", 0.012, 12)
    m.ribbon([(-0.005, 1.778, 0.34), (-0.055, 1.70, 0.385), (-0.075, 1.60, 0.41), (-0.055, 1.50, 0.42), (-0.075, 1.44, 0.45)], [0.012, 0.034, 0.038, 0.040, 0.026], (-0.25, 0.45, 1), ACCENT, "knot", 0.012, 12)

    def up(x, z, k=1.0):
        """On top of the head, this far across and this far back."""
        q = max(1 - (x / (R[0] * k)) ** 2 - ((z - C[2]) / (R[2] * k)) ** 2, 0.0)
        return (x, C[1] + R[1] * k * math.sqrt(q), z)
    S = lambda *rows, r, flat=0.55: strand(C, R, rows, r, flat)
    # Pushed back off the forehead from a parting on the left, by a hand or by the wind.
    rng = np.random.default_rng(11)
    top = []
    part = -0.105
    for i, x in enumerate(np.linspace(-0.165, 0.175, 12)):
        away = (x - part) * 0.42 + rng.uniform(-0.02, 0.02)
        lift = 1.12 + 0.05 * math.exp(-((x - 0.05) / 0.09) ** 2) + rng.uniform(-0.03, 0.035)
        a, b = up(x, -0.180 + 0.35 * x * x, 1.02), up(x + away * 0.40, -0.120, lift)
        c, d = up(x + away * 0.85, 0.040, lift + 0.01 + rng.uniform(-0.02, 0.03)), up(np.clip((x + away) * 0.96, -0.235, 0.235), 0.180, 1.10 + rng.uniform(-0.02, 0.04))
        kick = rng.uniform(-0.02, 0.05)
        e = (d[0] * 1.02 + rng.uniform(-0.02, 0.02), d[1] - 0.100 + kick, 0.300 + kick * 1.4 + rng.uniform(-0.01, 0.02))
        top.append(lock([a, b, c, d, e], [0.022, 0.042, 0.047, 0.037, 0.003], 0.55, [(0, 0.5, -1), (0, 1, -0.4), (0, 1, 0.1), (0, 0.8, 0.6), (0, 0.4, 1)], n=13))
    # A second lot, shorter, that has its own ideas.
    for x, z, dx, k in ((-0.145, -0.050, -0.045, 1.16), (-0.060, -0.020, -0.050, 1.22), (0.050, -0.040, 0.050, 1.25), (0.130, -0.010, 0.070, 1.22), (0.165, -0.060, 0.045, 1.15), (0.000, 0.080, 0.035, 1.21), (-0.120, 0.090, -0.060, 1.18), (0.110, 0.110, 0.060, 1.19)):
        a, b = up(x, z, 1.06), up(np.clip(x + dx * 0.5, -0.24, 0.24), z + 0.075, k)
        e = (b[0] + dx * 0.55, b[1] - 0.012, z + 0.185)
        top.append(lock([a, b, e], [0.030, 0.034, 0.003], 0.55, [(0, 0.8, -0.5), (0, 1, 0), (0, 0.8, 0.5)], n=9))
    # And a forelock, which comes down over the band whatever anybody does.
    loose = []
    for x, dx, tip, r_ in ((-0.020, 0.095, 1.775, 0.030), (0.030, 0.105, 1.745, 0.033), (0.080, 0.095, 1.790, 0.028), (-0.095, -0.060, 1.810, 0.024)):
        a, b = up(x, -0.150, 1.03), up(x + dx * 0.25, -0.190, 1.17)
        c = (x + dx * 0.72, 1.868, -0.300 + 0.55 * (x + dx * 0.72) ** 2)
        e = (x + dx * 1.12, tip, -0.288 + 0.80 * (x + dx) ** 2)
        loose.append(lock([a, b, c, e], [0.022, r_, r_ * 0.86, 0.003], 0.45, [(0, 1, -0.6), (0, 0.8, -1), (dx * 2, 0.1, -1), (dx * 2, 0, -1)], n=13))
    every = top + loose
    gleam = lambda p: 0.26 * np.exp(-((p[:, 2] + 0.045 + 0.02 * np.sin(p[:, 0] * 40)) / 0.034) ** 2) * sm(1.92, 2.0, p[:, 1])
    m.add(U(*every, k=0.007), TOP, "head", 0.0085, 4200, tone=clumps(every, 0.12, 5, 0.92, gleam), crease=50)
    # Flat enough to get a hat on.
    short = []
    for k, a in enumerate(range(0, 360, 24)):
        if 52 < a < 100 or 260 < a < 308:
            tip = 8
        else:
            tip = 14 if a < 40 or a > 320 else (2 if k % 2 else 9)
        short.append(S((a - 6, 60, 0.98), (a - 2, 42, 1.06), (a + 1, 26, 1.09), (a - 4, tip, 1.12), r=[0.05, 0.074, 0.050, 0.004]))
    m.add(U(*short, k=0.006), EXTRA2, "head", 0.0115, 1300, tone=clumps(short, 0.09, 4, 0.9), crease=50)
    # The sides go back over the ears and get tied up with the rest of it.
    under = []
    for s in (-1, 1):
        for i, (y0, z0, sag) in enumerate(((1.800, -0.130, 0.0), (1.775, -0.075, 0.018), (1.760, -0.010, 0.034), (1.752, 0.070, 0.044), (1.745, 0.150, 0.050))):
            x0 = R[0] * math.sqrt(max(1 - ((y0 - C[1]) / R[1]) ** 2 - ((z0 - C[2]) / R[2]) ** 2, 0.02))
            under.append(lock([(s * x0 * 1.00, y0, z0), (s * x0 * 1.10, y0 - 0.052 - sag, z0 + 0.070), (s * (x0 * 0.80 + 0.012), 1.612 - sag * 0.6, 0.205 + i * 0.012), (s * 0.030, 1.548 - i * 0.006, 0.286)], [0.024, 0.040, 0.036, 0.018], 0.6,
                              [(s, 0.1, -0.4), (s, 0.1, 0.0), (s * 0.7, 0.0, 0.7), (0, 0, 1)], n=12))
        # Sideburn.
        under.append(lock([(s * 0.262, 1.775, -0.088), (s * 0.272, 1.705, -0.086), (s * 0.262, 1.640, -0.092)], [0.020, 0.020, 0.003], 0.5, (s, 0, -0.3), n=9))
    for a in (-0.060, 0.0, 0.060):
        under.append(lock([(a * 1.9, 1.765, 0.262), (a * 2.1, 1.665, 0.290), (a, 1.575, 0.288)], [0.036, 0.044, 0.018], 0.6, (0, 0, 1), n=10))
    m.add(U(*under, k=0.007), HAIR, "head", 0.0088, 2600, tone=clumps(under, 0.12, 6, 0.90), crease=50)
    m.add(tor((0, 1.546, 0.292), 0.024, 0.011, "z", (-28, 0, 0)), LEATHER, "head", 0.0070, 180)
    tail = []
    for i, (x, y) in enumerate(((-0.030, 1.420), (0.012, 1.375), (0.040, 1.430), (0.000, 1.455), (-0.012, 1.395))):
        tail.append(lock([(x * 0.2, 1.545, 0.296), (x * 0.9, 1.500, 0.340 + 0.008 * i), (x * 1.3, y + 0.03, 0.352 + 0.006 * i), (x * 1.7, y - 0.03, 0.330 + 0.010 * i)], [0.016, 0.026, 0.021, 0.002], 0.75, (0, 0.3, 1), n=11))
    m.add(U(*tail, k=0.006), HAIR, "head", 0.0085, 900, tone=clumps(tail, 0.12, 2, 0.95), crease=50)
    m.bake().save()


CAST = (hero,)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("PEOPLE DONE")
