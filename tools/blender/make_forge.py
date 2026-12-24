# The smithy on Clinker's Rock, and the Underforge beneath Emberwick with what still
# runs it (see sdfkit.py).
#   blender -b --python make_forge.py -- --only clinker,foreman
# Machine slots: 0 plate, 1 copper, 2 black iron, 3 timber, 4 dark timber, 5 fire, 7 red paint,
# 8 brass, 9 lens, 10 ink, 11 steel, 15 enamel. Scenery slots are dress.gd's.
import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from make_people import *
from make_townsfolk import scalp
from make_beasts import flat, tone, chunk
from make_crew import brows
from make_dungeon import grain, rough, bolt
from make_finale import Raw
from sdfkit import _n

PLATE, COPPER_, BLACK, TIM, DTIM, FIRE, _6, PAINT_, BRS, LENS, INK_, STL = range(12)
ENAMEL = 15


# ------------------------------------------------------------------ Ma Clinker
def clinker():
    """Seventy, six foot, and hasn't heard a word since the big bell cracked. Leather
    apron, goggles shoved up, a hammer she calls Gerald."""
    m = person("clinker", body_joints(sh=(0.300, 1.250), elbow=1.040, hand=0.780, wrist_x=0.345, hip=(0.135, 0.74), knee=0.41, neck=1.420, chest=0.96, hips=0.78,
                                     extra={"tail": ("hips", (0, 0.86, -0.22)), "horn": ("hips", (-0.26, 0.86, 0.02))}))
    rows = [(0.72, 0.268, 0.226, 0.006), (0.84, 0.276, 0.234, -0.004), (0.97, 0.284, 0.236, -0.010), (1.10, 0.300, 0.228, -0.006), (1.22, 0.296, 0.192, 0.002), (1.300, 0.214, 0.146, 0.010), (1.350, 0.120, 0.106, 0.014)]
    fold = lambda a, y: 0.006 * np.cos(a * 7 + y * 12)
    body = loft(rows, 0.02, 2.2, fold)
    m.add(body, SHIRT, "chest", 0.0132, 760, tone=tone(0.84, 1.05, 0.75, 1.25))
    collar = both(loft([(1.285, 0.220, 0.156, 0.010), (1.365, 0.134, 0.120, 0.014)], 0.012, 2.0).grow(0.010), band(1.285, 1.362))
    m.add(cut(collar, cap((0, 1.2, 0.0), (0, 1.5, 0.0), 0.104)), TRIM, "chest", 0.0098, 320)
    # The apron: one hide, bib to shin, scorched at the hem.
    skin = coat_skin(0.50, 0.40, 0.84, 0.50, (0.86, 0.98))
    hide = loft([(0.36, 0.330, 0.300, 0.016), (0.56, 0.312, 0.280, 0.010), (0.76, 0.290, 0.250, 0.002), (0.95, 0.302, 0.258, -0.010), (1.10, 0.318, 0.250, -0.006), (1.24, 0.310, 0.212, 0.002)], 0.014, 2.2, lambda a, y: 0.012 * sm(0.75, 0.4, y) * np.cos(a * 6))
    side = lambda y: 0.235 + 0.040 * sm(0.95, 0.70, y) - 0.090 * sm(1.0, 1.18, y)
    front_ = F(lambda p: np.maximum(np.maximum(np.abs(p[:, 0]) - side(p[:, 1]), p[:, 2] + 0.02), 0.375 + 0.016 * np.sin(p[:, 0] * 30) + 0.010 * np.sin(p[:, 0] * 71) - p[:, 1]))
    m.add(both(hide.shell(0.026), front_, k=0.008), LEATHER, skin, 0.0122, 1500, tone=lambda p: 0.72 + 0.34 * sm(0.36, 0.62, p[:, 1]) + 0.05 * np.sin(p[:, 0] * 40 + p[:, 1] * 22))
    edge = F(lambda p: np.maximum(np.abs(np.abs(p[:, 0]) - side(p[:, 1]) + 0.016) - 0.007, p[:, 2] + 0.02))
    m.add(both(both(hide.grow(0.006).shell(0.036), edge), band(0.42, 1.21)), TRIM, skin, 0.0090, 620, tone=flat(0.9))
    pocket = both(both(hide.grow(0.012), box((0.0, 0.88, -0.3), (0.130, 0.066, 0.3), 0.010)), front(-0.05))
    m.add(cut(pocket, hide.grow(-0.012)), LEATHER, skin, 0.0092, 320, tone=flat(1.18))
    tools = [cap((x, 0.92, -0.268), (x * 1.06, 1.035, -0.276), 0.011, 0.009) for x in (-0.075, -0.03, 0.02, 0.07)]
    m.add(U(*tools, box((-0.03, 1.05, -0.277), (0.022, 0.016, 0.010), 0.004), ell((0.07, 1.045, -0.277), 0.017)), STEEL, skin, 0.0072, 320)
    straps = U(*[lock([(s * 0.150, 1.215, -0.198), (s * 0.175, 1.330, -0.060), (s * 0.150, 1.290, 0.130), (s * 0.060, 1.120, 0.226)], [0.022] * 4, 0.35, (0, 0.6, -1), 16) for s in (-1, 1)])
    m.add(straps, LEATHER, "chest", 0.0092, 560, tone=flat(0.8))
    m.add(U(*[ell((s * 0.150, 1.205, -0.222), 0.020) for s in (-1, 1)]), BRASS, "chest", 0.0075, 160)
    belt = both(body.grow(0.046), band(0.800, 0.852), k=0.005)
    m.add(cut(belt, body), DARK, "hips", 0.0110, 420)
    # Gerald, through a loop on the right hip.
    m.add(cap((0.318, 0.960, 0.030), (0.352, 0.560, 0.060), 0.019, 0.016), HAIR, "hips", 0.0095, 200, tone=flat(0.55))
    m.add(box((0.316, 0.985, 0.030), (0.046, 0.044, 0.098), 0.014, (0, 0, 5)), STEEL, "hips", 0.0105, 260, tone=tone(0.85, 1.2, 0.95, 1.03))
    # An ear trumpet on a cord. She has never once used it.
    m.add(lock([(-0.292, 0.880, -0.020), (-0.322, 0.760, -0.040), (-0.318, 0.650, -0.070), (-0.300, 0.585, -0.120)], [0.014, 0.018, 0.034, 0.066], n=16), BRASS, "horn", 0.0098, 420)
    m.add(tor((-0.296, 0.572, -0.136), 0.066, 0.009, "y", (38, 0, 8)), BRASS, "horn", 0.0080, 240, tone=flat(1.2))
    legs(m, 0.135, 0.41, 0.78, 0.140, 0.118, PANTS, 0.010, 0.28)
    boots(m, 0.140, 0.41, 1.06, 0.44, cuff=True, strap=True)
    # Sleeves rolled to the elbow, forearms like oars, one burnt and one inked, big gauntlet on the left.
    ax = 0.345
    up = cap((0.300, 1.250, 0), (0.330, 1.040, 0), 0.104, 0.092)
    m.add(up.plus(lambda p: -0.007 * np.sin(p[:, 1] * 74 + p[:, 2] * 18)), SHIRT, "arm_r", 0.0122, 460, mirror=True, group="arm")
    m.add(rev((0.330, 1.035, 0), [(0.066, -0.032), (0.108, -0.036), (0.114, 0.028), (0.070, 0.032)], 0.008, (0, 0, 6)), SHIRT, "arm_r", 0.0098, 320, mirror=True, group="arm", tone=flat(1.14))
    fo = U(cap((0.330, 1.035, 0), (ax, 0.865, 0), 0.080, 0.058), ell((0.338, 0.970, -0.004), (0.088, 0.082, 0.086)), k=0.03)
    m.add(fo, SKIN, bend("arm_r", "fore_r", 1.040, 0.04), 0.0114, 460, mirror=True, group="arm")
    hands(m, (ax, 0.780), right="fist", left="fist", s=1.16)
    glove = rev((-ax, 0, 0), [(0.050, 0.842), (0.078, 0.838), (0.104, 0.975), (0.082, 0.985)], 0.007)
    m.add(glove, LEATHER, "fore_l", 0.0095, 380, group="arm")
    # The head: a jaw you could shoe a horse on, goggles, a kerchief, white wire for hair.
    cy = 1.705
    add_head(m, head_shape(cy, w=1.03, jaw=1.16, chin=1.10, cheek=1.12, nose=1.18, nose_w=1.30, nose_up=0.000, neck=(1.36, 0.098)), cy, lo=1.34)
    C, R = scalp(cy, 1.03)
    dome = ell(C, R)
    m.add(both(dome.grow(0.016), above(cy + 0.00, (0, -0.95)), k=0.02), HAIR, "head", 0.0128, 460, tone=flat(0.86))
    g = np.random.default_rng(9)
    wire = []
    for k in range(34):
        a = math.radians(70 + 220 * k / 33.0)
        el = math.radians(-16 + 30 * g.random())
        d = np.array([math.sin(a) * math.cos(el), math.sin(el), -math.cos(a) * math.cos(el)])
        q = np.array(C) + d * np.array(R) * 1.02
        o = d + g.normal(0, 0.28, 3)
        wire.append(lock([tuple(q), tuple(q + o * 0.050 + (0, -0.018, 0)), tuple(q + o * 0.085 + (0, -0.052, 0))], [0.026, 0.020, 0.003], 0.6, tuple(d), 7))
    m.add(U(*wire, k=0.006), HAIR, "head", 0.0105, 1500, tone=clumps(wire, 0.14, 3, 1.0), crease=50)
    cloth = both(dome.grow(0.036), above(cy + 0.115, (0, -0.42)), k=0.010).plus(lambda p: -0.005 * np.sin(p[:, 0] * 40 + p[:, 2] * 46))
    m.add(cut(cloth, dome.grow(0.004)), ACCENT, "head", 0.0112, 900, tone=tone(0.86, 1.05, cy + 0.1, cy + 0.32))
    m.add(U(lock([(0.020, cy + 0.045, 0.285), (0.090, cy - 0.010, 0.345), (0.110, cy - 0.110, 0.355)], [0.022, 0.040, 0.008], 0.4, (0, 0.3, 1), 9), lock([(-0.020, cy + 0.045, 0.285), (-0.080, cy - 0.030, 0.340), (-0.090, cy - 0.140, 0.345)], [0.022, 0.040, 0.008], 0.4, (0, 0.3, 1), 9), ell((0, cy + 0.050, 0.292), 0.036)), ACCENT, "head", 0.0100, 420, tone=flat(0.82))
    # Goggles shoved up on the brow.
    gy = cy + 0.215
    m.add(U(*[cyl((s * 0.090, gy, -0.262), 0.066, 0.034, 0.012, "z", (-22, 0, 0)) for s in (-1, 1)], cap((-0.03, gy, -0.285), (0.03, gy, -0.285), 0.012)), BRASS, "head", 0.0090, 620)
    m.add(U(*[cyl((s * 0.090, gy + 0.012, -0.290), 0.047, 0.012, 0.005, "z", (-22, 0, 0)) for s in (-1, 1)]), EXTRA, "head", 0.0080, 300)
    m.add(cut(both(dome.grow(0.052), band(gy - 0.046, gy - 0.006, (0, 0.10)), k=0.005), dome.grow(0.01)), DARK, "head", 0.0100, 420)
    brows(m, cy, 0.112, 0.106, 0.024, 0.004, -0.278)
    m.bake().save()


