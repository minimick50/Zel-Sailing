# The people of the isles (see sdfkit.py and make_people.py).
#   blender -b --python make_townsfolk.py -- --only brine,pell
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from sdfkit import _n


def scalp(cy, w=1.0):
    """The ellipsoid hair is laid over."""
    return (0, cy + 0.06, 0.025), (0.272 * w, 0.262, 0.275)


# ------------------------------------------------------------------ Captain Brine
def brine():
    """A stout old salt: greatcoat, gold shoulders, a great white beard and a peg leg."""
    m = Model("brine", body_joints(sh=(0.335, 1.205), elbow=1.0, hand=0.745, wrist_x=0.405, hip=(0.15, 0.66), knee=0.38, neck=1.36, chest=0.95, hips=0.74,
                                   extra={"tail": ("hips", (0, 0.80, 0.18)), "beard": ("head", (0, 1.56, -0.20))}))
    fold = lambda a, y: 0.018 * sm(0.80, 0.42, y) * np.cos(a * 8 + 0.3)
    rows = [(0.36, 0.405, 0.365, 0.014), (0.55, 0.398, 0.362, 0.0), (0.72, 0.386, 0.362, -0.016), (0.88, 0.374, 0.354, -0.026), (1.02, 0.354, 0.318, -0.018),
            (1.15, 0.332, 0.262, 0.0), (1.25, 0.282, 0.205, 0.010), (1.32, 0.192, 0.150, 0.014), (1.365, 0.115, 0.108, 0.016)]
    solid = loft(rows, 0.02, 2.2, fold)
    gap = lambda y: np.where(y > 1.0, -0.05 + 0.17 * sm(1.04, 1.34, y), -0.03 + 0.15 * sm(0.66, 0.36, y))
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    vent = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.035 * sm(0.68, 0.4, p[:, 1]), np.maximum(-p[:, 2], p[:, 1] - 0.66)))
    skirt = coat_skin(leg=0.35, tail=0.6, top=0.74, low=0.42, up=(0.74, 0.90))
    m.add(cut(cut(solid.shell(0.032), opening, 0.010), vent, 0.008), COAT, skirt, 0.0140, 2300, tone=lambda p: 0.84 + 0.2 * sm(0.36, 1.2, p[:, 1]))
    m.add(both(cut(cut(solid.grow(0.007).shell(0.044), opening, 0.006), vent, 0.006), band(0.385, 0.420), k=0.003), TRIM, skirt, 0.0115, 720)
    m.add(both(cut(cut(solid.grow(-0.024).shell(0.020), opening, 0.006), vent, 0.006), below(0.70)), ACCENT, skirt, 0.0140, 420, tone=lambda p: 0.7 + 0 * p[:, 0])
    # The front laps over: a raised panel with two rows of buttons.
    lap_ = both(both(solid.grow(0.011), outline([(-0.165, 1.06), (0.165, 1.06), (0.185, 0.88), (0.176, 0.70), (0.145, 0.60), (-0.145, 0.60), (-0.176, 0.70), (-0.185, 0.88)]), k=0.008), front(-0.02))
    m.add(cut(lap_, solid.grow(-0.015)), COAT, skirt, 0.0115, 620, tone=lambda p: 1.04 + 0 * p[:, 0], crease=30)
    buttons(m, solid.grow(0.011), [(s_ * x, y) for s_ in (-1, 1) for (x, y) in ((0.125, 1.00), (0.137, 0.87), (0.130, 0.74))], 0.026)
    lap = both(both(solid.grow(0.017), outline([(0.006, 1.03), (0.070, 1.33), (0.150, 1.365), (0.245, 1.255), (0.180, 1.215), (0.205, 1.150), (0.105, 1.04)]).sym(), k=0.004), front(-0.02))
    m.add(cut(lap, solid.grow(-0.02)), TRIM, "chest", 0.0095, 900, crease=30)
    for x in (1, -1):
        flap = both(both(solid.grow(0.017), outline([(x * 0.215, 0.655), (x * 0.345, 0.68), (x * 0.335, 0.745), (x * 0.210, 0.725)]), k=0.005), front(0.02))
        m.add(cut(flap, solid.grow(-0.02)), TRIM, "hips", 0.0105, 260, crease=30)
    shirt = loft([(0.98, 0.29, 0.24, 0.0), (1.15, 0.290, 0.225), (1.25, 0.24, 0.17, 0.008), (1.31, 0.16, 0.122, 0.012), (1.37, 0.115, 0.108, 0.014)], 0.02, 2.2)
    m.add(shirt, SHIRT, "chest", 0.015, 420)
    # Stand-up collar.
    col = loft([(1.27, 0.200, 0.158, 0.014), (1.34, 0.180, 0.158, 0.020), (1.40, 0.200, 0.180, 0.030), (1.465, 0.238, 0.215, 0.042)], 0.004, 2.0)
    mouth = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.10 - 0.55 * np.maximum(p[:, 1] - 1.33, 0), p[:, 2] - 0.02))
    m.add(cut(col.shell(0.028), mouth, 0.012), COAT, "chest", 0.0115, 560)
    m.add(both(cut(col.grow(0.005).shell(0.038), mouth.grow(-0.004), 0.008), above(1.445)), TRIM, "chest", 0.0095, 520)
    # Gold shoulders with a fringe.
    sh = lambda p: {"chest": 0.45 + 0 * p[:, 0], "arm_r": 0.55 + 0 * p[:, 0]}
    m.add(ell((0.330, 1.300, 0.0), (0.126, 0.042, 0.112), (0, 0, -14)), BRASS, sh, 0.0095, 320, mirror=True)
    m.add(tor((0.352, 1.272, 0.0), 0.082, 0.017, "y", (0, 0, -16)), BRASS, sh, 0.0085, 420, mirror=True, tone=lambda p: 1.1 + 0 * p[:, 0])
    fr = rev((0.362, 1.262, 0.0), [(0.070, -0.075), (0.106, -0.080), (0.100, 0.006), (0.072, 0.006)], 0.004, (0, 0, -16))
    m.add(ripple(fr, (0.362, 0, 0), 26, 0.0045), BRASS, sh, 0.0070, 1300, mirror=True, tone=lambda p: 0.86 + 0 * p[:, 0])
    # One good leg and one of oak.
    m.add(ell((0, 0.72, 0.0), (0.27, 0.16, 0.22)), PANTS, "hips", 0.018, 260)
    legs(m, 0.15, 0.38, 0.70, 0.150, 0.118, end=0.33, mirror=False)
    boots(m, 0.15, 0.38, 1.06, top=0.40, mirror=False)
    m.add(cap((-0.135, 0.68, 0.005), (-0.150, 0.47, 0), 0.146, 0.112), PANTS, bend("leg_l", "shin_l", 0.38, 0.06), 0.015, 260)
    X = (-0.150, 0, 0)
    m.add(rev(X, [(0, 0.345), (0.080, 0.350), (0.112, 0.470), (0.102, 0.490), (0, 0.480)], 0.006), LEATHER, "shin_l", 0.0105, 320)
    m.add(rev(X, [(0, 0.0), (0.034, 0.0), (0.038, 0.05), (0.050, 0.20), (0.046, 0.215), (0.056, 0.235), (0.060, 0.30), (0.070, 0.36), (0, 0.36)], 0.004), EXTRA, "shin_l", 0.0095, 420, tone=lambda p: 1 + 0.10 * np.sin(p[:, 0] * 160 + 3 * np.sin(p[:, 1] * 22)))
    m.add(rev(X, [(0, 0.0), (0.041, 0.0), (0.045, 0.048), (0.040, 0.054), (0, 0.054)], 0.003) | rev(X, [(0.04, 0.345), (0.086, 0.345), (0.090, 0.372), (0.04, 0.372)], 0.003), BRASS, "shin_l", 0.0085, 420)
    # Sleeves with deep striped cuffs.
    ax = 0.405
    arms(m, (0.335, 1.205), (0.383, 1.0), (ax, 0.88), (0.108, 0.092, 0.094))
    cuff = rev((ax, 0, 0), [(0.074, 0.845), (0.112, 0.838), (0.128, 0.955), (0.116, 0.964), (0.090, 0.945)], 0.005)
    m.add(cuff, COAT, "fore_r", 0.0105, 380, mirror=True, group="arm", tone=lambda p: 1.15 + 0 * p[:, 0])
    m.add(both(cuff.grow(0.006), band(0.862, 0.880)) | both(cuff.grow(0.006), band(0.905, 0.923)) | both(cuff.grow(0.006), band(0.945, 0.99)), BRASS, "fore_r", 0.0085, 900, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.030, 0.828), (0.066, 0.824), (0.070, 0.89), (0.040, 0.89)], 0.006), SHIRT, "fore_r", 0.0095, 160, mirror=True, group="arm")
    hands(m, (ax, 0.752), right="loose", left="loose", s=1.10)
    # Head: ruddy, big nosed, white bearded.
    cy = 1.655
    add_head(m, head_shape(cy, w=1.05, jaw=1.10, cheek=1.18, nose=1.50, nose_w=1.12, neck=(1.29, 0.105)), cy, lo=1.27)
    beard = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.85 * sm(1.60, 1.42, p[:, 1]))
    curls = [ell((0, 1.475, -0.175), (0.215, 0.150, 0.118)), ell((0, 1.375, -0.215), (0.170, 0.140, 0.095))]
    locks_ = []
    for k, x in enumerate((-0.205, -0.150, -0.092, -0.032, 0.032, 0.092, 0.150, 0.205)):
        e = abs(x)
        tip = 1.150 + e * 1.05
        locks_.append(lock([(x * 0.98, 1.545, -0.235 + e * 0.40), (x * 1.18, 1.440, -0.300 + e * 0.50), (x * 1.08, 1.320, -0.325 + e * 0.42), (x * 0.70 + (0.018 if k % 2 else -0.014), tip, -0.312 + e * 0.35)],
                           [0.044, 0.064, 0.050, 0.004], 0.62, (x * 2.2, 0.05, -1), 14))
    for s_ in (-1, 1):
        locks_.append(lock([(s_ * 0.262, 1.695, -0.050), (s_ * 0.268, 1.590, -0.085), (s_ * 0.250, 1.480, -0.125), (s_ * 0.225, 1.375, -0.155)], [0.030, 0.062, 0.062, 0.006], 0.6, (s_, 0, -0.7), 12))
    every = curls + locks_
    m.add(U(U(*curls, k=0.05), U(*locks_, k=0.005), k=0.010), HAIR, beard, 0.0110, 2300, tone=clumps(every, 0.06, 5, 0.92, lambda p: 0.10 * sm(1.20, 1.50, p[:, 1])), crease=50)
    tash = [lock([(s_ * 0.008, 1.592, -0.318), (s_ * 0.070, 1.588, -0.338), (s_ * 0.145, 1.550, -0.312), (s_ * 0.208, 1.575, -0.258), (s_ * 0.236, 1.615, -0.225)], [0.024, 0.042, 0.036, 0.020, 0.004], 0.8, (0, 0.2, -1), 14) for s_ in (-1, 1)]
    m.add(U(*tash, k=0.004), HAIR, "head", 0.0090, 900, tone=lambda p: 1.06 + 0 * p[:, 0])
    m.add(U(*[lock([(s_ * 0.045, cy + 0.090, -0.268), (s_ * 0.105, cy + 0.118, -0.272), (s_ * 0.180, cy + 0.090, -0.225)], [0.020, 0.030, 0.007], 0.8, (0, 0, -1), 10) for s_ in (-1, 1)]), HAIR, "head", 0.0080, 420)
    C, R = scalp(cy, 1.05)
    nape = [strand(C, R, ((a, 14, 0.98), (a, -8, 1.10), (a + 2, -32, 1.17), (a, -50 + 6 * (k % 2), 1.30)), [0.04, 0.070, 0.050, 0.004]) for k, a in enumerate((100, 123, 146, 169, 192, 215, 238, 260))]
    m.add(U(*nape, k=0.006), HAIR, "head", 0.0115, 900, tone=clumps(nape, 0.06, 4, 0.9), crease=50)
    # Peaked cap with a brass gull.
    y = 1.830
    seat = lambda f: f.rot((8, 0, 0), (0, y, 0.02))
    m.add(seat(rev((0, y, 0.02), [(0, 0.195), (0.17, 0.196), (0.335, 0.176), (0.400, 0.132), (0.392, 0.096), (0.312, 0.052), (0.300, 0.040), (0, 0.040)], 0.014, (8, 0, -5), (1, 1.04))), TOP, "head", 0.0115, 1300, crease=60)
    m.add(seat(rev((0, y, 0.02), [(0.24, -0.040), (0.328, -0.040), (0.318, 0.068), (0.24, 0.068)], 0.005, None, (1, 1.04))), COAT, "head", 0.0095, 820, tone=lambda p: 0.72 + 0 * p[:, 0])
    m.add(seat(tor((0, y + 0.058, 0.02), 0.325, 0.0095, "y", None, (1, 1.04)) | tor((0, y - 0.030, 0.02), 0.332, 0.0095, "y", None, (1, 1.04))), BRASS, "head", 0.0080, 900)
    m.add(seat(both(rev((0, y - 0.026, -0.03), [(0.22, 0.004), (0.415, -0.046), (0.424, -0.040), (0.414, -0.030), (0.22, 0.020)], 0.003, None, (0.92, 1.0)), front(-0.150), k=0.01)), DARK, "head", 0.0095, 520)
    z = -0.334
    gull = U(ell((0, y + 0.018, z), (0.012, 0.020, 0.010)), lock([(0, y + 0.022, z), (0.030, y + 0.046, z), (0.062, y + 0.028, z + 0.012)], [0.009, 0.011, 0.002], 0.6, (0, 0, -1), 10).sym(), k=0.006)
    m.add(seat(gull | tor((0, y + 0.016, z + 0.006), 0.045, 0.0055, "z")), BRASS, "head", 0.0048, 640)
    # Pipe.
    m.add(U(lock([(0.062, 1.548, -0.300), (0.110, 1.518, -0.372), (0.138, 1.512, -0.418)], [0.0095, 0.0105, 0.016], n=10), cap((0.138, 1.508, -0.420), (0.142, 1.565, -0.424), 0.030, 0.034), k=0.012) - cyl((0.142, 1.592, -0.424), 0.022, 0.03), EXTRA, "head", 0.0070, 460, tone=lambda p: 0.72 + 0 * p[:, 0])
    m.add(tor((0.142, 1.594, -0.424), 0.029, 0.0055, "y"), BRASS, "head", 0.0055, 160)
    # A spyglass at the hip.
    d = (14, 0, 8)
    at = (0.382, 0.70, 0.04)
    m.add(cyl(at, 0.036, 0.115, 0.006, "y", d), LEATHER, "hips", 0.0095, 260)
    m.add(cyl(np.array(at) + turn((0, 0.118, 0), d), 0.041, 0.017, 0.005, "y", d) | cyl(np.array(at) + turn((0, -0.112, 0), d), 0.041, 0.020, 0.005, "y", d) | cyl(np.array(at) + turn((0, 0.150, 0), d), 0.026, 0.030, 0.004, "y", d), BRASS, "hips", 0.0080, 420)
    m.bake().save()


