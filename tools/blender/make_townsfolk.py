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


CAST = (brine, pell, wren)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("TOWNSFOLK DONE")