# ------------------------------------------------------------------ the Foreman
def foreman():
    """The Windsmiths built it to keep the forge running. Nobody told it they'd left."""
    J = {"hips": (None, (0, 0.96, 0)), "chest": ("hips", (0, 1.16, 0)), "head": ("chest", (0, 2.42, -0.06)), "door": ("chest", (-0.44, 1.60, -0.74)), "lid_l": ("chest", (-0.40, 3.02, 0.46)), "lid_r": ("chest", (0.40, 3.02, 0.46))}
    for s, x in (("r", 1), ("l", -1)):
        J["arm_" + s] = ("chest", (x * 0.92, 2.06, 0.0))
        J["fore_" + s] = ("arm_" + s, (x * 1.13, 1.42, 0.0))
        J["hand_" + s] = ("fore_" + s, (x * 1.18, 0.86, 0.0))
        J["leg_" + s] = ("hips", (x * 0.36, 0.94, 0.0))
        J["shin_" + s] = ("leg_" + s, (x * 0.38, 0.52, 0.0))
    J["claw_a"] = ("hand_l", (-1.10, 0.70, -0.10))
    J["claw_b"] = ("hand_l", (-1.26, 0.70, -0.10))
    J["claw_c"] = ("hand_l", (-1.18, 0.70, 0.12))
    m = Model("foreman", J)
    lo, hi = (-1.7, -0.02, -1.2), (1.7, 3.5, 1.2)
    A = dict(lo=lo, hi=hi)
    prof = [(0, 1.00), (0.52, 1.00), (0.74, 1.18), (0.84, 1.50), (0.84, 1.78), (0.74, 2.10), (0.52, 2.34), (0, 2.42)]
    boiler = rev((0, 0, 0), prof, 0.03)
    hole = cyl((0, 1.60, -0.80), 0.40, 0.42, 0.02, "z")
    seams = F(lambda p: 0.006 - np.minimum(np.abs(((np.arctan2(p[:, 0], -p[:, 2]) / math.tau * 8) % 1) - 0.5) * 0.62, 9))
    m.add(cut(cut(boiler, hole, 0.02), both(seams, boiler.shell(0.03))), PLATE, "chest", 0.030, 2300, tone=lambda p: 0.90 + 0.10 * np.sin(np.floor((np.arctan2(p[:, 0], -p[:, 2]) / math.tau * 8 + 0.5) % 8) * 2.4) + 0.10 * sm(1.0, 2.2, p[:, 1]), **A)
    m.add(U(*[both(boiler.grow(0.030), band(y - 0.045, y + 0.045)) for y in (1.24, 2.02)]) | tor((0, 1.02, 0), 0.50, 0.050), BRS, "chest", 0.024, 1300, tone=tone(0.90, 1.12, 1.0, 2.1), **A)
    rv = []
    for y, r in ((1.24, 0.800), (2.02, 0.800), (1.62, 0.862)):
        for k in range(16):
            a = k * math.tau / 16 + 0.2
            if y == 1.62 and abs(math.sin(a)) < 0.62 and math.cos(a) > 0:
                continue
            rv.append(ell((math.sin(a) * r, y, -math.cos(a) * r), 0.030))
    m.add(U(*rv), STL, "chest", 0.018, 1300, tone=flat(1.05), **A)
    # The firebox, its frame, and the barred door that keeps it shut.
    m.add(cyl((0, 1.60, -0.46), 0.385, 0.03, 0.01, "z"), FIRE, "chest", 0.030, 160, **A)
    coals = U(*[ell((0.30 * math.cos(k * 2.4) * (0.35 + 0.6 * ((k * 0.618) % 1)), 1.36 + 0.10 * ((k * 0.37) % 1), -0.60 + 0.12 * math.sin(k * 1.7)), 0.085) for k in range(11)])
    m.add(rough(coals, 0.010, 20.0), INK_, "chest", 0.022, 420, tone=flat(1.7), **A)
    m.add(tor((0, 1.60, -0.80), 0.430, 0.060, "z"), BRS, "chest", 0.024, 520, **A)
    bars = [cap((x, 1.60 - math.sqrt(max(0.36 ** 2 - x * x, 0.001)), -0.86), (x, 1.60 + math.sqrt(max(0.36 ** 2 - x * x, 0.001)), -0.86), 0.028) for x in (-0.24, -0.12, 0.0, 0.12, 0.24)]
    m.add(U(tor((0, 1.60, -0.86), 0.375, 0.036, "z"), *bars, box((0.0, 1.60, -0.88), (0.36, 0.040, 0.026), 0.01), box((-0.42, 1.60, -0.84), (0.05, 0.12, 0.04), 0.012), ell((0.33, 1.60, -0.92), 0.050)), BLACK, "door", 0.020, 1200, tone=flat(1.35), **A)
    # Gauge, whistle, and a stripe of somebody's safety paint.
    m.add(cyl((0.44, 2.00, -0.665), 0.150, 0.035, 0.012, "z", (-24, -32, 0)), BRS, "chest", 0.018, 260, **A)
    m.add(cyl((0.455, 2.012, -0.695), 0.118, 0.018, 0.004, "z", (-24, -32, 0)), ENAMEL, "chest", 0.016, 160, **A)
    m.add(cap((0.462, 2.010, -0.716), (0.500, 2.075, -0.668), 0.011), PAINT_, "chest", 0.010, 60, **A)
    m.add(both(both(boiler.grow(0.007), band(1.29, 1.40)), F(lambda p: 0.035 - np.abs(((np.arctan2(p[:, 0], -p[:, 2]) * 3.2 + p[:, 1] * 3.0) % 0.62) - 0.31) * 0.42)), PAINT_, "chest", 0.022, 900, **A)
    # Two stacks up the back, with lids that chatter.
    for s, x in (("l", -1), ("r", 1)):
        m.add(U(lock([(x * 0.40, 1.70, 0.62), (x * 0.40, 2.05, 0.74), (x * 0.40, 2.40, 0.52), (x * 0.40, 2.98, 0.46)], [0.120, 0.120, 0.115, 0.105], n=18)), BLACK, "chest", 0.024, 620, tone=flat(1.25), **A)
        m.add(tor((x * 0.40, 2.97, 0.46), 0.122, 0.030) | tor((x * 0.40, 2.52, 0.50), 0.122, 0.020), BRS, "chest", 0.018, 420, **A)
        m.add(cyl((x * 0.40, 3.03, 0.46), 0.140, 0.020, 0.010), COPPER_, "lid_" + s, 0.018, 160, **A)
    # Head: a copper dome, one lens, a brass moustache and an iron bowler.
    m.add(U(cyl((0, 2.42, -0.04), 0.26, 0.07, 0.02), rev((0, 0, -0.06), [(0, 2.48), (0.31, 2.48), (0.34, 2.60), (0.32, 2.76), (0, 2.80)], 0.02), k=0.02), COPPER_, "head", 0.024, 620, tone=tone(0.9, 1.1, 2.4, 2.8), **A)
    m.add(cyl((0, 2.655, -0.36), 0.155, 0.065, 0.02, "z"), BRS, "head", 0.018, 320, **A)
    m.add(cyl((0, 2.655, -0.425), 0.112, 0.022, 0.012, "z"), LENS, "head", 0.016, 160, **A)
    m.add(U(*[lock([(s * 0.015, 2.525, -0.385), (s * 0.130, 2.500, -0.400), (s * 0.255, 2.525, -0.360), (s * 0.330, 2.610, -0.310)], [0.034, 0.052, 0.036, 0.006], 0.7, (0, 0, -1), 14) for s in (-1, 1)]), BRS, "head", 0.016, 560, tone=flat(1.12), **A)
    m.add(U(rev((0, 0, -0.06), [(0, 2.775), (0.455, 2.790), (0.470, 2.825), (0.330, 2.815), (0.315, 2.98), (0.225, 3.090), (0, 3.115)], 0.016)), BLACK, "head", 0.022, 760, tone=tone(0.95, 1.6, 2.8, 3.1), **A)
    m.add(both(rev((0, 0, -0.06), [(0, 2.80), (0.338, 2.80), (0.334, 2.875), (0, 2.875)], 0.004), band(2.822, 2.872)), PAINT_, "head", 0.016, 320, **A)
    # Arms: ball joints, hydraulic rods. A hammer where the right hand was, tongs for the left.
    m.add(ell((0.90, 2.06, 0), (0.235, 0.235, 0.235)), COPPER_, "arm_r", 0.026, 420, mirror=True, group="arm", tone=tone(0.88, 1.12, 1.9, 2.3), **A)
    m.add(cap((0.94, 2.00, 0), (1.12, 1.48, 0), 0.105, 0.095), BLACK, "arm_r", 0.024, 260, mirror=True, group="arm", tone=flat(1.4), **A)
    m.add(cap((0.86, 1.86, 0.13), (1.04, 1.44, 0.13), 0.036), STL, "arm_r", 0.018, 120, mirror=True, group="arm", **A)
    m.add(ell((1.13, 1.42, 0), 0.150), BRS, "fore_r", 0.022, 260, mirror=True, group="arm", **A)
    m.add(U(cap((1.135, 1.36, 0), (1.18, 0.96, 0), 0.130, 0.185), both(cap((1.135, 1.36, 0), (1.18, 0.96, 0), 0.160, 0.215), band(1.02, 1.12))), PLATE, "fore_r", 0.026, 460, mirror=True, group="arm", tone=tone(0.9, 1.1, 0.9, 1.4), **A)
    hm = box((1.18, 0.66, -0.02), (0.250, 0.200, 0.360), 0.05)
    m.add(U(hm, cyl((1.18, 0.88, 0), 0.120, 0.06, 0.01), k=0.02), BLACK, "hand_r", 0.028, 560, tone=tone(1.0, 1.5, 0.45, 0.9), group="arm", **A)
    m.add(U(*[box((1.18, 0.66, z), (0.275, 0.225, 0.050), 0.02) for z in (-0.36, 0.32)]), STL, "hand_r", 0.024, 420, group="arm", tone=flat(0.95), **A)
    m.add(cyl((-1.18, 0.84, 0), 0.160, 0.055, 0.02), BRS, "hand_l", 0.022, 200, group="arm", **A)
    for j, c, d in (("claw_a", (-1.08, 0.78, -0.10), (0.16, 0, -0.14)), ("claw_b", (-1.28, 0.78, -0.10), (-0.16, 0, -0.14)), ("claw_c", (-1.18, 0.78, 0.12), (0, 0, 0.20))):
        c, d = np.array(c), np.array(d)
        m.add(lock([tuple(c), tuple(c + d * 0.9 + (0, -0.16, 0)), tuple(c + d * 0.7 + (0, -0.34, 0)), tuple(c + d * 0.10 + (0, -0.46, 0))], [0.050, 0.056, 0.048, 0.012], n=12), STL, j, 0.018, 260, group="arm", **A)
    # Legs like a stove's, boots like a bigger stove's.
    m.add(U(ell((0, 0.98, 0), (0.42, 0.16, 0.34)), k=0.02), BLACK, "hips", 0.028, 320, tone=flat(1.3), **A)
    m.add(cap((0.36, 0.92, 0), (0.38, 0.54, 0), 0.130, 0.115), BLACK, "leg_r", 0.024, 260, mirror=True, tone=flat(1.4), **A)
    m.add(ell((0.38, 0.54, -0.02), 0.150), BRS, "shin_r", 0.022, 240, mirror=True, **A)
    m.add(U(cap((0.38, 0.50, 0), (0.39, 0.22, 0), 0.140, 0.190), box((0.40, 0.115, -0.09), (0.215, 0.115, 0.330), 0.07), k=0.05), PLATE, "shin_r", 0.026, 620, mirror=True, tone=tone(0.85, 1.1, 0.0, 0.5), **A)
    m.add(both(box((0.40, 0.115, -0.09), (0.222, 0.122, 0.338), 0.07), F(lambda p: p[:, 2] + 0.27)), COPPER_, "shin_r", 0.022, 260, mirror=True, **A)
    m.bake(rays=48, reach=0.7).save()