# ------------------------------------------------------------------ Pell the Trader
def pell():
    """The shopkeeper: apron full of pockets, headscarf, a long ginger braid."""
    m = Model("pell", body_joints(sh=(0.246, 1.205), elbow=1.015, hand=0.765, wrist_x=0.285, neck=1.385,
                                  extra={"tail": ("hips", (0, 0.86, 0.10)), "braid": ("head", (0.13, 1.56, 0.20)), "knot": ("head", (0, 1.68, 0.30))}))
    fold = lambda a, y: 0.016 * sm(0.88, 0.58, y) * np.cos(a * 8)
    rows = [(0.55, 0.318, 0.285, 0.022), (0.70, 0.278, 0.240, 0.014), (0.82, 0.232, 0.190, 0.006), (0.90, 0.212, 0.168, 0.0), (1.02, 0.222, 0.170), (1.13, 0.238, 0.176), (1.215, 0.240, 0.160, 0.004), (1.285, 0.180, 0.128, 0.010), (1.335, 0.108, 0.094, 0.012)]
    solid = loft(rows, 0.02, 2.2, fold)
    skirt = coat_skin(leg=0.45, tail=0.45, top=0.86, low=0.58, up=(0.82, 0.94))
    m.add(solid, COAT, skirt, 0.0130, 1500, tone=lambda p: 0.86 + 0.17 * sm(0.55, 1.15, p[:, 1]))
    m.add(both(solid.grow(0.007).shell(0.03), band(0.560, 0.592)), TRIM, skirt, 0.0110, 620)
    # Blouse collar and a neck scarf pin.
    col = loft([(1.262, 0.200, 0.152, 0.008), (1.305, 0.172, 0.138, 0.010), (1.345, 0.118, 0.106, 0.012)], 0.006, 2.0).grow(0.014)
    vee_ = F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.055 * sm(1.24, 1.36, p[:, 1]) - 0.004, p[:, 2]))
    m.add(cut(cut(col.grow(0.008), solid.grow(-0.025)), vee_, 0.008), SHIRT, "chest", 0.0095, 700, crease=30)
    m.add(ell((0, 1.292, -0.158), (0.022, 0.026, 0.012)), BRASS, "chest", 0.0065, 120)
    # Leather apron.
    wrap = solid.grow(0.020)
    sheet = outline([(-0.115, 1.215), (0.115, 1.215), (0.150, 1.02), (0.205, 0.92), (0.262, 0.60), (0.225, 0.565), (-0.225, 0.565), (-0.262, 0.60), (-0.205, 0.92), (-0.150, 1.02)])
    apron = both(both(wrap, sheet, k=0.004), front(-0.01))
    m.add(cut(apron, solid.grow(-0.012)), LEATHER, skirt, 0.0105, 1300, crease=30, tone=lambda p: 0.92 + 0.12 * sm(0.6, 1.2, p[:, 1]))
    pocket = both(both(solid.grow(0.034), outline([(0.018, 0.785), (0.178, 0.785), (0.188, 0.655), (0.160, 0.632), (0.036, 0.632), (0.014, 0.655)]).sym(), k=0.006), front(-0.05))
    m.add(cut(pocket, solid.grow(0.008)), LEATHER, skirt, 0.0095, 620, crease=30, tone=lambda p: 1.18 + 0 * p[:, 0])
    bib = both(both(solid.grow(0.032), outline([(-0.070, 1.130), (0.070, 1.130), (0.066, 1.030), (0, 1.010), (-0.066, 1.030)]), k=0.005), front(-0.05))
    m.add(cut(bib, solid.grow(0.008)), LEATHER, "chest", 0.0090, 260, crease=30, tone=lambda p: 1.18 + 0 * p[:, 0])
    for x in (1, -1):
        q0, q1 = on(wrap, x * 0.100, 1.205), hit(wrap, (x * 0.115, 1.6, 0.0), (0, -1, 0))
        m.ribbon([tuple(q0 + (0, -0.012, -0.004)), (x * 0.118, 1.262, -0.128), tuple(q1 + (0, 0.008, 0)), (x * 0.095, 1.285, 0.118), (x * 0.05, 1.18, 0.205), (-x * 0.05, 1.04, 0.205), (-x * 0.10, 0.92, 0.196)], [0.018] * 7,
                 [(0, 0.2, -1), (0, 0.7, -0.7), (0, 1, 0), (0, 0.7, 0.7), (0, 0.2, 1), (0, 0, 1), (0, 0, 1)], LEATHER, "chest", 0.012, 26, tone=lambda p: 0.8 + 0 * p[:, 0])
    m.add(cut(both(solid.grow(0.026), band(0.895, 0.940), k=0.005), solid.grow(-0.01)), BOOT, "hips", 0.0110, 560)
    # Things in the pockets: a rolled chart, a quill, pencils; a purse on the belt.
    q = on(solid.grow(0.030), 0.110, 0.79)
    m.add(cyl(q + (0, 0.045, 0.004), 0.021, 0.075, 0.004, "y", (0, 0, -10)), WHITE, "hips", 0.0080, 200)
    m.add(tor(q + (0.004, 0.030, 0.004), 0.022, 0.006, "y", (0, 0, -10)), ACCENT, "hips", 0.0060, 140)
    q = on(solid.grow(0.030), -0.030, 1.135)
    m.add(cap(q + (0, -0.02, 0.004), q + (-0.010, 0.075, -0.004), 0.008), EXTRA, "chest", 0.0060, 100)
    m.add(cap(q + (0.026, -0.02, 0.004), q + (0.030, 0.055, -0.004), 0.008), BRASS, "chest", 0.0060, 100)
    purse = U(ell((-0.275, 0.805, -0.045), (0.062, 0.066, 0.055)), ell((-0.262, 0.868, -0.045), (0.036, 0.026, 0.034)), k=0.012)
    m.add(purse, EXTRA2, "hips", 0.0095, 320)
    m.add(tor((-0.265, 0.853, -0.045), 0.033, 0.0065, "y"), BRASS, "hips", 0.0065, 160)
    # Legs and low boots.
    legs(m, r0=0.118, r1=0.096)
    boots(m, s=0.96, top=0.36, strap=False)
    # Rolled sleeves and bare forearms.
    ax = 0.285
    slv = U(cap((0.246, 1.205, 0), (0.272, 1.045, 0), 0.088, 0.082), k=0.0).plus(lambda p: -0.007 * np.sin(p[:, 1] * 74 + p[:, 2] * 16) * sm(1.18, 1.08, p[:, 1]))
    m.add(slv, SHIRT, "arm_r", 0.0125, 380, mirror=True, group="arm")
    m.add(rev((0.276, 0, 0), [(0.060, 1.005), (0.096, 1.000), (0.102, 1.052), (0.092, 1.062), (0.060, 1.058)], 0.008), SHIRT, bend("arm_r", "fore_r", 1.015, 0.03), 0.0100, 320, mirror=True, group="arm", tone=lambda p: 1.08 + 0 * p[:, 0])
    arms(m, (0.262, 1.10), (0.277, 1.015), (ax, 0.86), (0.062, 0.058, 0.044), SKIN, 380, 0.0, 0.0110)
    m.add(tor((ax, 0.882, 0), 0.046, 0.0085, "y", (6, 0, 4)) | tor((ax, 0.902, 0), 0.047, 0.0065, "y", (-5, 0, 0)), BRASS, "fore_r", 0.0065, 420, group="arm")
    hands(m, (ax, 0.770), right="open", left="open", s=0.94)
    # Head: freckles and a wide grin come from the face shader.
    cy = 1.660
    add_head(m, head_shape(cy, w=0.98, jaw=0.94, cheek=1.10, nose=0.86, nose_up=0.010, neck=(1.32, 0.074)), cy)
    C, R = scalp(cy, 0.98)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.016), above(1.66, (0, -0.9)), k=0.02), HAIR, "head", 0.0130, 560, tone=lambda p: 0.72 + 0 * p[:, 0])
    # Headscarf.
    cloth = both(dome.grow(0.046), above(1.800, (0, -0.52)), k=0.010).plus(lambda p: -0.006 * np.sin(p[:, 1] * 60 + p[:, 2] * 34 + p[:, 0] * 8) * sm(-0.05, 0.2, p[:, 2]))
    m.add(cut(cloth, dome.grow(0.004)), ACCENT, "head", 0.0115, 1300, tone=lambda p: 0.9 + 0.14 * sm(1.75, 2.0, p[:, 1]))
    m.add(cut(both(dome.grow(0.054), band(1.800, 1.836, (0, -0.52)), k=0.006), dome.grow(0.01)), TRIM, "head", 0.0100, 620)
    m.add(ell((0.0, 1.665, 0.325), (0.050, 0.040, 0.034)), ACCENT, "head", 0.0095, 180)
    m.ribbon([(0.01, 1.665, 0.335), (0.065, 1.610, 0.385), (0.085, 1.520, 0.400), (0.120, 1.440, 0.425)], [0.014, 0.044, 0.050, 0.020], (0.3, 0.4, 1), ACCENT, "knot", 0.012, 10)
    m.ribbon([(-0.01, 1.665, 0.335), (-0.070, 1.625, 0.380), (-0.105, 1.555, 0.395), (-0.115, 1.480, 0.400)], [0.014, 0.042, 0.046, 0.018], (-0.3, 0.4, 1), ACCENT, "knot", 0.012, 10)
    fringe = [S((-6, 50, 1.02), (-20, 34, 1.22), (-34, 14, 1.24), (-44, -6, 1.17), r=[0.03, 0.058, 0.050, 0.004]), S((8, 50, 1.02), (2, 34, 1.23), (-10, 18, 1.27), (-22, 5, 1.22), r=[0.03, 0.056, 0.046, 0.004]),
              S((16, 50, 1.02), (26, 34, 1.22), (38, 16, 1.24), (48, -4, 1.17), r=[0.03, 0.058, 0.050, 0.004]), S((-44, 42, 1.02), (-58, 24, 1.17), (-68, 0, 1.17), (-68, -26, 1.12), r=[0.03, 0.056, 0.044, 0.004]),
              S((44, 42, 1.02), (58, 24, 1.17), (68, 0, 1.17), (68, -26, 1.12), r=[0.03, 0.056, 0.044, 0.004])]
    m.add(U(*fringe, k=0.006), HAIR, "head", 0.0100, 1200, tone=clumps(fringe, 0.09, 4, 0.96), crease=50)
    nape = [S((a, 4, 0.98), (a, -16, 1.12), (a, -36, 1.13), (160, -52, 1.15), r=[0.04, 0.070, 0.056, 0.02]) for a in (104, 128, 152, 176, 200, 224, 248)]
    m.add(U(*nape, k=0.008), HAIR, "head", 0.0115, 760, tone=clumps(nape, 0.09, 4, 0.9), crease=50)
    # The braid comes round over the right shoulder.
    path = [(0.10, 1.535, 0.225), (0.185, 1.455, 0.170), (0.232, 1.365, 0.030), (0.215, 1.275, -0.120), (0.185, 1.165, -0.215), (0.170, 1.045, -0.235), (0.168, 0.965, -0.232)]
    br = braid(path, 0.078, 15, (1, 0, 0), 0.72)
    sway = lambda p: (lambda t: {"braid": t, "head": 1 - t})(sm(1.56, 1.30, p[:, 1]))
    m.add(U(*br, k=0.006), HAIR, sway, 0.0100, 1800, tone=clumps(br, 0.08, 4, 1.0), crease=50)
    m.add(tor((0.168, 0.945, -0.232), 0.036, 0.013, "y"), ACCENT, "braid", 0.0075, 220)
    m.add(U(*[lock([(0.168, 0.945, -0.232), (0.168 + x, 0.905, -0.236), (0.168 + x * 0.6, 0.855, -0.230)], [0.024, 0.030, 0.004], n=8) for x in (-0.018, 0.018)], k=0.005), HAIR, "braid", 0.0085, 260)
    # Hoops.
    m.add(tor((0.292, 1.572, 0.012), 0.034, 0.0068, "x"), BRASS, "head", 0.0060, 260, mirror=True)
    m.bake().save()


