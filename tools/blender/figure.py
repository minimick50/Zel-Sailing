# Who's what shape. Everybody's clothes are cut for one plain, square body (see make_people.py's
# body_joints). A Build takes that and gives them their own: how tall, how long in the leg, how wide
# in the shoulder, how big a head. Heights are of the bare head; the ground is nought.
import numpy as np

from sdfkit import F, U, both, cap, cut, ell, lock

# A plain head is a ball. This much of it each way is a head.
HEAD = np.array([0.57, 0.72, 0.63])


def _mono(x, y):
    """A smooth line through the points that never doubles back, and goes on straight past the ends."""
    x, y = np.array(x, float), np.array(y, float)
    h = np.diff(x)
    d = np.diff(y) / h
    m = np.empty(len(x))
    m[0], m[-1] = d[0], d[-1]
    for i in range(1, len(x) - 1):
        w1, w2 = 2 * h[i] + h[i - 1], h[i] + 2 * h[i - 1]
        m[i] = (w1 + w2) / (w1 / d[i - 1] + w2 / d[i]) if d[i - 1] * d[i] > 0 else 0.0

    def fn(q):
        q = np.asarray(q, float)
        i = np.clip(np.searchsorted(x, q) - 1, 0, len(x) - 2)
        t = np.clip((q - x[i]) / h[i], 0, 1)
        v = ((1 + 2 * t) * (1 - t) ** 2) * y[i] + t * (1 - t) ** 2 * h[i] * m[i] + t * t * (3 - 2 * t) * y[i + 1] + t * t * (t - 1) * h[i] * m[i + 1]
        return np.where(q < x[0], y[0] + (q - x[0]) * m[0], np.where(q > x[-1], y[-1] + (q - x[-1]) * m[-1], v))
    return fn