# ------------------------------------------------------------------ the Underforge
def fg_crusher():
    """A drop hammer: 2.2 across, its face at y = 0, the rod running up out of sight."""
    m = Model("fg_crusher")
    A = dict(lo=(-1.3, -0.25, -1.3), hi=(1.3, 5.2, 1.3))
    m.add(box((0, 0.62, 0), (1.06, 0.46, 1.06), 0.07), BLACK, None, 0.045, 620, tone=tone(0.95, 1.5, 0.2, 1.0), **A)
    teeth = [box((x, 0.08, z), (0.20, 0.13, 0.20), 0.05) for x in (-0.80, -0.27, 0.27, 0.80) for z in (-0.80, -0.27, 0.27, 0.80)]
    m.add(U(*teeth), STL, None, 0.034, 1300, tone=tone(0.75, 1.1, -0.05, 0.2), **A)
    m.add(cut(box((0, 0.62, 0), (1.10, 0.16, 1.10), 0.02), box((0, 0.62, 0), (1.03, 0.4, 1.03))), BRS, None, 0.034, 620, **A)
    st = F(lambda p: 0.075 - np.abs(((p[:, 0] + p[:, 1] + p[:, 2]) % 0.42) - 0.21))
    m.add(both(cut(box((0, 0.90, 0), (1.09, 0.09, 1.09), 0.01), box((0, 0.90, 0), (1.05, 0.3, 1.05))), st), PAINT_, None, 0.030, 900, **A)
    m.add(U(cyl((0, 1.18, 0), 0.52, 0.12, 0.03), cyl((0, 1.38, 0), 0.40, 0.12, 0.03)), PLATE, None, 0.040, 420, **A)
    m.add(cyl((0, 3.3, 0), 0.25, 1.85, 0.02), STL, None, 0.050, 160, tone=flat(1.1), **A)
    m.add(U(*[ell((math.cos(a) * 0.46, 1.32, math.sin(a) * 0.46), 0.055) for a in np.arange(8) * math.tau / 8]), BRS, None, 0.028, 320, **A)
    m.bake(reach=0.6).save()