# ------------------------------------------------------------------ Old Wren
def wren():
    """Tiny and bent, wrapped in a feathered shawl, with a stick and a small yellow bird."""
    m = Model("wren", body_joints(sh=(0.200, 0.905), elbow=0.755, hand=0.565, wrist_x=0.245, hip=(0.09, 0.32), knee=0.18, neck=0.985, chest=0.66, hips=0.42,
                                  extra={"stick": (None, (0.37, 0.0, -0.24)), "bird": ("stick", (0.44, 1.226, -0.24)), "tail": ("hips", (0, 0.45, 0.12))}))
    fold = lambda a, y: 0.020 * sm(0.75, 0.05, y) * np.cos(a * 9 + 0.5)
    rows = [(0.045, 0.345, 0.325, 0.045), (0.22, 0.318, 0.298, 0.042), (0.45, 0.280, 0.258, 0.035), (0.66, 0.250, 0.222, 0.020), (0.82, 0.226, 0.192, -0.005), (0.92, 0.170, 0.148, -0.028), (0.98, 0.092, 0.088, -0.045)]
    dress = loft(rows, 0.02, 2.1, fold)
    sway = lambda p: (lambda t: {"tail": t, "hips": (1 - t) * (1 - sm(0.50, 0.68, p[:, 1])), "chest": (1 - t) * sm(0.50, 0.68, p[:, 1])})(0.6 * sm(0.5, 0.05, p[:, 1]))
    m.add(dress, COAT, sway, 0.0140, 1300, tone=lambda p: 0.82 + 0.2 * sm(0.05, 0.7, p[:, 1]))
    m.add(both(dress.grow(0.007).shell(0.03), band(0.075, 0.108)) | both(dress.grow(0.007).shell(0.03), band(0.128, 0.140)), TRIM, sway, 0.0110, 900)
    apron = both(both(dress.grow(0.016), outline([(-0.13, 0.70), (0.13, 0.70), (0.175, 0.20), (0.150, 0.165), (-0.150, 0.165), (-0.175, 0.20)]), k=0.005), front(-0.02))
    m.add(cut(apron, dress.grow(-0.014)), SHIRT, sway, 0.0110, 700, crease=30)
    m.add(cut(both(both(dress.grow(0.024), outline([(0.030, 0.46), (0.125, 0.47), (0.132, 0.36), (0.034, 0.35)]), k=0.004), front(-0.05)), dress.grow(0.004)), ACCENT, sway, 0.0095, 200, crease=30)
    m.add(ell((0.085, 0.032, -0.300), (0.060, 0.038, 0.075)), BOOT, "hips", 0.0105, 240, mirror=True)
    # Shawl: scalloped, crossed over in front, hung with feathers.
    hem = lambda a: 0.50 + 0.10 * np.abs(np.sin(a)) ** 1.5 - 0.02 * np.cos(a * 14)
    sh_ = loft([(0.40, 0.350, 0.325, 0.02), (0.58, 0.335, 0.305, 0.016), (0.72, 0.312, 0.272, 0.008), (0.84, 0.282, 0.232, -0.006), (0.92, 0.215, 0.180, -0.026), (0.985, 0.118, 0.112, -0.046)], 0.012, 2.1, lambda a, y: 0.010 * np.cos(a * 6 + 1.0) * sm(0.9, 0.6, y))
    trimmed = F(lambda p: np.maximum(sh_(p), (hem(np.arctan2(p[:, 0], -p[:, 2])) - p[:, 1]) * 0.8))
    arm_part = lambda p: (lambda t: {"arm_r": t * (p[:, 0] > 0), "arm_l": t * (p[:, 0] <= 0), "chest": 1 - t})(0.55 * sm(0.16, 0.30, np.abs(p[:, 0])) * sm(0.92, 0.70, p[:, 1]))
    m.add(cut(trimmed, sh_.grow(-0.030)), TOP, arm_part, 0.0115, 2600, tone=lambda p: 0.88 + 0.14 * sm(0.5, 0.95, p[:, 1]))
    edge = F(lambda p: np.maximum(sh_.grow(0.008).shell(0.034)(p), np.abs(p[:, 1] - hem(np.arctan2(p[:, 0], -p[:, 2])) - 0.012) - 0.014))
    m.add(edge, TRIM, arm_part, 0.0095, 1300)
    fe = []
    for k in range(-5, 6):
        a = k * 0.27
        o = np.array([math.sin(a), 0, -math.cos(a)])
        y0 = 0.780 - 0.045 * math.cos(a * 1.0)
        q = hit(sh_, (0, y0, 0.0) + o * 0.9, -o)
        ln = 0.105 - 0.006 * abs(k)
        fe.append((k, lock([tuple(q + o * 0.010), tuple(q + o * 0.022 + (0, -ln * 0.5, 0)), tuple(q + o * 0.020 + (0, -ln, 0))], [0.010, 0.025, 0.004], 0.34, tuple(o), 10)))
    m.add(U(*[f for k, f in fe if k % 2 == 0]), WHITE, "chest", 0.0075, 760)
    m.add(U(*[f for k, f in fe if k % 2]), EXTRA, "chest", 0.0075, 660)
    cord = []
    for k in range(-13, 14):
        a = k * 0.112
        o = np.array([math.sin(a), 0, -math.cos(a)])
        cord.append(ell(tuple(hit(sh_, np.array((0, 0.790 - 0.045 * math.cos(a), 0.0)) + o * 0.9, -o) + o * 0.010), 0.0125))
    m.add(U(*cord), BRASS, "chest", 0.0065, 900)
    # Thin arms in wide sleeves.
    ax = 0.245
    arms(m, (0.200, 0.800), (0.232, 0.755), (ax, 0.655), (0.050, 0.064, 0.074), COAT, 420, 0.0)
    m.add(rev((ax, 0, 0), [(0.050, 0.640), (0.080, 0.634), (0.084, 0.668), (0.054, 0.672)], 0.005), TRIM, "fore_r", 0.0085, 260, mirror=True, group="arm")
    hands(m, (ax, 0.565), right="loose", left="open", s=0.86)
    # Head, bent forward a little: shift everything toward -z.
    cy, dz = 1.215, -0.055
    go = lambda f: f.move((0, 0, dz))
    skull = head_shape(cy, w=0.96, jaw=0.98, cheek=1.22, nose=1.30, nose_w=1.05, nose_up=-0.006, neck=(0.95, 0.070))
    neck = lambda p: {"head": sm(0.98, 1.06, p[:, 1]), "chest": 1 - sm(0.98, 1.06, p[:, 1])}
    m.add(go(skull), SKIN, neck, 0.0125, 1800, face=(0, cy), lo=(-0.42, 0.93, -0.5), hi=(0.42, cy + 0.42, 0.42))
    C, R = (0, cy + 0.06, 0.025 + dz), (0.262, 0.262, 0.275)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.018), above(cy + 0.03, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 560, tone=lambda p: 0.80 + 0 * p[:, 0])
    # Hair drawn up from a middle parting into a bun.
    up = []
    for k, a in enumerate((8, 28, 50, 74, 98, 122, 146, 170)):
        for s_ in (1, -1):
            e0 = 26 if a < 60 else (10 if a < 110 else -12)
            if a < 60:
                rows_ = ((s_ * a * 0.35, 58, 1.03), (s_ * a, 34 - a * 0.1, 1.13), (s_ * (a + 34), 20, 1.13), (s_ * (a + 78), 30, 1.09))
            else:
                rows_ = ((s_ * a, e0 - 8, 1.02), (s_ * (a + 6), e0 + 14, 1.12), (s_ * (a + 14), 44, 1.12), (s_ * 168, 66, 1.10))
            up.append(S(*rows_, r=[0.022, 0.060, 0.060, 0.030]))
    m.add(U(*up, k=0.006), HAIR, "head", 0.0110, 2000, tone=clumps(up, 0.07, 5, 0.95), crease=50)
    b = np.array([0, cy + 0.400, 0.115 + dz])
    coil = [lock([tuple(b + (math.sin(t) * 0.098 * r_, h, -math.cos(t) * 0.090 * r_)) for t in np.linspace(p0, p0 + 5.4, 9)], [0.036, 0.044, 0.044, 0.036], n=22) for (r_, h, p0) in ((1.0, -0.035, 0.0), (0.78, 0.022, 2.0), (0.42, 0.068, 4.0))]
    m.add(U(ell(b, (0.088, 0.078, 0.084)), *coil, k=0.010), HAIR, "head", 0.0100, 1100, tone=clumps(coil, 0.07, 3, 1.02), crease=50)
    wisps = [S((s_ * 70, 26, 1.05), (s_ * 72, 4, 1.13), (s_ * 66, -16, 1.12), (s_ * 72, -36, 1.16), r=[0.016, 0.026, 0.020, 0.003]) for s_ in (1, -1)]
    m.add(U(*wisps), HAIR, "head", 0.0085, 320)
    # Two feathers and a pin through the bun.
    m.add(cap(tuple(b + (-0.16, 0.025, 0.01)), tuple(b + (0.17, -0.012, -0.01)), 0.0085), EXTRA2, "head", 0.0065, 160)
    m.add(ell(tuple(b + (0.178, -0.013, -0.01)), 0.019), BRASS, "head", 0.0065, 120)
    m.add(lock([tuple(b + (-0.05, 0.05, 0.04)), tuple(b + (-0.12, 0.15, 0.08)), tuple(b + (-0.15, 0.27, 0.11))], [0.008, 0.032, 0.004], 0.3, (0.3, 0.2, 1), 12), EXTRA, "head", 0.0080, 260)
    m.add(lock([tuple(b + (-0.02, 0.06, 0.05)), tuple(b + (-0.05, 0.18, 0.10)), tuple(b + (-0.045, 0.31, 0.14))], [0.008, 0.032, 0.004], 0.3, (0.2, 0.2, 1), 12), WHITE, "head", 0.0080, 260)
    k_ = len(m.pieces)
    spectacles(m, cy, 0.106, 0.066, 0.0080, -0.292, drop=-0.006)
    for q in m.pieces[k_:]:
        q["P"] = q["P"] + np.array([0, 0, dz])
    # A crook grown rather than carved; it stands by itself so the hand can lean on it.
    sx, sz = 0.37, -0.24
    staff = lock([(sx, 0.0, sz), (sx + 0.012, 0.25, sz), (sx - 0.012, 0.52, sz), (sx + 0.008, 0.80, sz), (sx, 1.02, sz), (sx + 0.045, 1.18, sz), (sx + 0.125, 1.205, sz), (sx + 0.155, 1.125, sz), (sx + 0.105, 1.075, sz)], [0.022, 0.024, 0.025, 0.027, 0.030, 0.031, 0.028, 0.023, 0.014], n=34)
    m.add(staff.plus(lambda p: -0.003 * np.sin(p[:, 1] * 46 + p[:, 0] * 60)), EXTRA2, "stick", 0.0085, 900, tone=lambda p: 1 + 0.12 * np.sin(p[:, 1] * 50 + p[:, 0] * 90))
    m.add(tor((sx, 0.965, sz), 0.030, 0.0095, "y") | tor((sx, 0.985, sz), 0.030, 0.0075, "y"), ACCENT, "stick", 0.0065, 300)
    m.add(lock([(sx + 0.03, 0.965, sz), (sx + 0.055, 0.905, sz - 0.006), (sx + 0.050, 0.835, sz)], [0.006, 0.022, 0.003], 0.3, (0, 0, 1), 10), EXTRA, "stick", 0.0070, 160)
    # The bird.
    bx, by, bz = 0.44, 1.226, -0.24
    B = lambda x, y, z: (bx + x, by + y, bz + z)
    body = U(ell(B(0, 0.055, 0.005), (0.050, 0.050, 0.068), (18, 0, 0)), ell(B(0, 0.108, -0.034), 0.040), k=0.022)
    m.add(body, STEEL, "bird", 0.0075, 460)
    m.add(ell(B(0.040, 0.060, 0.018), (0.016, 0.030, 0.050), (22, 0, 0)).sym() if False else (ell(B(0.042, 0.060, 0.020), (0.016, 0.030, 0.052), (22, 0, 0)) | ell(B(-0.042, 0.060, 0.020), (0.016, 0.030, 0.052), (22, 0, 0)) | lock([B(0, 0.050, 0.055), B(0, 0.050, 0.110), B(0, 0.062, 0.145)], [0.020, 0.022, 0.010], 0.35, (0, 1, 0), 8)), STEEL, "bird", 0.0070, 420, tone=lambda p: 0.74 + 0 * p[:, 0])
    m.add(cap(B(0, 0.106, -0.070), B(0, 0.100, -0.098), 0.013, 0.002) | cap(B(0.018, 0.0, 0.0), B(0.018, 0.02, 0.0), 0.005) | cap(B(-0.018, 0.0, 0.0), B(-0.018, 0.02, 0.0), 0.005), BRASS, "bird", 0.0050, 220)
    m.add(ell(B(0.029, 0.118, -0.056), 0.0085) | ell(B(-0.029, 0.118, -0.056), 0.0085), DARK, "bird", 0.0040, 160)
    m.bake().save()