def _step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Build:
    def __init__(self, tall=1.95, head=1.0, legs=0.485, wide=(1, 1, 1, 1), deep=(1, 1, 1, 1), arm=1.0, leg=1.0, hand=1.0, foot=1.0, reach=1.0, neck=1.0, stoop=0.0, hang=0.02):
        """wide, deep: at the hips, waist, chest and shoulders. reach: how long in the arm."""
        self.tall, self.head, self.legs = tall, np.broadcast_to(np.array(head, float), (3,)) * HEAD, legs
        self.wide, self.deep = np.array(wide, float) * 0.80, np.array(deep, float) * 0.84
        self.arm, self.leg, self.hand, self.foot, self.reach, self.neck, self.stoop, self.hang = arm * 0.80, leg * 0.76, hand, foot, reach, neck, stoop, hang

    def settle(self, old):
        at = {k: np.array(v[1], float) for k, v in old.items()}
        self.up = {k: v[0] for k, v in old.items()}
        self.order = list(old)
        H = self.tall
        skull = 0.60 * self.head[1]                      # neck joint to crown on the plain head
        neck = H - skull
        hip = H * self.legs
        knee = hip * 0.545
        trunk = neck - hip
        self.o = at
        n = {"knee": knee, "hip": hip, "hips": hip + trunk * 0.085, "chest": hip + trunk * 0.33, "sh": hip + trunk * 0.845, "neck": neck}
        self.n = n
        ok = at["shin_r"][1]
        ys = [0.0, ok * 0.30, ok, at["leg_r"][1], at["hips"][1], at["chest"][1], at["arm_r"][1], at["head"][1]]
        yn = [0.0, knee * 0.235, knee, n["hip"], n["hips"], n["chest"], n["sh"], n["neck"]]
        # Two of them on top of each other is no use to anybody.
        xs, ns = [ys[0]], [yn[0]]
        for a, b in zip(ys[1:], yn[1:]):
            if a > xs[-1] + 0.015 and b > ns[-1] + 0.008:
                xs.append(a)
                ns.append(b)
        self.fy = _mono(xs, ns)
        waist = (at["hips"][1] + at["chest"][1]) / 2
        w = [at["leg_r"][1] * 0.8, waist, at["chest"][1] + (at["arm_r"][1] - at["chest"][1]) * 0.55, at["arm_r"][1]]
        if w[1] <= w[0]:
            w[1] = w[0] + 0.02
        self.fx, self.fz = _mono(w, self.wide), _mono(w, self.deep)
        self.span = (w[0] - 0.4, w[3] + 0.25)
        sh = np.array([at["arm_r"][0] * self.wide[3], n["sh"], at["arm_r"][2]])
        long = (n["sh"] - n["hip"]) * 1.02 * self.reach
        out = (at["hand_r"][0] - at["arm_r"][0]) * 0.9 + self.hang
        self.arm_o = [at["arm_r"], at["fore_r"], at["hand_r"]]
        self.arm_n = [sh, sh + np.array([out * 0.55, -long * 0.52, 0]), sh + np.array([out, -long, 0])]
        lx = at["leg_r"][0] * self.wide[0] * 1.04
        self.leg_o, self.leg_n = at["leg_r"][0], lx
        self.neck_o, self.neck_n = at["head"], np.array([0, neck, at["head"][2] * 0.8 - self.stoop])
        done = {}
        for k in self.order:
            done[k] = (self.up[k], tuple(self._joint(k, at[k])))
        return done

    def _root(self, k):
        while self.up.get(k) not in (None, "hips", "chest", "head") and not k.startswith(("arm_", "fore_", "hand_", "leg_", "shin_")):
            k = self.up[k]
        return k if self.up.get(k) in (None, "hips", "chest") or k.startswith(("arm_", "fore_", "hand_", "leg_", "shin_")) else "head"

    def _stands(self, k):
        """Sticks and such, which aren't part of anybody."""
        while self.up.get(k) is not None:
            k = self.up[k]
        return k != "hips"

    def _prop(self, P):
        k = 0.88
        return P * np.array([k, self.tall / (self.neck_o[1] + 0.595) * 1.02, k])

    def _joint(self, k, p):
        if self._stands(k):
            return self._prop(p[None])[0]
        s = -1.0 if k.endswith("_l") else 1.0
        if k[:-2] in ("arm", "fore", "hand") and k[-2:] in ("_l", "_r"):
            return self.arm_n[("arm", "fore", "hand").index(k[:-2])] * np.array([s, 1, 1])
        if k[:-2] in ("leg", "shin") and k[-2:] in ("_l", "_r"):
            return np.array([s * self.leg_n, self.n["hip"] if k.startswith("leg") else self.n["knee"], p[2]])
        if k in ("hips", "chest"):
            return np.array([0, self.n[k], p[2]])
        if k == "head":
            return self.neck_n
        table = {self._root(k) if self._root(k) == "head" else (self.up[k] or k): np.ones(1)}
        return self.where(p[None], table)[0]

    def where(self, P, table):
        """Where points go, given which joints they hang on."""
        kinds = {"arm": 0.0, "hand": 0.0, "leg": 0.0, "head": 0.0, "body": 0.0, "prop": 0.0}
        for j, w in table.items():
            if self._stands(j):
                kinds["prop"] = kinds["prop"] + np.asarray(w, float)
                continue
            b = j[:-2] if j[-2:] in ("_l", "_r") else j
            kind = {"arm": "arm", "fore": "arm", "hand": "hand", "leg": "leg", "shin": "leg"}.get(b)
            if kind is None:
                kind = "head" if j == "head" or self._root(j) == "head" else "body"
            kinds[kind] = kinds[kind] + np.asarray(w, float)
        # A skirt that leans on the legs is still cut from the body.
        if np.any(np.asarray(kinds["body"]) > 0) and np.any(np.asarray(kinds["leg"]) > 0):
            kinds["body"] = kinds["body"] + kinds["leg"]
            kinds["leg"] = 0.0
        out, tot = np.zeros_like(P), np.zeros(len(P))
        for kind, w in kinds.items():
            w = np.broadcast_to(np.asarray(w, float), (len(P),))
            if (w > 0).any():
                out += getattr(self, "_" + kind)(P) * w[:, None]
                tot += w
        return out / np.maximum(tot, 1e-9)[:, None]

    def move(self, P, N, table):
        Q = self.where(P, table)
        h = 0.0015
        J = np.empty((len(P), 3, 3))
        for a in range(3):
            e = np.zeros(3)
            e[a] = h
            J[:, :, a] = (self.where(P + e, table) - self.where(P - e, table)) / (2 * h)
        M = np.linalg.inv(J + np.eye(3) * 1e-6)
        n = np.einsum("nji,nj->ni", M, N)
        return Q, n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None]

    # The parts of a person.
    def _body(self, P):
        y = np.clip(P[:, 1], *self.span)
        fy = self.fy(P[:, 1])
        lean = self.stoop * _step(self.n["chest"], self.n["neck"], fy) ** 1.5
        return np.stack((P[:, 0] * self.fx(y), fy, P[:, 2] * self.fz(y) - lean), 1)

    def _leg(self, P):
        s = np.where(P[:, 0] >= 0, 1.0, -1.0)
        ok = self.o["shin_r"][1]
        low = 1 - _step(ok * 0.25, ok * 0.55, P[:, 1])
        k = self.leg + (0.94 * self.foot - self.leg) * low
        kz = self.leg + (1.02 * self.foot - self.leg) * low
        return np.stack((s * self.leg_n + (P[:, 0] - s * self.leg_o) * k, self.fy(P[:, 1]), P[:, 2] * kz), 1)

    def _along(self, P):
        s = np.where(P[:, 0] >= 0, 1.0, -1.0)
        o, n = self.arm_o, self.arm_n
        ys = [o[2][1], o[1][1], o[0][1]]
        fy = _mono(ys, [n[2][1], n[1][1], n[0][1]])
        y = P[:, 1]
        yc = np.clip(y, ys[0], ys[2])
        ax = np.interp(yc, ys, [o[2][0], o[1][0], o[0][0]])
        nx = np.interp(yc, ys, [n[2][0], n[1][0], n[0][0]])
        return s, fy(y), ax, nx

    def _arm(self, P):
        s, y, ax, nx = self._along(P)
        # Over the shoulder it goes up only as much as it goes out.
        top = self.arm_o[0][1]
        y = np.where(P[:, 1] > top, self.arm_n[0][1] + (P[:, 1] - top) * self.arm, y)
        return np.stack((s * nx + (P[:, 0] - s * ax) * self.arm, y, P[:, 2] * self.arm), 1)

    def _hand(self, P):
        s = np.where(P[:, 0] >= 0, 1.0, -1.0)
        o, n = self.arm_o[2], self.arm_n[2]
        k = 1.12 * self.hand
        return np.stack((s * n[0] + (P[:, 0] - s * o[0]) * k, n[1] + (P[:, 1] - o[1]) * k, P[:, 2] * k), 1)

    def _head(self, P):
        return self.neck_n + (P - self.neck_o) * self.head