def fg_ladle():
    """A bucket of melt on a yoke. Hangs from y = 0; the lip is 1.9 below."""
    m = Model("fg_ladle")
    A = dict(lo=(-0.95, -3.0, -0.8), hi=(0.95, 0.1, 0.8))
    pot = rev((0, 0, 0), [(0, -2.86), (0.34, -2.86), (0.52, -2.60), (0.60, -1.96), (0.64, -1.92), (0.56, -1.90), (0.50, -2.10), (0, -2.12)], 0.02)
    m.add(pot, BLACK, None, 0.030, 900, tone=tone(0.85, 1.4, -2.9, -1.9), **A)
    m.add(U(tor((0, -1.92, 0), 0.60, 0.050), tor((0, -2.36, 0), 0.575, 0.034)), BRS, None, 0.024, 620, **A)
    m.add(cyl((0, -2.02, 0), 0.52, 0.04, 0.01), FIRE, None, 0.034, 160, **A)
    m.add(U(*[lock([(s * 0.70, -2.20, 0), (s * 0.80, -1.60, 0), (s * 0.44, -1.10, 0), (0, -0.96, 0)], [0.060, 0.052, 0.050, 0.050], n=14) for s in (-1, 1)], ell((-0.68, -2.20, 0), 0.09), ell((0.68, -2.20, 0), 0.09)), PLATE, None, 0.026, 620, **A)
    links = [tor((0, -0.86 + 0.155 * k, 0), 0.075, 0.022, "x" if k % 2 else "z", None, (1, 1.35)) for k in range(6)]
    m.add(U(*links), BLACK, None, 0.018, 900, tone=flat(1.5), **A)
    m.bake(reach=0.5).save()


