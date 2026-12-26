# Driftmarket and the open sea: market folk, big game fish, figureheads, the bow
# harpoon, the firework gun and Old Shipback (see sdfkit.py).
#   blender -b --python make_drift.py -- --only grett,hermit
# Scenery slots: 0 wood, 1 dark wood, 2 canvas, 3 canvas stripe, 4 rope, 5 lamplight,
# 6 silver fish, 7 red fish, 8 brass, 9 paint, 10 dark, 11 iron, 12 pale wood,
# 13 fruit, 14 weed, 15 white. Creatures use make_beasts' slots, gear make_gear's.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp
from make_beasts import eyeball, flat, tone, crust, barnacle
from sdfkit import _n

NIL = lambda p: 0 * p[:, 0]


# ------------------------------------------------------------------ Grett
def grett():
    """Weighmaster: built like a bollard, oilskin apron, a fish she hasn't put down."""
    m = person("grett", body_joints(sh=(0.330, 1.205), elbow=1.00, hand=0.745, wrist_x=0.405, hip=(0.135, 0.66), knee=0.36, neck=1.375, chest=0.94, hips=0.74,
                                   extra={"tail": ("hips", (0, 0.80, 0.16)), "fish": ("hand_r", (0.405, 0.720, -0.02)), "knot": ("head", (0, 1.78, 0.29))}))
    fold = lambda a, y: 0.014 * sm(0.80, 0.45, y) * np.cos(a * 9)
    rows = [(0.42, 0.330, 0.292, 0.020), (0.56, 0.336, 0.300, 0.012), (0.72, 0.330, 0.296, -0.004), (0.88, 0.312, 0.280, -0.014), (1.02, 0.316, 0.272, -0.014), (1.16, 0.312, 0.238, -0.002), (1.26, 0.250, 0.176, 0.008), (1.33, 0.150, 0.124, 0.012), (1.37, 0.108, 0.100, 0.014)]
    smock = loft(rows, 0.02, 2.2, fold)
    sway = lambda p: (lambda t: {"tail": t, "hips": (1 - t) * (1 - sm(0.80, 0.94, p[:, 1])), "chest": (1 - t) * sm(0.80, 0.94, p[:, 1])})(0.45 * sm(0.70, 0.42, p[:, 1]))
    m.add(smock, COAT, sway, 0.0140, 1500, tone=tone(0.80, 1.05, 0.4, 1.1))
    bib = outline([(-0.30, 0.46), (0.30, 0.46), (0.285, 0.90), (0.165, 0.95), (0.145, 1.215), (-0.145, 1.215), (-0.165, 0.95), (-0.285, 0.90)])
    m.add(cut(both(both(smock.grow(0.020), bib, k=0.010), front(0.06)), smock.grow(-0.006)), TOP, sway, 0.0115, 1100, tone=tone(0.82, 1.08, 0.45, 1.15))
    m.add(cut(both(both(smock.grow(0.026), outline([(-0.115, 0.60), (0.115, 0.60), (0.120, 0.755), (-0.120, 0.755)]), k=0.008), front(0.0)), smock.grow(0.004)), TOP, "hips", 0.0098, 320, tone=flat(0.86), crease=30)
    m.add(cut(both(smock.grow(0.030), band(0.855, 0.900), k=0.006), smock.grow(-0.01)), LEATHER, "hips", 0.0105, 520)
    m.add(U(*[lock([(s * 0.128, 1.205, -0.245), (s * 0.165, 1.300, -0.130), (s * 0.130, 1.330, 0.03), (s * 0.05, 1.20, 0.235)], [0.020, 0.022, 0.022, 0.020], 0.5, (0, 0.7, -0.7), 14) for s in (-1, 1)]), LEATHER, "chest", 0.0100, 420)
    buttons(m, smock.grow(0.022), [(-0.115, 1.180), (0.115, 1.180)], 0.019)
    legs(m, 0.135, 0.36, 0.70, 0.150, 0.126, PANTS, 0.012, 0.32)
    boots(m, 0.140, 0.36, 1.10, 0.40, cuff=True, strap=False)
    ax = 0.405
    arm = U(cap((0.330, 1.205, 0), (0.376, 1.00, 0), 0.112, 0.090), cap((0.376, 1.00, 0), (ax, 0.845, 0), 0.090, 0.062), k=0.04)
    m.add(arm, SKIN, bend("arm_r", "fore_r", 1.00, 0.05), 0.0125, 620, mirror=True, group="arm")
    m.add(both(arm.grow(0.016), above(1.050), k=0.01).plus(lambda p: -0.005 * np.sin(p[:, 1] * 80 + p[:, 2] * 20)), COAT, "arm_r", 0.0115, 520, mirror=True, group="arm")
    m.add(both(arm.grow(0.028), band(1.030, 1.072), k=0.01), COAT, "arm_r", 0.0100, 320, mirror=True, group="arm", tone=flat(1.18))
    hands(m, (ax, 0.745), right="fist", left="open", s=1.15)
    # The fish, by the tail.
    fx, fy = ax, 0.70
    fish = U(ell((fx, fy - 0.300, -0.02), (0.082, 0.215, 0.115)), cap((fx, fy - 0.10, -0.02), (fx, fy + 0.030, -0.02), 0.042, 0.022), k=0.05)
    m.add(fish, STEEL, "fish", 0.0098, 620, group="fish", tone=lambda p: 0.80 + 0.35 * sm(0.03, -0.10, p[:, 2]))
    fins = U(ext((fx, fy + 0.085, -0.02), [(-0.095, 0.075), (0, 0.010), (0.095, 0.075), (0.020, -0.055), (-0.020, -0.055)], 0.007, 0.004, "x"),
             ext((fx, fy - 0.250, 0.100), [(-0.02, 0.10), (0.075, 0.02), (-0.02, -0.08)], 0.007, 0.004, "x"), ext((fx, fy - 0.33, -0.130), [(0.02, 0.05), (-0.055, 0.04), (0.02, -0.05)], 0.007, 0.004, "x"))
    m.add(fins, EXTRA, "fish", 0.0078, 420, group="fish")
    m.add(ell((fx + 0.074, fy - 0.420, -0.055), 0.017) | ell((fx - 0.074, fy - 0.420, -0.055), 0.017), WHITE, "fish", 0.0055, 120, group="fish")
    m.add(ell((fx + 0.089, fy - 0.422, -0.057), 0.0085) | ell((fx - 0.089, fy - 0.422, -0.057), 0.0085), DARK, "fish", 0.0040, 80, group="fish")
    # Head: broad and ruddy under a knotted scarf.
    cy = 1.665
    add_head(m, head_shape(cy, w=1.03, jaw=1.12, chin=1.05, cheek=1.20, nose=1.12, nose_w=1.15, neck=(1.30, 0.104)), cy, lo=1.30)
    C, R = scalp(cy, 1.03)
    dome = ell(C, R)
    S = lambda *r_, r, flat=0.55: strand(C, R, r_, r, flat)
    fr = [S((s * 4, 40, 1.05), (s * 26, 30, 1.13), (s * 52, 10, 1.10), (s * 72, -12, 1.07), r=[0.028, 0.050, 0.042, 0.006]) for s in (-1, 1)]
    fr += [S((s * 66, 22, 1.05), (s * 82, 0, 1.09), (s * 88, -26, 1.06), r=[0.030, 0.042, 0.006]) for s in (-1, 1)]
    fr += [S((180 + a, -4, 1.02), (180 + a, -22, 1.07), (180 + a * 0.8, -42, 1.04), r=[0.040, 0.046, 0.008]) for a in (-72, -48, -24, 0, 24, 48, 72)]
    m.add(U(*fr, k=0.006), HAIR, "head", 0.0098, 1300, tone=clumps(fr, 0.10, 3, 1.0), crease=50)
    scarf = both(dome.grow(0.036), above(cy + 0.105, (0, -0.55)), k=0.012).plus(lambda p: -0.004 * np.sin(p[:, 2] * 60 + p[:, 1] * 40))
    m.add(scarf, ACCENT, "head", 0.0115, 900, tone=tone(0.86, 1.08, cy, cy + 0.33))
    m.add(both(both(dome.grow(0.045), above(cy + 0.105, (0, -0.55))), below(cy + 0.140, (0, -0.55)), k=0.004), WHITE, "head", 0.0098, 460)
    m.add(ell((0, 1.640, 0.335), (0.052, 0.040, 0.034)), ACCENT, "head", 0.0090, 160)
    m.ribbon([(0.01, 1.640, 0.345), (0.075, 1.560, 0.395), (0.110, 1.450, 0.400)], [0.012, 0.050, 0.040], (0.3, 0.4, 1), ACCENT, "knot", 0.012, 10)
    m.ribbon([(-0.01, 1.640, 0.345), (-0.085, 1.580, 0.385), (-0.120, 1.490, 0.390)], [0.012, 0.048, 0.036], (-0.3, 0.4, 1), ACCENT, "knot", 0.012, 10)
    m.add(U(*[lock([(s * 0.045, cy + 0.090, -0.276), (s * 0.108, cy + 0.108, -0.276), (s * 0.176, cy + 0.084, -0.228)], [0.014, 0.019, 0.005], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0075, 360)
    m.add(tor((0.286, cy - 0.085, 0.012), 0.026, 0.0070, "x"), BRASS, "head", 0.0060, 200, mirror=True)
    m.bake().save()


# ------------------------------------------------------------------ Fitch
def fitch():
    """Carver of figureheads: all elbows and nose, hair like wood shavings."""
    m = person("fitch", body_joints(sh=(0.215, 1.360), elbow=1.13, hand=0.850, wrist_x=0.262, hip=(0.095, 0.86), knee=0.47, neck=1.500, chest=1.06, hips=0.90,
                                   extra={"tail": ("hips", (0, 0.95, 0.10)), "mallet": ("hand_r", (0.262, 0.850, 0))}))
    fold = lambda a, y: 0.010 * sm(0.98, 0.6, y) * np.cos(a * 8)
    rows = [(0.80, 0.196, 0.160, 0.008), (0.94, 0.182, 0.146, 0.004), (1.06, 0.180, 0.142, 0.002), (1.20, 0.204, 0.152, 0.0), (1.33, 0.212, 0.146, 0.006), (1.41, 0.168, 0.120, 0.010), (1.465, 0.098, 0.088, 0.014)]
    vest = loft(rows, 0.02, 2.2)
    m.add(vest, SHIRT, lambda p: (lambda t: {"chest": t, "hips": 1 - t})(sm(0.94, 1.08, p[:, 1])), 0.0125, 900, tone=tone(0.86, 1.04, 0.8, 1.35))
    ap_rows = [(0.50, 0.262, 0.222, 0.012)] + [(y, a + 0.018, b + 0.018, c) for (y, a, b, c) in rows]
    ap = loft(ap_rows, 0.02, 2.2, fold)
    shape = outline([(-0.25, 0.52), (0.25, 0.52), (0.215, 1.02), (0.130, 1.09), (0.115, 1.320), (-0.115, 1.320), (-0.130, 1.09), (-0.215, 1.02)])
    skirt = coat_skin(0.45, 0.0, 0.94, 0.62, (0.96, 1.08))
    m.add(both(both(ap.shell(0.020), shape, k=0.006), front(0.05)), LEATHER, skirt, 0.0105, 1300, tone=tone(0.84, 1.10, 0.5, 1.3))
    pk = both(both(ap.grow(0.010).shell(0.018), outline([(-0.150, 0.72), (0.150, 0.72), (0.156, 0.860), (-0.156, 0.860)]), k=0.005), front(0.0))
    m.add(pk, LEATHER, skirt, 0.0095, 420, tone=flat(0.78), crease=30)
    for k, x in enumerate((-0.105, -0.045, 0.020, 0.090)):
        z = on(ap, x, 0.85)[2] - 0.018
        m.add(cap((x, 0.790, z), (x + 0.006, 0.900, z - 0.004), 0.0085), STEEL, "hips", 0.0060, 120)
        m.add(cap((x + 0.006, 0.900, z - 0.004), (x + 0.010, 0.965, z - 0.006), 0.0155, 0.0125), (ACCENT, EXTRA, BRASS, ACCENT)[k], "hips", 0.0070, 140)
    m.add(cut(both(ap.grow(0.008), band(0.955, 0.990), k=0.004), ap.grow(-0.022)), BOOT, "hips", 0.0098, 420)
    m.add(U(*[lock([(s * 0.100, 1.310, -0.158), (s * 0.130, 1.420, -0.080), (s * 0.085, 1.470, 0.04), (0, 1.400, 0.130)], [0.013, 0.014, 0.013, 0.012], 0.5, (0, 0.7, -0.7), 12) for s in (-1, 1)]), LEATHER, "chest", 0.0085, 360)
    m.add(ell((0, 0.88, 0), (0.158, 0.110, 0.128)), PANTS, "hips", 0.015, 240)
    legs(m, 0.095, 0.47, 0.88, 0.096, 0.078, PANTS, 0.010, 0.22)
    m.add(U(ell((0.100, 0.055, -0.070), (0.068, 0.060, 0.150)), cap((0.097, 0.16, 0.010), (0.097, 0.07, 0.010), 0.062, 0.066), k=0.03) & above(0.0), BOOT, "shin_r", 0.0110, 420, mirror=True)
    ax = 0.262
    arms(m, (0.215, 1.360), (0.244, 1.13), (0.258, 1.02), (0.070, 0.058, 0.062), COAT, 460, 0.007)
    m.add(rev((0.258, 0, 0), [(0.045, 1.000), (0.070, 0.996), (0.076, 1.044), (0.050, 1.048)], 0.005), COAT, "fore_r", 0.0085, 260, mirror=True, group="arm", tone=flat(1.2))
    m.add(cap((0.256, 1.03, 0), (ax, 0.940, 0), 0.044, 0.036), SKIN, "fore_r", 0.0095, 200, mirror=True, group="arm")
    hands(m, (ax, 0.850), right="fist", left="open", s=0.94)
    m.add(lock([(ax, 0.850, 0.105), (ax, 0.850, -0.20)], [0.0155, 0.0135], n=6), EXTRA2, "mallet", 0.0070, 200, group="arm")
    m.add(rev((ax, 0.850, -0.245), [(0, -0.085), (0.054, -0.085), (0.064, -0.05), (0.064, 0.05), (0.054, 0.085), (0, 0.085)], 0.006), EXTRA2, "mallet", 0.0088, 380, group="arm", tone=flat(1.15))
    # Head: long face, longer nose, half-moon glasses.
    cy = 1.790
    add_head(m, head_shape(cy, w=0.90, jaw=0.94, chin=1.05, cheek=0.86, nose=1.85, nose_w=0.72, nose_up=-0.010, neck=(1.43, 0.072), long=1.10), cy, lo=1.42)
    spectacles(m, cy, 0.098, 0.050, 0.0065, -0.292, BRASS, -0.022, 760)
    C, R = scalp(cy, 0.92)
    dome = ell(C, R)
    m.add(both(dome.grow(0.014), above(cy + 0.060, (0, -0.90)), k=0.015), HAIR, "head", 0.0120, 460, tone=flat(0.78))
    curls = []
    spots = [(az + (18 if r % 2 else 0), el) for r, el in enumerate((62, 38, 14, -10)) for az in range(-180, 180, (60, 40, 36, 36)[r])]
    for k, (az, el) in enumerate(spots):
        az = (az + 180) % 360 - 180
        if (el < 30 and abs(az) < 66) or (el < 55 and abs(az) < 30) or (el < 0 and abs(az) < 100):
            continue
        a, e = math.radians(az), math.radians(el)
        d = np.array([math.sin(a) * math.cos(e), math.sin(e), -math.cos(a) * math.cos(e)])
        c = np.array(C) + d * np.array(R) * 1.10
        side = _n(np.cross(d, (0, 1, 0)))
        up = _n(np.cross(side, d))
        pts, rad = [], []
        for q in np.linspace(0, 1, 13):
            t = q * 3.6 * math.pi * (1 if k % 2 else -1)
            rr = 0.058 * (1 - 0.42 * q)
            pts.append(tuple(c + side * math.cos(t) * rr + up * math.sin(t) * rr + d * (q * 0.085)))
            rad.append(0.0230 * (1 - 0.6 * q))
        curls.append(lock(pts, rad, 0.75, tuple(d), 26))
    m.add(U(*curls), HAIR, "head", 0.0092, 4600, tone=clumps(curls, 0.14, 5, 1.02), crease=50)
    m.add(U(*[lock([(s * 0.036, cy + 0.078, -0.262), (s * 0.095, cy + 0.118, -0.262), (s * 0.165, cy + 0.090, -0.212)], [0.012, 0.017, 0.004], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0072, 360)
    m.add(cap((0.262, cy + 0.050, -0.09), (0.292, cy + 0.066, 0.12), 0.0105, 0.0085), EXTRA, "head", 0.0065, 180)
    m.bake().save()


# ------------------------------------------------------------------ Zuzu
def zuzu():
    """Firework maker: goggles, singed hair standing on end, rockets on her back."""
    m = person("zuzu", body_joints(sh=(0.200, 0.965), elbow=0.80, hand=0.600, wrist_x=0.245, hip=(0.090, 0.50), knee=0.28, neck=1.085, chest=0.70, hips=0.54,
                                  extra={"tail": ("hips", (0, 0.58, 0.10)), "pack": ("chest", (0, 0.86, 0.14))}))
    fold = lambda a, y: 0.012 * sm(0.62, 0.36, y) * np.cos(a * 7 + 1)
    rows = [(0.34, 0.252, 0.226, 0.020), (0.46, 0.226, 0.198, 0.012), (0.58, 0.196, 0.166, 0.004), (0.70, 0.192, 0.160, 0.0), (0.84, 0.206, 0.158, 0.0), (0.96, 0.190, 0.140, 0.006), (1.02, 0.136, 0.108, 0.010), (1.060, 0.088, 0.082, 0.012)]
    coat = loft(rows, 0.02, 2.15, fold)
    skirt = coat_skin(0.5, 0.5, 0.60, 0.38, (0.58, 0.70))
    m.add(coat, COAT, skirt, 0.0118, 1500, tone=tone(0.80, 1.06, 0.35, 0.9))
    m.add(both(coat.grow(0.010), band(0.352, 0.392), k=0.004), TRIM, skirt, 0.0098, 420)
    plac = both(both(coat.grow(0.012), outline([(-0.030, 0.36), (0.030, 0.36), (0.040, 1.02), (-0.040, 1.02)]), k=0.004), front(0.0))
    m.add(cut(plac, coat.grow(-0.01)), TRIM, skirt, 0.0085, 360, crease=30)
    buttons(m, coat.grow(0.014), [(0, 0.93), (0, 0.83), (0, 0.73), (0, 0.49), (0, 0.42)], 0.016)
    for (x, y, w, h, r) in ((0.135, 0.455, 0.040, 0.036, 9), (-0.140, 0.800, 0.032, 0.034, -8)):
        q = on(coat, x, y)
        m.add(cut(both(coat.grow(0.009), box((x, y, q[2]), (w, h, 0.07), 0.005, (0, 0, r))), coat.grow(-0.01)), ACCENT, skirt, 0.0080, 160, crease=30)
    m.add(cut(both(coat.grow(0.018), band(0.585, 0.632), k=0.005), coat.grow(-0.01)), LEATHER, "hips", 0.0098, 440)
    buckle(m, coat.grow(0.018), 0.608, 0.038, 0.032)
    for k, x in enumerate((-0.150, -0.105, 0.105, 0.150)):
        z = on(coat, x, 0.60)[2] - 0.026
        m.add(cap((x, 0.560, z), (x, 0.635, z), 0.0165), (ACCENT, EXTRA, BRASS, ACCENT)[k], "hips", 0.0070, 160)
    legs(m, 0.090, 0.28, 0.52, 0.098, 0.082, PANTS, 0.008, 0.22)
    boots(m, 0.092, 0.28, 0.80, 0.265, cuff=True, strap=False)
    ax = 0.245
    arms(m, (0.200, 0.965), (0.228, 0.80), (ax, 0.690), (0.068, 0.060, 0.064), COAT, 460, 0.006)
    m.add(rev((ax, 0, 0), [(0.044, 0.668), (0.082, 0.662), (0.090, 0.742), (0.052, 0.746)], 0.005), LEATHER, "fore_r", 0.0085, 280, mirror=True, group="arm")
    hands(m, (ax, 0.600), right="open", left="open", s=1.0, slot=LEATHER)
    # Three rockets in a sling.
    sl = both(cyl((0, 0.80, 0.215), 0.105, 0.120, 0.02, "y"), F(NIL).plus(lambda p: -1 + NIL(p)))
    m.add(sl, LEATHER, "pack", 0.0105, 420, tone=flat(0.92))
    m.add(tor((0, 0.905, 0.215), 0.104, 0.014, "y"), BRASS, "pack", 0.0085, 300)
    for k, (x, z, h, tx) in enumerate(((-0.048, 0.205, 0.30, -9), (0.050, 0.200, 0.36, 8), (0.0, 0.262, 0.25, -2))):
        b = np.array((x, 0.86, z))
        d = turn((0, 1, 0), (4, 0, -tx))
        a_, c_ = b, b + d * h
        m.add(cap(tuple(a_), tuple(c_), 0.040), (ACCENT, EXTRA, TOP)[k], "pack", 0.0085, 300, tone=lambda p: 1.0 + 0.14 * np.sign(np.sin(p[:, 1] * 95)))
        m.add(cap(tuple(c_ + d * 0.012), tuple(c_ + d * 0.105), 0.050, 0.004), (BRASS, ACCENT, BRASS)[k], "pack", 0.0080, 220)
    m.add(U(*[lock([(s * 0.095, 0.70, 0.150), (s * 0.150, 0.90, 0.120), (s * 0.130, 1.025, 0.0), (s * 0.120, 0.92, -0.150), (s * 0.150, 0.74, -0.155)], [0.018] * 5, 0.5, (s * 0.4, 0.4, -0.6), 18) for s in (-1, 1)]), LEATHER, "chest", 0.0090, 560)
    # A round freckled face and an explosion of hair.
    cy = 1.330
    add_head(m, head_shape(cy, w=1.0, jaw=0.98, chin=0.90, cheek=1.16, nose=0.80, nose_up=0.006, neck=(1.03, 0.070)), cy, lo=1.02)
    C, R = scalp(cy, 1.0)
    dome = ell(C, R)
    m.add(both(dome.grow(0.018), above(cy + 0.050, (0, -0.95)), k=0.015), HAIR, "head", 0.0120, 520, tone=flat(0.80))
    g = np.random.default_rng(8)
    sp = []
    for k in range(30):
        q = (k + 0.5) / 30
        el = 84 - 92 * q
        az = 180 + k * 137.5 % 360 - 180
        az = (az + 180) % 360 - 180
        if el < 30 and abs(az) < 62:
            continue
        ln = 1.52 + 0.30 * g.random() - (0.16 if el < 20 else 0)
        sp.append(strand(C, R, [(az, el, 0.96), (az + 6, el + 5, 1.16), (az + 10, el + 16, ln)], [0.062, 0.050, 0.004], 0.75, 9))
    m.add(U(*sp, k=0.008), HAIR, "head", 0.0105, 3000, tone=clumps(sp, 0.12, 6, 1.0, lambda p: -0.55 * sm(0.36, 0.45, np.sqrt(((p - np.array(C)) ** 2).sum(1)))), crease=50)
    ring = both(dome.grow(0.030), band(cy + 0.125, cy + 0.165, (0, -0.20)), k=0.005)
    m.add(cut(ring, dome.grow(-0.01)), LEATHER, "head", 0.0105, 520)
    gz = on(dome.grow(0.03), 0.085, cy + 0.165)[2]
    rim = cyl((0.085, cy + 0.170, gz - 0.018), 0.074, 0.026, 0.008, "z", (-16, -14, 0)).sym()
    m.add(cut(rim, cyl((0.085, cy + 0.168, gz - 0.050), 0.054, 0.024, 0.0, "z", (-16, -14, 0)).sym()), BRASS, "head", 0.0078, 900)
    m.add(ell((0.085, cy + 0.168, gz - 0.026), (0.056, 0.056, 0.018), (-16, -14, 0)).sym(), EXTRA, "head", 0.0085, 360)
    m.add(U(*[lock([(s * 0.040, cy + 0.076, -0.266), (s * 0.100, cy + 0.092, -0.268), (s * 0.158, cy + 0.070, -0.226)], [0.011, 0.015, 0.004], 0.8, (0, 0, -1), 10) for s in (-1, 1)]), HAIR, "head", 0.0072, 320)
    m.bake().save()


# ------------------------------------------------------------------ Bo
HIDE, BELLY, SHADE, CRUST, ACC, EYE, PUPIL, WOOD, GOLD, ACC2 = range(10)
INK, PALE = 10, 15


def otter():
    """Bo, who has never lost his nerve or said a word. Sits; feet dangle."""
    m = Model("otter", {"body": (None, (0, 0.10, 0)), "head": ("body", (0, 0.66, 0.0)), "arm_r": ("body", (0.165, 0.54, -0.02)), "arm_l": ("body", (-0.165, 0.54, -0.02)), "tail": ("body", (0, 0.10, 0.16))})
    trunk = loft([(0.0, 0.185, 0.175, 0.0), (0.12, 0.228, 0.215, -0.010), (0.30, 0.215, 0.200, -0.006), (0.48, 0.180, 0.162, 0.0), (0.60, 0.135, 0.125, 0.004), (0.70, 0.105, 0.100, 0.004)], 0.04, 2.0)
    m.add(trunk, HIDE, "body", 0.0115, 900, tone=tone(0.84, 1.05, 0.0, 0.6))
    m.add(both(both(trunk.grow(0.006), ell((0, 0.28, -0.22), (0.125, 0.330, 0.16)), k=0.02), front(0.0)), BELLY, "body", 0.0100, 520)
    vest = cut(both(trunk.grow(0.020), band(0.150, 0.620), k=0.008), outline([(0, 0.17), (0.075, 0.42), (0.090, 0.66), (-0.090, 0.66), (-0.075, 0.42)]) & front(0.0), 0.006)
    vest = cut(vest, ell((0.215, 0.545, 0), (0.095, 0.110, 0.095)).sym(), 0.006)
    m.add(cut(vest, trunk.grow(-0.006)), ACC, "body", 0.0095, 1100, tone=tone(0.86, 1.08, 0.15, 0.6))
    buttons(m, trunk.grow(0.020), [(0.062, 0.30), (0.052, 0.22), (-0.062, 0.30), (-0.052, 0.22)], 0.014, GOLD, "body")
    m.add(lock([(-0.150, 0.250, -0.140), (-0.115, 0.205, -0.205), (-0.060, 0.225, -0.232)], [0.0055] * 3, n=12), GOLD, "body", 0.0055, 160)
    m.add(both(trunk.grow(0.034), band(0.595, 0.655, (0, -0.25)), k=0.012), ACC2, "body", 0.0095, 420)
    m.add(U(ell((0, 0.585, -0.150), (0.034, 0.030, 0.026)), lock([(0.01, 0.580, -0.160), (0.045, 0.515, -0.185), (0.040, 0.455, -0.190)], [0.014, 0.034, 0.010], 0.4, (0, 0, -1), 9), lock([(-0.01, 0.580, -0.160), (-0.035, 0.525, -0.185), (-0.050, 0.475, -0.185)], [0.014, 0.030, 0.010], 0.4, (0, 0, -1), 9)), ACC2, "body", 0.0080, 420)
    leg = U(ell((0.140, 0.085, -0.120), (0.095, 0.085, 0.135)), ell((0.150, 0.055, -0.300), (0.062, 0.036, 0.105)), k=0.05)
    m.add(leg, HIDE, "body", 0.0105, 420, mirror=True, tone=flat(0.90))
    m.add(U(*[ell((0.150 + dx, 0.058, -0.395 + abs(dx) * 0.4), (0.022, 0.022, 0.028)) for dx in (-0.040, 0, 0.040)]), SHADE, "body", 0.0080, 200, mirror=True)
    arm = U(cap((0.165, 0.540, -0.02), (0.215, 0.385, -0.075), 0.062, 0.050), cap((0.215, 0.385, -0.075), (0.170, 0.345, -0.215), 0.050, 0.038), ell((0.160, 0.345, -0.250), (0.044, 0.034, 0.046)), k=0.025)
    m.add(arm, HIDE, "arm_r", 0.0098, 520, mirror=True, group="arm", tone=flat(0.94))
    m.add(lock([(0, 0.080, 0.14), (0.02, 0.040, 0.34), (0.10, 0.040, 0.52), (0.22, 0.070, 0.62)], [0.085, 0.074, 0.052, 0.012], 0.75, (0, 1, 0), 16), HIDE, "tail", 0.0110, 520, tone=flat(0.84))
    # Broad flat head, tiny ears, enormous whiskers.
    cy = 0.850
    skull = U(ell((0, cy, 0.0), (0.205, 0.175, 0.190)), ell((0, cy - 0.055, -0.125), (0.145, 0.095, 0.115)), k=0.06)
    m.add(skull, HIDE, "head", 0.0105, 1100, tone=tone(0.90, 1.08, cy - 0.15, cy + 0.16))
    muz = U(ell((0.052, cy - 0.060, -0.205), (0.066, 0.052, 0.056)).sym(), ell((0, cy - 0.105, -0.180), (0.070, 0.040, 0.055)), k=0.02)
    m.add(muz, BELLY, "head", 0.0085, 520)
    m.add(both(skull.grow(0.004), ell((0, cy - 0.13, -0.05), (0.21, 0.09, 0.19)), k=0.02), BELLY, "head", 0.0095, 520)
    m.add(ell((0, cy - 0.022, -0.252), (0.036, 0.026, 0.022)), INK, "head", 0.0065, 160)
    m.add(ell((0.092, cy + 0.038, -0.168), (0.024, 0.028, 0.018)).sym(), PUPIL, "head", 0.0058, 200)
    m.add(ell((0.100, cy + 0.050, -0.184), 0.0075).sym(), PALE, "head", 0.0036, 80)
    m.add(ell((0.165, cy + 0.118, 0.030), (0.040, 0.042, 0.022), (0, 25, -30)).sym(), SHADE, "head", 0.0078, 260)
    wh = [lock([(s * 0.082, cy - 0.055 - k * 0.018, -0.235), (s * 0.190, cy - 0.045 - k * 0.030, -0.250), (s * 0.275, cy - 0.080 - k * 0.042, -0.215)], [0.0042, 0.0035, 0.0012], n=8) for s in (-1, 1) for k in range(3)]
    m.add(U(*wh), PALE, "head", 0.0042, 760, lo=(-0.30, cy - 0.23, -0.27), hi=(0.30, cy, -0.18))
    hat = U(rev((0.015, cy + 0.145, 0.010), [(0, 0), (0.215, 0.0), (0.205, 0.022), (0, 0.022)], 0.006, (4, 0, -8)), rev((0.015, cy + 0.145, 0.010), [(0, 0), (0.132, 0.0), (0.140, 0.120), (0, 0.128)], 0.010, (4, 0, -8)), k=0.012)
    m.add(hat, INK, "head", 0.0095, 700, tone=flat(1.6))
    m.add(rev((0.015, cy + 0.145, 0.010), [(0.11, 0.022), (0.144, 0.022), (0.146, 0.056), (0.11, 0.056)], 0.003, (4, 0, -8)), ACC2, "head", 0.0080, 360)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ fish
def swim(z0=0.10, z1=0.75):
    return lambda p: (lambda t: {"tail": t, "body": 1 - t})(sm(z0, z1, p[:, 2]))


def fish_eye(m, c, r, vox=0.007):
    s = (c[0], c[1], c[2])
    m.add(ell(s, (r * 0.6, r, r)).sym(), EYE, "body", vox, 160)
    m.add(ell((s[0] + r * 0.36, s[1], s[2] - r * 0.1), (r * 0.40, r * 0.56, r * 0.56)).sym(), PUPIL, "body", vox * 0.8, 120)
    m.add(ell((s[0] + r * 0.62, s[1] + r * 0.32, s[2] - r * 0.35), r * 0.17).sym(), PALE, "body", vox * 0.5, 70)


def countershade(m, body, dark, light, y0, slope, bone, vox, tris):
    """Dark back, pale belly, cut from one body."""
    m.add(both(body, above(y0, (0, slope)), k=0.004), dark, bone, vox, tris, tone=lambda p: 0.88 + 0.22 * sm(y0, y0 + 0.3, p[:, 1]))
    m.add(both(body.grow(-0.0015), below(y0 + 0.01, (0, slope)), k=0.004), light, bone, vox, tris)


def gildfin():
    """A golden tunny as long as a man."""
    m = Model("gildfin", {"body": (None, (0, 0, -0.2)), "tail": ("body", (0, 0, 0.38))})
    body = lock([(0, 0.0, -0.95), (0, 0.01, -0.62), (0, 0.02, -0.15), (0, 0.01, 0.35), (0, 0.0, 0.78)], [0.035, 0.205, 0.275, 0.170, 0.030], 0.80, (1, 0, 0), 26)
    countershade(m, body, HIDE, BELLY, -0.02, 0.06, swim(), 0.0150, 1300)
    m.add(both(body.grow(0.003), F(lambda p: np.abs(p[:, 1] - 0.045 - 0.04 * np.sin(p[:, 2] * 3)) - 0.014)), GOLD, swim(), 0.0110, 760)
    fin = U(ext((0, 0.28, -0.12), [(-0.18, -0.06), (0.10, -0.06), (0.16, 0.22), (0.08, 0.20)], 0.013, 0.008, "x"), ext((0, 0.17, 0.26), [(-0.10, -0.05), (0.08, -0.05), (0.20, 0.24), (0.12, 0.20)], 0.013, 0.008, "x"), ext((0, -0.19, 0.28), [(-0.10, 0.05), (0.08, 0.05), (0.20, -0.22), (0.12, -0.19)], 0.013, 0.008, "x"))
    m.add(fin, ACC, swim(), 0.0110, 900)
    m.add(ext((0, 0, 0.90), [(-0.17, 0.0), (-0.06, 0.09), (0.16, 0.38), (0.22, 0.36), (0.02, 0.0), (0.22, -0.36), (0.16, -0.38), (-0.06, -0.09)], 0.015, 0.010, "x"), ACC, "tail", 0.0120, 560)
    m.add(U(*[cap((0, s * (0.150 - 0.028 * k), 0.42 + 0.07 * k), (0, s * (0.190 - 0.028 * k), 0.46 + 0.07 * k), 0.012, 0.004) for s in (-1, 1) for k in range(4)]), GOLD, swim(), 0.0085, 360)
    m.add(ext((0.215, -0.04, -0.36), [(-0.02, 0.05), (0.30, -0.06), (0.05, -0.05)], 0.012, 0.008, "x", (0, 14, 0)), ACC, "body", 0.0100, 260, mirror=True)
    m.add(lock([(0.0, -0.040, -0.965), (0.060, -0.052, -0.87), (0.115, -0.050, -0.76)], [0.008, 0.009, 0.004], n=10).sym(), INK, "body", 0.0065, 260)
    fish_eye(m, (0.120, 0.055, -0.750), 0.048)
    m.bake(reach=0.3).save()


def marlin():
    """Sail-backed, sword-nosed and very fast."""
    m = Model("marlin", {"body": (None, (0, 0, -0.2)), "tail": ("body", (0, 0, 0.45))})
    body = lock([(0, 0.03, -1.02), (0, 0.02, -0.72), (0, 0.02, -0.25), (0, 0.01, 0.40), (0, 0.0, 0.98)], [0.030, 0.150, 0.190, 0.120, 0.024], 0.78, (1, 0, 0), 26)
    countershade(m, body, HIDE, BELLY, -0.03, 0.03, swim(0.15, 0.95), 0.0140, 1300)
    m.add(cap((0, 0.045, -0.98), (0, 0.075, -1.60), 0.030, 0.005), SHADE, "body", 0.0095, 260)
    n = 13
    top = [(-0.62 + 0.085 * k, 0.12 + 0.44 * math.sin(math.pi * min(1, (k + 1.0) / 8.0) * 0.5) * (1 - 0.055 * max(0, k - 5)) - (0.03 if k % 2 else 0)) for k in range(n)]
    sail = ext((0, 0, 0), [(-0.66, 0.10)] + top + [(0.44, 0.09), (0.0, 0.10)], 0.010, 0.006, "x")
    m.add(sail, ACC, "body", 0.0110, 1000, tone=lambda p: 0.80 + 0.34 * np.abs(np.sin(p[:, 2] * 37)))
    m.add(U(*[cap((0, 0.12, z), (0, y - 0.01, z + 0.02), 0.0095, 0.006) for z, y in top]), SHADE, "body", 0.0085, 760)
    m.add(ext((0, 0, 1.06), [(-0.16, 0.0), (-0.05, 0.07), (0.14, 0.42), (0.20, 0.40), (0.0, 0.0), (0.20, -0.40), (0.14, -0.42), (-0.05, -0.07)], 0.014, 0.009, "x"), SHADE, "tail", 0.0115, 560)
    m.add(ext((0.145, -0.07, -0.48), [(-0.02, 0.04), (0.36, -0.10), (0.05, -0.04)], 0.011, 0.007, "x", (0, 16, 0)), SHADE, "body", 0.0095, 260, mirror=True)
    m.add(ext((0, -0.16, 0.40), [(-0.08, 0.06), (0.08, 0.06), (0.18, -0.16), (0.10, -0.13)], 0.011, 0.007, "x"), SHADE, swim(0.15, 0.95), 0.0100, 260)
    m.add(U(*[both(body.grow(0.003), F(lambda p, z=z: np.abs(p[:, 2] - z - 0.10 * p[:, 1]) - 0.012)) & above(-0.02) for z in (-0.45, -0.28, -0.11, 0.06, 0.23, 0.40)]), GOLD, swim(0.15, 0.95), 0.0100, 1000)
    fish_eye(m, (0.090, 0.055, -0.800), 0.040)
    m.bake(reach=0.3).save()


def moonfish():
    """A great flat disc of a fish with a worried face."""
    m = Model("moonfish", {"body": (None, (0, 0, -0.1)), "tail": ("body", (0, 0, 0.42))})
    body = ell((0, 0, -0.02), (0.200, 0.560, 0.600)).plus(lambda p: -0.010 * np.sin(p[:, 1] * 9 + 2) * np.sin(p[:, 2] * 11))
    body = U(body, ell((0, -0.02, -0.52), (0.110, 0.180, 0.200)), k=0.10)
    countershade(m, body, HIDE, BELLY, -0.10, 0.10, "body", 0.0180, 1500)
    g = np.random.default_rng(4)
    sp = []
    for k in range(34):
        y, z = -0.06 + 0.50 * g.random(), -0.36 + 0.74 * g.random()
        if (y / 0.52) ** 2 + (z / 0.54) ** 2 > 0.80 or (abs(y - 0.085) < 0.12 and z < -0.30):
            continue
        r = 0.018 + 0.034 * g.random()
        sp.append(F(lambda p, y=y, z=z, r=r: np.hypot(p[:, 1] - y, p[:, 2] - z) - r))
    m.add(both(body.grow(0.003), U(*sp)), GOLD, "body", 0.0120, 1300)
    m.add(U(ext((0, 0.50, 0.24), [(-0.16, -0.06), (0.14, -0.10), (0.22, 0.52), (0.10, 0.54)], 0.024, 0.016, "x"), ext((0, -0.50, 0.24), [(-0.16, 0.06), (0.14, 0.10), (0.22, -0.52), (0.10, -0.54)], 0.024, 0.016, "x")), SHADE, "body", 0.0140, 760)
    ruff = ext((0, 0, 0.52), [(-0.08, 0.44), (0.05, 0.36), (0.12, 0.24), (0.10, 0.14), (0.16, 0.04), (0.14, -0.06), (0.16, -0.14), (0.10, -0.26), (0.04, -0.36), (-0.08, -0.44)], 0.036, 0.022, "x")
    m.add(ruff, SHADE, "tail", 0.0145, 620)
    m.add(ext((0.190, -0.02, -0.08), [(-0.02, 0.09), (0.18, 0.05), (0.18, -0.06), (-0.02, -0.07)], 0.014, 0.010, "x", (0, 20, 0)), SHADE, "body", 0.0110, 260, mirror=True)
    m.add(tor((0, -0.045, -0.710), 0.052, 0.020, "z", None, (1.0, 0.8)), BELLY, "body", 0.0090, 300, tone=flat(0.86))
    m.add(cyl((0, -0.045, -0.700), 0.042, 0.012, axis="z"), INK, "body", 0.0085, 90)
    fish_eye(m, (0.118, 0.085, -0.500), 0.062)
    m.bake(reach=0.3).save()


# ------------------------------------------------------------------ Old Shipback
def hull_f(lx=0.62, l0=-1.30, l1=1.30, top=0.42, keel=-0.38, y=1.05, grow=0.0):
    """A stout old hull along z, bow at -z. Centred over (0, y, 0)."""
    def fn(p):
        z = np.clip((p[:, 2] - l0) / (l1 - l0), 0, 1)
        w = lx * np.where(z < 0.42, np.sin(np.clip(z / 0.42, 0.0, 1) * math.pi * 0.5) ** 0.75, 1.0 - 0.20 * sm(0.42, 1.0, z))
        sheer = y + top * (0.40 + 0.75 * (z - 0.45) ** 2 * 4 * np.where(z < 0.45, 0.8, 1.15))
        bot = y + keel + 0.62 * np.clip(0.30 - z, 0, 1) ** 1.6 * 4.2 + 0.10 * sm(0.75, 1.0, z)
        u = np.clip((sheer - p[:, 1]) / np.maximum(sheer - bot, 0.05), 0, 1)
        half = w * np.sqrt(np.maximum(1 - u ** 2.6, 0.0)) * (0.92 + 0.08 * u)
        d = (np.abs(p[:, 0]) - half) * 0.72
        d = np.maximum(d, (p[:, 1] - sheer) * 0.8)
        d = np.maximum(d, (bot - p[:, 1]) * 0.6)
        return np.maximum(d, np.abs(p[:, 2] - (l0 + l1) / 2) - (l1 - l0) / 2) - grow
    f = F(fn)
    f.sheer = lambda z_: y + top * (0.40 + 0.75 * ((z_ - l0) / (l1 - l0) - 0.45) ** 2 * 4 * (0.8 if (z_ - l0) / (l1 - l0) < 0.45 else 1.15))
    return f


def hermit():
    """A crab the size of a harbour, wearing somebody's galleon."""
    J = {"body": (None, (0, 0.40, 0)), "shell": ("body", (0, 0.62, 0.20)), "sail": ("shell", (0, 2.35, -0.05))}
    for s, x in (("r", 1), ("l", -1)):
        J["claw_" + s] = ("body", (x * 0.46, 0.44, -0.62))
        J["pinch_" + s] = ("claw_" + s, (x * 0.66, 0.46, -1.08))
        J["eye_" + s] = ("body", (x * 0.17, 0.60, -0.92))
        for k in range(3):
            J["leg%d_%s" % (k, s)] = ("body", (x * 0.52, 0.36, -0.38 + k * 0.38))
        for k in range(2):
            J["plate%d_%s" % (k, s)] = ("shell", (x * 0.56, 1.02, -0.30 + k * 0.62))
    m = Model("hermit", J)
    head = U(ell((0, 0.42, -0.46), (0.50, 0.255, 0.52)), ell((0, 0.44, 0.15), (0.58, 0.25, 0.70)), ell((0, 0.45, -0.86), (0.25, 0.150, 0.19)), k=0.12)
    head = head.plus(lambda p: -0.012 * np.cos(p[:, 2] * 26) * sm(0.35, 0.6, p[:, 1]))
    m.add(head, HIDE, "body", 0.0200, 2200, tone=tone(0.78, 1.12, 0.2, 0.65))
    m.add(both(U(ell((0, 0.36, -0.42), (0.46, 0.21, 0.52)), ell((0, 0.36, 0.15), (0.54, 0.22, 0.68)), k=0.1), below(0.34)), BELLY, "body", 0.0210, 800)
    beard = [lock([(x, 0.36, -0.98 + abs(x) * 0.7), (x * 1.1, 0.22, -1.06 + abs(x) * 0.7), (x * 1.05 + 0.02 * (-1) ** k, 0.05 + abs(x) * 0.25, -1.02 + abs(x) * 0.7)], [0.030, 0.034, 0.005], 0.6, (x, 0, -1), 10) for k, x in enumerate(np.linspace(-0.24, 0.24, 9))]
    m.add(U(*beard), ACC, "body", 0.0120, 1100)
    m.add(lock([(0.16, 0.56, -0.92), (0.19, 0.76, -1.02), (0.21, 0.93, -1.05)], [0.055, 0.040, 0.046], n=10), HIDE, "eye_r", 0.0120, 300, mirror=True)
    eyeball(m, (0.215, 1.020, -1.055), 0.105, "eye_r", (0.10, -0.05, -1), "h", 0.22, HIDE, -20)
    for s in (1,):
        m.add(lock([(0.09, 0.56, -1.00), (0.22, 0.86, -1.34), (0.46, 0.98, -1.58)], [0.020, 0.013, 0.004], n=14), SHADE, "eye_r", 0.0110, 300, mirror=True)
    for k in range(3):
        z = -0.38 + k * 0.38
        dz = (-0.26, 0.02, 0.30)[k]
        leg = U(cap((0.48, 0.36, z), (0.98, 0.66, z + dz * 0.5), 0.125, 0.092), cap((0.98, 0.66, z + dz * 0.5), (1.26, 0.18, z + dz * 0.9), 0.096, 0.070), k=0.03)
        m.add(leg, HIDE, "leg%d_r" % k, 0.0170, 560, mirror=True, tone=tone(0.78, 1.08, 0.1, 0.7))
        m.add(cap((1.26, 0.20, z + dz * 0.9), (1.36, -0.34, z + dz), 0.070, 0.012), SHADE, "leg%d_r" % k, 0.0140, 260, mirror=True)
    # Lopsided claws: a crusher and a cutter.
    for side, K in ((1, 1.30), (-1, 0.94)):
        s = "r" if side > 0 else "l"
        X = lambda f: f if side > 0 else flip(f)
        arm = U(cap((0.44, 0.42, -0.60), (0.72, 0.42, -0.72), 0.120, 0.105), cap((0.72, 0.42, -0.72), (0.70, 0.46, -0.98), 0.105, 0.125), k=0.03)
        m.add(X(arm), HIDE, "claw_" + s, 0.0160, 480, tone=flat(0.90))
        c = np.array((0.68, 0.47, -1.16))
        P = lambda x, y, z: tuple(c + np.array((x, y, z)) * K)
        palm = U(ell(P(0, 0, 0), (0.170 * K, 0.200 * K, 0.225 * K)), lock([P(0.03, 0.07, -0.08), P(0.05, 0.15, -0.26), P(-0.04, 0.12, -0.42), P(-0.13, 0.04, -0.48)], [0.130 * K, 0.105 * K, 0.060 * K, 0.010], n=14), k=0.05)
        m.add(X(palm), HIDE, "claw_" + s, 0.0170, 1000, tone=tone(0.88, 1.14, 0.3, 0.75))
        m.add(X(lock([P(0.01, -0.05, -0.08), P(0.03, -0.14, -0.23), P(-0.04, -0.12, -0.36), P(-0.11, -0.03, -0.43)], [0.095 * K, 0.080 * K, 0.048 * K, 0.008], n=12)), SHADE, "pinch_" + s, 0.0150, 460, tone=flat(1.1))
        m.add(X(U(*[ell(P(-0.005 - 0.03 * k, 0.045 - 0.010 * k, -0.20 - 0.075 * k), 0.028 * K) for k in range(3)])), PALE, "claw_" + s, 0.0100, 220)
        m.add(X(crust(palm, [(0.86, 0.62, -1.10, 1.1), (0.84, 0.70, -1.22, 0.8), (0.88, 0.50, -1.24, 0.9)], 0.055)), CRUST, "claw_" + s, 0.0120, 620)
    # The ship: listing, holed, half her rail gone.
    Y = 0.98
    hull = hull_f(y=Y)
    tilt = lambda f: f.move((0, 0, 0.22)).rot((-5, 0, 7), (0, Y, 0.2))
    planks = lambda p: 0.0060 * (np.abs(np.sin(p[:, 1] * 30)) < 0.13) + 0.0045 * (np.abs(np.sin(p[:, 2] * 4.1 + np.floor(p[:, 1] * 30 / math.pi) * 1.9)) < 0.02)
    holes = U(ell((0.60, Y - 0.02, -0.55), (0.24, 0.16, 0.20)), ell((-0.62, Y + 0.02, 0.55), (0.24, 0.15, 0.17)), ell((0.58, Y + 0.12, 0.95), (0.20, 0.10, 0.12))).plus(lambda p: 0.03 * np.sin(p[:, 2] * 47) + 0.02 * np.sin(p[:, 1] * 61))
    solid = cut(hull.plus(planks), hull_f(0.56, -1.22, 1.22, y=Y + 0.075, keel=-0.34), 0.01)
    lo, hi = (-1.0, 0.35, -1.5), (1.0, 2.1, 1.75)
    m.add(tilt(cut(solid, holes, 0.01)), WOOD, "shell", 0.0190, 4600, lo=lo, hi=hi, tone=lambda p: (0.74 + 0.30 * sm(0.6, 1.4, p[:, 1])) * (1 + 0.09 * np.sin(np.floor(p[:, 1] * 9.5) * 2.7)))
    m.add(tilt(both(hull_f(0.57, -1.23, 1.23, y=Y - 0.04), band(Y + 0.02, Y + 0.06), k=0.004)), INK, "shell", 0.0220, 700, lo=lo, hi=hi, tone=flat(2.6))
    rail = both(cut(hull.grow(0.022), hull_f(0.56, -1.22, 1.22, y=Y + 0.075, keel=-0.34)), F(lambda p: np.abs(p[:, 1] - (Y + 0.42 * (0.40 + 0.75 * (np.clip((p[:, 2] + 1.3) / 2.6, 0, 1) - 0.45) ** 2 * 4 * np.where((p[:, 2] + 1.3) / 2.6 < 0.45, 0.8, 1.15))) + 0.02) - 0.030))
    rail = cut(rail, U(ell((0.6, Y + 0.3, -0.10), (0.4, 0.3, 0.30)), ell((-0.6, Y + 0.3, -0.62), (0.4, 0.4, 0.22))).plus(lambda p: 0.03 * np.sin(p[:, 2] * 50)))
    m.add(tilt(rail), ACC2, "shell", 0.0180, 1500, lo=lo, hi=hi)
    cab = box((0, Y + 0.44, 0.92), (0.44, 0.24, 0.30), 0.02).plus(planks)
    m.add(tilt(cab), WOOD, "shell", 0.0190, 900, tone=flat(0.90))
    m.add(tilt(box((0, Y + 0.70, 0.92), (0.50, 0.030, 0.36), 0.015) | box((0, Y + 0.34, 1.225), (0.40, 0.022, 0.020), 0.006) | box((0, Y + 0.56, 1.225), (0.40, 0.022, 0.020), 0.006)), ACC2, "shell", 0.0165, 620)
    m.add(tilt(U(*[box((x, Y + 0.45, 1.215), (0.070, 0.075, 0.020), 0.008) for x in (-0.24, 0, 0.24)], *[box((s * 0.435, Y + 0.45, 0.92), (0.020, 0.070, 0.090), 0.008) for s in (-1, 1)])), GOLD, "shell", 0.0130, 460)
    mast = U(cap((0, Y + 0.02, -0.12), (0.02, Y + 1.52, -0.16), 0.060, 0.042), cap((-0.62, Y + 1.20, -0.20), (0.50, Y + 1.36, -0.20), 0.032, 0.026), cap((0, Y + 0.02, -0.80), (0.03, Y + 0.52, -0.86), 0.050, 0.044), cap((0, Y + 0.36, -1.18), (0, Y + 0.58, -1.62), 0.040, 0.026))
    m.add(tilt(mast.plus(lambda p: 0.004 * np.sin(p[:, 1] * 50))), WOOD, "shell", 0.0165, 1300, lo=(-1.0, 0.8, -1.7), hi=(1.0, 2.9, 0.6), tone=flat(0.72))
    cloth = []
    top_ = lambda x: Y + 1.28 + 0.143 * x
    for k in range(7):
        x = -0.54 + 0.155 * k
        l = (0.62, 0.86, 0.70, 0.92, 0.50, 0.76, 0.40)[k]
        cloth.append(lock([(x, top_(x), -0.235), (x + 0.01, top_(x) - l * 0.5, -0.330), (x + 0.03 * (-1) ** k, top_(x) - l, -0.270)], [0.090, 0.094, 0.030], 0.10, (0, 0, -1), 12))
    m.add(tilt(U(*cloth, k=0.03)), PALE, "sail", 0.0150, 1500, lo=(-1.0, 1.0, -0.6), hi=(1.0, 2.7, 0.3), tone=clumps([tilt(c_) for c_ in cloth], 0.08, 3, 0.86))
    # Patches of iron and plank the harpoon can tear away.
    for k, z in enumerate((-0.30, 0.32)):
        pz = z + 0.22
        plate = both(both(hull_f(0.62, y=Y, grow=0.050), F(lambda p, z=z: np.abs(p[:, 2] - z) - 0.235), k=0.01), band(Y - 0.26, Y + 0.17), k=0.01) & F(lambda p: 0.22 - p[:, 0])
        plate = cut(plate, hull_f(0.62, y=Y, grow=0.006))
        for side, s in ((1, "r"), (-1, "l")):
            q = plate if side > 0 else flip(plate)
            m.add(tilt(q), SHADE, "plate%d_%s" % (k, s), 0.0165, 620, tone=lambda p: 1.0 + 0.16 * np.sign(np.sin(p[:, 1] * 38)))
            m.add(tilt(tor((side * 0.690, Y - 0.02, z), 0.085, 0.022, "x")), GOLD, "plate%d_%s" % (k, s), 0.0120, 420)
            m.add(tilt(U(*[ell((side * (0.665 - 0.05 * (dy < 0)), Y - 0.04 + dy, z + dz), 0.024) for dy in (-0.15, 0.15) for dz in (-0.18, 0.18)])), CRUST, "plate%d_%s" % (k, s), 0.0110, 220)
    spots = [(s * 0.62, Y - 0.15, z, r) for s, z, r in ((1, 0.95, 1.2), (1, 1.10, 0.9), (-1, -0.55, 1.1), (-1, 1.0, 1.3), (-1, 0.90, 0.8), (1, -0.72, 1.0), (1, -0.60, 0.8), (-1, -0.75, 0.9), (1, 0.80, 0.7))]
    m.add(tilt(crust(hull, spots, 0.070)), CRUST, "shell", 0.0145, 1500, lo=lo, hi=hi)
    def stuck(s, y, z):
        return hit(hull, (s * 1.2, y, z), (-s, 0, 0))[0] + s * 0.012
    weed = [lock([(stuck(s, Y + 0.12, z), Y + 0.12, z), (stuck(s, Y - 0.08, z) + s * 0.012, Y - 0.08, z + 0.02), (stuck(s, Y - 0.26, z) + s * 0.02, Y - 0.30 - 0.08 * (k % 3), z)], [0.034, 0.045, 0.006], 0.4, (s, 0, 0), 9) for k, (s, z) in enumerate(((1, -0.95), (1, -0.86), (1, 0.66), (-1, 0.72), (-1, 0.10), (-1, 1.12), (1, 1.18), (-1, -0.9)))]
    m.add(tilt(U(*weed)), ACC, "shell", 0.0140, 1100, lo=lo, hi=hi)
    m.bake(reach=0.6).save()


# ------------------------------------------------------------------ gear
G_WOOD, G_WOOD2, G_GLOW, G_CLOTH, G_CLOTH2, G_GLASS, G_X, G_LEATHER, G_BRASS, G_ACC, G_DARK, G_STEEL = range(12)
FWD = (-90, 0, 0)


def bow_harpoon():
    """A deck gun that throws a barbed spear on a line. Turns about its origin."""
    m = Model("bow_harpoon")
    m.add(U(lock([(0, -0.02, 0.36), (0, 0.10, 0.26), (0, 0.15, 0.10)], [0.030, 0.034, 0.040], n=10), box((0, 0.150, -0.10), (0.060, 0.045, 0.26), 0.018), k=0.02), G_WOOD, vox=0.0095, tris=620, tone=lambda p: 0.92 + 0.16 * sm(0.0, 0.2, p[:, 1]))
    tube = rev((0, 0.225, 0.14), [(0.030, 0), (0.062, 0), (0.060, 0.16), (0.052, 0.40), (0.062, 0.44), (0.062, 0.48), (0.034, 0.48), (0.030, 0.10)], 0.002, FWD)
    m.add(tube, G_STEEL, vox=0.0085, tris=900, tone=flat(0.72))
    m.add(U(*[tor((0, 0.225, z), r, 0.010, "z") for z, r in ((0.08, 0.063), (-0.08, 0.058), (-0.315, 0.062))]), G_BRASS, vox=0.0075, tris=700)
    m.add(U(cap((0, -0.16, 0), (0, 0.10, 0), 0.034, 0.030), lock([(0.085, 0.20, 0), (0.085, 0.10, 0), (0, 0.055, 0), (-0.085, 0.10, 0), (-0.085, 0.20, 0)], [0.018] * 5, n=16)), G_STEEL, vox=0.0085, tris=560, tone=flat(0.6))
    # The line, wound on a drum under the barrel.
    m.add(cyl((0, 0.060, -0.200), 0.080, 0.050, 0.01, "x"), G_CLOTH2, vox=0.0095, tris=560, tone=lambda p: 0.86 + 0.16 * np.sign(np.sin(p[:, 0] * 420)))
    m.add(U(cyl((0.060, 0.060, -0.200), 0.098, 0.009, 0.003, "x"), cyl((-0.060, 0.060, -0.200), 0.098, 0.009, 0.003, "x")), G_WOOD2, vox=0.0080, tris=420)
    m.add(U(cap((0.066, 0.060, -0.200), (0.110, 0.060, -0.200), 0.010), cap((0.110, 0.060, -0.200), (0.112, 0.120, -0.165), 0.0085), cap((0.112, 0.120, -0.165), (0.155, 0.122, -0.165), 0.012)), G_BRASS, vox=0.0065, tris=300)
    m.bake(reach=0.2).save()
    s = Model("harpoon_spear")
    s.add(cap((0, 0, 0.55), (0, 0, -0.42), 0.017, 0.015), G_WOOD, vox=0.0080, tris=260)
    s.add(ext((0, 0, -0.52), [(0, 0.16), (0.070, -0.060), (0.018, -0.022), (0.016, -0.12), (-0.016, -0.12), (-0.018, -0.022), (-0.070, -0.060)], 0.010, 0.005, "y").warp(lambda p: np.stack((p[:, 0], p[:, 1], -1.04 - p[:, 2]), 1)), G_STEEL, vox=0.0068, tris=420)
    s.add(U(tor((0, 0, 0.56), 0.026, 0.008, "x"), cyl((0, 0, -0.40), 0.022, 0.026, 0.004, "z")), G_BRASS, vox=0.0062, tris=300)
    s.bake(reach=0.12).save()


def starburst():
    """Zuzu's hand mortar: a fat painted tube with a dragon's grin."""
    m = Model("starburst")
    y = 0.108
    grip = lock([(0, -0.092, 0.075), (0, -0.036, 0.036), (0, 0.030, 0.004), (0, 0.052, -0.06)], [0.024, 0.022, 0.030, 0.026], 0.8, (1, 0, 0), 14)
    m.add(grip, G_WOOD, vox=0.0058, tris=560)
    m.add(both(U(ell((0, -0.100, 0.080), (0.028, 0.027, 0.028)), grip.grow(0.003), k=0.01), below(-0.076, (0, 0.3)), k=0.003), G_BRASS, vox=0.0055, tris=200)
    tube = rev((0, y, 0.050), [(0, 0), (0.044, 0), (0.060, 0.012), (0.062, 0.10), (0.058, 0.26), (0.066, 0.355), (0.080, 0.385), (0.080, 0.402), (0.060, 0.402), (0.047, 0.34), (0.044, 0.20), (0, 0.20)], 0.0018, FWD)
    m.add(tube, G_CLOTH, vox=0.0068, tris=1300)
    band_ = lambda z0, z1: both(cut(tube.grow(0.004), cyl((0, y, 0), 0.050, 0.6, axis="z")), F(lambda p: np.abs(p[:, 2] - (z0 + z1) / 2) - (z1 - z0) / 2), k=0.002)
    m.add(U(band_(-0.350, -0.325), band_(-0.040, -0.020), band_(0.022, 0.040)), G_BRASS, vox=0.0058, tris=900)
    st = [star((0.0635 * s, y, z), 0.030, 0.010, 5, 0.45, 0.0, (0, 90, 0)) for s in (-1, 1) for z in (-0.105, -0.200)]
    m.add(U(*st), G_CLOTH2, vox=0.0048, tris=760)
    m.add(cyl((0, y, -0.160), 0.046, 0.010, axis="z"), G_DARK, vox=0.0060, tris=80)
    m.add(ell((0, y, -0.300), (0.036, 0.036, 0.052)), G_ACC, vox=0.0062, tris=260)
    m.add(ell((0, y, -0.352), 0.013), G_GLOW, vox=0.0048, tris=80)
    m.add(U(guard_loop_(-0.070, 0.014, 0.042, 0.052), lock([(0, 0.044, -0.024), (0, 0.020, -0.020), (0, 0.008, -0.028)], [0.005, 0.0045, 0.004], n=6)), G_BRASS, vox=0.0046, tris=420)
    m.add(lock([(0, y + 0.050, 0.030), (0.004, y + 0.100, 0.052), (-0.010, y + 0.130, 0.040), (0.006, y + 0.150, 0.062)], [0.0065, 0.006, 0.0055, 0.005], n=14), G_CLOTH2, vox=0.0048, tris=260)
    m.add(ell((0.006, y + 0.156, 0.064), 0.010), G_GLOW, vox=0.0042, tris=80)
    m.bake(reach=0.14).save()


def guard_loop_(z0, z1, y, drop, r=0.0065):
    return lock([(0, y, z0), (0, y - drop * 0.8, z0 + 0.012), (0, y - drop, (z0 + z1) / 2), (0, y - drop * 0.8, z1 - 0.010), (0, y, z1)], [r] * 5, n=18)


def scroll_base(m, slot=G_WOOD):
    """What every figurehead grows from: a curl of timber bolted under the bowsprit."""
    f = lock([(0, 0.18, 0.42), (0, 0.02, 0.20), (0, -0.02, 0.0), (0, 0.10, -0.16)], [0.085, 0.105, 0.110, 0.090], n=16)
    m.add(f, slot, vox=0.0130, tris=520, tone=lambda p: 0.80 + 0.2 * sm(-0.1, 0.2, p[:, 1]))
    return f


def fig_narwhal():
    m = Model("fig_narwhal")
    scroll_base(m)
    b = U(lock([(0, 0.02, 0.22), (0, 0.10, -0.06), (0, 0.26, -0.30), (0, 0.32, -0.50)], [0.110, 0.180, 0.175, 0.110], n=18), ell((0, 0.36, -0.44), (0.115, 0.105, 0.130)), k=0.06)
    m.add(both(b, above(0.13, (0, -0.55)), k=0.004), G_CLOTH, vox=0.0120, tris=900, tone=tone(0.86, 1.10, 0.0, 0.45))
    m.add(both(b.grow(-0.002), below(0.14, (0, -0.55)), k=0.004), 15, vox=0.0120, tris=620)
    a, d = np.array((0, 0.40, -0.54)), _n((0, 0.42, -1.0))
    side, up = np.array((1.0, 0, 0)), np.cross((1.0, 0, 0), d)
    horn = cap(tuple(a), tuple(a + d * 0.70), 0.034, 0.004)
    tw = F(lambda p: horn(p) - 0.0065 * np.sin(np.arctan2((p - a) @ up, (p - a) @ side) * 2 - ((p - a) @ d) * 62) * np.clip(1 - ((p - a) @ d) / 0.8, 0, 1))
    m.add(tw, G_BRASS, vox=0.0078, tris=1100)
    m.add(ext((0.150, 0.06, -0.12), [(0.02, 0.05), (0.10, -0.12), (-0.02, -0.20), (-0.07, -0.02)], 0.014, 0.010, "x", (0, 0, 34)), G_CLOTH, vox=0.0098, tris=260, mirror=True)
    m.add(ell((0.128, 0.355, -0.430), (0.016, 0.022, 0.022)).sym(), G_DARK, vox=0.0062, tris=120)
    m.add(lock([(0, 0.262, -0.600), (0.060, 0.262, -0.560), (0.104, 0.285, -0.480)], [0.008, 0.008, 0.004], n=9).sym(), G_DARK, vox=0.0062, tris=200)
    m.bake(reach=0.25).save()


def fig_dragon():
    m = Model("fig_dragon")
    scroll_base(m)
    neck = lock([(0, 0.00, 0.20), (0, 0.10, -0.08), (0, 0.36, -0.20), (0, 0.60, -0.22), (0, 0.72, -0.34)], [0.105, 0.150, 0.118, 0.098, 0.095], n=22)
    m.add(neck.plus(lambda p: -0.007 * np.abs(np.sin(p[:, 1] * 34 + p[:, 2] * 10))), G_ACC, vox=0.0115, tris=1200, tone=tone(0.80, 1.08, 0.0, 0.7))
    m.add(both(neck.grow(0.010), F(lambda p: np.abs(p[:, 0]) - 0.055) & F(lambda p: p[:, 2] + 0.18 + 0.25 * (p[:, 1] - 0.4)), k=0.006).plus(lambda p: -0.005 * np.cos(p[:, 1] * 70)), G_BRASS, vox=0.0092, tris=620)
    head = U(ell((0, 0.76, -0.40), (0.115, 0.105, 0.150)), ell((0, 0.745, -0.60), (0.075, 0.060, 0.135)), ell((0.040, 0.790, -0.695), 0.030).sym(), k=0.05)
    m.add(head, G_ACC, vox=0.0098, tris=900)
    m.add(U(lock([(0, 0.665, -0.36), (0, 0.620, -0.50), (0, 0.630, -0.66)], [0.070, 0.050, 0.020], 0.7, (0, 1, 0), 12), k=0.02), G_ACC, vox=0.0092, tris=320, tone=flat(0.84))
    m.add(U(*[cap((s * (0.055 - 0.006 * k), 0.705, -0.56 - 0.045 * k), (s * (0.052 - 0.006 * k), 0.665, -0.565 - 0.045 * k), 0.012, 0.002) for s in (-1, 1) for k in range(4)]), 15, vox=0.0060, tris=460)
    m.add(ell((0.088, 0.800, -0.470), (0.020, 0.022, 0.026)).sym(), G_GLOW, vox=0.0062, tris=140)
    m.add(lock([(0.060, 0.835, -0.36), (0.110, 0.930, -0.24), (0.105, 1.050, -0.18), (0.060, 1.120, -0.22)], [0.032, 0.028, 0.018, 0.004], n=16), G_BRASS, vox=0.0080, tris=320, mirror=True)
    m.add(U(*[lock([(0, 0.86 - 0.13 * k - 0.02 * k * k * 0.3, -0.27 + 0.045 * k), (0, 0.90 - 0.13 * k, -0.17 + 0.05 * k), (0, 0.92 - 0.13 * k, -0.10 + 0.05 * k)], [0.034, 0.024, 0.003], 0.5, (1, 0, 0), 8) for k in range(5)]), G_BRASS, vox=0.0085, tris=760)
    m.bake(reach=0.25).save()


def fig_turtle():
    m = Model("fig_turtle")
    scroll_base(m)
    sh_ = ell((0, 0.16, -0.10), (0.270, 0.170, 0.310), (38, 0, 0))
    m.add(both(sh_, F(lambda p: -((p - np.array((0, 0.16, -0.10))) @ turn((0, 1, 0), (38, 0, 0)))), k=0.02).plus(lambda p: -0.012 * np.abs(np.sin(p[:, 0] * 15 + 1.57)) * np.abs(np.sin((p[:, 2] - p[:, 1]) * 11))), G_CLOTH, vox=0.0115, tris=1300, tone=lambda p: 0.80 + 0.30 * np.abs(np.sin(p[:, 0] * 15 + 1.57)) * np.abs(np.sin((p[:, 2] - p[:, 1]) * 11)))
    m.add(both(ell((0, 0.15, -0.09), (0.255, 0.105, 0.300), (38, 0, 0)), F(lambda p: (p - np.array((0, 0.15, -0.09))) @ turn((0, 1, 0), (38, 0, 0)) - 0.01), k=0.02), G_BRASS, vox=0.0115, tris=620)
    hd = U(cap((0, 0.26, -0.26), (0, 0.40, -0.42), 0.080, 0.075), ell((0, 0.44, -0.48), (0.105, 0.095, 0.120)), k=0.04)
    m.add(hd, G_BRASS, vox=0.0100, tris=700, tone=flat(0.92))
    m.add(ell((0.088, 0.462, -0.520), (0.014, 0.020, 0.020)).sym(), G_DARK, vox=0.0060, tris=120)
    m.add(lock([(0, 0.400, -0.590), (0.055, 0.402, -0.560), (0.092, 0.420, -0.490)], [0.007, 0.007, 0.004], n=9).sym(), G_DARK, vox=0.0058, tris=180)
    m.add(lock([(0.190, 0.18, -0.22), (0.340, 0.12, -0.36), (0.420, 0.00, -0.38), (0.440, -0.10, -0.32)], [0.075, 0.085, 0.060, 0.012], 0.30, (0.2, 0.7, -0.6), 14), G_BRASS, vox=0.0100, tris=420, mirror=True, tone=flat(0.96))
    m.bake(reach=0.25).save()


def fig_stag():
    m = Model("fig_stag")
    scroll_base(m)
    neck = U(lock([(0, 0.00, 0.20), (0, 0.08, -0.06), (0, 0.32, -0.20), (0, 0.52, -0.26)], [0.105, 0.160, 0.120, 0.092], n=18), ell((0, 0.14, -0.14), (0.130, 0.165, 0.120)), k=0.05)
    m.add(neck, G_WOOD, vox=0.0115, tris=900, tone=tone(0.84, 1.14, 0.0, 0.6))
    ruff = [lock([(x, 0.38 - 0.03 * abs(k - 3), -0.27 + abs(x) * 0.6), (x * 1.1, 0.24 - 0.03 * abs(k - 3), -0.27 + abs(x) * 0.6), (x * 0.9, 0.06, -0.255 + abs(x) * 0.6)], [0.036, 0.044, 0.004], 0.6, (x, 0, -1), 9) for k, x in enumerate(np.linspace(-0.13, 0.13, 7))]
    m.add(U(*ruff, k=0.006), 15, vox=0.0092, tris=760, tone=clumps(ruff, 0.08, 3, 0.98))
    head = U(ell((0, 0.60, -0.31), (0.092, 0.098, 0.120)), cap((0, 0.575, -0.38), (0, 0.515, -0.55), 0.062, 0.044), k=0.04)
    m.add(head, G_WOOD, vox=0.0095, tris=760, tone=flat(1.12))
    m.add(ell((0, 0.525, -0.595), (0.030, 0.022, 0.018)), G_DARK, vox=0.0062, tris=120)
    m.add(ell((0.078, 0.628, -0.375), (0.013, 0.020, 0.018)).sym(), G_DARK, vox=0.0058, tris=120)
    m.add(lock([(0.075, 0.640, -0.25), (0.160, 0.680, -0.21), (0.215, 0.665, -0.20)], [0.022, 0.034, 0.005], 0.5, (0, 0.5, -1), 9), G_WOOD, vox=0.0080, tris=220, mirror=True)
    ant = U(lock([(0.045, 0.685, -0.29), (0.150, 0.830, -0.20), (0.225, 0.980, -0.16), (0.190, 1.150, -0.22)], [0.026, 0.023, 0.018, 0.004], n=18), lock([(0.110, 0.770, -0.23), (0.130, 0.860, -0.33), (0.120, 0.930, -0.38)], [0.018, 0.013, 0.003], n=8), lock([(0.205, 0.930, -0.17), (0.320, 1.000, -0.17), (0.365, 1.100, -0.20)], [0.018, 0.014, 0.003], n=9), lock([(0.222, 1.020, -0.17), (0.260, 1.110, -0.10), (0.262, 1.190, -0.09)], [0.015, 0.011, 0.003], n=8), k=0.012)
    m.add(ant, G_BRASS, vox=0.0080, tris=900, mirror=True)
    m.add(ell((0, 0.690, -0.375), (0.022, 0.030, 0.014)), G_GLOW, vox=0.0062, tris=120)
    m.bake(reach=0.25).save()


def scallops(p, d, n, across, wide):
    """Rows of rounded feathers over a thing: 0 at the root of each, 1 at its edge."""
    s = p @ np.array(d) * n
    row = np.floor(s)
    x = p @ np.array(across) * wide + 0.5 * (row % 2)
    return np.clip((s - row) + 0.55 * (np.abs(x - np.round(x)) * 2) ** 2 - 0.10, 0, 1)


def fig_gull():
    """The one she was launched with. Whoever carved it had met a gull, and hadn't forgiven it."""
    m = Model("fig_gull")
    scroll_base(m)
    body = U(lock([(0, 0.02, 0.30), (0, 0.06, 0.02), (0, 0.17, -0.20), (0, 0.34, -0.33)], [0.080, 0.150, 0.158, 0.092], n=20), k=0.03)
    head = U(ell((0, 0.455, -0.400), (0.092, 0.090, 0.118)), ell((0, 0.440, -0.480), (0.058, 0.052, 0.060)), k=0.05)
    whole = U(body, head, k=0.075)
    chest = lambda p: scallops(p, (0, -0.80, 0.60), 15.0, (1.0, 0.0, 0.0), 13.0)
    low = lambda p: sm(0.40, 0.30, p[:, 1])
    m.add(whole.plus(lambda p: -0.0075 * chest(p) * low(p)), 15, vox=0.0092, tris=3600, tone=lambda p: 1.02 - 0.20 * (1 - chest(p)) * low(p) - 0.10 * sm(0.10, -0.12, p[:, 1]))
    # A proper beak: hooked, with a red spot on the bottom of it, and a line where it opens. It's not smiling.
    up = lock([(0, 0.452, -0.510), (0, 0.462, -0.585), (0, 0.448, -0.655), (0, 0.405, -0.690)], [0.040, 0.033, 0.024, 0.006], n=18)
    m.add(both(up, F(lambda p: 0.436 - p[:, 1] - 0.30 * (p[:, 2] + 0.66) * (p[:, 2] < -0.66)), k=0.004), G_BRASS, vox=0.0056, tris=760)
    dn = lock([(0, 0.424, -0.500), (0, 0.418, -0.580), (0, 0.420, -0.645)], [0.032, 0.025, 0.008], n=12)
    m.add(both(dn, F(lambda p: p[:, 1] - 0.430), k=0.003), G_BRASS, vox=0.0056, tris=360, tone=flat(0.90))
    m.add(ell((0, 0.404, -0.600), (0.020, 0.011, 0.018)), G_ACC, vox=0.0046, tris=90)
    # Eyes with rings round, under a brow.
    m.add(tor((0.081, 0.476, -0.452), 0.021, 0.0062, "x", (0, 24, 0)), G_ACC, vox=0.0042, tris=220, mirror=True)
    m.add(ell((0.081, 0.476, -0.452), (0.010, 0.019, 0.019), (0, 24, 0)), G_BRASS, vox=0.0042, tris=140, mirror=True)
    m.add(ell((0.089, 0.475, -0.456), (0.006, 0.0095, 0.0095), (0, 24, 0)), G_DARK, vox=0.0034, tris=90, mirror=True)
    m.add(lock([(0.066, 0.506, -0.496), (0.090, 0.505, -0.452), (0.086, 0.494, -0.400)], [0.006, 0.013, 0.004], 0.6, (0.3, 1, 0), 9), 15, vox=0.0050, tris=200, mirror=True, tone=flat(0.94))
    # Wings, laid back along the bow: three rows, each on top of the one behind.
    root, back = np.array((0.128, 0.235, -0.150)), np.array((0.20, 0.10, 1.0))
    back = back / np.linalg.norm(back)
    face = (1.0, 0.10, -0.20)
    down = np.array((0.04, -1.0, 0.10))

    def fan(n, start, long_, wide, out, spread, sag, slot, tone_, vox, tris):
        fs = []
        for i in range(n):
            t = i / (n - 1)
            a = root + down * (start[0] + (start[1] - start[0]) * t) + back * (start[2] * (1 - 0.5 * t)) + np.array((out, 0, 0))
            d = back + down * (spread[0] + (spread[1] - spread[0]) * t)
            d = d / np.linalg.norm(d)
            L = long_[0] + (long_[1] - long_[0]) * t
            b, c = a + d * L * 0.55 + np.array((0.018, -sag * 0.4, 0)), a + d * L + np.array((0.004, -sag, 0))
            fs.append(lock([tuple(a), tuple(b), tuple(c)], [wide * 0.72, wide, wide * 0.30], 0.26, face, 9))
        m.add(U(*fs), slot, vox=vox, tris=tris, tone=tone_(fs), mirror=True)
    fan(6, (-0.075, 0.085, 0.10), (0.660, 0.400), 0.044, 0.004, (-0.12, 0.16), 0.012, G_DARK, lambda fs: clumps(fs, 0.16, 5, 1.25), 0.0080, 1500)
    fan(7, (-0.085, 0.105, 0.05), (0.470, 0.300), 0.043, 0.024, (-0.10, 0.18), 0.010, G_STEEL, lambda fs: clumps(fs, 0.10, 8, 0.94), 0.0080, 1500)
    fan(6, (-0.080, 0.100, 0.00), (0.290, 0.210), 0.046, 0.042, (-0.08, 0.16), 0.006, G_STEEL, lambda fs: clumps(fs, 0.10, 11, 1.10), 0.0080, 1100)
    fan(5, (-0.070, 0.085, -0.05), (0.160, 0.130), 0.050, 0.052, (-0.05, 0.14), 0.0, 15, lambda fs: clumps(fs, 0.07, 4, 0.98), 0.0080, 800)
    # A tail, for what shows of it.
    m.add(U(*[lock([(x * 0.5, 0.10, 0.26), (x, 0.115, 0.42), (x * 1.5, 0.10, 0.54)], [0.030, 0.034, 0.012], 0.3, (0, 1, 0.1), 8) for x in (-0.07, -0.025, 0.025, 0.07)]), 15, vox=0.0085, tris=420, tone=flat(0.92))
    m.bake(reach=0.25).save()


# ------------------------------------------------------------------ market
B_WOOD, B_DARK, B_CAN, B_CAN2, B_ROPE, B_LAMP, B_SIL, B_RED, B_BRASS, B_PAINT, B_INK, B_IRON, B_PALE, B_FRUIT, B_WEED = range(15)


def boards(f, axis=1, n=26.0, depth=0.008):
    return f.plus(lambda p: depth * (np.abs(np.sin(p[:, axis] * n)) < 0.13))


def hull_house():
    """A cottage with somebody's old boat for a roof. Three units wide."""
    m = Model("hull_house")
    W, D, H = 1.15, 0.92, 1.25
    walls = boards(box((0, H / 2, 0), (W, H / 2 + 0.02, D), 0.02), 1, 24.0, 0.010)
    door = both(box((-0.38, 0.46, -D), (0.26, 0.50, 0.12), 0.0) | cyl((-0.38, 0.94, -D), 0.26, 0.12, axis="z"), F(lambda p: p[:, 2] - 0.5))
    m.add(cut(walls, door), B_WOOD, vox=0.0230, tris=1700, tone=lambda p: 0.92 + 0.10 * np.sin(np.floor(p[:, 1] * 24 / math.pi) * 2.3))
    m.add(both(door.grow(-0.02), F(lambda p: np.abs(p[:, 2] + D - 0.05) - 0.03)).plus(lambda p: 0.007 * (np.abs(np.sin(p[:, 0] * 26)) < 0.13)), B_PAINT, vox=0.0150, tris=500)
    fr = cut(both(door.grow(0.055), F(lambda p: np.abs(p[:, 2] + D + 0.01) - 0.045)), door)
    m.add(fr, B_DARK, vox=0.0165, tris=620)
    m.add(ell((-0.22, 0.50, -D + 0.005), 0.030), B_BRASS, vox=0.0120, tris=90)
    ports = [((0.50, 0.76, -D - 0.005), "z"), ((W + 0.005, 0.76, -0.30), "x"), ((W + 0.005, 0.76, 0.40), "x"), ((-W - 0.005, 0.76, 0.0), "x"), ((0.40, 0.76, D + 0.005), "z")]
    m.add(U(*[tor(c, 0.200, 0.045, a) for c, a in ports]), B_BRASS, vox=0.0165, tris=1500)
    m.add(U(*[cyl(c, 0.185, 0.020, axis=a) for c, a in ports]), B_LAMP, vox=0.0170, tris=460)
    m.add(U(*[(box(c, (0.19, 0.012, 0.030)) | box(c, (0.012, 0.19, 0.030))) if a == "z" else (box(c, (0.030, 0.012, 0.19)) | box(c, (0.030, 0.19, 0.012))) for c, a in ports]), B_DARK, vox=0.0130, tris=520)
    m.add(U(*[box((sx * W, H / 2, sz * D), (0.070, H / 2 + 0.03, 0.070), 0.015) for sx in (-1, 1) for sz in (-1, 1)]), B_DARK, vox=0.0190, tris=620)
    # The upturned hull.
    L, B = 1.62, 1.22
    def roof_f(g):
        def fn(p):
            x = np.clip(np.abs(p[:, 0]) / L, 0, 1)
            w = B * np.sqrt(np.maximum(1 - x ** 2.4, 0.0))
            h = 0.98 * (1 - 0.42 * x ** 2) + g
            y = p[:, 1] - (H - 0.06 + 0.16 * x ** 2)
            k = np.clip(y / h, 0, 1)
            half = (w + g) * (1 - k ** 1.9) ** 0.72
            d = (np.abs(p[:, 2]) - half) * 0.66
            return np.maximum(np.maximum(d, -y * 0.9), np.maximum((np.abs(p[:, 0]) - L - g), y - h) * 0.7)
        return F(fn)
    roof = cut(boards(roof_f(0.0), 1, 19.0, 0.012), roof_f(-0.075).move((0, -0.07, 0)))
    m.add(roof, B_PAINT, vox=0.0270, tris=2600, lo=(-1.72, 1.0, -1.35), hi=(1.72, 2.4, 1.35), tone=lambda p: 0.80 + 0.26 * sm(1.2, 2.1, p[:, 1]))
    keel = lock([(-1.66, 1.70, 0), (-1.20, 2.00, 0), (0, 2.190, 0), (1.20, 2.00, 0), (1.66, 1.70, 0)], [0.050] * 5, n=26)
    m.add(keel, B_DARK, vox=0.0190, tris=520)
    m.add(cut(both(roof_f(0.035), band(H + 0.02, H + 0.12, (0, 0))), roof_f(-0.05)), B_PALE, vox=0.0220, tris=1100, lo=(-1.72, 1.0, -1.35), hi=(1.72, 1.7, 1.35))
    m.add(U(cap((0.62, 1.75, 0.30), (0.62, 2.42, 0.30), 0.085), cap((0.62, 2.42, 0.30), (0.62, 2.44, 0.12), 0.085), k=0.02), B_IRON, vox=0.0180, tris=420)
    m.add(box((-0.38, 0.03, -D - 0.20), (0.36, 0.05, 0.20), 0.015), B_DARK, vox=0.0170, tris=160)
    m.bake(reach=0.7, ground=0.0).save()


def _stall(name, wares):
    m = Model(name)
    m.add(boards(box((0, 0.42, 0), (1.10, 0.40, 0.42), 0.015), 0, 17.0, 0.010), B_WOOD, vox=0.0200, tris=900)
    m.add(box((0, 0.85, -0.03), (1.20, 0.035, 0.52), 0.012), B_PALE, vox=0.0180, tris=260)
    m.add(U(*[cap((x, 0, z), (x, h, z), 0.042, 0.036) for x in (-1.10, 1.10) for z, h in ((-0.48, 1.86), (0.52, 2.26))]), B_DARK, vox=0.0165, tris=620)
    sag = lambda p: 0.045 * np.cos(p[:, 0] * math.pi / 0.60)
    def awn(p):
        y = 2.05 + 0.40 * (p[:, 2] - 0.02) + sag(p) - p[:, 1]
        d = np.abs(y) * 0.90 - 0.020
        flap = np.maximum(np.abs(p[:, 2] + 0.78) - 0.018, np.abs(p[:, 1] - 1.640 - 0.05 * np.abs(np.sin(p[:, 0] * math.pi / 0.30))) - 0.13)
        return np.minimum(np.maximum(d, np.abs(p[:, 2] + 0.05) - 0.74), np.maximum(flap, -9.0)) if True else d
    cloth = both(F(awn), F(lambda p: np.abs(p[:, 0]) - 1.32))
    stripe = lambda s: F(lambda p: s * np.sin(p[:, 0] * math.pi / 0.30) * 0.1)
    m.add(both(cloth, stripe(1)), B_CAN, vox=0.0170, tris=1500, lo=(-1.4, 1.4, -0.9), hi=(1.4, 2.6, 0.8))
    m.add(both(cloth, stripe(-1)), B_CAN2, vox=0.0170, tris=1500, lo=(-1.4, 1.4, -0.9), hi=(1.4, 2.6, 0.8))
    wares(m)
    m.bake(reach=0.6, ground=0.0).save()


def _lying_fish(x, z, s, yaw):
    b = U(ell((0, 0, 0), (0.075 * s, 0.045 * s, 0.200 * s)), cap((0, 0, 0.15 * s), (0, 0, 0.24 * s), 0.024 * s, 0.014 * s), ext((0, 0, 0.29 * s), [(0, -0.06 * s), (0.085 * s, 0.065 * s), (0, 0.030 * s), (-0.085 * s, 0.065 * s)], 0.009 * s, 0.004, "y"), k=0.015 * s)
    return b.rot((0, yaw, 0)).move((x, 0.94, z))


def stall_fish():
    def wares(m):
        tray = cut(box((0, 0.915, -0.05), (0.98, 0.045, 0.40), 0.01), box((0, 0.945, -0.05), (0.94, 0.045, 0.36)))
        m.add(tray, B_DARK, vox=0.0160, tris=420)
        m.add(both(box((0, 0.905, -0.05), (0.93, 0.030, 0.35)), F(lambda p: p[:, 1] - 0.918 - 0.012 * np.sin(p[:, 0] * 41) * np.sin(p[:, 2] * 37))), 15, vox=0.0170, tris=900)
        m.add(U(*[_lying_fish(-0.78 + 0.21 * k, -0.05 + 0.03 * (-1) ** k, 0.98, 14 * math.sin(k * 2)) for k in range(5)]), B_SIL, vox=0.0115, tris=2000)
        m.add(U(*[_lying_fish(0.34 + 0.20 * k, -0.04, 0.92, -10 + 12 * k) for k in range(3)]), B_RED, vox=0.0115, tris=1300)
        m.add(U(*[lock([(x, 1.90, -0.44), (x, 1.80, -0.44)], [0.012, 0.010], n=4) for x in (-0.75, 0.0, 0.75)]), B_ROPE, vox=0.0110, tris=160)
    _stall("stall_fish", wares)


def stall_goods():
    def wares(m):
        g = np.random.default_rng(2)
        for k, x in enumerate((-0.72, 0.0, 0.72)):
            bk = cut(rev((x, 0.88, -0.06), [(0, 0), (0.22, 0), (0.29, 0.20), (0.27, 0.22), (0, 0.22)], 0.01), rev((x, 0.92, -0.06), [(0, 0), (0.19, 0), (0.26, 0.24), (0, 0.24)], 0.0)).plus(lambda p: 0.006 * np.sin(p[:, 1] * 90) * np.sin(np.arctan2(p[:, 0] - x, p[:, 2] + 0.06) * 18))
            m.add(bk, B_ROPE, vox=0.0145, tris=700)
            balls = [ell((x + 0.15 * math.cos(a) * (i > 0), 1.09 + 0.065 * (i == 0) + 0.01 * g.random(), -0.06 + 0.15 * math.sin(a) * (i > 0)), 0.082) for i, a in enumerate(np.linspace(0, math.tau * 6 / 7, 7))]
            m.add(U(*balls), (B_FRUIT, B_WEED, B_RED)[k], vox=0.0140, tris=760)
        m.add(U(*[rev((x, 0.88, 0.32), [(0, 0), (0.075, 0), (0.085, 0.10), (0.050, 0.20), (0.030, 0.23), (0.036, 0.26), (0, 0.26)], 0.004) for x in (-0.95, -0.40, 0.36, 0.95)]), B_PAINT, vox=0.0120, tris=900)
    _stall("stall_goods", wares)


def scale_crane():
    """For weighing things bigger than you. Hook hangs at x = 1.05."""
    m = Model("scale_crane")
    m.add(U(cap((-0.45, 0, -0.55), (0, 2.55, 0), 0.075, 0.062), cap((-0.45, 0, 0.55), (0, 2.55, 0), 0.075, 0.062), cap((-0.30, 0.85, -0.37), (-0.30, 0.85, 0.37), 0.045), cap((-0.55, 1.75, 0), (1.15, 2.72, 0), 0.075, 0.058), cap((-0.02, 2.40, 0), (0.62, 2.40, 0), 0.040)), B_WOOD, vox=0.0210, tris=1900, tone=lambda p: 0.94 + 0.08 * np.sin(p[:, 1] * 33 + p[:, 0] * 11))
    m.add(U(tor((0, 2.52, 0), 0.085, 0.030, "x"), box((-0.55, 1.62, 0), (0.17, 0.20, 0.17), 0.03), tor((1.08, 2.66, 0), 0.080, 0.028, "z")), B_IRON, vox=0.0170, tris=900)
    m.add(lock([(1.05, 2.60, 0), (1.05, 2.18, 0)], [0.017, 0.017], n=4), B_ROPE, vox=0.0140, tris=160)
    m.add(cyl((1.05, 2.00, 0), 0.200, 0.050, 0.015, "z"), B_BRASS, vox=0.0150, tris=560)
    m.add(cyl((1.05, 2.00, -0.050), 0.165, 0.010, axis="z") | cyl((1.05, 2.00, 0.050), 0.165, 0.010, axis="z"), 15, vox=0.0130, tris=260)
    m.add(U(*[box((1.05, 2.05, z), (0.012, 0.075, 0.008), 0.003, (0, 0, 24)) for z in (-0.063, 0.063)], *[ell((1.05 + math.sin(a) * 0.135, 2.00 + math.cos(a) * 0.135, z), (0.012, 0.012, 0.006)) for z in (-0.061, 0.061) for a in np.linspace(-2.2, 2.2, 7)]), B_INK, vox=0.0085, tris=700)
    m.add(lock([(1.05, 1.80, 0), (1.05, 1.62, 0), (1.12, 1.52, 0), (1.05, 1.43, 0), (0.96, 1.50, 0)], [0.022, 0.024, 0.026, 0.022, 0.006], n=20), B_IRON, vox=0.0130, tris=420)
    m.bake(reach=0.5, ground=0.0).save()


def fallen_star():
    m = Model("fallen_star")
    s = star((0, 0, 0), 0.42, 0.10, 5, 0.52)
    m.add(both(s.grow(0.03), F(lambda p: np.abs(p[:, 2]) - 0.17 + 0.32 * np.hypot(p[:, 0], p[:, 1])), k=0.02), 9, vox=0.0160, tris=900, tone=lambda p: 1.25 - 0.5 * np.hypot(p[:, 0], p[:, 1]))
    m.add(ell((0.085, 0.02, -0.125), (0.024, 0.045, 0.020)).sym(), 10, vox=0.0090, tris=160)
    m.save()


def mermaid_sign():
    """The tavern's: a swordfish skewering a tankard."""
    m = Model("tavern_sign")
    m.add(box((0, 0, 0), (0.56, 0.36, 0.035), 0.02).plus(lambda p: 0.006 * (np.abs(np.sin(p[:, 1] * 20)) < 0.13)), B_DARK, vox=0.0135, tris=460)
    m.add(cut(box((0, 0, 0), (0.60, 0.40, 0.045), 0.02), box((0, 0, 0), (0.53, 0.33, 0.1), 0.02)), B_BRASS, vox=0.0130, tris=620)
    def art(z, s):
        mug = U(cyl((0.24, -0.02, z), 0.125, 0.150, 0.01), tor((0.385, -0.02, z), 0.070, 0.022, "z"))
        fish = U(ell((-0.20, 0.0, z), (0.200, 0.080, 0.050)), ext((-0.43, 0.0, z), [(0.05, 0), (-0.06, 0.12), (-0.02, 0), (-0.06, -0.12)], 0.016, 0.006), ext((-0.20, 0.10, z), [(-0.10, -0.04), (0.08, -0.04), (-0.06, 0.09)], 0.014, 0.006), cap((-0.02, 0.0, z), (0.46, 0.0, z), 0.020, 0.006), k=0.02)
        return mug, fish
    parts = [art(z, 1) for z in (-0.045, 0.045)]
    thin_ = F(lambda p: np.abs(p[:, 2]) - 0.085)
    m.add(both(U(*[q[0] for q in parts]), thin_), B_CAN2, vox=0.0115, tris=1000)
    m.add(both(U(*[q[1] for q in parts]), thin_), B_SIL, vox=0.0105, tris=1300)
    m.add(both(U(*[ell((0.24 + dx, 0.150, z), 0.055) for z in (-0.045, 0.045) for dx in (-0.08, 0, 0.08)], k=0.01), thin_), 15, vox=0.0110, tris=460)
    m.add(U(*[tor((x, 0.45, 0), 0.050, 0.014, "z") for x in (-0.38, 0.38)]), B_IRON, vox=0.0100, tris=320)
    m.bake(reach=0.25).save()


tavern_sign = mermaid_sign
CAST = (grett, fitch, zuzu, otter, gildfin, marlin, moonfish, hermit, bow_harpoon, starburst, fig_narwhal, fig_dragon, fig_turtle, fig_stag, fig_gull, hull_house, stall_fish, stall_goods, scale_crane, fallen_star, tavern_sign)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("DRIFT DONE")