# ------------------------------------------------------------------ heads
def face_of(cy, w=1.0, long=1.0):
    """Turns a point on the plain head into metres from between the eyes, for the shader to draw on."""
    def fn(P):
        y = P[:, 1] - cy
        return np.stack((P[:, 0] * HEAD[0] / w, np.where(y < 0, y / long, y) * HEAD[1]), 1)
    return fn


def head(cy, w=1.0, jaw=1.0, chin=1.0, cheek=1.0, nose=1.0, nose_w=1.0, nose_up=0.0, long=1.0, neck=(1.33, 0.084), ears=True,
         brow=1.0, bone=1.0, lips=1.0, eye=1.0, eye_x=0.0615, hook=0.0, sunk=0.0, age=0.0, muzzle=1.0):
    """A head with a skull in it. Written in real metres from between the eyes, front at -z, then stretched
    on to the plain head that everybody's hair and hats are made for."""
    ex = eye_x
    skull = U(ell((0, 0.043, 0.016), (0.155, 0.189, 0.173)), ell((0, -0.050, -0.030), (0.120, 0.135, 0.122)), k=0.05)
    skull = U(skull, ell((0, -0.108, -0.030), (0.102 * jaw, 0.072, 0.100)), k=0.045)
    skull = U(skull, ell((0.080 * jaw, -0.098, 0.004), (0.030, 0.040, 0.042)).sym(), k=0.035)
    skull = U(skull, ell((0, -0.163, -0.108), (0.043 * chin, 0.030, 0.034 * (0.5 + 0.5 * chin))), k=0.040)
    # Cheekbones, and what's under them.
    skull = U(skull, ell((0.086, -0.040, -0.104), (0.034, 0.022 * bone, 0.032 * bone)).sym(), k=0.034)
    if cheek > 0.98:
        fat = (cheek - 0.98) * 1.6
        skull = U(skull, ell((0.066, -0.088, -0.100), (0.044, 0.042, 0.036 + 0.030 * fat)).sym(), k=0.045)
    else:
        lean = (0.98 - cheek) * 0.055
        skull = skull.plus(lambda p: lean * np.exp(-((np.abs(p[:, 0]) - 0.080) / 0.030) ** 2 - ((p[:, 1] + 0.092) / 0.030) ** 2) * (p[:, 2] < 0.02))
    # Brow ridge, then a socket under it, then an eye in the socket with lids on.
    skull = U(skull, lock([(0.014, 0.030, -0.150), (0.052, 0.040, -0.146), (0.090, 0.034, -0.122), (0.112, 0.012, -0.090)], [0.012 * brow, 0.016 * brow, 0.015 * brow, 0.010], n=9).sym(), k=0.022)
    skull = cut(skull, ell((ex, -0.002, -0.166), (0.038, 0.024 + 0.004 * sunk, 0.030 + 0.006 * sunk), (0, -10, 0)).sym(), k=0.020)
    ball = ell((ex, -0.002, -0.1175), (0.034 * eye, 0.029 * eye, 0.0315), (0, -12, 0))
    skull = U(skull, ball.sym(), k=0.006)
    lid = lock([(ex - 0.031 * eye, -0.007, -0.1385), (ex - 0.014 * eye, 0.0165 * eye, -0.1500), (ex + 0.010 * eye, 0.0180 * eye, -0.1455), (ex + 0.033 * eye, -0.002, -0.1235)], [0.0028, 0.0050, 0.0052, 0.0036], n=12)
    under = lock([(ex - 0.028 * eye, -0.010, -0.1400), (ex, -0.0215 * eye, -0.1455), (ex + 0.031 * eye, -0.006, -0.1265)], [0.0020, 0.0032 + 0.0025 * age, 0.0022], n=9)
    skull = U(skull, lid.sym(), under.sym(), k=0.005)
    # The muzzle: what the lips sit on.
    skull = U(skull, ell((0, -0.102, -0.120), (0.046 * muzzle, 0.034, 0.030 * muzzle)), k=0.030)
    if lips > 0:
        up = lock([(-0.030, -0.1075, -0.1395), (-0.010, -0.1005, -0.1500), (0, -0.1020, -0.1515), (0.010, -0.1005, -0.1500), (0.030, -0.1075, -0.1395)], [0.0022, 0.0052 * lips, 0.0050 * lips, 0.0052 * lips, 0.0022], n=13)
        dn = lock([(-0.025, -0.1110, -0.1390), (0, -0.1165, -0.1485), (0.025, -0.1110, -0.1390)], [0.0024, 0.0070 * lips, 0.0024], n=11)
        skull = U(skull, up, k=0.006)
        skull = U(skull, dn, k=0.006)
        slot = lock([(-0.032, -0.1085, -0.1420), (0, -0.1082, -0.1560), (0.032, -0.1085, -0.1420)], [0.0010, 0.0022, 0.0010], n=11)
        skull = cut(skull, slot, k=0.004)
    if nose > 0:
        n, y0 = nose, -0.052 + nose_up * 0.7
        out = 0.150 + 0.030 * n
        mid = 0.5 + 0.5 * hook
        bridge = lock([(0, 0.018, -0.143), (0, (y0 + 0.018) * 0.5 + 0.004, -(0.146 + (out - 0.150) * (0.62 + 0.45 * hook))), (0, y0, -out)], [0.0095 * (0.6 + 0.4 * n), 0.0105 * (0.6 + 0.4 * n) * (0.7 + 0.3 * nose_w), 0.0145 * (0.55 + 0.45 * n)], n=9)
        tip = ell((0, y0 - 0.004, -out - 0.001), (0.0175 * n ** 0.6 * nose_w, 0.0150 * n ** 0.6, 0.0160 * n ** 0.6))
        wing = ell((0.0160 * nose_w * n ** 0.4, y0 - 0.0085, -out + 0.0150), (0.0095 * n ** 0.5, 0.0090 * n ** 0.5, 0.0130), (0, 18, 0)).sym()
        beak = U(U(bridge, tip, k=0.012), wing, k=0.0075)
        skull = U(skull, beak, k=0.013)
        hole = ell((0.0080 * nose_w * n ** 0.4, y0 - 0.0175 * n ** 0.5, -out + 0.0050), (0.0042, 0.0050, 0.0068)).sym()
        skull = cut(skull, hole, k=0.003)
    if age > 0:
        # It's been a long time, and there's been a lot of weather in it.
        fold = lock([(0.022, -0.056, -0.152), (0.040, -0.082, -0.143), (0.045, -0.108, -0.128)], [0.0024, 0.0034 * age, 0.0016], n=9)
        skull = cut(skull, fold.sym(), k=0.008)
        bag = lock([(ex - 0.024, -0.024, -0.143), (ex, -0.0335, -0.1430), (ex + 0.026, -0.024, -0.127)], [0.0014, 0.0022 * age, 0.0014], n=9)
        skull = cut(skull, bag.sym(), k=0.006)
        for i, y in enumerate((0.066, 0.083, 0.100)):
            line = lock([(-0.070, y - 0.004, -0.128), (-0.030, y + 0.002, -0.150), (0.030, y + 0.002, -0.150), (0.070, y - 0.004, -0.128)], [0.0006, 0.0018 * age, 0.0018 * age, 0.0006], n=11)
            skull = cut(skull, line, k=0.005)
    if ears:
        x = 0.153
        shell = ell((x + 0.004, -0.010, 0.012), (0.0125, 0.036, 0.024), (0, -26, 7))
        shell = U(shell, ell((x - 0.001, -0.040, 0.004), (0.009, 0.013, 0.012), (0, -20, 0)), k=0.012)
        shell = cut(shell, ell((x + 0.0165, -0.006, 0.002), (0.0085, 0.024, 0.0135), (0, -26, 7)), k=0.005)
        shell = U(shell, ell((x + 0.004, -0.012, -0.008), (0.006, 0.008, 0.005)), k=0.005)
        skull = U(skull, shell.sym(), k=0.008)

    def fn(p):
        y = p[:, 1] - cy
        q = np.stack((p[:, 0] * HEAD[0] / w, np.where(y < 0, y / long, y) * HEAD[1], p[:, 2] * HEAD[2]), 1)
        return skull(q) / 0.60
    f = F(fn)
    if neck:
        # A neck that could hold it up.
        r = neck[1] * 1.44
        f = U(f, cap((0, neck[0], 0.026), (0, cy - 0.14, 0.046), r * 1.04, r * 0.96), k=0.050)
    f.face = face_of(cy, w, long)
    return f