def fg_gear():
    """A cog a yard and a half across, lying in the wall: turns about z."""
    m = Model("fg_gear")
    A = dict(lo=(-1.05, -1.05, -0.3), hi=(1.05, 1.05, 0.3))
    n = 14
    teeth = F(lambda p: (np.hypot(p[:, 0], p[:, 1]) - 0.86 - 0.10 * np.clip(np.cos(np.arctan2(p[:, 1], p[:, 0]) * n) * 2.2, -1, 1)) * 0.8)
    disc = both(teeth, box((0, 0, 0), (1.1, 1.1, 0.085), 0.0), k=0.012)
    holes = U(*[cyl((math.cos(a) * 0.48, math.sin(a) * 0.48, 0), 0.185, 0.3, 0.0, "z") for a in np.arange(5) * math.tau / 5])
    m.add(cut(disc, holes, 0.012), BRS, None, 0.026, 1500, tone=lambda p: 0.86 + 0.16 * sm(0.3, 0.9, np.hypot(p[:, 0], p[:, 1])), **A)
    m.add(U(cyl((0, 0, 0), 0.20, 0.15, 0.03, "z"), *[ell((math.cos(a) * 0.13, math.sin(a) * 0.13, -0.155), 0.028) for a in np.arange(6) * math.tau / 6]), BLACK, None, 0.020, 420, tone=flat(1.4), **A)
    m.bake(reach=0.3).save()