def stripes(y0, step, fill=0.5):
    """Horizontal bands: every `step` metres, `fill` of it painted."""
    return F(lambda p: np.abs((p[:, 1] - y0) % step - step * 0.5) - step * 0.5 * fill)


# ------------------------------------------------------------------ Professor Quill
def quill():
    """Tall, thin and distracted: star-chart robe, half-moon glasses, a book always open."""
    m = Model("quill", body_joints(sh=(0.214, 1.335), elbow=1.12, hand=0.862, wrist_x=0.252, hip=(0.10, 0.80), knee=0.45, neck=1.51, chest=1.05, hips=0.88,
                                   extra={"tail": ("hips", (0, 0.80, 0.10)), "beard": ("head", (0, 1.66, -0.20)), "book": ("chest", (0, 1.15, -0.36)), "plume": ("head", (0.20, 2.06, 0.06))}))
    fold = lambda a, y: 0.020 * sm(1.0, 0.1, y) * np.cos(a * 8 + 0.3)
    rows = [(0.05, 0.345, 0.325, 0.045), (0.32, 0.286, 0.262, 0.034), (0.66, 0.226, 0.200, 0.016), (0.95, 0.186, 0.152, 0.002), (1.14, 0.200, 0.152), (1.30, 0.212, 0.146, 0.004),
            (1.395, 0.172, 0.122, 0.010), (1.455, 0.100, 0.090, 0.012)]
    robe = loft(rows, 0.02, 2.2, fold)
    sway = lambda p: (lambda t, u: {"tail": t, "hips": (1 - t) * (1 - u), "chest": (1 - t) * u})(0.65 * sm(0.85, 0.1, p[:, 1]), sm(0.92, 1.08, p[:, 1]))
    m.add(robe, COAT, sway, 0.0145, 1700, tone=lambda p: 0.80 + 0.22 * sm(0.05, 1.1, p[:, 1]))
    m.add(both(robe.grow(0.008).shell(0.03), band(0.075, 0.150)), TRIM, sway, 0.0115, 760)
    m.add(both(robe.grow(0.010).shell(0.03), band(0.165, 0.178)), BRASS, sway, 0.0095, 700)
    # A long stole charted with stars.
    stole = both(both(robe.grow(0.017), outline([(0.022, 0.30), (0.108, 0.28), (0.100, 1.00), (0.112, 1.33), (0.060, 1.48), (0.030, 1.36), (0.020, 1.10)]).sym(), k=0.005), front(0.0))
    m.add(cut(stole, robe.grow(-0.014)), TRIM, sway, 0.0105, 1200, crease=30)
    st = []
    for k, (x, y, r) in enumerate(((0.064, 0.36, 0.030), (0.054, 0.50, 0.015), (0.076, 0.62, 0.022), (0.052, 0.76, 0.013), (0.066, 0.88, 0.024), (0.072, 1.16, 0.019), (0.062, 1.27, 0.012))):
        for s_ in (1, -1):
            q = on(robe.grow(0.017), s_ * x, y)
            st.append(star(tuple(q), r, 0.006, 4 if k % 2 == 0 else 5, 0.36))
    m.add(U(*st), BRASS, sway, 0.0062, 1500)
    m.add(cut(both(robe.grow(0.024), band(0.935, 0.975), k=0.005), robe.grow(-0.01)), LEATHER, "hips", 0.0105, 460)
    buckle(m, robe.grow(0.024), 0.955, 0.034, 0.030)
    col = loft([(1.40, 0.150, 0.118, 0.012), (1.46, 0.122, 0.116, 0.016), (1.525, 0.146, 0.138, 0.024)], 0.004, 2.0)
    m.add(cut(col.shell(0.024), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.045 - 0.4 * np.maximum(p[:, 1] - 1.42, 0), p[:, 2])), 0.010), COAT, "chest", 0.0100, 460, tone=lambda p: 1.15 + 0 * p[:, 0])
    m.add(ell((0.080, 0.032, -0.300), (0.056, 0.036, 0.085)), BOOT, "hips", 0.0105, 220, mirror=True)
    # Scroll tubes across the back.
    tubes, caps_ = [], []
    for k, (x, y, r) in enumerate(((-0.075, 1.12, 0.044), (0.020, 1.16, 0.048), (0.110, 1.11, 0.042))):
        rot = (6, 0, -16 + 7 * k)
        c = np.array((x, y, 0.215))
        tubes.append(cyl(tuple(c), r, 0.190, 0.006, "y", rot))
        for e in (1, -1):
            caps_.append(cyl(tuple(c + turn((0, e * 0.185, 0), rot)), r + 0.006, 0.020, 0.006, "y", rot))
    m.add(U(*tubes), LEATHER, "chest", 0.0105, 560, tone=lambda p: 1.12 + 0 * p[:, 0])
    m.add(U(*caps_), BRASS, "chest", 0.0090, 700)
    # Sleeves that open like bells.
    ax = 0.252
    arms(m, (0.214, 1.330), (0.240, 1.12), (ax, 0.985), (0.076, 0.070, 0.074), COAT, 440, 0.007)
    bell = rev((ax, 0, 0), [(0.055, 1.030), (0.078, 1.034), (0.128, 0.905), (0.120, 0.894), (0.098, 0.920)], 0.005)
    m.add(bell, COAT, "fore_r", 0.0100, 460, mirror=True, group="arm", tone=lambda p: 0.95 + 0 * p[:, 0])
    m.add(rev((ax, 0, 0), [(0.112, 0.924), (0.128, 0.930), (0.137, 0.904), (0.126, 0.886), (0.108, 0.896)], 0.003), TRIM, "fore_r", 0.0090, 420, mirror=True, group="arm")
    m.add(cap((ax, 1.0, 0), (ax, 0.92, 0), 0.044, 0.036), SHIRT, "fore_r", 0.0105, 120, mirror=True, group="arm")
    hands(m, (ax, 0.862), right="open", left="open", s=0.96)
    # The book.
    bt = (32, 0, 0)
    bc = np.array((0, 1.150, -0.350))
    leaf = lambda s_: box(tuple(bc + turn((s_ * 0.092, 0.020, 0), bt)), (0.088, 0.016, 0.118), 0.010, (32, 0, 0)).plus(lambda p: -0.010 * np.cos(np.clip((np.abs(p[:, 0]) - 0.05) * 22, -1.5, 1.5)))
    m.add(leaf(1) | leaf(-1), WHITE, "book", 0.0085, 700, group="book")
    m.add(box(tuple(bc + turn((0, -0.006, 0), bt)), (0.196, 0.010, 0.134), 0.006, bt), ACCENT, "book", 0.0090, 300, group="book")
    m.add(box(tuple(bc + turn((0.150, -0.002, -0.10), bt)), (0.050, 0.013, 0.038), 0.004, bt).sym(), BRASS, "book", 0.0085, 160, group="book")
    m.ribbon([tuple(bc + turn((0.012, 0.022, 0.10), bt)), tuple(bc + turn((0.014, 0.010, 0.150), bt)), tuple(bc + turn((0.020, -0.060, 0.165), bt))], [0.011] * 3, (0, 0.4, 1), BRASS, "book", 0.006, 8, group="book")
    ink = [box(tuple(bc + turn((s_ * 0.092, 0.044, z), bt)), (0.058 - 0.012 * (k % 3 == 2), 0.0025, 0.0045), 0.002, bt) for s_ in (1, -1) for k, z in enumerate((-0.075, -0.050, -0.025, 0.0, 0.025, 0.050))]
    m.add(U(*ink), DARK, "book", 0.0050, 700, group="book", tone=lambda p: 1.8 + 0 * p[:, 0])
    # Head: long, narrow, bearded to a point.
    cy = 1.800
    add_head(m, head_shape(cy, w=0.90, jaw=0.88, chin=0.95, cheek=0.90, nose=1.28, nose_w=0.86, neck=(1.44, 0.070), long=1.06), cy, lo=1.42)
    C, R = scalp(cy, 0.90)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.016), above(cy + 0.10, (0, -1.15)), k=0.02), HAIR, "head", 0.0130, 460, tone=lambda p: 0.78 + 0 * p[:, 0])
    side = []
    for k, a in enumerate((72, 92, 114, 136, 158, 180, 202, 224, 246, 268, 288)):
        s_ = 1 if a < 180 else -1
        side.append(S((a, 34, 1.0), (a + s_ * 4, 10, 1.14), (a + s_ * 9, -16, 1.18), (a + s_ * 16, -40 + 8 * (k % 2), 1.36), r=[0.034, 0.066, 0.050, 0.004]))
    m.add(U(*side, k=0.006), HAIR, "head", 0.0112, 1300, tone=clumps(side, 0.09, 5, 0.96), crease=50)
    bd = lambda p: (lambda t: {"beard": t, "head": 1 - t})(0.9 * sm(1.67, 1.52, p[:, 1]))
    goat = [lock([(x, 1.655, -0.232), (x * 1.3, 1.590, -0.285), (x * 0.9, 1.500, -0.290), (x * 0.25 + 0.012, 1.405, -0.270)], [0.026, 0.042, 0.030, 0.003], 0.7, (x * 3, 0, -1), 12) for x in (-0.034, 0.0, 0.034)]
    tash = [lock([(s_ * 0.006, 1.722, -0.284), (s_ * 0.058, 1.712, -0.296), (s_ * 0.112, 1.676, -0.262), (s_ * 0.135, 1.622, -0.238)], [0.014, 0.022, 0.016, 0.003], 0.8, (0, 0.2, -1), 12) for s_ in (-1, 1)]
    m.add(U(*goat, k=0.006), HAIR, bd, 0.0090, 620, tone=clumps(goat, 0.08, 3, 1.0), crease=50)
    m.add(U(*tash), HAIR, "head", 0.0075, 420, tone=lambda p: 1.06 + 0 * p[:, 0])
    spectacles(m, cy, 0.102, 0.058, 0.0070, -0.300, drop=-0.030)
    # A scholar's floppy cap and a very large feather.
    y = 1.985
    seat = lambda f: f.rot((10, 0, 7), (0, y, 0.03))
    m.add(seat(rev((0, y, 0.03), [(0.20, -0.022), (0.262, -0.022), (0.258, 0.040), (0.20, 0.040)], 0.006, None, (0.96, 1.05))), TRIM, "head", 0.0095, 560)
    puff = rev((-0.022, y, 0.050), [(0, 0.165), (0.14, 0.168), (0.275, 0.120), (0.322, 0.066), (0.290, 0.028), (0.22, 0.020), (0, 0.020)], 0.018, (9, 0, 8), (1, 1.02)).plus(lambda p: -0.009 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 7) * sm(0.10, 0.28, np.hypot(p[:, 0], p[:, 2])))
    m.add(seat(puff), TOP, "head", 0.0120, 1300, tone=lambda p: 0.9 + 0.15 * sm(1.99, 2.14, p[:, 1]))
    m.add(seat(tor((0.245, y + 0.020, -0.03), 0.024, 0.0075, "x")), BRASS, "head", 0.0062, 200)
    vane = lock([(0.245, y + 0.010, -0.03), (0.292, y + 0.160, 0.03), (0.275, y + 0.330, 0.15), (0.200, y + 0.420, 0.32)], [0.010, 0.050, 0.056, 0.006], 0.20, [(1, 0, 0.3), (1, 0.2, 0.2), (0.9, 0.5, 0), (0.6, 0.9, 0)], 18)
    m.add(vane.plus(lambda p: 0.004 * np.sin((p[:, 1] - p[:, 2] * 1.2) * 95)), WHITE, "plume", 0.0085, 760)
    m.bake().save()