# ------------------------------------------------------------------ who's what shape
BUILDS = {
    "hero": Build(1.90, 0.94, 0.500, wide=(0.98, 0.92, 1.04, 1.06), deep=(1.0, 0.94, 1.02, 0.96), arm=1.00, leg=1.00),
    "brine": Build(1.86, 1.03, 0.455, wide=(0.98, 1.00, 0.98, 0.92), deep=(1.0, 1.06, 1.0, 0.92), arm=1.0, leg=1.06, hand=1.10, foot=1.05, stoop=0.03),
    "pell": Build(1.75, 0.97, 0.495, wide=(1.05, 0.86, 0.94, 0.90), deep=(1.0, 0.9, 0.98, 0.92), arm=0.86, leg=0.94, hand=0.90, foot=0.92),
    "wren": Build(1.46, 0.98, 0.375, wide=(1.05, 1.02, 0.98, 0.92), arm=0.84, leg=0.86, hand=0.88, foot=0.88, stoop=0.085),
    "quill": Build(1.94, 1.00, 0.490, wide=(0.92, 0.90, 0.90, 0.86), deep=(0.92, 0.9, 0.9, 0.86), arm=0.80, leg=0.84, hand=0.98, stoop=0.060),
    "tess": Build(1.79, 0.97, 0.500, wide=(0.98, 0.86, 0.96, 0.95), deep=(0.96, 0.9, 1.0, 0.92), arm=0.88, leg=0.94, hand=0.92, foot=0.94),
    "tamsin": Build(1.81, 0.98, 0.485, wide=(1.04, 0.95, 1.02, 1.00), arm=1.05, leg=1.05, hand=1.02, foot=1.0),
    "nyx": Build(1.70, 0.98, 0.470, wide=(0.96, 0.92, 0.94, 0.92), arm=0.84, leg=0.88, hand=0.96, stoop=0.05),
    "marlo": Build(2.06, 0.95, 0.455, wide=(0.92, 0.88, 1.06, 1.08), deep=(0.96, 0.92, 1.06, 1.02), arm=1.18, leg=1.02, hand=1.22, foot=1.10, neck=1.2, reach=1.04),
    "bex": Build(1.74, 0.97, 0.500, wide=(0.98, 0.84, 0.94, 0.94), deep=(0.95, 0.88, 0.96, 0.9), arm=0.90, leg=0.96, hand=0.92, foot=0.94),
    "pike": Build(2.10, 0.96, 0.510, wide=(0.90, 0.88, 0.94, 0.98), deep=(0.9, 0.86, 0.9, 0.9), arm=0.86, leg=0.84, hand=1.10, foot=1.08, stoop=0.05, reach=1.06),
    "mags": Build(1.52, 1.02, 0.420, wide=(1.04, 1.04, 1.02, 0.98), arm=1.04, leg=1.02, hand=1.00, foot=0.98),
    "pudding": Build(2.10, 1.04, 0.430, wide=(1.04, 1.08, 1.06, 1.02), deep=(1.04, 1.14, 1.06, 1.0), arm=1.20, leg=1.14, hand=1.28, foot=1.16, reach=1.02),
    "ines": Build(1.86, 0.95, 0.500, wide=(0.94, 0.86, 0.92, 0.94), arm=0.86, leg=0.90, hand=0.94, foot=0.96),
    "crake": Build(1.98, 0.96, 0.505, wide=(0.94, 0.86, 0.94, 0.98), deep=(0.92, 0.88, 0.94, 0.9), arm=0.88, leg=0.88, hand=0.96, foot=0.98),
    "redsail": Build(1.88, 1.00, 0.475, wide=(0.98, 0.98, 1.04, 1.04), arm=1.08, leg=1.02, hand=1.08, foot=1.04, stoop=0.035),
    "raider_b": Build(1.80, 0.96, 0.500, wide=(0.98, 0.86, 0.95, 0.96), deep=(0.96, 0.88, 0.96, 0.92), arm=0.92, leg=0.96, hand=0.96, foot=0.98),
    "raider_c": Build(1.96, 1.00, 0.445, wide=(1.02, 1.06, 1.06, 1.04), deep=(1.02, 1.14, 1.06, 1.0), arm=1.22, leg=1.10, hand=1.20, foot=1.10, neck=1.25, stoop=0.03),
    "wrecker": Build(1.95, 0.98, 0.490, wide=(0.94, 0.92, 0.94, 0.96), arm=0.92, leg=0.90, hand=1.06, foot=1.04, stoop=0.075),
    "redmane": Build(2.04, 1.00, 0.480, wide=(0.96, 0.96, 1.06, 1.08), arm=1.12, leg=1.02, hand=1.12, foot=1.06, neck=1.1),
    "ollie": Build(1.68, 1.04, 0.460, wide=(0.96, 0.98, 0.96, 0.92), arm=0.90, leg=0.96, hand=0.98, foot=1.02),
    "loft": Build(1.88, 1.03, 0.465, wide=(1.02, 1.04, 1.04, 1.00), deep=(1.0, 1.08, 1.06, 1.0), arm=1.04, leg=1.0, hand=1.04, foot=1.02),
    "halla": Build(1.88, 0.97, 0.490, wide=(1.0, 0.92, 1.02, 1.04), arm=1.04, leg=1.02, hand=1.00, foot=1.0),
    "jarl": Build(2.16, 1.00, 0.455, wide=(1.0, 1.02, 1.08, 1.08), deep=(1.0, 1.06, 1.08, 1.02), arm=1.22, leg=1.08, hand=1.24, foot=1.12, neck=1.2),
    "morel": Build(1.42, 1.02, 0.380, wide=(1.04, 1.04, 1.0, 0.94), arm=0.90, leg=0.92, hand=0.96, foot=0.94, stoop=0.07),
    "grett": Build(1.84, 1.02, 0.450, wide=(1.02, 1.02, 1.0, 0.98), deep=(1.0, 1.08, 1.02, 0.96), arm=1.14, leg=1.06, hand=1.12, foot=1.04),
    "fitch": Build(2.02, 0.98, 0.505, wide=(0.88, 0.84, 0.86, 0.90), deep=(0.88, 0.82, 0.86, 0.86), arm=0.78, leg=0.80, hand=1.12, foot=1.04, stoop=0.06, reach=1.05),
    "zuzu": Build(1.50, 1.05, 0.440, wide=(0.98, 0.94, 0.94, 0.90), arm=0.82, leg=0.90, hand=0.96, foot=1.0),
    "clinker": Build(1.66, 1.04, 0.420, wide=(1.04, 1.04, 1.06, 1.06), deep=(1.0, 1.08, 1.04, 1.0), arm=1.22, leg=1.06, hand=1.22, foot=1.06, neck=1.15),
}
# And what's different about their faces, on top of what's said where they're sculpted.
FACES = {
    "brine": dict(age=1.0, brow=1.15, sunk=0.5),
    "pell": dict(brow=0.50, jaw=0.88, chin=0.94, cheek=1.04, lips=1.20, eye=1.10, bone=1.05),
    "wren": dict(age=1.0, brow=0.55, cheek=1.08, jaw=0.94, chin=1.0, lips=0.85, eye=1.02),
    "quill": dict(age=0.8, brow=0.9, sunk=0.7, hook=0.35),
    "tess": dict(brow=0.60, jaw=0.88, chin=1.0, cheek=0.97, lips=1.15, eye=1.08, bone=1.12),
    "tamsin": dict(brow=0.55, jaw=0.92, cheek=1.02, lips=1.45, eye=1.08),
    "nyx": dict(brow=0.7, lips=0.8),
    "marlo": dict(brow=1.35, bone=1.15, sunk=0.3),
    "bex": dict(brow=0.70, jaw=0.88, chin=0.98, cheek=0.95, lips=1.25, eye=1.08, bone=1.18),
    "pike": dict(age=0.7, brow=0.9, sunk=0.8, hook=0.45),
    "mags": dict(age=0.9, brow=0.65, lips=1.0, cheek=1.14, jaw=1.0),
    "pudding": dict(brow=0.9, lips=1.35, cheek=1.22, jaw=1.12),
    "ines": dict(brow=0.60, jaw=0.88, lips=1.25, eye=1.06, bone=1.12),
    "crake": dict(age=0.45, brow=0.75, jaw=0.86, chin=1.05, lips=0.95, bone=1.3, hook=0.4, cheek=0.92),
    "redsail": dict(brow=1.25, hook=0.5, sunk=0.5, bone=1.1),
    "raider_b": dict(brow=0.75, jaw=0.88, chin=1.02, cheek=0.94, lips=1.15, eye=1.04, bone=1.22, hook=0.2),
    "raider_c": dict(brow=1.35, cheek=1.16, sunk=0.4, lips=1.1),
    "wrecker": dict(brow=1.1, sunk=1.0, age=0.5, bone=1.2),
    "redmane": dict(brow=1.35, sunk=0.4, age=0.45, bone=1.1, hook=0.3),
    "ollie": dict(brow=0.50, jaw=0.88, chin=0.88, cheek=1.10, lips=0.95, eye=1.14, nose=0.74),
    "loft": dict(age=0.4, brow=0.95),
    "halla": dict(brow=0.60, jaw=0.90, chin=1.02, cheek=0.98, lips=1.15, eye=1.08, bone=1.18),
    "jarl": dict(brow=1.5, sunk=0.8, age=0.7, hook=0.3),
    "morel": dict(age=0.8, brow=0.8),
    "grett": dict(age=0.7, brow=0.65, cheek=1.12, jaw=1.0, lips=1.05),
    "fitch": dict(age=0.6, hook=0.55, sunk=0.5),
    "zuzu": dict(brow=0.45, jaw=0.86, chin=0.84, cheek=1.08, lips=1.05, eye=1.16, nose=0.66),
    "clinker": dict(age=1.0, brow=1.25, sunk=0.4),
}
# Hats are made on the hero's head, and go on whoever's.
HERO = BUILDS["hero"]