def fg_mould():
    """An ingot mould cut in a block, 1.6 long. Slot 5 is the metal: hide it for an empty one."""
    m = Model("fg_mould")
    A = dict(lo=(-1.0, -0.02, -0.7), hi=(1.0, 1.2, 0.7))
    block = chunk((0, 0.36, 0), (0.80, 0.36, 0.50), 71, 0.05, 0.02)
    trench = ext((0, 0.66, 0), [(-0.56, 0.20), (0.56, 0.20), (0.46, -0.20), (-0.46, -0.20)], 0.27, 0.02)
    m.add(cut(rough(block, 0.012, 12.0), trench, 0.015), PLATE, None, 0.030, 900, tone=tone(0.85, 1.08, 0.0, 0.7), **A)
    m.add(both(cut(box((0, 0.725, 0), (0.62, 0.035, 0.33), 0.01), box((0, 0.7, 0), (0.55, 0.2, 0.26))), above(0.5)), BLACK, None, 0.022, 320, tone=flat(1.4), **A)
    m.add(box((0, 0.62, 0), (0.53, 0.050, 0.245), 0.02), FIRE, None, 0.026, 120, **A)
    m.bake(reach=0.4, ground=0.0).save()


def fg_tank():
    """A quench tank on legs: a big red wheel in front, a spout over the drop."""
    m = Model("fg_tank")
    A = dict(lo=(-1.5, -0.02, -1.9), hi=(1.5, 4.6, 1.3))
    staves = F(lambda p: np.maximum(np.hypot(p[:, 0], p[:, 2]) - 1.02 - 0.05 * np.sin((p[:, 1] - 2.2) / 2.0 * math.pi) + 0.018 * np.abs(np.sin(np.arctan2(p[:, 0], p[:, 2]) * 9)) ** 0.3 * -1 + 0.018, np.abs(p[:, 1] - 3.15) - 1.0))
    m.add(staves, TIM, None, 0.042, 1300, tone=lambda p: 0.90 + 0.13 * np.sin(np.floor(np.arctan2(p[:, 0], p[:, 2]) * 9 / math.pi) * 3.7), **A)
    m.add(U(*[tor((0, y, 0), 1.055, 0.040, "y", None, (1, 1.6)) for y in (2.45, 3.15, 3.85)]), BLACK, None, 0.032, 900, tone=flat(1.5), **A)
    m.add(U(*[cap((x, 0.0, z), (x * 0.82, 2.2, z * 0.82), 0.110, 0.100) for x in (-0.88, 0.88) for z in (-0.78, 0.78)], *[cap((x, 0.95, -0.80), (x, 0.95, 0.80), 0.060) for x in (-0.84, 0.84)], cap((-0.84, 1.25, 0.80), (0.84, 1.25, 0.80), 0.060)), DTIM, None, 0.034, 900, **A)
    m.add(lock([(0, 2.50, -0.95), (0, 2.50, -1.35), (0, 2.36, -1.58), (0, 2.05, -1.62)], [0.150, 0.150, 0.150, 0.200], n=14), BRS, None, 0.026, 520, **A)
    m.add(cyl((0, 2.06, -1.62), 0.15, 0.03, 0.01), LENS, None, 0.024, 120, **A)
    wheel = U(tor((0, 1.45, -1.05), 0.36, 0.045, "z"), *[cap((0, 1.45, -1.05), (0.36 * math.cos(a), 1.45 + 0.36 * math.sin(a), -1.05), 0.028) for a in np.arange(5) * math.tau / 5], cyl((0, 1.45, -0.95), 0.075, 0.16, 0.01, "z"))
    m.add(wheel, PAINT_, None, 0.024, 900, **A)
    m.add(cap((0, 1.45, -0.86), (0, 2.42, -0.90), 0.060), BLACK, None, 0.028, 120, tone=flat(1.4), **A)
    m.bake(reach=0.6, ground=0.0).save()


