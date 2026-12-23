"""What the Isles sound like when nobody's playing anything: who's calling, what you're walking on, and
what it's like to stand there. All made up from nothing, squashed four to one, into audio/ambience.dat.

    python3 tools/make_ambience.py            (about ten seconds)
    python3 tools/make_ambience.py --wav DIR  also writes each as a .wav, to look at or listen to
"""
import json
import os
import struct
import sys
import wave
import zlib

import numpy as np

SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio", "ambience.dat")
R = np.random.default_rng(23)
ALL, LOOPS = {}, set()


def T(d):
    return np.arange(int(d * SR)) / SR


def noise(n):
    return R.standard_normal(n)


def band(x, lo, hi, soft=0.35):
    """Keep what's between lo and hi. Wraps round, so a loop stays a loop."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (np.maximum(f, 1e-3) / hi) ** (2 / soft)) if hi else np.ones_like(f)
    if lo:
        g = g / (1 + (lo / np.maximum(f, 1e-3)) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def norm(x, top=0.8):
    return x / max(np.abs(x).max(), 1e-9) * top


def fade(x, a=0.005, b=0.02):
    n = len(x)
    i, o = max(int(a * SR), 1), max(int(b * SR), 1)
    x = x.copy()
    x[:i] *= np.linspace(0, 1, i)
    x[n - o:] *= np.linspace(1, 0, o)
    return x


def curve(pts, n):
    """[(when from 0 to 1, what)] as a smooth line."""
    u = np.linspace(0, 1, n)
    x, y = zip(*pts)
    i = np.clip(np.searchsorted(x, u, "right") - 1, 0, len(x) - 2)
    x, y = np.array(x, float), np.array(y, float)
    k = np.clip((u - x[i]) / (x[i + 1] - x[i]), 0, 1)
    k = k * k * (3 - 2 * k)
    return y[i] * (1 - k) + y[i + 1] * k


def cry(d, f0, forms, loud=((0, 0), (0.1, 1), (0.7, 0.8), (1, 0)), shake=(0, 0), rasp=0.0, breath=0.05, tilt=1.0):
    """A throat: a buzz at f0, shaped by a mouth. forms: (hz or its curve, how wide, how much)."""
    n = int(d * SR)
    t = np.arange(n) / SR
    f = curve(f0, n) if isinstance(f0, (list, tuple)) else np.full(n, float(f0))
    f = f * (1 + shake[1] * 0.06 * np.sin(2 * np.pi * shake[0] * t))
    if rasp:
        f = f * (1 + rasp * 0.10 * band(noise(n), 0, 90) / 0.06)
    ph = 2 * np.pi * np.cumsum(f) / SR
    fm = [(curve(c, n) if isinstance(c, (list, tuple)) else np.full(n, float(c)), w, a) for c, w, a in forms]
    y = np.zeros(n)
    top = f.max()
    for k in range(1, 40):
        if k * f.min() > 7000:
            break
        hz = f * k
        g = sum(a * np.exp(-((hz - c) / w) ** 2) for c, w, a in fm) + 0.03
        y += np.sin(k * ph + k * 0.7) * g / k ** (0.5 * tilt) * (hz < 9500)
    y = y / max(np.abs(y).max(), 1e-9)
    m = sum(band(noise(n), c.mean() * 0.7, c.mean() * 1.4) * a for c, w, a in fm)
    y = y + m / max(np.abs(m).max(), 1e-9) * breath * 2.0
    if shake[1]:
        y *= 1 - 0.5 * min(shake[1], 1.0) * (0.5 + 0.5 * np.sin(2 * np.pi * shake[0] * t + 1))
    return y * curve(loud, n)


def lay(d, bits):
    """[(when, sound, how loud)] one on top of another."""
    n = int(d * SR)
    out = np.zeros(n)
    for at, x, g in bits:
        i = int(at * SR)
        m = min(len(x), n - i)
        if m > 0:
            out[i:i + m] += x[:m] * g
    return out


def wrap(d, bits):
    """The same, only what falls off the end comes back at the beginning."""
    n = int(d * SR)
    out = np.zeros(n)
    for at, x, g in bits:
        np.add.at(out, (int(at * SR) + np.arange(len(x))) % n, x * g)
    return out


def room(x, tail=0.8, wet=0.35, d=0.0):
    """An echo off something hard."""
    n = len(x) + int(tail * SR)
    ir = noise(int(tail * SR)) * np.exp(-np.arange(int(tail * SR)) / SR * 5.5 / tail)
    ir = band(ir, 200, 3200)
    w = np.fft.irfft(np.fft.rfft(x, 2 * n) * np.fft.rfft(ir, 2 * n), 2 * n)[:n]
    y = np.zeros(n)
    y[:len(x)] = x
    return y + norm(w, 1.0) * wet * np.abs(x).max()


def put(name, x, top=0.8, loop=False):
    ALL[name] = norm(x if loop else fade(x), top)
    if loop:
        LOOPS.add(name)


def blip(f, d, up=1.6, loud=1.0):
    t = T(d * 2)
    return np.sin(2 * np.pi * np.cumsum(f * (1 + up * np.clip(t / d, 0, 1.4) ** 1.6)) / SR) * np.exp(-t * 3 / d) * np.clip(t / 0.004, 0, 1) * loud


def chirp(notes, d=None):
    """[(when, from hz, to hz, how long, how loud)] each a small clean whistle."""
    end = max(q[0] + q[3] for q in notes) + 0.05
    out = np.zeros(int((d or end) * SR))
    for at, a, b, ln, g in notes:
        n = int(ln * SR)
        u = np.linspace(0, 1, n)
        f = a + (b - a) * (u * u * (3 - 2 * u))
        ph = 2 * np.pi * np.cumsum(f) / SR
        y = (np.sin(ph) + 0.16 * np.sin(2 * ph) + 0.05 * np.sin(3 * ph)) * np.sin(np.pi * u) ** 0.6 * g
        i = int(at * SR)
        m = min(n, len(out) - i)
        out[i:i + m] += y[:m]
    return out


# ---------------------------------------------------------------- who's calling

def voices():
    put("baa", cry(0.85, [(0, 300), (0.15, 345), (1, 285)], ((760, 260, 1.0), (1350, 260, 0.7), (2700, 500, 0.35)), shake=(8.5, 1.0), breath=0.10))
    put("moo", cry(1.9, [(0, 98), (0.25, 150), (0.7, 140), (1, 92)], (([(0, 260), (0.3, 520), (1, 300)], 170, 1.0), (900, 240, 0.35), (2100, 400, 0.10)), ((0, 0), (0.12, 0.8), (0.6, 1), (1, 0)), breath=0.06))
    g = lambda f, d: cry(d, [(0, f), (0.5, f * 1.25), (1, f * 0.9)], ((420, 200, 1.0), (1250, 350, 0.6), (2600, 500, 0.3)), ((0, 0), (0.2, 1), (1, 0)), shake=(34, 1.0), rasp=0.6, breath=0.45)
    put("oink", lay(0.75, [(0, g(105, 0.22), 1), (0.30, g(92, 0.17), 0.8), (0.52, g(120, 0.20), 0.7)]))
    put("bark", room(cry(0.24, [(0, 470), (0.3, 430), (1, 240)], ((900, 350, 1.0), (1900, 500, 0.5)), ((0, 0), (0.06, 1), (0.4, 0.7), (1, 0)), rasp=0.8, breath=0.30), 0.5, 0.18))
    y = lambda f: cry(0.16, [(0, f), (0.4, f * 1.35), (1, f * 0.8)], ((1300, 500, 1.0), (2600, 600, 0.4)), ((0, 0), (0.15, 1), (1, 0)), breath=0.12)
    put("yip", lay(0.7, [(0, y(640), 1), (0.21, y(690), 0.9), (0.44, y(600), 0.7)]))
    put("miaow", cry(0.72, [(0, 470), (0.35, 720), (0.7, 640), (1, 430)], (([(0, 700), (0.35, 1500), (1, 650)], 380, 1.0), (2900, 600, 0.35)), ((0, 0), (0.15, 0.7), (0.4, 1), (1, 0)), breath=0.05))
    t = T(1.9)
    put("purr", band(noise(len(t)), 60, 420) * (0.35 + 0.65 * np.maximum(np.sin(2 * np.pi * 25 * t), 0) ** 2) * (0.7 + 0.3 * np.sin(2 * np.pi * 0.62 * t)) * np.sin(np.pi * t / 1.9) ** 0.3, 0.6)
    t = T(0.16)
    th = np.sin(2 * np.pi * np.cumsum(60 + 70 * np.exp(-t * 60)) / SR) * np.exp(-t * 26)
    put("thump", lay(0.5, [(0, th, 1), (0.17, th, 0.7)]), 0.7)
    rb = lambda a, b, d: cry(d, [(0, a), (1, b)], ((900, 300, 1.0), (2100, 500, 0.5)), ((0, 0), (0.2, 1), (0.8, 1), (1, 0)), shake=(48, 1.0), breath=0.05)
    put("ribbit", lay(0.42, [(0, rb(420, 470, 0.13), 0.8), (0.16, rb(500, 690, 0.17), 1.0)]), 0.7)
    ar = lambda f: cry(0.27, [(0, f * 0.9), (0.3, f), (1, f * 0.75)], ((620, 240, 1.0), (1150, 280, 0.8), (2500, 500, 0.3)), ((0, 0), (0.12, 1), (0.6, 0.8), (1, 0)), rasp=0.7, breath=0.18)
    put("arf", lay(0.95, [(0, ar(270), 1), (0.32, ar(255), 0.95), (0.64, ar(262), 0.8)]))
    ck = lambda f, d: cry(d, [(0, f), (0.4, f * 1.2), (1, f * 0.85)], ((1100, 400, 1.0), (2300, 500, 0.4)), ((0, 0), (0.15, 1), (1, 0)), rasp=0.3, breath=0.12)
    put("cluck", lay(1.15, [(0, ck(400, 0.07), 0.6), (0.20, ck(410, 0.07), 0.7), (0.36, ck(395, 0.08), 0.7), (0.55, ck(430, 0.09), 0.8), (0.72, ck(520, 0.34), 1.0)]), 0.7)
    qk = lambda f: cry(0.17, [(0, f), (0.3, f * 1.1), (1, f * 0.8)], ((1050, 260, 1.0), (1850, 320, 0.9), (2900, 500, 0.4)), ((0, 0), (0.1, 1), (0.6, 0.8), (1, 0)), breath=0.08, tilt=0.4)
    put("quack", lay(1.05, [(0, qk(250), 1), (0.22, qk(240), 0.9), (0.43, qk(228), 0.75), (0.63, qk(215), 0.6), (0.82, qk(205), 0.45)]), 0.75)
    put("honk", lay(1.5, [(0, cry(0.35, [(0, 250), (1, 330)], ((800, 300, 1), (1700, 400, 0.6)), breath=0.2, shake=(16, 0.8)), 0.6), (0.38, cry(1.05, [(0, 330), (0.3, 450), (1, 350)], ((900, 300, 1), (1900, 450, 0.7)), ((0, 0), (0.08, 1), (0.75, 0.9), (1, 0)), breath=0.12, shake=(15, 1.0)), 1.0)]))
    put("purrr", cry(1.15, [(0, 170), (0.35, 118), (0.7, 165), (1, 130)], ((420, 160, 1.0), (1000, 260, 0.5)), ((0, 0), (0.15, 1), (0.8, 0.9), (1, 0)), shake=(29, 1.0), breath=0.10), 0.7)
    put("kraak", cry(0.52, [(0, 230), (0.2, 250), (1, 150)], ((1000, 380, 1.0), (2300, 600, 0.7)), ((0, 0), (0.06, 1), (0.6, 0.8), (1, 0)), shake=(42, 0.9), rasp=1.0, breath=0.5))
    t = T(0.6)
    put("hiss", band(noise(len(t)), 2600, 8000) * np.sin(np.pi * t / 0.6) ** 0.7, 0.45)
    put("plop", lay(0.45, [(0, blip(230, 0.10), 1), (0.10, blip(420, 0.06), 0.5), (0.03, band(noise(int(0.25 * SR)), 900, 5000) * np.exp(-T(0.25) * 16), 0.10)]), 0.7)
    # The ones you never see.
    put("song1", chirp([(0, 2100, 2350, 0.16, 1), (0.19, 1850, 1800, 0.14, 0.9), (0.36, 2500, 2050, 0.20, 1), (0.60, 1600, 2250, 0.22, 0.9), (0.86, 2950, 3300, 0.07, 0.5), (0.95, 3300, 2900, 0.07, 0.5), (1.05, 3000, 3500, 0.08, 0.4)]), 0.6)
    put("song2", chirp([(0.055 * i, 4300 + 350 * (i % 2), 3700 + 350 * (i % 2), 0.045, 0.5 + 0.5 * np.sin(i / 26 * np.pi)) for i in range(26)] + [(1.50, 3200, 4800, 0.09, 0.9)]), 0.5)
    put("song3", chirp([(0.26 * i, 3650 if i % 2 else 3050, 3300 if i % 2 else 2850, 0.13, 0.9) for i in range(7)]), 0.55)
    put("cuckoo", room(chirp([(0, 690, 670, 0.20, 1), (0.34, 545, 535, 0.30, 0.9), (1.35, 690, 670, 0.20, 1), (1.69, 545, 535, 0.30, 0.9)]), 0.9, 0.16), 0.55)
    ph = [(0, 2700, 2300, 0.10, 1), (0.13, 2300, 2900, 0.11, 0.9)]
    put("song4", chirp([(a + k * 0.29, b, c, d, g) for k in range(3) for a, b, c, d, g in ph] + [(1.1 + k * 0.17, 1900, 2150, 0.12, 0.9) for k in range(3)] + [(1.75 + k * 0.11, 3400, 2500, 0.07, 0.6) for k in range(4)]), 0.6)
    put("song5", chirp([(0, 3900, 3500, 0.34, 0.8), (0.40, 3500, 3150, 0.12, 0.8), (0.55, 3500, 3150, 0.12, 0.8), (0.70, 3500, 3150, 0.12, 0.7), (0.85, 3500, 3150, 0.12, 0.6)]), 0.5)
    hoo = lambda f, d: (np.sin(2 * np.pi * np.cumsum(np.full(int(d * SR), f) * (1 - 0.05 * np.linspace(0, 1, int(d * SR)))) / SR) + 0.10 * band(noise(int(d * SR)), 250, 800)) * np.sin(np.pi * np.linspace(0, 1, int(d * SR))) ** 0.7
    put("owl", room(lay(2.5, [(0, hoo(385, 0.42), 0.9), (0.95, hoo(370, 0.13), 0.6), (1.16, hoo(375, 0.13), 0.6), (1.40, hoo(388, 0.75), 1.0)]), 1.0, 0.18), 0.6)
    gl = lambda f, d: cry(d, [(0, f), (0.25, f * 1.5), (1, f * 0.95)], ((1900, 600, 1.0), (3400, 800, 0.5)), ((0, 0), (0.15, 1), (0.6, 0.8), (1, 0)), breath=0.06)
    put("gull", lay(2.0, [(0, gl(780, 0.42), 0.8), (0.50, gl(820, 0.40), 1), (0.95, gl(800, 0.30), 0.8), (1.28, gl(760, 0.26), 0.6), (1.56, gl(720, 0.24), 0.45)]), 0.6)
    cw = lambda f: cry(0.34, [(0, f), (0.3, f * 1.06), (1, f * 0.85)], ((1250, 350, 1.0), (2500, 600, 0.6)), ((0, 0), (0.08, 1), (0.7, 0.8), (1, 0)), shake=(60, 0.7), rasp=0.8, breath=0.35)
    put("crow", lay(1.25, [(0, cw(410), 1), (0.45, cw(400), 0.9), (0.88, cw(385), 0.7)]), 0.65)
    k_ = np.sin(2 * np.pi * 1150 * T(0.03)) * np.exp(-T(0.03) * 190) + 0.5 * np.sin(2 * np.pi * 690 * T(0.03)) * np.exp(-T(0.03) * 150)
    put("woodpecker", room(lay(0.95, [(i * 0.048 * (1 - i * 0.004), k_, 0.35 + 0.65 * np.sin(np.pi * (i + 1) / 17)) for i in range(16)]), 0.6, 0.25), 0.5)
    # Somebody talking, without saying anything. One of these to a syllable.
    for i, (a, b, v) in enumerate((((560, 720), 1.0, 0.12), ((420, 900), 1.0, 0.10), ((330, 2050), 1.0, 0.13), ((720, 1180), 1.0, 0.15), ((300, 800), 1.0, 0.11), ((480, 1850), 1.0, 0.09), ((640, 1000), 1.0, 0.16), ((380, 1400), 1.0, 0.12))):
        put("syl%d" % i, cry(v + 0.03, [(0, 128), (0.4, 140), (1, 118)], ((a[0], 130, 1.0), (a[1], 190, 0.55), (2600, 400, 0.14)), ((0, 0), (0.18, 1), (0.7, 0.8), (1, 0)), breath=0.05), 0.6)
    # And the ones you'd rather not.
    put("tchack", lay(0.55, [(0, cry(0.11, [(0, 950), (1, 620)], ((1700, 600, 1), (3200, 800, 0.6)), ((0, 0), (0.08, 1), (1, 0)), rasp=0.8, breath=0.4), 1), (0.17, cry(0.12, [(0, 1010), (1, 640)], ((1700, 600, 1), (3200, 800, 0.6)), ((0, 0), (0.08, 1), (1, 0)), rasp=0.8, breath=0.4), 0.9)]), 0.7)
    put("snuffle", lay(0.8, [(at, band(noise(int(0.13 * SR)), 300, 2200) * np.sin(np.pi * T(0.13) / 0.13) * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * T(0.13))), g_) for at, g_ in ((0, 0.7), (0.17, 1), (0.36, 0.8), (0.52, 1), (0.66, 0.5))]), 0.55)
    put("squeal", cry(0.55, [(0, 700), (0.2, 1250), (0.6, 1150), (1, 800)], ((1500, 600, 1.0), (3000, 800, 0.6)), ((0, 0), (0.08, 1), (0.7, 0.8), (1, 0)), shake=(22, 0.5), rasp=0.5, breath=0.18), 0.7)
    put("groan", cry(1.5, [(0, 82), (0.3, 104), (1, 62)], (([(0, 330), (0.4, 560), (1, 300)], 150, 1.0), (880, 180, 0.5), (2400, 400, 0.12)), ((0, 0), (0.2, 1), (0.6, 0.7), (1, 0)), shake=(6, 0.4), rasp=0.4, breath=0.22), 0.75)
    put("gurgle", lay(1.0, [(R.uniform(0, 0.75), blip(R.uniform(130, 330), R.uniform(0.05, 0.11)), R.uniform(0.4, 1)) for _ in range(13)]), 0.6)
    gg = lambda f: cry(0.09, [(0, f), (1, f * 1.25)], ((900, 350, 1), (2400, 500, 0.4)), ((0, 0), (0.3, 1), (1, 0)), breath=0.4)
    put("giggle", room(lay(0.75, [(i * 0.115, gg(520 + 40 * (i % 3)), 0.9 - 0.1 * i) for i in range(6)]), 0.7, 0.4), 0.5)
    put("chime_ice", lay(1.2, [(i * 0.07, np.sin(2 * np.pi * f * T(0.7)) * np.exp(-T(0.7) * 9), 0.5) for i, f in enumerate((2093, 2637, 3136, 2349, 3520))]), 0.4)


# ---------------------------------------------------------------- what you're walking on

def grains(d, n, lo, hi, each, decay, front=2.0):
    x = np.zeros(int(d * SR))
    for _ in range(n):
        at = d * 0.7 * R.random() ** front
        m = int(each * R.uniform(0.6, 1.4) * SR)
        g = noise(m) * np.exp(-np.arange(m) / SR * decay)
        i = int(at * SR)
        m = min(m, len(x) - i)
        x[i:i + m] += g[:m] * R.uniform(0.3, 1)
    return band(x, lo, hi)


def steps():
    for i in range(3):
        k = 1 + 0.08 * (i - 1)
        t = T(0.14)
        thud = lambda f, dec: np.sin(2 * np.pi * np.cumsum(f * k * (1 + 0.8 * np.exp(-t * 70))) / SR) * np.exp(-t * dec)
        put("grass%d" % i, lay(0.24, [(0, norm(grains(0.22, 16, 700 * k, 4600, 0.03, 90), 1), 0.55), (0, thud(80, 40), 0.55)]), 0.6)
        put("sand%d" % i, lay(0.26, [(0, norm(band(noise(int(0.24 * SR)), 350 * k, 2600) * np.sin(np.pi * np.clip(T(0.24) / 0.24, 0, 1)) ** 1.4 * np.exp(-T(0.24) * 7), 1), 0.7), (0, thud(70, 34), 0.35)]), 0.5)
        put("wood%d" % i, lay(0.24, [(0, thud(150, 30), 0.9), (0, np.sin(2 * np.pi * 390 * k * t) * np.exp(-t * 48), 0.35), (0, band(noise(len(t)), 900, 3800) * np.exp(-t * 130), 0.6)]), 0.65)
        put("stone%d" % i, lay(0.2, [(0, band(noise(len(t)), 1300 * k, 6200) * np.exp(-t * 85), 1), (0, thud(120, 60), 0.5), (0.03, band(noise(len(t)), 2000, 6500) * np.exp(-t * 120), 0.35)]), 0.5)
        put("snow%d" % i, lay(0.32, [(0, norm(grains(0.30, 60, 900 * k, 5200, 0.012, 160, 1.0) * np.sin(np.pi * T(0.30) / 0.30), 1), 0.8), (0, thud(62, 30), 0.3)]), 0.55)
        put("ash%d" % i, lay(0.26, [(0, norm(grains(0.24, 26, 500 * k, 3600, 0.022, 110, 1.4), 1), 0.75), (0, thud(66, 34), 0.45)]), 0.55)
        put("wet%d" % i, lay(0.36, [(0, norm(band(noise(int(0.32 * SR)), 500 * k, 5200) * np.exp(-T(0.32) * 13) * np.clip(T(0.32) / 0.02, 0, 1), 1), 0.6), (0.02, blip(260 * k, 0.06), 0.45), (0.09, blip(430 * k, 0.04), 0.3)]), 0.55)
    t = T(0.3)
    put("land", lay(0.3, [(0, np.sin(2 * np.pi * np.cumsum(52 + 60 * np.exp(-t * 45)) / SR) * np.exp(-t * 17), 1), (0, band(noise(len(t)), 300, 2400) * np.exp(-t * 34), 0.35)]), 0.7)


# ---------------------------------------------------------------- the boat, and other people's work

def things():
    for i, (f, d) in enumerate(((58, 0.95), (74, 0.7), (47, 1.25))):
        n = int(d * SR)
        r = curve([(0, f), (0.35, f * 1.9), (0.7, f * 1.3), (1, f * 0.8)], n) * (1 + 0.25 * band(noise(n), 0, 9) / 0.02 * 0.2)
        ph = np.cumsum(r) / SR
        stick = (1 - (ph % 1.0)) ** 7
        put("creak%d" % i, band(stick - stick.mean(), 240, 1700) * np.sin(np.pi * np.linspace(0, 1, n)) ** 0.8, 0.5)
    for i in range(2):
        d = 0.45
        t = T(d)
        put("flap%d" % i, sum(band(noise(len(t)), 60, 750) * np.exp(-np.maximum(t - a, 0) * 26) * (t >= a) * g for a, g in ((0, 1), (0.13 + 0.03 * i, 0.7), (0.25, 0.45))), 0.6)
    put("slap", lay(0.5, [(0, band(noise(int(0.4 * SR)), 180, 1500) * np.exp(-T(0.4) * 12), 1), (0.08, blip(200, 0.09), 0.3), (0.16, blip(310, 0.06), 0.25)]), 0.5)
    for i, f in enumerate((1180, 1560)):
        put("drip%d" % i, room(lay(0.3, [(0, blip(f, 0.035, 0.5), 1)]), 1.3, 0.5), 0.45)
    put("buoy", lay(2.2, [(a, sum(np.sin(2 * np.pi * f * T(1.5)) * g * np.exp(-T(1.5) * q) for f, g, q in ((392, 1, 2.4), (784 * 1.19, 0.5, 3.6), (1210, 0.35, 5), (2020, 0.2, 9))), g2) for a, g2 in ((0, 1), (0.62, 0.5))]), 0.4)
    # Wasps. Five of them'll do for a hundred.
    d = 2.2
    t = T(d)
    q = lambda f: round(f * d) / d
    bz = np.zeros(len(t))
    for f, w, a, g in ((176, 3.2, 0.0, 1), (189, 4.1, 1.3, 0.9), (203, 2.7, 2.2, 0.8), (221, 5.0, 3.9, 0.6), (243, 3.6, 5.1, 0.45)):
        ph = q(f) * t + 1.1 * np.sin(2 * np.pi * q(w) * t + a)
        bz += (((ph % 1.0) * 2 - 1) + 0.4 * np.sin(4 * np.pi * ph)) * g * (0.7 + 0.3 * np.sin(2 * np.pi * q(w * 0.5) * t + a))
    put("buzz", band(bz, 150, 3600), 0.5, True)
    # Rat-a-tat-tat.
    sn = lambda g: (band(noise(int(0.12 * SR)), 900, 7000) * np.exp(-T(0.12) * 42) * 0.8 + np.sin(2 * np.pi * 185 * T(0.12)) * np.exp(-T(0.12) * 34)) * g
    put("rattat", lay(0.95, [(0, sn(1), 1), (0.24, sn(0.6), 1), (0.32, sn(0.6), 1), (0.40, sn(0.9), 1), (0.60, sn(0.5), 1), (0.68, sn(0.5), 1), (0.76, sn(1), 1)]), 0.75)
    t = T(1.6)
    put("steam", band(noise(len(t)), 1800, 7500) * curve([(0, 0), (0.06, 1), (0.4, 0.5), (1, 0)], len(t)), 0.4)
    t = T(2.6)
    put("icegroan", room(band(noise(len(t)), 40, 160) * np.exp(-t * 1.6) + 0.5 * np.sin(2 * np.pi * np.cumsum(190 - 90 * t / 2.6 + 20 * np.sin(t * 9)) / SR) * np.exp(-t * 2.2), 1.2, 0.3), 0.55)
    put("clink", lay(0.5, [(0, sum(np.sin(2 * np.pi * f * T(0.4)) * g * np.exp(-T(0.4) * q) for f, g, q in ((2310, 1, 14), (3870, 0.6, 20), (5420, 0.3, 30))), 1)]), 0.35)
    put("fanfare", lay(2.3, [(a, cry(d, f, ((900, 400, 1), (1800, 500, 0.7), (3000, 700, 0.35)), ((0, 0), (0.06, 1), (0.8, 0.8), (1, 0)), breath=0.03, tilt=0.6), 1) for a, d, f in ((0, 0.20, 349.2), (0.22, 0.20, 349.2), (0.44, 0.20, 440), (0.66, 0.9, 523.3), (0.66, 0.9, 349.2))]), 0.55)


# ---------------------------------------------------------------- what it's like to stand there. All of these go round.

def slow(n, turns, seed, lo=0.0):
    """A wander that ends where it began."""
    g = np.random.default_rng(seed)
    u = np.arange(n) / n
    y = sum(np.sin(2 * np.pi * (k * u + g.random())) / k ** 0.6 for k in range(1, turns + 1))
    y = (y - y.min()) / (y.max() - y.min())
    return lo + (1 - lo) * y


def beds():
    D = 11.0
    n = int(D * SR)
    # Wind in leaves: it comes over in waves, and the top of it rustles.
    put("bed_leaves", band(noise(n), 250, 2400) * slow(n, 5, 1, 0.25) + 0.55 * band(noise(n), 2600, 7000) * slow(n, 7, 2, 0.05) ** 2, 0.5, True)
    # Up the beach, stop, and back down through the pebbles.
    w = np.zeros(n)
    for k in range(3):
        c = (k + 0.2) / 3
        u = (np.arange(n) / n - c) % 1.0 * 3
        up = np.where(u < 0.35, np.sin(u / 0.35 * np.pi / 2) ** 2, np.exp(-(u - 0.35) * 5.0))
        back = np.where(u > 0.40, np.sin(np.clip((u - 0.40) / 0.45, 0, 1) * np.pi) ** 1.5, 0)
        w += band(noise(n), 180, 2600) * up * (0.8 + 0.25 * k) + band(noise(n) * (R.random(n) < 0.03) * 5, 1500, 6500) * back * 0.42
    put("bed_shore", w + 0.10 * band(noise(n), 60, 400), 0.6, True)
    # Crickets, three of them, none of them listening to each other.
    t = np.arange(n) / SR
    y = 0.05 * band(noise(n), 100, 700) * slow(n, 4, 5, 0.3)
    for f, rate, gap, g, o in ((4310, 31, 11, 1.0, 0.0), (3890, 27, 9, 0.6, 0.3), (4720, 36, 14, 0.35, 0.7)):
        gate = np.maximum(np.sin(2 * np.pi * (gap / D) * t + o * 6.28), 0) ** 0.5
        y += np.sin(2 * np.pi * round(f * D) / D * t) * np.maximum(np.sin(2 * np.pi * round(rate * D) / D * t), 0) ** 2 * gate * g * 0.10
    put("bed_night", y, 0.35, True)
    # High up: a thin wind with a note in it.
    hw = band(noise(n), 120, 900) * slow(n, 6, 7, 0.3)
    wh = sum(band(noise(n), c * 0.985, c * 1.015, 0.05) * slow(n, 5, s, 0.0) ** 2 for c, s in ((520, 8), (780, 9), (1040, 10)))
    put("bed_high", hw / np.abs(hw).max() + 0.40 * wh / np.abs(wh).max(), 0.55, True)
    # The mountain, thinking.
    ru = band(noise(n), 22, 95) * slow(n, 7, 11, 0.35)
    cr = band(noise(n) * (R.random(n) < 0.0012) * 9, 700, 5200)
    put("bed_ember", ru / np.abs(ru).max() + 0.45 * cr / np.abs(cr).max() + 0.10 * norm(band(noise(n), 1500, 5000), 1) * slow(n, 5, 12) ** 3, 0.6, True)
    # Snow going past sideways.
    sn = band(noise(n), 260, 1300) * slow(n, 7, 13, 0.2)
    mo = sum(band(noise(n), c * 0.98, c * 1.02, 0.05) * slow(n, 6, s) ** 2 for c, s in ((330, 14), (415, 15), (660, 16)))
    put("bed_snow", sn / np.abs(sn).max() + 0.55 * mo / np.abs(mo).max() + 0.15 * norm(band(noise(n), 4000, 9000), 1) * slow(n, 9, 17) ** 2, 0.55, True)
    # The mire: gnats, and things coming up.
    gn = sum(np.sin(2 * np.pi * round(f * D) / D * t + 3 * np.sin(2 * np.pi * round(m * D) / D * t)) * slow(n, 6, s) ** 3 for f, m, s in ((610, 5.0, 18), (735, 6.2, 19), (560, 4.1, 20)))
    bb = wrap(D, [(R.uniform(0, D), blip(R.uniform(90, 300), R.uniform(0.05, 0.14)), R.uniform(0.2, 1)) for _ in range(40)])
    put("bed_bog", 0.09 * gn + 0.6 * norm(bb, 1) + 0.12 * norm(band(noise(n), 200, 900), 1) * slow(n, 4, 21, 0.4), 0.5, True)
    # Under the ground: a big quiet, and water finding its way down.
    lo = sum(np.sin(2 * np.pi * round(f * D) / D * t) * slow(n, 3, s, 0.3) * g for f, s, g in ((55, 22, 1), (82.5, 23, 0.5), (110.4, 24, 0.3)))
    dr = wrap(D, [(R.uniform(0, D), room(blip(R.uniform(900, 1900), 0.03, 0.5), 1.4, 0.55), R.uniform(0.2, 0.8)) for _ in range(9)])
    put("bed_cave", 0.30 * lo / np.abs(lo).max() + 0.5 * norm(dr, 1) + 0.16 * norm(band(noise(n), 90, 420), 1) * slow(n, 4, 25, 0.4), 0.45, True)
    # The forge: something big going round, and round, and it wants oiling.
    beat = []
    for k in range(11):
        beat += [(k * 1.0, np.sin(2 * np.pi * np.cumsum(48 + 50 * np.exp(-T(0.4) * 30)) / SR) * np.exp(-T(0.4) * 11), 1.0), (k * 1.0 + 0.5, band(noise(int(0.3 * SR)), 500, 2600) * np.exp(-T(0.3) * 18), 0.22)]
        if k % 3 == 1:
            beat.append((k * 1.0 + 0.72, ALL["steam"][:int(0.7 * SR)], 0.35))
        if k % 4 == 2:
            beat.append((k * 1.0 + 0.27, sum(np.sin(2 * np.pi * f * T(0.6)) * np.exp(-T(0.6) * q) for f, q in ((610, 8), (1490, 13), (2260, 20))), 0.14))
    put("bed_forge", wrap(D, beat) + 0.16 * norm(band(noise(n), 40, 260), 1), 0.6, True)
    # Rain, on everything.
    put("bed_rain", band(noise(n), 900, 7000) * slow(n, 6, 27, 0.7) + 1.5 * band(noise(n) * (R.random(n) < 0.01) * 4, 500, 3500), 0.5, True)
    # A lot of people, not saying anything in particular.
    y = np.zeros(n)
    for k in range(9):
        f = R.uniform(95, 230)
        talk = np.maximum(np.sin(2 * np.pi * (round(R.uniform(2.4, 4.4) * D) / D) * t + R.uniform(0, 6)), 0) * slow(n, 12, 40 + k) ** 1.5
        ph = 2 * np.pi * np.cumsum(f * (1 + 0.12 * (slow(n, 15, 60 + k) - 0.5))) / SR
        y += sum(np.sin(h * ph) * np.exp(-((h * f - 480) / 330) ** 2) for h in range(1, 9)) * talk
    ck = wrap(D, [(R.uniform(0, D), ALL["clink"], R.uniform(0.2, 0.7)) for _ in range(6)])
    put("bed_town", band(y / np.abs(y).max(), 120, 1500) + 0.16 * ck + 0.05 * norm(band(noise(n), 200, 1200), 1), 0.45, True)
    # Under the water it's all a long way off, and something's eating crisps.
    un = band(noise(n), 30, 240) * slow(n, 5, 28, 0.4)
    sh = band(noise(n) * (R.random(n) < 0.0045) * 6, 1800, 6500)
    put("bed_under", un / np.abs(un).max() + 0.16 * sh / np.abs(sh).max() + 0.25 * norm(wrap(D, [(R.uniform(0, D), blip(R.uniform(160, 420), R.uniform(0.05, 0.10)), R.uniform(0.2, 1)) for _ in range(16)]), 1), 0.5, True)
    # Afloat: along the planks, and under them.
    y = band(noise(n), 200, 1700) * slow(n, 9, 29, 0.2) ** 1.5
    put("bed_hull", y / np.abs(y).max() + 0.4 * norm(wrap(D, [(R.uniform(0, D), ALL["slap"], R.uniform(0.3, 1)) for _ in range(8)]), 1), 0.5, True)


# ---------------------------------------------------------------- packing

STEP = [7, 8, 9, 10, 11, 12, 13, 14, 16, 17, 19, 21, 23, 25, 28, 31, 34, 37, 41, 45, 50, 55, 60, 66, 73, 80, 88, 97, 107, 118, 130, 143, 157, 173, 190, 209, 230, 253, 279, 307, 337, 371, 408, 449, 494, 544, 598, 658, 724, 796, 876, 963, 1060, 1166, 1282, 1411, 1552, 1707, 1878, 2066, 2272, 2499, 2749, 3024, 3327, 3660, 4026, 4428, 4871, 5358, 5894, 6484, 7132, 7845, 8630, 9493, 10442, 11487, 12635, 13899, 15289, 16818, 18500, 20350, 22385, 24623, 27086, 29794, 32767]
TURN = [-1, -1, -1, -1, 2, 4, 6, 8]


def indoors():
    """Doors, clocks, and what comes through the wall."""
    t = T(0.5)
    latch = lambda: norm(band(noise(int(0.05 * SR)), 1200, 5200) * np.exp(-T(0.05) * 90), 1)
    knock = lambda f, k: np.sin(2 * np.pi * f * T(0.3) * (1 - 0.35 * T(0.3))) * np.exp(-T(0.3) * k)
    # A hinge sticks and slips, quicker as the door gets going.
    n = int(0.62 * SR)
    ph = np.cumsum(curve([(0, 26), (0.3, 58), (0.7, 88), (1, 40)], n)) / SR
    hinge = band((ph % 1.0 < 0.12) * 1.0 - 0.12, 380, 2300) * np.sin(np.pi * np.linspace(0, 1, n)) ** 0.6
    put("door_open", room(lay(1.0, [(0, latch(), 0.8), (0.05, latch(), 0.5), (0.10, norm(hinge, 1), 0.42), (0.10, knock(120, 22), 0.35)]), 0.5, 0.2), 0.6)
    put("door_shut", room(lay(0.9, [(0, knock(86, 15), 1.0), (0, norm(band(noise(int(0.2 * SR)), 90, 900) * np.exp(-T(0.2) * 26), 1), 0.7), (0.07, latch(), 0.6), (0.13, latch(), 0.35)]), 0.6, 0.22), 0.75)
    for i, f in enumerate((1850, 1420)):
        put("tick%d" % i, lay(0.09, [(0, np.sin(2 * np.pi * f * T(0.05)) * np.exp(-T(0.05) * 130), 0.7), (0, norm(band(noise(int(0.03 * SR)), 1500, 6500) * np.exp(-T(0.03) * 260), 1), 0.7), (0.004, np.sin(2 * np.pi * 300 * T(0.05)) * np.exp(-T(0.05) * 90), 0.5)]), 0.4)
    gong = lambda f, d, k: sum(a * np.sin(2 * np.pi * f * m * T(d)) * np.exp(-T(d) * k * (0.6 + 0.5 * m)) for m, a in ((1, 1), (2.01, 0.5), (2.76, 0.42), (5.4, 0.22)))
    put("clockbell", room(lay(4.2, [(0.55 * q, gong(f, 1.9, 1.7), 0.8) for q, f in enumerate((659, 523, 587, 392))] + [(2.4, gong(262, 1.7, 1.5), 1.0)]), 1.2, 0.25), 0.6)
    put("whip", norm(band(noise(int(0.16 * SR)), 900, 5200) * np.sin(np.pi * T(0.16) / 0.16) ** 3, 1), 0.35)
    put("dart", lay(0.22, [(0, knock(240, 40)[: int(0.2 * SR)], 1), (0, norm(band(noise(int(0.04 * SR)), 700, 3600) * np.exp(-T(0.04) * 120), 1), 0.6), (0.03, np.sin(2 * np.pi * 92 * T(0.16)) * np.exp(-T(0.16) * 22) * np.sin(2 * np.pi * 31 * T(0.16)), 0.35)]), 0.65)
    put("tray", lay(0.7, [(0, norm(band(noise(int(0.34 * SR)), 1700, 5600) * np.sin(np.pi * T(0.34) / 0.34) ** 1.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 47 * T(0.34))), 1), 0.45), (0.30, sum(a * np.sin(2 * np.pi * f * T(0.4)) * np.exp(-T(0.4) * k) for f, a, k in ((830, 1, 16), (1370, 0.7, 20), (2210, 0.5, 26))), 0.5)]), 0.5)
    # Wet finger, thin glass.
    d = T(1.5)
    put("jar", sum(a * np.sin(2 * np.pi * f * d + 0.5 * np.sin(2 * np.pi * 5.2 * d)) * np.exp(-d * k) for f, a, k in ((523.25, 1, 2.6), (1049, 0.42, 3.6), (1577, 0.16, 5.2), (2640, 0.10, 9.0))) * np.clip(d / 0.012, 0, 1), 0.55)

    D = 9.0
    n = int(D * SR)
    # A fire: breath, and then the odd bit of it going off.
    pops = np.zeros(n)
    for _ in range(150):
        i, ln = R.integers(0, n), int(R.uniform(0.003, 0.016) * SR)
        g = R.uniform(0.15, 1.0) ** 2.2 * norm(band(noise(ln + 40), 700 * R.uniform(0.7, 2.2), 7000) * np.exp(-np.arange(ln + 40) / SR * R.uniform(180, 520)), 1)
        pops[np.arange(i, i + len(g)) % n] += g
    put("bed_fire", 0.55 * band(noise(n), 60, 520) * slow(n, 9, 11, 0.45) + 1.5 * pops, 0.6, True)
    # Rain, but on somebody else's roof.
    drops = band(noise(n) * (R.random(n) < 0.02) * 6, 300, 1700)
    put("bed_roof", 0.5 * band(noise(n), 120, 900) * slow(n, 5, 12, 0.6) + 0.8 * drops, 0.5, True)
    # A mill: something big going round, and a wooden tooth, and the next one.
    y = 0.7 * band(noise(n), 50, 260) * (0.7 + 0.3 * np.sin(2 * np.pi * np.arange(n) / n * 9)) + 0.4 * band(noise(n), 900, 2600) * (0.35 + 0.65 * np.sin(2 * np.pi * np.arange(n) / n * 9) ** 2) * 0.35
    y = y / np.abs(y).max() + 0.55 * norm(wrap(D, [(k * D / 27, knock(170 + 22 * (k % 3), 32), 0.6 + 0.4 * (k % 3 == 0)) for k in range(27)]), 1)
    put("bed_mill", y, 0.55, True)
    # A roomful of people, none of them saying anything you could write down.
    says = []
    for _ in range(330):
        s = ALL["syl%d" % R.integers(8)]
        k = R.uniform(0.62, 1.25)
        x = np.interp(np.arange(0, len(s) - 1, k), np.arange(len(s)), s)
        says.append((R.uniform(0, D), x, R.uniform(0.12, 0.5)))
    crowd = band(wrap(D, says), 170, 1500)
    glasses = wrap(D, [(R.uniform(0, D), ALL["clink"], R.uniform(0.10, 0.35)) for _ in range(9)])
    put("bed_pub", crowd / np.abs(crowd).max() + 0.30 * glasses / max(np.abs(glasses).max(), 1e-6), 0.5, True)


def squash(x):
    """The way Godot does it: four bits to a sample."""
    s = np.clip(x * 32767, -32768, 32767).astype(int).tolist()
    if len(s) & 1:
        s.append(0)
    out = bytearray(4)
    prev = idx = 0
    low = 0
    for i, v in enumerate(s):
        st = STEP[idx]
        d = v - prev
        nib = 0
        vp = st >> 3
        if d < 0:
            nib, d = 8, -d
        if d >= st:
            nib |= 4
            d -= st
            vp += st
        st >>= 1
        if d >= st:
            nib |= 2
            d -= st
            vp += st
        st >>= 1
        if d >= st:
            nib |= 1
            vp += st
        prev = max(-32768, min(32767, prev - vp if nib & 8 else prev + vp))
        idx = max(0, min(88, idx + TURN[nib & 7]))
        if i & 1:
            out.append(low | nib << 4)
        else:
            low = nib
    return bytes(out)


if __name__ == "__main__":
    voices()
    steps()
    things()
    beds()
    indoors()
    book, body = {}, b""
    for name, x in ALL.items():
        q = squash(x)
        book[name] = [len(body), len(q), 1 if name in LOOPS else 0]
        body += q
    head = json.dumps(book, separators=(",", ":")).encode()
    with open(OUT, "wb") as f:
        f.write(struct.pack("<II", SR, len(head)) + head + body)
    print("%d sounds, %.0f s, %.2f MB" % (len(ALL), sum(len(x) for x in ALL.values()) / SR, os.path.getsize(OUT) / 1e6))
    if "--wav" in sys.argv:
        d = sys.argv[sys.argv.index("--wav") + 1]
        os.makedirs(d, exist_ok=True)
        for name, x in ALL.items():
            with wave.open(os.path.join(d, name + ".wav"), "wb") as w:
                w.setnchannels(1)
                w.setsampwidth(2)
                w.setframerate(SR)
                w.writeframes((np.clip(x, -1, 1) * 32767).astype(np.int16).tobytes())