# ------------------------------------------------------------------ Skipper Tess
def tess():
    """Fastest sails in the Isles: racing jacket, goggles up, hair always in the wind."""
    m = Model("tess", body_joints(sh=(0.246, 1.215), elbow=1.022, hand=0.768, wrist_x=0.282, neck=1.390,
                                  extra={"tail": ("hips", (0, 0.90, 0.12)), "pony": ("head", (0.04, 1.86, 0.27)), "scarf": ("chest", (-0.10, 1.33, 0.10))}))
    rows = [(0.80, 0.232, 0.186, 0.004), (0.90, 0.212, 0.166, 0.0), (1.02, 0.222, 0.168), (1.13, 0.240, 0.174), (1.215, 0.240, 0.160, 0.004), (1.285, 0.182, 0.130, 0.010), (1.340, 0.106, 0.094, 0.012)]
    body = loft(rows, 0.02, 2.2)
    m.add(body, SHIRT, "chest", 0.0125, 700)
    m.add(both(both(body.grow(0.0035), stripes(0.80, 0.072, 0.46), k=0.0), band(0.81, 1.30)), ACCENT, "chest", 0.0085, 1300)
    # Cropped jacket, worn open with the collar up.
    jk = loft([(0.905, 0.246, 0.194, 0.006), (0.96, 0.236, 0.182, 0.002), (1.06, 0.246, 0.186), (1.15, 0.262, 0.192), (1.225, 0.258, 0.176, 0.004), (1.292, 0.200, 0.146, 0.012), (1.345, 0.130, 0.118, 0.016)], 0.014, 2.2)
    gap = lambda y: 0.050 + 0.050 * sm(0.90, 1.05, y) - 0.012 * sm(1.10, 1.25, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    m.add(cut(jk.shell(0.028), opening, 0.010), COAT, "chest", 0.0110, 1500, tone=lambda p: 0.90 + 0.12 * sm(0.9, 1.2, p[:, 1]))
    m.add(both(cut(jk.grow(0.007).shell(0.040), opening, 0.006), band(0.910, 0.950), k=0.004), TRIM, "chest", 0.0095, 560)
    m.add(both(both(jk.grow(0.006), band(1.085, 1.125)), F(lambda p: gap(p[:, 1]) + 0.004 - np.abs(p[:, 0]))) - jk.grow(-0.012), TRIM, "chest", 0.0085, 700)
    col = loft([(1.290, 0.186, 0.142, 0.014), (1.350, 0.166, 0.144, 0.020), (1.435, 0.206, 0.186, 0.036)], 0.004, 2.0)
    m.add(cut(col.shell(0.026), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.085 - 0.6 * np.maximum(p[:, 1] - 1.33, 0), p[:, 2] - 0.02)), 0.012), COAT, "chest", 0.0100, 520, tone=lambda p: 1.10 + 0 * p[:, 0])
    buttons(m, jk.grow(0.004), [(0.118, 1.05), (0.118, 0.985), (-0.118, 1.05), (-0.118, 0.985)], 0.0155)
    # Number patch: she never lost the "7".
    q = hit(jk, (0.0, 1.10, 0.9), (0, 0, -1))
    m.add(cyl((0, 1.075, q[2] - 0.002), 0.082, 0.010, 0.004, "z"), WHITE, "chest", 0.0085, 300)
    m.add(ext((0, 1.075, q[2] + 0.010), [(-0.040, 0.048), (0.040, 0.048), (0.040, 0.026), (0.004, -0.050), (-0.022, -0.050), (0.012, 0.026), (-0.040, 0.026)], 0.006, 0.001), DARK, "chest", 0.0050, 160)
    # Scarf, wound once and flying.
    m.add(tor((0, 1.352, 0.010), 0.108, 0.034, "y", (8, 0, 0), (1.05, 1.0)).plus(lambda p: -0.005 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9 + p[:, 1] * 60)), EXTRA, "chest", 0.0100, 560)
    m.ribbon([(-0.085, 1.350, 0.075), (-0.150, 1.330, 0.170), (-0.165, 1.250, 0.260), (-0.215, 1.190, 0.370), (-0.225, 1.090, 0.450)], [0.026, 0.044, 0.050, 0.054, 0.050], (-0.5, 0.5, 1), EXTRA, "scarf", 0.013, 16)
    m.ribbon([(-0.050, 1.350, 0.100), (-0.085, 1.310, 0.200), (-0.080, 1.215, 0.265), (-0.115, 1.120, 0.330)], [0.024, 0.040, 0.046, 0.042], (-0.2, 0.5, 1), EXTRA, "scarf", 0.013, 13, tone=lambda p: 0.86 + 0 * p[:, 0])
    # Belt, compass, flared trousers, deck boots.
    m.add(cut(both(body.grow(0.016), band(0.815, 0.868), k=0.005), body.grow(-0.01)), LEATHER, "hips", 0.0105, 460)
    buckle(m, body.grow(0.016), 0.842, 0.040, 0.034)
    m.add(cyl((0.205, 0.775, -0.110), 0.044, 0.014, 0.005, "z", (0, 30, 0)), BRASS, "hips", 0.0075, 260)
    m.add(cyl((0.198, 0.775, -0.122), 0.034, 0.008, 0.003, "z", (0, 30, 0)), WHITE, "hips", 0.0065, 160)
    m.add(ell((0, 0.80, 0.0), (0.198, 0.120, 0.152)), PANTS, "hips", 0.016, 240)
    legs(m, r0=0.120, r1=0.092, baggy=0.006, end=0.22)
    m.add(rev((0.13, 0, 0), [(0.070, 0.42), (0.094, 0.42), (0.150, 0.165), (0.142, 0.152), (0.110, 0.170)], 0.006), PANTS, "shin_r", 0.0110, 420, mirror=True, tone=lambda p: 0.94 + 0 * p[:, 0])
    m.add(rev((0.13, 0, 0), [(0.130, 0.190), (0.146, 0.198), (0.1535, 0.170), (0.146, 0.156)], 0.003), ACCENT, "shin_r", 0.0090, 420, mirror=True)
    boots(m, s=0.94, top=0.26, cuff=False, strap=False)
    # Sleeves with a white race stripe, driving gloves.
    ax = 0.282
    f = arms(m, (0.246, 1.215), (0.270, 1.022), (ax, 0.905), (0.090, 0.076, 0.072))
    m.add(both(f.grow(0.004), band(1.095, 1.128, (0.15, 0))) | both(f.grow(0.004), band(1.045, 1.062, (0.15, 0))), TRIM, "arm_r", 0.0085, 620, mirror=True, group="arm")
    m.add(rev((ax, 0, 0), [(0.050, 0.862), (0.074, 0.858), (0.084, 0.910), (0.076, 0.918), (0.050, 0.912)], 0.005), LEATHER, "fore_r", 0.0090, 300, mirror=True, group="arm")
    hands(m, (ax, 0.772), right="loose", left="loose", s=0.94)
    glove = both(fist((ax, 0.772, 0), s=0.94).grow(0.007), above(0.783, (-0.10, 0)))
    m.add(glove, LEATHER, "hand_r", 0.0080, 420, mirror=True, group="arm")
    # Head.
    cy = 1.665
    add_head(m, head_shape(cy, w=0.965, jaw=0.90, cheek=1.02, nose=0.84, nose_up=0.008, neck=(1.32, 0.072)), cy)
    C, R = scalp(cy, 0.965)
    dome = ell(C, R)
    S = lambda *rows_, r, flat=0.55: strand(C, R, rows_, r, flat)
    m.add(both(dome.grow(0.018), above(1.665, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 560, tone=lambda p: 0.74 + 0 * p[:, 0])
    back_ = []
    for k, a in enumerate((-52, -30, -8, 14, 36, 58, 82, 106, 132, 158, 186, 212, 238, 262, 286)):
        aa = a if a <= 180 else a - 360
        e0 = 48 if abs(aa) < 60 else (16 if abs(aa) < 110 else -18)
        back_.append(S((aa, e0, 1.02), (aa * 1.10, e0 + 18, 1.13), (aa * 1.35 if abs(aa) < 90 else aa, 62, 1.13), (175, 48, 1.12), r=[0.022, 0.064, 0.058, 0.034]))
    m.add(U(*back_, k=0.006), HAIR, "head", 0.0108, 2000, tone=clumps(back_, 0.09, 5, 0.96), crease=50)
    fr = [S((14, 56, 1.06), (-10, 42, 1.24), (-34, 22, 1.26), (-54, -2, 1.18), r=[0.024, 0.056, 0.046, 0.004]), S((18, 56, 1.06), (26, 42, 1.22), (44, 24, 1.24), (60, 2, 1.18), r=[0.024, 0.052, 0.042, 0.004]),
          S((-60, 34, 1.04), (-70, 14, 1.15), (-74, -10, 1.14), (-66, -34, 1.12), r=[0.022, 0.040, 0.030, 0.004]), S((62, 34, 1.04), (72, 14, 1.15), (76, -10, 1.14), (68, -34, 1.12), r=[0.022, 0.040, 0.030, 0.004])]
    m.add(U(*fr, k=0.005), HAIR, "head", 0.0095, 1000, tone=clumps(fr, 0.08, 4, 1.02), crease=50)
    m.add(tor((0.02, 1.885, 0.285), 0.046, 0.018, "z", (-35, 0, 0)), EXTRA, "head", 0.0085, 260)
    tailp = [lock([(0.02, 1.875, 0.275), (0.055 + dx * 0.6, 1.950 + dy, 0.390), (0.135 + dx, 1.880 + dy, 0.540), (0.150 + dx * 1.4, 1.730 + dy, 0.660), (0.215 + dx * 1.8, 1.620 + dy * 1.8, 0.770)], [0.036, 0.074, 0.076, 0.050, 0.004], 0.8, (1, 0.4, 0), 18) for dx, dy in ((0, 0), (-0.050, -0.022), (0.045, -0.040), (-0.010, 0.040))]
    m.add(U(*tailp, k=0.008), HAIR, "pony", 0.0110, 1500, tone=clumps(tailp, 0.10, 3, 1.0), crease=50)
    # Goggles pushed up on the brow.
    strap_ = both(dome.grow(0.052), band(1.862, 1.892, (0, -0.10)), k=0.005)
    m.add(cut(strap_, dome.grow(0.01)), LEATHER, "head", 0.0095, 620)
    for s_ in (1, -1):
        g = np.array((s_ * 0.084, 1.888, -0.252))
        rt = (-32, -s_ * 16, 0)
        m.add(cyl(tuple(g), 0.066, 0.026, 0.010, "z", rt), LEATHER, "head", 0.0085, 320, tone=lambda p: 0.8 + 0 * p[:, 0])
        o = turn((0, 0, -0.026), rt)
        m.add(tor(tuple(g + o), 0.058, 0.0105, "z", rt), BRASS, "head", 0.0070, 420)
        m.add(cyl(tuple(g + o * 1.05), 0.052, 0.006, 0.004, "z", rt), STEEL, "head", 0.0070, 160)
    m.add(ell((0.283, 1.590, 0.010), 0.0135), BRASS, "head", 0.0055, 100, mirror=True)
    m.bake().save()


# ------------------------------------------------------------------ Tamsin the Shipwright
def tamsin():
    """Broad shoulders, sawdust and a hammer: overalls, tool belt, headwrap, heavy braids."""
    m = Model("tamsin", body_joints(sh=(0.284, 1.225), elbow=1.020, hand=0.765, wrist_x=0.325, neck=1.395,
                                    extra={"tail": ("hips", (0, 0.86, 0.10)), "braid": ("head", (0, 1.52, 0.0))}))
    rows = [(0.74, 0.246, 0.200, 0.006), (0.84, 0.240, 0.186, 0.0), (0.95, 0.240, 0.178), (1.08, 0.262, 0.186), (1.19, 0.276, 0.182), (1.265, 0.226, 0.148, 0.008), (1.330, 0.120, 0.100, 0.012)]
    body = loft(rows, 0.02, 2.25)
    m.add(body, SHIRT, "chest", 0.0130, 700, tone=lambda p: 0.92 + 0.08 * sm(0.8, 1.2, p[:, 1]))
    col = loft([(1.262, 0.206, 0.150, 0.008), (1.305, 0.172, 0.140, 0.012), (1.352, 0.120, 0.110, 0.014)], 0.006, 2.0)
    m.add(cut(cut(col.grow(0.010), body.grow(-0.025)), F(lambda p: np.maximum(np.abs(p[:, 0]) - 0.006 - 0.085 * sm(1.22, 1.36, p[:, 1]), p[:, 2])), 0.008), SHIRT, "chest", 0.0095, 620, crease=30, tone=lambda p: 1.08 + 0 * p[:, 0])
    # Overalls: bib in front, crossed straps behind.
    bibf = outline([(-0.150, 1.150), (0.150, 1.150), (0.168, 1.03), (0.300, 0.925), (0.300, 0.70), (-0.300, 0.70), (-0.300, 0.925), (-0.168, 1.03)])
    bibb = outline([(-0.300, 0.925), (0.300, 0.925), (0.300, 0.70), (-0.300, 0.70)])
    shell_ = body.grow(0.018)
    ov = both(shell_, F(lambda p: np.where(p[:, 2] < 0.0, bibf(p), bibb(p))), k=0.006)
    m.add(cut(ov, body.grow(-0.012)), COAT, "chest", 0.0105, 1500, crease=30, tone=lambda p: 0.9 + 0.1 * sm(0.8, 1.1, p[:, 1]))
    pk = both(both(body.grow(0.030), outline([(-0.085, 1.100), (0.085, 1.100), (0.080, 0.975), (0, 0.955), (-0.080, 0.975)]), k=0.005), front(-0.05))
    m.add(cut(pk, body.grow(0.004)), COAT, "chest", 0.0090, 300, crease=30, tone=lambda p: 1.2 + 0 * p[:, 0])
    for x in (1, -1):
        q0 = on(shell_, x * 0.118, 1.140)
        q1 = hit(shell_, (x * 0.140, 1.7, 0.0), (0, -1, 0))
        qb = [hit(shell_, (x * bx, by, 0.9), (0, 0, -1)) for bx, by in ((0.100, 1.18), (0.0, 1.06), (-0.095, 0.93))]
        m.ribbon([tuple(q0 + (0, -0.02, -0.007)), tuple(on(shell_, x * 0.130, 1.215) + (0, 0.01, -0.006)), tuple(q1 + (0, 0.008, 0))] + [tuple(b_ + (0, 0, 0.007)) for b_ in qb], [0.026] * 6,
                 [(0, 0.2, -1), (0, 0.6, -0.8), (0, 1, 0), (0, 0.4, 1), (0, 0, 1), (0, 0, 1)], COAT, "chest", 0.014, 26, tone=lambda p: 1.12 + 0 * p[:, 0])
        m.add(box(tuple(q0 + (0, -0.012, -0.018)), (0.026, 0.024, 0.008), 0.006), BRASS, "chest", 0.0065, 140)
    # Tool belt.
    belt = both(body.grow(0.034), band(0.790, 0.850), k=0.006)
    m.add(cut(belt, body.grow(-0.01)), LEATHER, "hips", 0.0110, 560)
    buckle(m, belt, 0.820, 0.050, 0.040)
    for x, w in ((0.235, 0.048), (-0.225, 0.056)):
        m.add(box((x, 0.745, -0.110), (w, 0.070, 0.040), 0.016, (0, x * -190, 0)), LEATHER, "hips", 0.0100, 320, tone=lambda p: 1.2 + 0 * p[:, 0])
    m.add(cap((-0.245, 0.77, -0.108), (-0.262, 0.905, -0.118), 0.0135, 0.0165) | cap((0.225, 0.77, -0.115), (0.222, 0.890, -0.125), 0.0125, 0.0150), EXTRA, "hips", 0.0080, 260)
    m.add(cap((-0.205, 0.77, -0.125), (-0.205, 0.885, -0.138), 0.0085) | box((0.258, 0.850, -0.104), (0.012, 0.052, 0.005), 0.003, (0, -40, 0)), STEEL, "hips", 0.0065, 220)
    # Trousers with a knee patch, work boots.
    m.add(ell((0, 0.79, 0.0), (0.226, 0.130, 0.176)), COAT, "hips", 0.016, 260, tone=lambda p: 0.9 + 0 * p[:, 0])
    legs(m, 0.138, r0=0.140, r1=0.116, slot=COAT, baggy=0.012)
    m.add(both(both(cap((0.138, 0.55, 0), (0.138, 0.30, 0), 0.136, 0.128), box((0.138, 0.445, -0.12), (0.062, 0.066, 0.08), 0.01), k=0.006), front(-0.06)), ACCENT, bend("leg_r", "shin_r", 0.41, 0.06), 0.0095, 260)
    boots(m, 0.138, s=1.04, top=0.38, strap=True)
    # Rolled sleeves, strong bare forearms, wrist wraps.
    ax = 0.325
    m.add(U(cap((0.284, 1.225, 0), (0.310, 1.060, 0), 0.104, 0.092)).plus(lambda p: -0.007 * np.sin(p[:, 1] * 74 + p[:, 2] * 16) * sm(1.18, 1.08, p[:, 1])), SHIRT, "arm_r", 0.0125, 380, mirror=True, group="arm")
    m.add(rev((0.314, 0, 0), [(0.066, 1.020), (0.108, 1.014), (0.114, 1.068), (0.102, 1.080), (0.066, 1.074)], 0.008), SHIRT, bend("arm_r", "fore_r", 1.02, 0.03), 0.0100, 320, mirror=True, group="arm", tone=lambda p: 1.08 + 0 * p[:, 0])
    arms(m, (0.300, 1.11), (0.316, 1.020), (ax, 0.86), (0.074, 0.076, 0.050), SKIN, 380, 0.0, 0.0110)
    m.add(rev((ax, 0, 0), [(0.040, 0.852), (0.056, 0.850), (0.064, 0.915), (0.040, 0.918)], 0.004).plus(lambda p: -0.0025 * np.sin(p[:, 1] * 230 + p[:, 0] * 30)), LEATHER, "fore_r", 0.0080, 420, mirror=True, group="arm")
    hands(m, (ax, 0.770), right="fist", left="loose", s=1.04)
    # A shipwright's hammer in the right hand, head forward along -z.
    hx, hy = ax, 0.770
    m.add(cap((hx, hy, 0.10), (hx, hy, -0.300), 0.0175, 0.0150), EXTRA, "hand_r", 0.0085, 260, group="arm")
    m.add(U(box((hx, hy + 0.010, -0.320), (0.030, 0.070, 0.032), 0.008), cyl((hx, hy - 0.072, -0.320), 0.038, 0.020, 0.006), k=0.012) | ext((hx, hy + 0.110, -0.320), [(-0.030, -0.045), (0.030, -0.045), (0.016, 0.050), (-0.024, 0.050)], 0.024, 0.004, "x"), STEEL, "hand_r", 0.0085, 420, group="arm")
    # Head.
    cy = 1.670
    add_head(m, head_shape(cy, w=0.99, jaw=0.98, cheek=1.06, nose=1.06, nose_w=1.16, neck=(1.32, 0.084)), cy)
    C, R = scalp(cy, 0.99)
    dome = ell(C, R)
    m.add(both(dome.grow(0.014), above(1.665, (0, -0.95)), k=0.02), HAIR, "head", 0.0130, 460, tone=lambda p: 0.8 + 0 * p[:, 0])
    # Headwrap tied high at the front.
    wrapf = both(dome.grow(0.052), above(1.822, (0, -0.42)), k=0.012).plus(lambda p: -0.007 * np.sin(p[:, 1] * 70 - np.abs(p[:, 0]) * 46 + p[:, 2] * 30))
    m.add(cut(wrapf, dome.grow(0.004)), TOP, "head", 0.0115, 1700, tone=lambda p: 0.88 + 0.16 * sm(1.80, 2.0, p[:, 1]))
    m.add(cut(both(dome.grow(0.060), band(1.826, 1.866, (0, -0.42)), k=0.006), dome.grow(0.01)), EXTRA2, "head", 0.0100, 560)
    k0 = np.array((0.030, 1.985, -0.225))
    m.add(U(ell(tuple(k0), (0.044, 0.040, 0.038)), lock([tuple(k0), tuple(k0 + (0.085, 0.060, -0.010)), tuple(k0 + (0.150, 0.045, 0.015))], [0.022, 0.044, 0.022], 0.42, (0, 0.5, -1), 10), lock([tuple(k0), tuple(k0 + (-0.080, 0.070, -0.010)), tuple(k0 + (-0.140, 0.080, 0.015))], [0.022, 0.042, 0.020], 0.42, (0, 0.5, -1), 10), k=0.010), TOP, "head", 0.0092, 620, tone=lambda p: 1.08 + 0 * p[:, 0])
    edge_ = [strand(C, R, ((a, 36, 1.02), (a + (6 if a > 0 else -6), 25, 1.10), (a + (13 if a > 0 else -13), 14, 1.10)), [0.024, 0.036, 0.006]) for a in (-52, -32, -12, 10, 30, 50)]
    m.add(U(*edge_, k=0.004), HAIR, "head", 0.0090, 560, tone=clumps(edge_, 0.12, 4, 1.1))
    sway = lambda p: (lambda t: {"braid": t, "head": 1 - t})(sm(1.56, 1.30, p[:, 1]))
    for s_ in (1, -1):
        path = [(s_ * 0.262, 1.700, 0.090), (s_ * 0.292, 1.560, 0.060), (s_ * 0.262, 1.420, -0.060), (s_ * 0.212, 1.290, -0.165), (s_ * 0.180, 1.150, -0.215), (s_ * 0.172, 1.030, -0.225)]
        br = braid(path, 0.072, 14, (1, 0, 0), 0.74)
        m.add(U(*br, k=0.006), HAIR, sway, 0.0105, 1300, tone=clumps(br, 0.12, 4, 1.1), crease=50)
        m.add(tor((s_ * 0.172, 1.010, -0.225), 0.036, 0.013, "y") | tor((s_ * 0.200, 1.245, -0.187), 0.056, 0.011, "y", (20, 0, 0)), BRASS, sway, 0.0075, 420)
        m.add(ell((s_ * 0.172, 0.978, -0.225), (0.030, 0.034, 0.028)), HAIR, "braid", 0.0090, 160)
    # A pencil behind the ear.
    m.add(cap((0.288, 1.720, 0.080), (0.262, 1.752, -0.110), 0.0095), BRASS, "head", 0.0068, 160)
    m.add(cap((0.262, 1.752, -0.110), (0.259, 1.756, -0.135), 0.0095, 0.002), DARK, "head", 0.0050, 80)
    m.add(tor((0.295, 1.580, 0.012), 0.026, 0.0065, "x"), BRASS, "head", 0.0060, 220, mirror=True)
    m.bake().save()


# ------------------------------------------------------------------ Nyx
def nyx():
    """The night merchant: a star-sewn cloak, a hood with two points, two yellow eyes."""
    m = Model("nyx", body_joints(sh=(0.226, 1.150), elbow=0.955, hand=0.708, wrist_x=0.262, hip=(0.11, 0.62), knee=0.35, neck=1.300, chest=0.88, hips=0.70,
                                 extra={"tail": ("hips", (0, 0.70, 0.14)), "lamp": ("hand_r", (0.262, 0.680, 0.0)), "cat": ("hips", (0, 0.40, 0.25))}))
    ragged = lambda a: 0.050 + 0.030 * np.abs(np.sin(a * 4.5 + 0.4)) + 0.018 * np.abs(np.sin(a * 9.5))
    fold = lambda a, y: 0.026 * sm(1.0, 0.1, y) * np.cos(a * 9 + 0.2)
    rows = [(0.02, 0.400, 0.385, 0.060), (0.25, 0.350, 0.330, 0.046), (0.55, 0.292, 0.268, 0.030), (0.82, 0.252, 0.222, 0.014), (1.02, 0.246, 0.200, 0.004), (1.15, 0.244, 0.182, 0.004), (1.23, 0.196, 0.152, 0.010), (1.30, 0.118, 0.110, 0.012)]
    solid = loft(rows, 0.012, 2.1, fold)
    cloak = F(lambda p: np.maximum(solid(p), (ragged(np.arctan2(p[:, 0], -p[:, 2])) - p[:, 1]) * 0.7))
    gap = lambda y: 0.004 + 0.105 * sm(1.10, 0.15, y)
    opening = F(lambda p: np.maximum(np.abs(p[:, 0]) - gap(p[:, 1]), p[:, 2]))
    sway = lambda p: (lambda t, u: {"tail": t, "hips": (1 - t) * (1 - u), "chest": (1 - t) * u})(0.7 * sm(0.70, 0.08, p[:, 1]), sm(0.75, 0.95, p[:, 1]))
    m.add(cut(cut(cloak, solid.grow(-0.030)), opening, 0.012), COAT, sway, 0.0145, 2300, tone=lambda p: 0.78 + 0.26 * sm(0.05, 1.1, p[:, 1]))
    m.add(cut(cut(F(lambda p: np.maximum(solid.grow(-0.026)(p), (ragged(np.arctan2(p[:, 0], -p[:, 2])) + 0.012 - p[:, 1]) * 0.7)), solid.grow(-0.050)), opening, 0.010), TRIM, sway, 0.0145, 900)
    # What is under it: dark tunic, belt of bottles, soft boots.
    tunic = loft([(0.42, 0.200, 0.180, 0.01), (0.70, 0.185, 0.160), (0.95, 0.185, 0.150), (1.15, 0.180, 0.140), (1.26, 0.10, 0.09, 0.01)], 0.02, 2.1)
    m.add(tunic, SHIRT, "hips", 0.0150, 420)
    m.add(both(tunic.grow(0.014), band(0.680, 0.720), k=0.005), LEATHER, "hips", 0.0110, 360)
    m.add(cap((0.035, 0.625, -0.185), (0.035, 0.600, -0.190), 0.026) | cap((0.035, 0.655, -0.185), (0.035, 0.675, -0.183), 0.011), EXTRA, "hips", 0.0080, 260)
    m.add(cap((-0.035, 0.630, -0.185), (-0.035, 0.600, -0.190), 0.024) | cap((-0.035, 0.655, -0.185), (-0.035, 0.675, -0.183), 0.010), ACCENT, "hips", 0.0080, 240)
    legs(m, 0.10, 0.35, 0.62, 0.092, 0.080, end=0.20)
    boots(m, 0.10, 0.35, 0.86, top=0.22, cuff=False, strap=False)
    # Stars sewn into the cloth, and a moon for a clasp.
    st = []
    rng = np.random.default_rng(8)
    for k in range(26):
        a = (k * 2.39996) % math.tau
        y = 0.16 + 0.92 * ((k * 0.7549 + 0.21 * (k % 4)) % 1.0)
        if abs((a + math.pi) % math.tau - math.pi) < 0.42 and y < 1.0:
            a += 0.8
        o = np.array([math.sin(a), 0, -math.cos(a)])
        q = hit(solid, np.array((0, y, 0.03)) + o * 0.9, -o)
        r = 0.016 + 0.018 * rng.random()
        st.append(star(tuple(q + o * 0.002), r, 0.006, 4 if k % 3 else 5, 0.32, 0.3 * k, (0, -math.degrees(a), 0)))
    m.add(U(*st), BRASS, sway, 0.0060, 2600)
    q = on(solid, 0.0, 1.165)
    m.add(both(cyl((0, 1.165, q[2] - 0.004), 0.048, 0.010, 0.004, "z"), F(lambda p: 0.038 - np.hypot(p[:, 0] - 0.024, p[:, 1] - 1.175))), BRASS, "chest", 0.0055, 320)
    # Arms come out from under the cloak.
    ax = 0.262
    arms(m, (0.226, 1.130), (0.250, 0.955), (ax, 0.838), (0.082, 0.068, 0.066), COAT, 420, 0.007)
    m.add(rev((ax, 0, 0), [(0.048, 0.800), (0.070, 0.796), (0.078, 0.850), (0.050, 0.854)], 0.005), LEATHER, "fore_r", 0.0088, 280, mirror=True, group="arm")
    hands(m, (ax, 0.712), right="loose", left="open", s=0.92, slot=DARK)
    # Lantern hung from the right fist.
    lx, ly = ax, 0.545
    L = lambda y: ly + y
    m.add(tor((lx, L(0.128), 0), 0.030, 0.0070, "z") | rev((lx, 0, 0), [(0, L(0.105)), (0.022, L(0.103)), (0.066, L(0.070)), (0.070, L(0.055)), (0, L(0.055))], 0.004) | rev((lx, 0, 0), [(0, L(-0.085)), (0.066, L(-0.085)), (0.070, L(-0.060)), (0, L(-0.060))], 0.004)
          | cap((lx + 0.052, L(-0.07), 0.0), (lx + 0.052, L(0.06), 0.0), 0.0060) | cap((lx - 0.052, L(-0.07), 0.0), (lx - 0.052, L(0.06), 0.0), 0.0060) | cap((lx, L(-0.07), 0.052), (lx, L(0.06), 0.052), 0.0060) | cap((lx, L(-0.07), -0.052), (lx, L(0.06), -0.052), 0.0060), STEEL, "lamp", 0.0072, 1200, group="lamp")
    m.add(ell((lx, L(-0.005), 0), (0.036, 0.050, 0.036)), EXTRA2, "lamp", 0.0085, 200, group="lamp")
    # Head: a shadow with eyes, deep inside the hood.
    cy = 1.570
    add_head(m, head_shape(cy, w=0.94, jaw=0.90, cheek=0.95, nose=0.62, nose_w=1.2, ears=False, neck=(1.22, 0.070)), cy, lo=1.20)
    C, R = scalp(cy, 0.94)
    dome = ell((0, cy + 0.045, 0.040), (0.312, 0.322, 0.330))
    hood = U(dome, ell((0, cy - 0.180, 0.060), (0.215, 0.150, 0.215)), k=0.09)
    ears = [lock([(s_ * 0.165, cy + 0.235, 0.020), (s_ * 0.212, cy + 0.345, 0.030), (s_ * 0.262, cy + 0.455, 0.055)], [0.098, 0.062, 0.006], 0.55, (s_ * 0.25, 0.1, -1), 12) for s_ in (1, -1)]
    drape = lock([(0, cy + 0.10, 0.30), (0.015, cy - 0.06, 0.385), (0.03, cy - 0.25, 0.400), (0.01, cy - 0.40, 0.420)], [0.120, 0.100, 0.060, 0.004], 0.7, (0, 0.2, 1), 14)
    hood = U(U(hood, *ears, k=0.045), drape, k=0.07)
    hole = ell((0, cy - 0.010, -0.300), (0.232, 0.232, 0.225))
    m.add(cut(cut(hood, hood.grow(-0.030)), hole, 0.014), COAT, "head", 0.0120, 2600, tone=lambda p: 0.90 + 0.18 * sm(1.4, 1.95, p[:, 1]))
    rim = F(lambda p: np.hypot(np.maximum(hood.grow(0.004)(p), -0.012), hole(p)) - 0.0145)
    m.add(both(rim, front(0.02)), TRIM, "head", 0.0092, 900)
    # A tail that may or may not be part of the costume.
    m.add(lock([(0, 0.40, 0.22), (0.05, 0.27, 0.40), (0.02, 0.30, 0.56), (-0.05, 0.44, 0.62), (-0.03, 0.56, 0.58)], [0.030, 0.034, 0.034, 0.033, 0.022], n=20), DARK, "cat", 0.0100, 460)
    m.bake().save()


# ------------------------------------------------------------------ Marlo
def marlo():
    """Champion of the ring: mountainous arms, handlebar moustache, a very large belt."""
    m = Model("marlo", body_joints(sh=(0.405, 1.310), elbow=1.045, hand=0.765, wrist_x=0.500, hip=(0.150, 0.70), knee=0.39, neck=1.460, chest=1.00, hips=0.78,
                                   extra={"tail": ("hips", (0, 0.80, 0.16)), "knot": ("head", (0, 1.83, 0.29))}))
    rows = [(0.78, 0.262, 0.212, 0.0), (0.90, 0.286, 0.232, -0.006), (1.04, 0.342, 0.262, -0.008), (1.18, 0.392, 0.276, -0.004), (1.30, 0.392, 0.246, 0.006), (1.385, 0.292, 0.186, 0.016), (1.455, 0.150, 0.124, 0.018)]
    trunk = loft(rows, 0.02, 2.25)
    pec = ell((0.142, 1.215, -0.190), (0.160, 0.112, 0.100), (0, 0, -8)).sym()
    abs_ = U(*[ell((0.056, y, -0.200), (0.058, 0.044, 0.040)).sym() for y in (1.040, 0.960, 0.885)])
    traps = ell((0.205, 1.385, 0.012), (0.215, 0.075, 0.110), (0, 0, -22)).sym()
    body = U(U(U(trunk, traps, k=0.05), pec, k=0.050), abs_, k=0.034)
    m.add(body, SKIN, "chest", 0.0135, 1700)
    m.add(both(body.grow(0.003), cyl((0.150, 1.180, -0.3), 0.017, 0.2, 0.0, "z")), SKIN, "chest", 0.0062, 100, mirror=True, tone=lambda p: 0.72 + 0 * p[:, 0])
    # Ink: a rolling wave across the chest and an anchor on the arm.
    ink = []
    for k in range(3):
        cx = 0.105 + k * 0.085
        pts = [(cx - 0.050, 1.300), (cx - 0.012, 1.345), (cx + 0.030, 1.322), (cx + 0.022, 1.290), (cx - 0.002, 1.300)]
        ink.append(U(*[cap((a_[0], a_[1], -0.9), (b_[0], b_[1], -0.9), 0.0085) for a_, b_ in zip(pts, pts[1:])]))
    flat = lambda f: F(lambda p: f(np.stack((p[:, 0], p[:, 1], np.full(len(p), -0.9)), 1)))
    m.add(both(both(body.grow(0.003), flat(U(*ink))), front(0.0)), EXTRA, "chest", 0.0062, 1500)
    # Trousers: huge, striped, tucked into boxing boots.
    m.add(ell((0, 0.765, 0.0), (0.282, 0.160, 0.226)), PANTS, "hips", 0.0165, 300)
    lg = U(cap((0.140, 0.72, 0.005), (0.158, 0.43, -0.006), 0.166, 0.160), cap((0.158, 0.43, -0.006), (0.155, 0.300, 0.0), 0.160, 0.112), k=0.04).plus(lambda p: -0.012 * np.cos(np.arctan2(p[:, 0] - 0.15, p[:, 2]) * 9))
    skin_ = bend("leg_r", "shin_r", 0.39, 0.07)
    m.add(lg, PANTS, skin_, 0.0140, 900, mirror=True)
    boots(m, 0.155, s=1.10, top=0.33, cuff=False, strap=True)
    m.add(rev((0.155, 0, 0), [(0.08, 0.300), (0.118, 0.296), (0.122, 0.340), (0.08, 0.344)], 0.006), WHITE, "shin_r", 0.0100, 260, mirror=True)
    # Sash and the belt of the ring.
    sash = both(trunk.grow(0.024), band(0.775, 0.905), k=0.008).plus(lambda p: -0.006 * np.sin(p[:, 1] * 110 + p[:, 0] * 8))
    m.add(sash, ACCENT, "hips", 0.0110, 760)
    m.add(cut(both(trunk.grow(0.044), band(0.805, 0.878), k=0.006), trunk.grow(0.0)), LEATHER, "hips", 0.0110, 560)
    zc = on(trunk.grow(0.040), 0.0, 0.842)[2]
    m.add(cyl((0, 0.842, zc - 0.006), 0.118, 0.018, 0.010, "z"), BRASS, "hips", 0.0095, 520)
    m.add(tor((0, 0.842, zc - 0.024), 0.098, 0.0095, "z"), BRASS, "hips", 0.0080, 420, tone=lambda p: 1.16 + 0 * p[:, 0])
    m.add(star((0, 0.842, zc - 0.026), 0.066, 0.010, 5, 0.46), WHITE, "hips", 0.0070, 260)
    for x in (0.172, -0.172):
        q = on(trunk.grow(0.044), x, 0.842)
        m.add(box((x, 0.842, q[2] - 0.004), (0.044, 0.044, 0.014), 0.012, (0, -x * 200, 0)), BRASS, "hips", 0.0085, 220)
    m.add(ell((-0.255, 0.830, 0.105), (0.040, 0.040, 0.036)), ACCENT, "hips", 0.0095, 160)
    m.ribbon([(-0.262, 0.825, 0.120), (-0.300, 0.730, 0.170), (-0.305, 0.610, 0.180), (-0.330, 0.500, 0.200)], [0.020, 0.052, 0.058, 0.048], (-0.7, 0.2, 0.7), ACCENT, "tail", 0.014, 14)
    # Arms like bollards.
    ax, el = 0.500, 1.045
    arm = U(ell((0.412, 1.312, 0.0), (0.138, 0.132, 0.132)), cap((0.418, 1.290, 0), (0.468, el + 0.02, 0), 0.118, 0.098), ell((0.440, 1.185, -0.042), (0.104, 0.110, 0.098)), cap((0.468, el + 0.02, 0), (ax, 0.860, 0), 0.098, 0.066), ell((0.480, 0.985, -0.006), (0.108, 0.095, 0.102)), k=0.05)
    m.add(arm, SKIN, bend("arm_r", "fore_r", el, 0.055), 0.0135, 1000, mirror=True, group="arm")
    anchor = U(cap((0.9, 1.285, 0), (0.9, 1.205, 0), 0.0085), cap((0.9, 1.262, -0.028), (0.9, 1.262, 0.028), 0.0075), tor((0.9, 1.298, 0), 0.014, 0.0065, "x"), lock([(0.9, 1.232, -0.046), (0.9, 1.206, -0.026), (0.9, 1.200, 0), (0.9, 1.206, 0.026), (0.9, 1.232, 0.046)], [0.0065, 0.0085, 0.0085, 0.0085, 0.0065], n=12))
    m.add(both(both(arm.grow(0.0035), F(lambda p: anchor(np.stack((np.full(len(p), 0.9), p[:, 1], p[:, 2]), 1)))), F(lambda p: 0.46 - p[:, 0])), EXTRA, "arm_r", 0.0062, 620, group="arm")
    m.add(rev((ax - 0.004, 0, 0), [(0.052, 0.838), (0.078, 0.834), (0.094, 0.930), (0.056, 0.934)], 0.005).plus(lambda p: -0.0032 * np.sin(p[:, 1] * 210 + p[:, 0] * 40)), WHITE, "fore_r", 0.0085, 620, mirror=True, group="arm")
    hands(m, (ax, 0.768), right="loose", left="loose", s=1.32)
    # Head.
    cy = 1.755
    add_head(m, head_shape(cy, w=0.99, jaw=1.14, chin=1.30, cheek=1.02, nose=1.36, nose_w=1.22, neck=(1.38, 0.118)), cy, lo=1.38)
    C, R = scalp(cy, 0.99)
    dome = ell(C, R)
    m.add(both(dome.grow(0.010), above(cy + 0.080, (0, -0.80)), k=0.015), HAIR, "head", 0.0125, 520, tone=lambda p: 0.8 + 0 * p[:, 0])
    ring = both(dome.grow(0.034), band(1.835, 1.900, (0, -0.10)), k=0.006)
    m.add(cut(ring, dome.grow(-0.01)), ACCENT, "head", 0.0110, 560)
    m.add(ell((0, 1.842, 0.325), (0.046, 0.036, 0.030)), ACCENT, "head", 0.0090, 160)
    m.ribbon([(0.01, 1.840, 0.332), (0.060, 1.760, 0.390), (0.080, 1.650, 0.405), (0.120, 1.560, 0.430)], [0.012, 0.040, 0.044, 0.030], (0.3, 0.4, 1), ACCENT, "knot", 0.012, 12)
    m.ribbon([(-0.01, 1.840, 0.332), (-0.070, 1.780, 0.380), (-0.095, 1.690, 0.400), (-0.090, 1.610, 0.410)], [0.012, 0.038, 0.042, 0.028], (-0.3, 0.4, 1), ACCENT, "knot", 0.012, 12)
    S = lambda *rows_, r, flat=0.6: strand(C, R, rows_, r, flat)
    top = [S((s_ * 8 + d, 52 + k * 4, 1.0), (s_ * 10 + d, 72, 1.24), (180 - s_ * 30, 74, 1.34), (180 - s_ * 14, 44, 1.30), r=[0.040, 0.066, 0.052, 0.006]) for k, (s_, d) in enumerate(((1, 0), (-1, 0), (1, 18), (-1, -18)))]
    m.add(U(*top, k=0.007), HAIR, "head", 0.0105, 1000, tone=clumps(top, 0.09, 4, 1.0, lambda p: 0.2 * sm(2.0, 2.12, p[:, 1])), crease=50)
    burns = [lock([(s_ * 0.262, 1.780, -0.055), (s_ * 0.264, 1.690, -0.085), (s_ * 0.246, 1.610, -0.118)], [0.030, 0.040, 0.010], 0.5, (s_, 0, -0.5), 10) for s_ in (1, -1)]
    m.add(U(*burns), HAIR, "head", 0.0090, 420)
    tash = [lock([(s_ * 0.004, 1.690, -0.318), (s_ * 0.066, 1.692, -0.334), (s_ * 0.140, 1.648, -0.304), (s_ * 0.206, 1.662, -0.252), (s_ * 0.226, 1.725, -0.228), (s_ * 0.188, 1.748, -0.246)], [0.022, 0.040, 0.034, 0.021, 0.013, 0.005], 0.85, (0, 0.2, -1), 22) for s_ in (-1, 1)]
    m.add(U(*tash, k=0.004), HAIR, "head", 0.0085, 1000, tone=lambda p: 1.05 + 0 * p[:, 0])
    m.add(U(*[lock([(s_ * 0.040, cy + 0.082, -0.268), (s_ * 0.105, cy + 0.112, -0.270), (s_ * 0.178, cy + 0.092, -0.222)], [0.019, 0.024, 0.006], 0.8, (0, 0, -1), 10) for s_ in (-1, 1)]), HAIR, "head", 0.0078, 420)
    m.add(tor((0.296, cy - 0.080, 0.012), 0.024, 0.0070, "x"), BRASS, "head", 0.0060, 200)
    m.bake().save()


CAST = (brine, pell, wren, quill, tess, tamsin, nyx, marlo)


if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("TOWNSFOLK DONE")