# ------------------------------------------------------------------ the smithy
def smithy():
    """An open-fronted shed built round a chimney. 6.4 wide, 4.4 deep, front on -z.
    Slots are dress.gd's: 0 stone, 1 dark stone, 3 wood, 4 dark wood, 5 glow, 8 brass, 9 paint, 11 iron."""
    m = Model("smithy")
    r = Raw()
    g = np.random.default_rng(12)
    W, D = 3.1, 2.1
    # A floor of worn flags.
    for i in range(7):
        for k in range(5):
            r.box(0, (-2.70 + i * 0.90 + 0.05 * g.normal(), 0.02 + 0.015 * g.random(), -1.75 + k * 0.88 + 0.04 * g.normal()), (0.42, 0.05, 0.41), 0.02, t=0.86 + 0.24 * g.random())
    # Posts, plates, braces.
    for x in (-W, -1.0, 1.0, W):
        r.box(4, (x, 1.42, -D), (0.12, 1.42, 0.12), 0.02, t=1.0)
        r.box(0, (x, 0.10, -D), (0.20, 0.12, 0.20), 0.03, t=0.95)
    for x in (-W, W):
        r.box(4, (x, 1.42, D), (0.12, 1.42, 0.12), 0.02, t=0.95)
    r.box(4, (0, 2.86, -D), (W + 0.32, 0.11, 0.12), 0.02, t=1.12)
    r.box(4, (0, 2.86, D), (W + 0.32, 0.11, 0.12), 0.02, t=1.0)
    for x in (-W, W):
        r.box(4, (x, 2.86, 0), (0.11, 0.10, D), 0.02, t=1.05)
        for s in (-1, 1):
            r.box(4, (x, 2.42, s * (D - 0.36)), (0.07, 0.46, 0.06), 0.012, rot=(s * 42, 0, 0), t=1.05)
    for x in (-W, -1.0, 1.0, W):
        for s in (-1, 1):
            if abs(x + s * 0.36) < W + 0.05:
                r.box(4, (x + s * 0.34, 2.48, -D), (0.06, 0.44, 0.06), 0.012, rot=(0, 0, s * -42), t=1.08)
    # Boarded back and one end, weather in every plank.
    for i in range(20):
        x = -W + 0.16 + i * 0.316
        r.box(3, (x, 1.40 + 0.03 * g.normal(), D + 0.02), (0.148, 1.40, 0.035), 0.012, t=0.78 + 0.34 * g.random())
    for i in range(13):
        z = -D + 0.18 + i * 0.316
        r.box(3, (W + 0.02, 1.40 + 0.03 * g.normal(), z), (0.035, 1.40, 0.148), 0.012, t=0.78 + 0.34 * g.random())
    for i in range(13):
        z = -D + 0.18 + i * 0.316
        if i > 4:
            r.box(3, (-W - 0.02, 0.62, z), (0.035, 0.62, 0.148), 0.012, t=0.80 + 0.32 * g.random())
    r.box(4, (-W - 0.02, 1.27, 0.75), (0.07, 0.05, 1.36), 0.012, t=1.1)
    # Rafters and a slate roof laid in courses.
    P = 4.35
    run = D + 0.55
    ang = math.degrees(math.atan2(P - 2.95, run))
    slope = math.hypot(P - 2.95, run)
    for x in np.linspace(-W - 0.2, W + 0.2, 8):
        for s in (-1, 1):
            r.box(4, (x, (P + 2.95) / 2 - 0.10, s * run / 2), (0.055, 0.065, slope / 2), 0.012, rot=(-s * ang, 0, 0), t=0.95)
    n = 11
    for s in (-1, 1):
        for k in range(n):
            f = (k + 0.5) / n
            y, z = P + 0.05 - (P - 2.90) * f, s * run * f
            for i in range(17):
                x = -W - 0.40 + (i + 0.5 * (k % 2)) * 0.425
                if x > W + 0.45:
                    continue
                r.box(9 if g.random() > 0.10 else 1, (x + 0.02 * g.normal(), y + 0.012 * g.normal(), z), (0.200, 0.026, slope / n * 0.70), 0.010, rot=(-s * (ang - 5), 0, 1.5 * g.normal()), t=0.74 + 0.42 * g.random())
    r.box(4, (0, P + 0.10, 0), (W + 0.46, 0.055, 0.13), 0.02, t=1.0)
    for x in (-W - 0.38, W + 0.38):
        for s in (-1, 1):
            r.box(3, (x, (P + 2.95) / 2 - 0.02, s * run / 2), (0.035, 0.13, slope / 2 + 0.05), 0.012, rot=(-s * ang, 0, 0), t=1.12)
        for i in range(7):
            z = -1.5 + i * 0.5
            h = (P - 2.95) * (1 - abs(z) / run) - 0.10
            if h > 0.1:
                r.box(3, (x * 0.975, 2.95 + h / 2, z), (0.03, h / 2, 0.235), 0.010, t=0.80 + 0.3 * g.random())
    # A trade sign: a hammer on a board, swinging off the front beam.
    r.box(4, (-W - 0.75, 2.74, -D), (0.52, 0.05, 0.05), 0.012, t=1.1)
    r.box(3, (-W - 0.86, 2.18, -D), (0.40, 0.30, 0.035), 0.02, t=1.05)
    r.box(11, (-W - 0.86, 2.28, -D - 0.05), (0.20, 0.075, 0.03), 0.012, t=1.5)
    r.box(8, (-W - 0.86, 2.09, -D - 0.05), (0.032, 0.17, 0.022), 0.008, t=1.0)
    for x in (-0.24, 0.24):
        r.box(11, (-W - 0.86 + x, 2.60, -D), (0.012, 0.13, 0.012), 0.003, t=1.3)
    r.into(m)
    # The stack: rough stone up through the roof at the back.
    A = dict(lo=(-1.1, -0.05, 0.3), hi=(1.1, 6.2, 2.6))
    st = []
    for k in range(17):
        y = 0.18 + k * 0.345
        w = 0.72 - 0.022 * k
        for q in range(4):
            a = q * math.pi / 2 + (0.5 if k % 2 else 0.0) * 0.5
            c = (math.cos(a) * w * 0.52, y, 1.52 + math.sin(a) * w * 0.52)
            st.append(chunk(c, (w * 0.55, 0.176, w * 0.55), 900 + k * 5 + q, 0.05, 0.03))
    m.add(U(*st), 0, None, 0.050, 3600, tone=clumps(st, 0.17, 4, 0.93), **A)
    m.add(box((0, 6.02, 1.52), (0.46, 0.07, 0.46), 0.02), 1, None, 0.04, 120, **A)
    m.bake(reach=0.8, ground=0.0).save()


CAST = (clinker, foreman, fg_crusher, fg_ladle, fg_gear, fg_mould, fg_tank, smithy)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if "--only" in sys.argv:
        for name in sys.argv[sys.argv.index("--only") + 1].split(","):
            globals()[name]()
    else:
        for f in CAST:
            f()
    print("FORGE DONE")
