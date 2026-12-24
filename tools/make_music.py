"""Composes and renders the Seaward Trials soundtrack to audio/*.wav (dev tool)."""
import numpy as np, wave, os, sys

SR = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")


def mtof(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


def env(n, a, d, s, r, length):
    t = np.arange(n) / SR
    e = np.ones(n) * s
    e[t < a] = t[t < a] / max(a, 1e-4)
    m = (t >= a) & (t < a + d)
    e[m] = 1 - (1 - s) * (t[m] - a) / max(d, 1e-4)
    rel = t >= length
    e[rel] = s * np.exp(-(t[rel] - length) / max(r, 1e-4))
    return e


def voice(kind, f, length, vel=1.0):
    tail = 0.6
    n = int((length + tail) * SR)
    t = np.arange(n) / SR
    if kind == "flute":
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.3, 0, 1)
        ph = 2 * np.pi * f * np.cumsum(vib) / SR
        y = np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)
        y += np.random.uniform(-1, 1, n) * 0.02
        y *= env(n, 0.03, 0.1, 0.8, 0.12, length)
    elif kind == "pluck":
        y = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(4 * np.pi * f * t) + 0.2 * np.sin(6 * np.pi * f * t)
        y *= np.exp(-t * 4.0) * env(n, 0.004, 0.05, 1.0, 0.08, length)
    elif kind == "pad":
        y = sum(np.sin(2 * np.pi * f * k * t + k) / (k * k) for k in (1, 2, 3, 4)) * 0.8
        y *= env(n, 0.35, 0.3, 0.7, 0.4, length)
    elif kind == "square":
        y = np.sign(np.sin(2 * np.pi * f * t)) * 0.5 + np.sin(2 * np.pi * f * t) * 0.5
        y *= env(n, 0.005, 0.08, 0.5, 0.05, length)
    elif kind == "bass":
        y = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(4 * np.pi * f * t)
        y *= env(n, 0.005, 0.12, 0.6, 0.06, length)
    elif kind == "kick":
        fr = 50 + 90 * np.exp(-t * 30)
        y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 9)
    elif kind == "snare":
        y = np.random.uniform(-1, 1, n) * np.exp(-t * 18) * 0.7 + np.sin(2 * np.pi * 190 * t) * np.exp(-t * 25) * 0.4
    elif kind == "hat":
        y = np.diff(np.random.uniform(-1, 1, n + 1)) * np.exp(-t * 60) * 0.5
    elif kind == "horn":
        # Lur: a slow swell with a breathy edge.
        bend = 1 - 0.018 * np.exp(-t * 9)
        ph = 2 * np.pi * f * np.cumsum(bend) / SR
        bright = np.clip(t / 0.35, 0, 1)
        y = np.sin(ph) + 0.55 * np.sin(2 * ph) + (0.18 + 0.27 * bright) * np.sin(3 * ph) + 0.20 * bright * np.sin(4 * ph) + 0.12 * bright * np.sin(5 * ph)
        y *= env(n, 0.14, 0.25, 0.8, 0.22, length)
    elif kind == "reed":
        # Squeezebox: two reeds a hair apart, with a push of the bellows.
        y = np.zeros(n)
        for d, g in ((0.9965, 0.5), (1.0035, 0.5), (0.5, 0.16)):
            ph = f * d * t
            y += g * sum(np.sin(2 * np.pi * k * ph) / k ** 1.25 for k in (1, 2, 3, 4, 5, 6, 7))
        y *= env(n, 0.018, 0.10, 0.82, 0.045, length) * (1 + 0.05 * np.sin(2 * np.pi * 5.0 * t))
    elif kind == "fiddle":
        vib = 1 + 0.005 * np.sin(2 * np.pi * 6.0 * t) * np.clip((t - 0.08) / 0.2, 0, 1)
        ph = np.cumsum(f * vib) / SR
        y = sum(np.sin(2 * np.pi * k * ph) * a for k, a in ((1, 0.7), (2, 0.5), (3, 0.42), (4, 0.22), (5, 0.18), (6, 0.10)))
        y += np.convolve(np.random.uniform(-1, 1, n), np.ones(6) / 6, "same") * 0.05
        y *= env(n, 0.030, 0.10, 0.85, 0.05, length)
    elif kind in ("man", "woman", "crowd"):
        # A sung "oh": harmonics shaped by the mouth's own resonances, a scoop into the note, some breath.
        parts = {"man": ((1.0, 0.0),), "woman": ((1.0, 0.0),), "crowd": ((0.992, 0.021), (1.007, 0.0), (0.5, 0.013), (1.013, 0.034), (0.503, 0.027))}[kind]
        forms = ((520, 90, 1.0), (920, 120, 0.55), (2500, 260, 0.16)) if kind != "woman" else ((600, 110, 1.0), (1080, 140, 0.60), (2800, 300, 0.20))
        y = np.zeros(n)
        for det, late in parts:
            tt = np.maximum(t - late, 0)
            bend_ = 1 - 0.045 * np.exp(-tt * 16) + 0.006 * np.sin(2 * np.pi * (5.1 + det) * tt) * np.clip((tt - 0.18) / 0.25, 0, 1)
            ph = 2 * np.pi * np.cumsum(f * det * bend_) / SR
            for k in range(1, 28):
                hz = f * det * k
                if hz > 4200:
                    break
                g = sum(a * np.exp(-((hz - c) / (2.2 * w)) ** 2) for c, w, a in forms) + 0.10 / k
                y += np.sin(k * ph + det * 9) * g / k ** 0.35
        y += np.convolve(np.random.uniform(-1, 1, n), np.ones(9) / 9, "same") * 0.10
        y *= 0.34 / len(parts) ** 0.6 * env(n, 0.045, 0.12, 0.85, 0.07, length)
    elif kind == "stomp":
        fr = 58 + 60 * np.exp(-t * 34)
        y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 13) + np.convolve(np.random.uniform(-1, 1, n), np.ones(10) / 10, "same") * np.exp(-t * 34) * 1.1
    elif kind == "brass":
        ph = 2 * np.pi * f * np.cumsum(1 - 0.012 * np.exp(-t * 18)) / SR
        br = np.clip(t / 0.07, 0, 1)
        y = sum(np.sin(k * ph) * (0.9 ** k) * (1.0 if k < 3 else br) for k in range(1, 9)) * 0.45
        y *= env(n, 0.022, 0.14, 0.72, 0.09, length)
    elif kind == "lyre":
        # Plucked gut string (Karplus-Strong).
        N = max(int(SR / f), 2)
        rng = np.random.default_rng(int(f * 10))
        buf = np.convolve(rng.uniform(-1, 1, N), np.ones(5) / 5, "same")
        y = np.empty(n)
        for i in range(0, n, N):
            m = min(N, n - i)
            y[i:i + m] = buf[:m]
            buf = 0.4985 * (buf + np.roll(buf, 1))
        y *= 2.2 * env(n, 0.002, 0.05, 1.0, 0.25, length)
    elif kind == "drum":
        fr = 46 + 38 * np.exp(-t * 22)
        y = np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t * 5.0)
        y += np.convolve(np.random.uniform(-1, 1, n), np.ones(24) / 24, "same") * np.exp(-t * 26) * 1.6
    elif kind == "anvil":
        # A pick on rock, or near enough: none of it in tune with the rest of it.
        y = sum(np.sin(2 * np.pi * f * k * t) * a * np.exp(-t * d) for k, a, d in ((1.0, 0.5, 9), (2.76, 0.5, 14), (5.40, 0.35, 22), (8.93, 0.2, 34)))
        y += np.random.uniform(-1, 1, n) * np.exp(-t * 90) * 0.4
    elif kind == "tuba":
        ph = 2 * np.pi * f * np.cumsum(1 - 0.03 * np.exp(-t * 26)) / SR
        y = np.sin(ph) + 0.55 * np.sin(2 * ph) + 0.28 * np.sin(3 * ph) + 0.10 * np.sin(4 * ph)
        y *= env(n, 0.016, 0.10, 0.62, 0.05, length)
    elif kind == "clarinet":
        # Odd ones out: mostly odd harmonics, and a bit of a wobble once it's settled.
        vib = 1 + 0.003 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.15) / 0.2, 0, 1)
        ph = 2 * np.pi * f * np.cumsum(vib) / SR
        y = np.sin(ph) + 0.07 * np.sin(2 * ph) + 0.42 * np.sin(3 * ph) + 0.20 * np.sin(5 * ph) + 0.08 * np.sin(7 * ph)
        y *= 0.8 * env(n, 0.018, 0.06, 0.85, 0.05, length)
    elif kind == "box":
        # A steel tooth on a small drum with pins in it. Rings a bit sharp of itself.
        y = sum(np.sin(2 * np.pi * f * k * t) * a * np.exp(-t * d) for k, a, d in ((1.0, 0.8, 2.6), (2.0, 0.16, 4.5), (3.01, 0.10, 7), (6.27, 0.13, 16), (10.4, 0.05, 30)))
        y += np.convolve(np.random.uniform(-1, 1, n), np.ones(3) / 3, "same") * np.exp(-t * 160) * 0.10
        y *= env(n, 0.0015, 0.05, 1.0, 0.9, length)
    elif kind == "vibes":
        # Metal bars over pipes, with the little fans going round in the pipes.
        y = np.sin(2 * np.pi * f * t) * np.exp(-t * 1.5) + 0.24 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t * 5.5) + 0.07 * np.sin(2 * np.pi * f * 9.9 * t) * np.exp(-t * 16)
        y *= (1 + 0.26 * np.sin(2 * np.pi * 4.4 * t)) * env(n, 0.004, 0.05, 1.0, 0.55, length)
    elif kind == "bubble":
        # One, going up.
        y = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.6 * np.clip(t / max(length, 1e-3), 0, 1.4) ** 1.6)) / SR) * np.exp(-t * 3.2 / max(length, 1e-3)) * np.clip(t / 0.004, 0, 1)
    elif kind == "block":
        y = (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.51 * t)) * np.exp(-t * 55)
    else:
        raise ValueError(kind)
    return y * vel


def render(events, total):
    n = int(total * SR)
    out = np.zeros(n + SR * 2)
    for start, kind, f, length, vel in events:
        y = voice(kind, f, length, vel)
        i = int(start * SR)
        out[i:i + len(y)] += y
    # Wrap the tail back to the start so the loop is seamless.
    loop = out[:n].copy()
    loop[:len(out) - n] += out[n:]
    return loop


def write(name, y):
    y = y / max(np.max(np.abs(y)), 1e-6) * 0.85
    data = (y * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    print(name, len(y) / SR, "s")


def fight_theme():
    """Broadsides: the sea theme's key with its sleeves rolled up. Low strings gallop, brass answers."""
    e = 0.128
    bars = [("Dm", [(62, 3), (65, 2), (64, 1)]), ("Dm", [(62, 2), (57, 1), (62, 3)]), ("Bb", [(65, 3), (70, 2), (69, 1)]), ("C", [(67, 6)]),
            ("Dm", [(69, 3), (74, 2), (72, 1)]), ("F", [(69, 2), (65, 1), (69, 3)]), ("Gm", [(70, 1), (69, 1), (67, 1), (65, 1), (64, 1), (62, 1)]), ("A", [(61, 3), (64, 3)]),
            ("Dm", [(74, 2), (74, 1), (77, 2), (76, 1)]), ("C", [(76, 2), (72, 1), (67, 3)]), ("Bb", [(74, 2), (74, 1), (70, 2), (74, 1)]), ("F", [(72, 6)]),
            ("Gm", [(70, 3), (74, 3)]), ("Dm", [(77, 2), (74, 1), (69, 3)]), ("A", [(73, 1), (76, 1), (79, 1), (76, 1), (73, 1), (69, 1)]), ("Dm", [(74, 3), (-1, 3)])]
    root = {"Dm": 38, "Bb": 34, "C": 36, "F": 41, "Gm": 43, "A": 33}
    ch = {"Dm": (62, 65, 69), "Bb": (62, 65, 70), "C": (60, 64, 67), "F": (60, 65, 69), "Gm": (62, 67, 70), "A": (61, 64, 69)}
    ev = []
    for b, (c, notes) in enumerate(bars * 2):
        t0, pos = b * 6 * e, 0
        lead = "brass" if b % 16 < 8 else "fiddle"
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e, lead, mtof(m if lead == "brass" else m + 12), ln * e * 0.9, 0.20 if lead == "brass" else 0.15))
                if b >= 16:
                    ev.append((t0 + pos * e, "fiddle" if lead == "brass" else "brass", mtof(m), ln * e * 0.85, 0.08))
            pos += ln
        r = root[c]
        for k in range(6):
            ev.append((t0 + k * e, "bass", mtof(r + (12 if k in (2, 5) else 0)), e * 0.75, 0.42 if k % 3 == 0 else 0.26))
            ev.append((t0 + k * e, "hat", 0, 0.05, 0.10 if k % 3 else 0.18))
        for k in (0, 3):
            ev.append((t0 + k * e, "drum", 0, 0.25, 0.42 if k == 0 else 0.28))
        ev.append((t0 + 3 * e, "snare", 0, 0.12, 0.16))
        if b % 4 == 3:
            for k in (3, 4, 5):
                ev.append((t0 + k * e, "snare", 0, 0.1, 0.13 + 0.03 * k))
        for m in ch[c]:
            ev.append((t0, "pad", mtof(m - 12), 6 * e, 0.055))
    return render(ev, 32 * 6 * e)


SHANTY_BEAT = 0.56


def _shanty(part):
    """Heave Away, the Soup's Gone Cold: a caller and a crowd, four beats to the bar, stamping."""
    q = SHANTY_BEAT
    call = [(57, 0.5), (57, 0.5), (62, 1), (62, 0.5), (62, 0.5), (64, 0.5), (66, 0.5)], [(67, 1), (66, 0.5), (64, 0.5), (62, 1), (-1, 1)]
    call2 = [(57, 0.5), (57, 0.5), (62, 1), (66, 0.5), (66, 0.5), (67, 0.5), (69, 0.5)], [(71, 1), (69, 0.5), (67, 0.5), (66, 1), (-1, 1)]
    resp = [(69, 1), (69, 0.5), (67, 0.5), (66, 1), (62, 1)]
    resp2 = [(67, 1), (67, 0.5), (66, 0.5), (64, 1), (62, 1)]
    ref_ = [[(69, 1), (69, 0.5), (69, 0.5), (71, 1), (69, 1)], [(67, 0.5), (67, 0.5), (66, 0.5), (64, 0.5), (66, 1), (62, 1)],
            [(69, 1), (69, 0.5), (69, 0.5), (74, 1), (71, 1)], [(69, 0.5), (67, 0.5), (66, 0.5), (64, 0.5), (62, 2)]]
    verse = [("c", call[0]), ("c", call[1]), ("r", resp), ("c", call2[0]), ("c", call2[1]), ("r", resp2)]
    song = verse + [("f", b) for b in ref_] + [("-", [])] * 0
    song = song + song
    chords = ["D", "D", "A", "D", "G", "A", "D", "G", "D", "D"] * 2
    root = {"D": 38, "A": 45, "G": 43}
    ch = {"D": (62, 66, 69), "A": (61, 64, 69), "G": (62, 67, 71)}
    ev = []
    for b, (who, notes) in enumerate(song):
        t0, pos = b * 4 * q, 0
        for m, ln in notes:
            if m > 0:
                if who == "c" and part == "solo":
                    ev.append((t0 + pos * q, "man", mtof(m), ln * q * 0.92, 0.52))
                elif who in "rf" and part == "chorus":
                    ev.append((t0 + pos * q, "crowd", mtof(m), ln * q * 0.92, 0.62))
                    ev.append((t0 + pos * q, "woman", mtof(m + (0 if who == "r" else 3 if m % 12 in (6, 11) else 4)), ln * q * 0.9, 0.20))
                elif who in "rf" and part == "solo":
                    ev.append((t0 + pos * q, "man", mtof(m), ln * q * 0.92, 0.30))
            pos += ln
        if part == "solo":
            for k in range(4):
                ev.append((t0 + k * q, "stomp", 0, 0.2, 0.55 if k % 2 == 0 else 0.30))
                ev.append((t0 + (k + 0.5) * q, "lyre", mtof(ch[chords[b]][k % 3]), q * 0.6, 0.10))
            ev.append((t0, "bass", mtof(root[chords[b]]), 1.8 * q, 0.26))
            ev.append((t0 + 2 * q, "bass", mtof(root[chords[b]] + 7 - (12 if root[chords[b]] > 42 else 0)), 1.8 * q, 0.20))
            for m in ch[chords[b]]:
                ev.append((t0, "reed", mtof(m - 12), 3.8 * q, 0.035))
    return render(ev, len(song) * 4 * q)


def shanty_solo():
    return _shanty("solo")


def shanty_chorus():
    return _shanty("chorus")


def quiet_theme():
    """The drowned town: slow chords breathing in and out, a music box that's forgotten the end of the tune."""
    q = 1.05
    bars = [("Fm", [(72, 1.5), (68, .5), (65, 2)]), ("Fm", []), ("Db", [(68, 1), (65, 1), (61, 2)]), ("Ab", [(63, 3)]), ("Fm", [(72, 1.5), (73, .5), (72, 2)]), ("Bbm", [(70, 1), (68, 1), (65, 2)]), ("C", [(64, 4)]), ("C", [])]
    ch = {"Fm": (41, 53, 60, 68), "Db": (37, 53, 61, 65), "Ab": (44, 51, 60, 63), "Bbm": (46, 53, 61, 65), "C": (36, 52, 60, 67)}
    ev = []
    for b, (c, notes) in enumerate(bars * 2):
        t0, pos = b * 4 * q, 0
        for m, ln in notes:
            if b < 8 or b % 3:
                ev.append((t0 + pos * q, "lyre", mtof(m + 12), ln * q * 1.4, 0.16))
                ev.append((t0 + pos * q + 0.31, "lyre", mtof(m + 12), ln * q, 0.05))
            pos += ln
        for k, m in enumerate(ch[c]):
            ev.append((t0 + k * 0.12, "pad", mtof(m), 4.6 * q, 0.11 if k else 0.16))
        if b % 4 == 3:
            ev.append((t0 + 2 * q, "flute", mtof(ch[c][3]), 2.4 * q, 0.06))
    return render(ev, 16 * 4 * q)


def market_theme():
    """Driftmarket: a jig in six for squeezebox and fiddle, with everybody stamping."""
    e = 0.158
    A = [("D", [(74, 1), (78, 1), (81, 1), (81, 2), (78, 1)]), ("D", [(79, 1), (78, 1), (76, 1), (74, 2), (69, 1)]),
         ("G", [(71, 1), (74, 1), (79, 1), (83, 2), (79, 1)]), ("A", [(81, 1), (79, 1), (78, 1), (76, 3)]),
         ("D", [(74, 1), (78, 1), (81, 1), (81, 2), (78, 1)]), ("Bm", [(83, 1), (81, 1), (78, 1), (74, 2), (78, 1)]),
         ("G", [(79, 1), (78, 1), (76, 1), (74, 1), (73, 1), (71, 1)]), ("A", [(73, 2), (76, 1), (74, 3)])]
    B = [("Bm", [(78, 2), (78, 1), (78, 1), (76, 1), (74, 1)]), ("Bm", [(78, 1), (81, 1), (83, 1), (81, 3)]),
         ("G", [(79, 2), (79, 1), (79, 1), (78, 1), (76, 1)]), ("D", [(78, 1), (76, 1), (74, 1), (69, 3)]),
         ("Em", [(71, 1), (76, 1), (79, 1), (83, 2), (79, 1)]), ("A", [(81, 1), (79, 1), (76, 1), (73, 2), (76, 1)]),
         ("D", [(74, 1), (76, 1), (78, 1), (79, 1), (76, 1), (73, 1)]), ("D", [(74, 3), (-1, 3)])]
    root = {"D": 38, "G": 43, "A": 45, "Bm": 47, "Em": 40}
    chord = {"D": (62, 66, 69), "G": (62, 67, 71), "A": (61, 64, 69), "Bm": (62, 66, 71), "Em": (64, 67, 71)}
    ev = []
    for b, (ch, notes) in enumerate(A + A + B + B + A + B):
        t0, pos = b * 6 * e, 0
        lead = "reed" if (b // 8) % 2 == 0 else "fiddle"
        both_ = b >= 32
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e, lead, mtof(m), ln * e * 0.88, 0.17 if lead == "reed" else 0.15))
                if both_:
                    ev.append((t0 + pos * e, "fiddle" if lead == "reed" else "reed", mtof(m - (12 if b % 16 < 8 else 5)), ln * e * 0.85, 0.075))
            pos += ln
        for k in (0, 3):
            ev.append((t0 + k * e, "bass", mtof(root[ch] + (7 if k else 0)), 1.6 * e, 0.34))
            ev.append((t0 + k * e, "kick", 0, 0.2, 0.30 if b >= 8 else 0.14))
        for k in (2, 5):
            for m in chord[ch]:
                ev.append((t0 + k * e, "lyre", mtof(m), e * 1.2, 0.085))
            if b >= 16:
                ev.append((t0 + k * e, "snare", 0, 0.1, 0.055))
        for k in range(6):
            ev.append((t0 + k * e, "hat", 0, 0.05, 0.06 if k % 3 else 0.10))
    return render(ev, 48 * 6 * e)


def land_theme():
    """The Mainland: an air in three over a drone, for a fiddle that's walked up from the harbour."""
    q = 0.46
    A = [("G", [(74, 2), (71, 1)]), ("G", [(67, 1.5), (69, .5), (71, 1)]), ("C", [(72, 2), (76, 1)]), ("G", [(74, 3)]),
         ("F", [(72, 1.5), (69, .5), (72, 1)]), ("C", [(76, 2), (74, 1)]), ("D", [(69, 1.5), (71, .5), (69, 1)]), ("G", [(67, 3)])]
    B = [("G", [(79, 2), (78, 1)]), ("Em", [(76, 1.5), (74, .5), (71, 1)]), ("C", [(72, 1), (76, 1), (79, 1)]), ("G", [(74, 3)]),
         ("F", [(77, 1.5), (76, .5), (72, 1)]), ("C", [(76, 1), (74, 1), (72, 1)]), ("D", [(74, 1), (69, 1), (66, 1)]), ("G", [(67, 3)])]
    C = [("Em", [(71, 3)]), ("C", [(72, 2), (74, 1)]), ("G", [(71, 3)]), ("D", [(69, 3)]),
         ("Em", [(67, 1), (71, 1), (76, 1)]), ("C", [(76, 2), (72, 1)]), ("D", [(74, 1.5), (72, .5), (69, 1)]), ("G", [(67, 3)])]
    root = {"G": 43, "C": 48, "F": 41, "D": 38, "Em": 40}
    arp = {"G": (55, 59, 62), "C": (55, 60, 64), "F": (57, 60, 65), "D": (57, 62, 66), "Em": (55, 59, 64)}
    ev = []
    for b, (ch, notes) in enumerate(A + A + B + A + C + B):
        t0, pos, part = b * 3 * q, 0, b // 8
        lead = "flute" if part in (0, 4) else "fiddle"
        for m, ln in notes:
            ev.append((t0 + pos * q, lead, mtof(m), ln * q * 0.94, 0.20 if lead == "flute" else 0.15))
            if part in (2, 5):
                ev.append((t0 + pos * q, "flute", mtof(m - 12), ln * q * 0.92, 0.10))
            # A grace note, off the beat, where a fiddle would.
            if lead == "fiddle" and ln >= 2:
                ev.append((t0 + pos * q - 0.055, "fiddle", mtof(m + 2), 0.05, 0.07))
            pos += ln
        for k, m in enumerate(arp[ch]):
            ev.append((t0 + k * q, "lyre", mtof(m), q * 1.7, 0.16 if k == 0 else 0.11))
            ev.append((t0 + (k + 0.5) * q, "lyre", mtof(arp[ch][(k + 1) % 3] + 12), q * 0.9, 0.06))
        ev.append((t0, "bass", mtof(root[ch]), 2.4 * q, 0.22))
        # The pipes, over the hill.
        for m in (43, 50):
            ev.append((t0, "pad", mtof(m), 3 * q, 0.07))
        if part >= 1:
            ev.append((t0, "drum", 0, 0.4, 0.20))
            ev.append((t0 + 2 * q, "drum", 0, 0.3, 0.10))
    return render(ev, 48 * 3 * q)


def mine_theme():
    """Muckle's Mine: wheels on rails, somebody else's pick, and brass that thinks it's in charge."""
    s = 0.112
    A = [("Dm", [(62, 3), (65, 1), (69, 2), (68, 2), (69, 4), (-1, 4)]), ("Dm", [(62, 3), (65, 1), (69, 2), (72, 2), (70, 4), (-1, 4)]),
         ("Gm", [(67, 3), (70, 1), (74, 2), (73, 2), (74, 4), (70, 4)]), ("A", [(69, 2), (73, 2), (76, 2), (73, 2), (69, 4), (-1, 4)])]
    B = [("Bb", [(74, 4), (77, 4), (74, 4), (70, 4)]), ("F", [(72, 4), (77, 4), (76, 2), (74, 2), (72, 4)]),
         ("Gm", [(70, 2), (74, 2), (79, 4), (77, 4), (74, 4)]), ("A", [(76, 6), (73, 2), (69, 8)])]
    root = {"Dm": 38, "Gm": 43, "A": 45, "Bb": 46, "F": 41}
    chord = {"Dm": (57, 62, 65), "Gm": (58, 62, 67), "A": (57, 61, 64), "Bb": (58, 62, 65), "F": (57, 60, 65)}
    ev = []
    order = A + A + B + A + B + A
    for b, (ch, notes) in enumerate(order):
        t0, pos, part = b * 16 * s, 0, b // 4
        lead = {0: "brass", 1: "reed", 2: "reed", 3: "brass", 4: "brass", 5: "reed"}[part]
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * s, lead, mtof(m), ln * s * 0.80, 0.17))
                if part in (3, 4):
                    ev.append((t0 + pos * s, "reed", mtof(m - 12), ln * s * 0.78, 0.09))
            pos += ln
        # Clickety, clack. Clickety, clack.
        for k in range(16):
            ev.append((t0 + k * s, "hat", 0, 0.05, (0.13, 0.05, 0.08, 0.05)[k % 4]))
        for k in (0, 1, 8, 9):
            ev.append((t0 + k * s, "stomp", 0, 0.1, 0.16 if k % 8 else 0.26))
        r = root[ch]
        for k, m in ((0, r), (3, r), (6, r + 7), (8, r), (11, r), (14, r + (3 if ch in ("Dm", "Gm") else 4))):
            ev.append((t0 + k * s, "bass", mtof(m), 1.7 * s, 0.32))
        for k in (4, 12):
            for m in chord[ch]:
                ev.append((t0 + k * s, "lyre", mtof(m), 2 * s, 0.09))
            ev.append((t0 + k * s, "snare", 0, 0.1, 0.10))
        for m in chord[ch]:
            ev.append((t0, "pad", mtof(m - 12), 16 * s, 0.035))
        if b % 2:
            ev.append((t0 + 6 * s, "anvil", 1180, 0.4, 0.075))
            ev.append((t0 + 10 * s, "anvil", 1180, 0.4, 0.055))
        if b % 4 == 3:
            for k in range(4):
                ev.append((t0 + (12 + k) * s, "drum", 0, 0.2, 0.12 + 0.05 * k))
    return render(ev, len(order) * 16 * s)


def show_theme():
    """The Driftmarket Players: the band's three people. One of them is the tuba."""
    e = 0.20
    A = [("C", [(76, 1), (77, 1), (79, 2), (76, 2), (72, 2)]), ("G7", [(74, 1), (76, 1), (77, 2), (74, 2), (71, 2)]),
         ("G7", [(71, 1), (72, 1), (74, 2), (77, 2), (76, 1), (74, 1)]), ("C", [(76, 2), (72, 2), (67, 2), (-1, 2)]),
         ("C", [(76, 1), (77, 1), (79, 2), (84, 2), (82, 2)]), ("F", [(81, 2), (77, 2), (81, 2), (84, 2)]),
         ("G7", [(83, 1), (81, 1), (79, 2), (77, 2), (74, 2)]), ("C", [(72, 2), (76, 1), (74, 1), (72, 2), (-1, 2)])]
    B = [("Am", [(76, 2), (81, 2), (80, 1), (81, 1), (76, 2)]), ("E7", [(74, 2), (71, 2), (68, 2), (71, 2)]),
         ("Am", [(72, 2), (76, 2), (75, 1), (76, 1), (72, 2)]), ("E7", [(71, 4), (-1, 4)]),
         ("F", [(77, 2), (81, 2), (84, 2), (81, 2)]), ("C", [(79, 2), (76, 2), (72, 2), (76, 2)]),
         ("D7", [(78, 2), (81, 2), (78, 1), (76, 1), (74, 2)]), ("G7", [(79, 1), (77, 1), (74, 1), (71, 1), (67, 2), (-1, 2)])]
    root = {"C": (36, 43), "G7": (43, 38), "F": (41, 36), "Am": (45, 40), "E7": (40, 47), "D7": (38, 45)}
    chord = {"C": (64, 67, 72), "G7": (65, 67, 71), "F": (65, 69, 72), "Am": (64, 69, 72), "E7": (62, 68, 71), "D7": (66, 69, 72)}
    ev = []
    for b, (ch, notes) in enumerate(A + B + A):
        t0, pos = b * 8 * e, 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e, "clarinet", mtof(m), ln * e * (0.62 if ln <= 2 else 0.9), 0.20))
                if b >= 16:
                    ev.append((t0 + pos * e, "reed", mtof(m - 12), ln * e * 0.6, 0.08))
            pos += ln
        # Oom. Pah. Oom. Pah.
        for k, m in ((0, root[ch][0]), (4, root[ch][1])):
            ev.append((t0 + k * e, "tuba", mtof(m), 1.5 * e, 0.34))
        for k in (2, 6):
            for m in chord[ch]:
                ev.append((t0 + k * e, "reed", mtof(m), 0.7 * e, 0.075))
            ev.append((t0 + k * e, "snare", 0, 0.1, 0.07))
        ev.append((t0, "kick", 0, 0.2, 0.20))
        ev.append((t0 + 4 * e, "kick", 0, 0.2, 0.14))
        for k in ((3, 7) if b % 2 else (5, 6, 7)):
            ev.append((t0 + k * e, "block", 980 if k != 7 else 760, 0.1, 0.13))
        if b % 8 == 7:
            ev.append((t0 + 7 * e, "hat", 0, 0.3, 0.4))
    return render(ev, 24 * 8 * e)


def attic_theme():
    """The Attic: a music box somebody put somewhere safe. A waltz. One tooth's gone."""
    e = 0.44
    A = [("F", [(84, 2), (81, 1)]), ("Dm", [(81, 2), (77, 1)]), ("Gm", [(79, 1), (82, 1), (86, 1)]), ("C7", [(84, 3)]),
         ("F", [(84, 1), (86, 1), (88, 1)]), ("Dm", [(89, 2), (86, 1)]), ("C7", [(82, 1), (79, 1), (76, 1)]), ("F", [(77, 3)])]
    B = [("Bb", [(86, 2), (82, 1)]), ("F", [(84, 2), (81, 1)]), ("Gm", [(82, 1), (79, 1), (82, 1)]), ("D7", [(81, 3)]),
         ("Gm", [(82, 2), (86, 1)]), ("Bbm", [(85, 2), (82, 1)]), ("F", [(84, 1), (81, 1), (77, 1)]), ("C7", [(79, 3)])]
    C = B[:6] + [("C7", [(79, 1), (82, 1), (76, 1)]), ("F", [(77, 3)])]
    low = {"F": (53, 60, 65, 69), "Dm": (50, 57, 65, 69), "Gm": (55, 58, 62, 67), "C7": (48, 58, 64, 67), "Bb": (46, 58, 62, 65), "D7": (50, 57, 60, 66), "Bbm": (46, 58, 61, 65)}
    rng = np.random.default_rng(3)
    ev = []
    for b, (ch, notes) in enumerate(A + B + A + C):
        t0, pos = b * 3 * e, 0
        for m, ln in notes:
            late = rng.uniform(-0.012, 0.016)
            if not (b == 18 and pos == 1):     # that's the one
                ev.append((max(t0 + pos * e + late, 0), "box", mtof(m), ln * e * 1.1, 0.24))
                if b >= 16:
                    # Second time round there's another row of teeth joins in.
                    ev.append((max(t0 + pos * e + late + 0.02, 0), "box", mtof(m - 12), ln * e, 0.09))
                    if ln >= 2:
                        ev.append((t0 + (pos + 1) * e, "box", mtof(m + 12), e * 0.8, 0.05))
            pos += ln
        c = low[ch]
        ev.append((t0, "box", mtof(c[0]), 3 * e, 0.20))
        for k in (1, 2):
            for m in c[1:3] if k == 1 else c[2:4]:
                ev.append((t0 + k * e + rng.uniform(0, 0.01), "box", mtof(m), e * 0.9, 0.075))
        for m in c[1:4]:
            ev.append((t0, "pad", mtof(m), 3 * e, 0.016))
        if b >= 8 and b % 8 in (0, 1, 4, 5):
            ev.append((t0, "clarinet", mtof(c[2]), 2.8 * e, 0.035))
        # And a clock, still going.
        for k in range(3):
            ev.append((t0 + k * e, "block", 1750 if (b * 3 + k) % 2 else 1420, 0.06, 0.028))
    return render(ev, 32 * 3 * e)


def mire_theme():
    """Lanternmire: a slow lilt in six, plucked strings like dripping water, a wandering flute."""
    e = 0.27
    bars = [
        ("Dm", [(74, 3), (77, 2), (76, 1)]), ("Dm", [(74, 2), (69, 4)]), ("Eb", [(75, 3), (79, 2), (77, 1)]), ("Dm", [(74, 6)]),
        ("Gm", [(70, 2), (74, 1), (79, 3)]), ("Dm", [(77, 2), (74, 1), (69, 3)]), ("Eb", [(75, 1), (74, 1), (72, 1), (70, 3)]), ("Dm", [(69, 3), (-1, 3)]),
        ("Dm", []), ("Eb", [(82, 1), (79, 1), (75, 1), (-1, 3)]), ("Gm", []), ("A", [(81, 1), (76, 1), (73, 1), (-1, 3)]),
    ]
    arp = {"Dm": (50, 57, 62, 65, 62, 57), "Eb": (51, 58, 63, 67, 63, 58), "Gm": (43, 55, 58, 62, 58, 55), "A": (45, 57, 61, 64, 61, 57)}
    ev = []
    for b, (ch, notes) in enumerate(bars * 2):
        t0 = b * 6 * e
        pos = 0
        for m, ln in notes:
            if m > 0:
                kind = "flute" if m < 81 and b < 12 else "pluck"
                ev.append((t0 + pos * e, kind, mtof(m), ln * e * 0.95, 0.22 if kind == "flute" else 0.18))
                if b >= 12:
                    ev.append((t0 + pos * e + 0.5 * e, "pluck", mtof(m + 12), 0.3, 0.05))
            pos += ln
        for k, m in enumerate(arp[ch]):
            ev.append((t0 + k * e, "lyre", mtof(m), e * 2.2, 0.20 if k == 0 else 0.13))
        ev.append((t0, "bass", mtof(arp[ch][0] - 12), 3.5 * e, 0.24))
        for m in arp[ch][1:4]:
            ev.append((t0, "pad", mtof(m), 6 * e, 0.05))
        if b % 2 == 1:
            ev.append((t0 + 4 * e, "drum", 0, 0.3, 0.16))
        ev.append((t0 + (2 + b * 7 % 4) * e, "pluck", mtof((93, 98, 89, 94)[b % 4]), 0.2, 0.045))
    return render(ev, len(bars) * 2 * 6 * e)


def frost_theme():
    """Rimehold: a drone, a war drum far off, a lyre and an answering horn."""
    q = 0.78
    bars = [
        ("Em", [(64, 1), (67, 1), (71, 1.5), (69, .5)]), ("Em", [(67, 1), (66, .5), (64, .5), (62, 2)]),
        ("C", [(64, 1), (67, 1), (72, 1.5), (71, .5)]), ("D", [(69, 1), (66, 1), (62, 2)]),
        ("Em", [(71, 1), (74, .5), (76, .5), (74, 1), (71, 1)]), ("G", [(74, 1), (71, .5), (69, .5), (67, 2)]),
        ("Am", [(69, 1), (72, 1), (71, .5), (69, .5), (67, 1)]), ("Em", [(66, 1), (64, 3)]),
        ("C", []), ("D", []), ("Em", []), ("Em", []),
    ]
    horn = {8: [(55, 2), (60, 1.5), (59, .5)], 9: [(57, 3), (54, 1)], 10: [(52, 1), (55, 1), (59, 2)], 11: [(57, 1), (54, 1), (52, 2)]}
    root = {"Em": 40, "C": 36, "D": 38, "G": 43, "Am": 45}
    arp = {"Em": (52, 59, 64, 67), "C": (48, 55, 60, 64), "D": (50, 57, 62, 66), "G": (55, 59, 62, 67), "Am": (45, 57, 60, 64)}
    ev = []
    for b, (ch, notes) in enumerate(bars):
        t0 = b * 4 * q
        pos = 0
        for m, ln in notes:
            ev.append((t0 + pos * q, "flute", mtof(m), ln * q * 0.94, 0.24))
            ev.append((t0 + pos * q, "lyre", mtof(m - 12), ln * q * 0.9, 0.10))
            pos += ln
        pos = 0
        for m, ln in horn.get(b, []):
            ev.append((t0 + pos * q, "horn", mtof(m), ln * q * 0.95, 0.20))
            ev.append((t0 + pos * q, "horn", mtof(m - 12), ln * q * 0.95, 0.10))
            pos += ln
        a = arp[ch]
        for k in range(8):
            ev.append((t0 + k * q / 2, "lyre", mtof(a[(0, 1, 2, 3, 2, 3, 2, 1)[k]]), q * 0.9, 0.15 if k % 4 else 0.21))
        for m in (28, 40, 47):
            ev.append((t0, "pad", mtof(m), 4 * q, 0.10 if m == 28 else 0.055))
        ev.append((t0, "bass", mtof(root[ch]), 1.8 * q, 0.22))
        ev.append((t0, "drum", 0, 0.5, 0.50))
        ev.append((t0 + 2.5 * q, "drum", 0, 0.4, 0.26))
        if b >= 8 or b % 4 == 3:
            ev.append((t0 + 3.0 * q, "drum", 0, 0.4, 0.34))
            ev.append((t0 + 3.5 * q, "drum", 0, 0.4, 0.22))
    return render(ev, len(bars) * 4 * q)


def sea_theme():
    e8 = 0.19
    bars = [
        ("D", [(66, 2), (69, 1), (74, 2), (73, 1)]), ("G", [(71, 3), (67, 2), (69, 1)]),
        ("D", [(66, 2), (69, 1), (74, 2), (76, 1)]), ("A", [(73, 4), (71, 1), (69, 1)]),
        ("D", [(66, 2), (69, 1), (74, 2), (73, 1)]), ("G", [(71, 2), (74, 1), (76, 2), (78, 1)]),
        ("A", [(76, 2), (73, 1), (69, 2), (71, 1)]), ("D", [(74, 6)]),
        ("Bm", [(71, 2), (74, 1), (78, 3)]), ("G", [(79, 2), (78, 1), (76, 3)]),
        ("D", [(74, 2), (76, 1), (78, 2), (74, 1)]), ("A", [(76, 3), (73, 3)]),
        ("Bm", [(71, 2), (74, 1), (78, 3)]), ("G", [(79, 2), (81, 1), (79, 2), (78, 1)]),
        ("A", [(76, 2), (78, 1), (76, 2), (73, 1)]), ("D", [(74, 4), (-1, 2)]),
    ]
    roots = {"D": 38, "G": 43, "A": 45, "Bm": 47}
    chords = {"D": (62, 66, 69), "G": (62, 67, 71), "A": (61, 64, 69), "Bm": (62, 66, 71)}
    ev = []
    for b, (ch, notes) in enumerate(bars * 2):
        t0 = b * 6 * e8
        second = b >= len(bars)
        pos = 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e8, "flute" if not second else "pluck", mtof(m + (0 if not second else 0)), ln * e8 * 0.95, 0.32 if not second else 0.3))
                if second:
                    ev.append((t0 + pos * e8, "flute", mtof(m - 12), ln * e8 * 0.9, 0.12))
            pos += ln
        r = roots[ch]
        ev.append((t0, "bass", mtof(r), 2.5 * e8, 0.45))
        ev.append((t0 + 3 * e8, "bass", mtof(r + 7), 2.5 * e8, 0.35))
        for m in chords[ch]:
            ev.append((t0, "pad", mtof(m - 12), 6 * e8, 0.07))
        for k in range(6):
            ev.append((t0 + k * e8, "hat", 0, 0.05, 0.12 if k % 3 else 0.22))
        if second:
            ev.append((t0, "kick", 0, 0.2, 0.25))
            ev.append((t0 + 3 * e8, "kick", 0, 0.2, 0.18))
    return render(ev, len(bars) * 2 * 6 * e8)


def boss_theme():
    e8 = 0.2
    bars = [
        ("Dm", [(74, 1), (-1, 1), (74, 1), (77, 1), (76, 2), (74, 2)]),
        ("Dm", [(72, 1), (-1, 1), (72, 1), (74, 1), (69, 4)]),
        ("Bb", [(70, 2), (74, 2), (77, 2), (74, 2)]),
        ("C", [(72, 2), (76, 2), (79, 2), (76, 2)]),
        ("Dm", [(74, 1), (-1, 1), (74, 1), (77, 1), (81, 2), (79, 2)]),
        ("Dm", [(77, 1), (76, 1), (74, 2), (72, 2), (74, 2)]),
        ("Bb", [(70, 2), (74, 2), (77, 3), (-1, 1)]),
        ("A", [(73, 2), (76, 2), (73, 2), (69, 2)]),
    ]
    roots = {"Dm": 38, "Bb": 34, "C": 36, "A": 33}
    chords = {"Dm": (62, 65, 69), "Bb": (62, 65, 70), "C": (60, 64, 67), "A": (61, 64, 69)}
    ev = []
    for b, (ch, notes) in enumerate(bars):
        t0 = b * 8 * e8
        pos = 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e8, "square", mtof(m), ln * e8 * 0.7, 0.22))
                ev.append((t0 + pos * e8, "pluck", mtof(m - 12), ln * e8 * 0.7, 0.15))
            pos += ln
        r = roots[ch]
        for k in range(8):
            ev.append((t0 + k * e8, "bass", mtof(r + (12 if k % 2 else 0)), e8 * 0.8, 0.4))
            ev.append((t0 + k * e8, "hat", 0, 0.05, 0.15))
        for k in (0, 3, 4):
            ev.append((t0 + k * e8, "kick", 0, 0.2, 0.55))
        for k in (2, 6):
            ev.append((t0 + k * e8, "snare", 0, 0.2, 0.4))
        for m in chords[ch]:
            ev.append((t0, "pad", mtof(m - 12), 8 * e8, 0.08))
    return render(ev, len(bars) * 8 * e8)


def cave_theme():
    e8 = 0.32
    prog = [("Am", 45, (57, 60, 64)), ("F", 41, (57, 60, 65)), ("Dm", 38, (57, 62, 65)), ("E", 40, (56, 59, 64)),
            ("Am", 45, (57, 60, 64)), ("C", 36, (55, 60, 64)), ("Dm", 38, (57, 62, 65)), ("E", 40, (56, 59, 64))]
    melody = [[(76, 3), (74, 1), (72, 4)], [(-1, 2), (72, 1), (74, 1), (76, 4)], [(77, 3), (76, 1), (74, 4)], [(71, 6), (-1, 2)],
              [(76, 3), (79, 1), (81, 4)], [(79, 2), (76, 2), (72, 4)], [(74, 3), (72, 1), (71, 2), (69, 2)], [(68, 6), (-1, 2)]]
    ev = []
    for b, (name, root, chord) in enumerate(prog):
        t0 = b * 8 * e8
        ev.append((t0, "bass", mtof(root - 12), 7 * e8, 0.35))
        for m in chord:
            ev.append((t0, "pad", mtof(m - 12), 8 * e8, 0.09))
        arp = [chord[0], chord[1], chord[2], chord[1] + 12, chord[2], chord[1], chord[0] + 12, chord[1]]
        for k, m in enumerate(arp):
            ev.append((t0 + k * e8, "pluck", mtof(m), e8 * 0.9, 0.12))
        pos = 0
        for m, ln in melody[b]:
            if m > 0:
                ev.append((t0 + pos * e8, "flute", mtof(m), ln * e8 * 0.9, 0.2))
                # Soft echo, like a voice in a cave.
                ev.append((t0 + pos * e8 + 3 * e8, "flute", mtof(m), ln * e8 * 0.6, 0.07))
            pos += ln
        ev.append((t0, "kick", 0, 0.2, 0.12))
    return render(ev, len(prog) * 8 * e8)


def sky_theme():
    # Bright and airy: D major with a lifted (lydian) E chord, harp arpeggios.
    e8 = 0.27
    prog = [("D", 38, (62, 66, 69)), ("E/D", 38, (64, 68, 71)), ("Bm", 35, (62, 66, 71)), ("G", 43, (62, 67, 71)),
            ("D", 38, (62, 66, 69)), ("E/D", 38, (64, 68, 71)), ("G", 43, (62, 67, 71)), ("A", 45, (61, 64, 69))]
    melody = [[(78, 3), (81, 1), (78, 2), (76, 2)], [(80, 4), (76, 2), (-1, 2)], [(74, 2), (76, 2), (78, 2), (81, 2)], [(79, 6), (-1, 2)],
              [(78, 3), (81, 1), (85, 2), (83, 2)], [(80, 4), (83, 2), (85, 2)], [(86, 3), (83, 1), (79, 2), (78, 2)], [(76, 6), (-1, 2)]]
    ev = []
    for b, (name, root, chord) in enumerate(prog):
        t0 = b * 8 * e8
        ev.append((t0, "bass", mtof(root - 12), 4 * e8, 0.22))
        ev.append((t0 + 4 * e8, "bass", mtof(root - 5), 4 * e8, 0.16))
        for m in chord:
            ev.append((t0, "pad", mtof(m), 8 * e8, 0.07))
        up = [chord[0], chord[1], chord[2], chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[1] + 12, chord[0] + 12]
        for k, m in enumerate(up):
            ev.append((t0 + k * e8, "pluck", mtof(m), e8 * 1.6, 0.1))
        pos = 0
        for m, ln in melody[b]:
            if m > 0:
                ev.append((t0 + pos * e8, "flute", mtof(m), ln * e8 * 0.92, 0.19))
                ev.append((t0 + pos * e8 + 2 * e8, "flute", mtof(m + 12), ln * e8 * 0.5, 0.04))
            pos += ln
    return render(ev, len(prog) * 8 * e8)


def reef_theme():
    """Under Nettie's raft: six in a bar, nobody in a hurry, and bubbles where they like."""
    e = 0.31
    # The bar's a dotted crotchet twice over. The raised fourth is what makes it wet.
    A = [("D", [(78, 3), (81, 2), (80, 1)]), ("E/D", [(80, 4), (76, 2)]), ("Bm", [(78, 3), (74, 2), (76, 1)]), ("G", [(71, 5), (None, 1)]),
         ("D", [(69, 1), (74, 1), (78, 1), (81, 3)]), ("E/D", [(83, 3), (80, 2), (76, 1)]), ("G", [(79, 2), (78, 1), (74, 3)]), ("A", [(76, 5), (None, 1)])]
    B = [("F#m", [(85, 3), (81, 3)]), ("Bm", [(83, 2), (81, 1), (78, 3)]), ("G", [(79, 1), (81, 1), (83, 1), (86, 3)]), ("D", [(85, 2), (81, 1), (78, 3)]),
         ("Em", [(79, 3), (76, 2), (79, 1)]), ("F#m", [(81, 3), (78, 3)]), ("Gm", [(82, 3), (79, 2), (74, 1)]), ("A", [(76, 5), (None, 1)])]
    low = {"D": (38, 57, 62, 66, 69), "E/D": (38, 56, 59, 64, 68), "Bm": (47, 54, 59, 62, 66), "G": (43, 55, 59, 62, 66), "A": (45, 57, 61, 64, 67), "F#m": (42, 54, 57, 61, 66), "Em": (40, 55, 59, 64, 66), "Gm": (43, 55, 58, 62, 67)}
    rng = np.random.default_rng(12)
    ev = []
    for b, (ch, notes) in enumerate(A + B + A):
        t0, pos = b * 6 * e, 0
        for m, ln in notes:
            if m is not None:
                late = rng.uniform(0.0, 0.03)
                ev.append((t0 + pos * e + late, "vibes", mtof(m), ln * e * 1.15, 0.26))
                if b >= 16:
                    ev.append((t0 + pos * e + late, "flute", mtof(m), ln * e * 0.95, 0.055))
                if 8 <= b < 16 and ln >= 3:
                    ev.append((t0 + (pos + 1) * e, "vibes", mtof(m - 9 if ch in ("F#m", "Bm", "Em") else m - 8 if ch != "G" else m - 9), 2 * e, 0.07))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 2.6 * e, 0.24))
        ev.append((t0 + 3 * e, "bass", mtof(c[0] + 12 if b % 2 else c[0]), 1.8 * e, 0.13))
        # Up and back down again, like everything else in the sea.
        for k, i in enumerate((1, 2, 3, 4, 3, 2)):
            ev.append((t0 + k * e + rng.uniform(0, 0.015), "lyre", mtof(c[i]), 1.7 * e, 0.080 if k else 0.11))
        for m in c[1:4]:
            ev.append((t0, "pad", mtof(m), 6 * e, 0.020))
        for _ in range(rng.integers(1, 4)):
            at, hz = t0 + rng.uniform(0, 5.0) * e, rng.uniform(300, 900)
            for q in range(rng.integers(1, 5)):
                ev.append((at + q * rng.uniform(0.07, 0.13), "bubble", hz * (1 + 0.13 * q), rng.uniform(0.05, 0.11), 0.040))
    return render(ev, 24 * 6 * e)


def home_theme():
    """Home Isle: the kettle's on. Six in a bar, a squeezebox that knows the way, and nobody watching."""
    e = 0.235
    A = [("G", [(67, 2), (71, 1), (74, 2), (71, 1)]), ("C", [(76, 3), (74, 2), (72, 1)]), ("G", [(71, 2), (74, 1), (71, 2), (67, 1)]), ("D7", [(69, 5), (None, 1)]),
         ("Em", [(67, 2), (71, 1), (76, 2), (74, 1)]), ("C", [(72, 3), (76, 2), (74, 1)]), ("D7", [(72, 2), (69, 1), (66, 2), (69, 1)]), ("G", [(67, 5), (None, 1)])]
    B = [("C", [(76, 2), (79, 1), (76, 3)]), ("G", [(74, 2), (71, 1), (74, 3)]), ("Am", [(72, 2), (76, 1), (72, 2), (69, 1)]), ("D7", [(74, 5), (None, 1)]),
         ("Em", [(79, 2), (76, 1), (71, 3)]), ("C", [(72, 1), (74, 1), (76, 1), (79, 3)]), ("D7", [(78, 2), (74, 1), (72, 1), (69, 1), (66, 1)]), ("G", [(67, 5), (None, 1)])]
    low = {"G": (43, 59, 62, 67), "C": (48, 60, 64, 67), "D7": (50, 60, 62, 66), "Em": (40, 59, 64, 67), "Am": (45, 60, 64, 69)}
    rng = np.random.default_rng(31)
    ev = []
    for b, (ch, notes) in enumerate(A + B + A):
        t0, pos = b * 6 * e, 0
        for m, ln in notes:
            if m is not None:
                late = rng.uniform(0, 0.022)
                ev.append((t0 + pos * e + late, "reed" if b >= 8 else "flute", mtof(m), ln * e * 0.92, 0.10 if b >= 8 else 0.17))
                if b >= 16:
                    ev.append((t0 + pos * e + late, "lyre", mtof(m + 12), ln * e, 0.07))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 2.2 * e, 0.24))
        ev.append((t0 + 3 * e, "bass", mtof(c[0] + (7 if ch != "D7" else -5)), 1.8 * e, 0.16))
        for k, i in ((0, 1), (1, 2), (2, 3), (3, 1), (4, 3), (5, 2)):
            ev.append((t0 + k * e + rng.uniform(0, 0.012), "lyre", mtof(c[i]), 1.3 * e, 0.095 if k % 3 == 0 else 0.065))
        for m in c[1:]:
            ev.append((t0, "pad", mtof(m), 6 * e, 0.013))
    return render(ev, 24 * 6 * e)


def hearth_theme():
    """Indoors: three in a bar, a low fire, and a tune somebody hums while they're looking for their glasses."""
    e = 0.44
    A = [("F", [(69, 2), (72, 1)]), ("Dm", [(74, 2), (72, 1)]), ("Bb", [(70, 1), (69, 1), (67, 1)]), ("C", [(67, 3)]),
         ("F", [(65, 1), (67, 1), (69, 1)]), ("Bb", [(74, 2), (70, 1)]), ("C", [(72, 1), (70, 1), (67, 1)]), ("F", [(65, 3)])]
    B = [("Dm", [(74, 1), (77, 2)]), ("Am", [(76, 1), (72, 2)]), ("Bb", [(74, 2), (70, 1)]), ("F", [(69, 3)]),
         ("Gm", [(70, 1), (74, 1), (70, 1)]), ("C", [(67, 1), (72, 2)]), ("F", [(69, 1), (67, 1), (69, 1)]), ("C", [(67, 3)])]
    low = {"F": (41, 60, 65, 69), "Dm": (38, 62, 65, 69), "Bb": (46, 58, 62, 65), "C": (36, 60, 64, 67), "Am": (45, 60, 64, 69), "Gm": (43, 58, 62, 67)}
    rng = np.random.default_rng(77)
    ev = []
    for b, (ch, notes) in enumerate(A + B + A + B):
        t0, pos = b * 3 * e, 0
        for m, ln in notes:
            late = rng.uniform(0, 0.035)
            if b >= 8:
                ev.append((t0 + pos * e + late, "flute" if b < 16 or b >= 24 else "reed", mtof(m), ln * e * 0.94, 0.105 if b < 16 or b >= 24 else 0.055))
            ev.append((t0 + pos * e + late, "lyre", mtof(m + (12 if 16 <= b < 24 else 0)), ln * e * 1.5, 0.15 if b < 8 else 0.09))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 2.6 * e, 0.17))
        for k, i in ((0, 1), (0.5, 2), (1, 3), (1.5, 2), (2, 3), (2.5, 2)):
            ev.append((t0 + k * e + rng.uniform(0, 0.02), "lyre", mtof(c[i]), 1.4 * e, 0.058 if k % 1 == 0 else 0.040))
        for m in c[1:]:
            ev.append((t0, "pad", mtof(m), 3.05 * e, 0.016))
    return render(ev, 32 * 3 * e)


def pub_theme():
    """The Dry Dock: the fourth tune, the one from before the fire. Everybody knows where to bang the table."""
    e = 0.142
    A = [("Am", [(69, 1), (72, 1), (76, 1), (76, 1), (74, 1), (72, 1)]), ("Am", [(76, 2), (81, 1), (76, 3)]), ("G", [(74, 1), (71, 1), (67, 1), (67, 1), (69, 1), (71, 1)]), ("G", [(74, 2), (79, 1), (74, 3)]),
         ("Am", [(69, 1), (72, 1), (76, 1), (76, 1), (74, 1), (72, 1)]), ("F", [(77, 2), (76, 1), (74, 2), (72, 1)]), ("E", [(71, 1), (72, 1), (74, 1), (76, 1), (74, 1), (68, 1)]), ("Am", [(69, 3), (-1, 3)])]
    B = [("C", [(79, 2), (79, 1), (79, 1), (76, 1), (72, 1)]), ("C", [(76, 1), (77, 1), (79, 1), (84, 3)]), ("G", [(83, 2), (79, 1), (79, 1), (77, 1), (74, 1)]), ("G", [(79, 1), (77, 1), (74, 1), (71, 3)]),
         ("F", [(77, 2), (77, 1), (77, 1), (76, 1), (74, 1)]), ("Am", [(76, 1), (72, 1), (69, 1), (76, 3)]), ("E", [(74, 1), (71, 1), (68, 1), (71, 1), (74, 1), (71, 1)]), ("Am", [(69, 3), (-1, 3)])]
    root = {"Am": 45, "G": 43, "F": 41, "E": 40, "C": 48}
    chord = {"Am": (60, 64, 69), "G": (59, 62, 67), "F": (60, 65, 69), "E": (59, 64, 68), "C": (60, 64, 67)}
    ev = []
    for b, (ch, notes) in enumerate(A + A + B + B + A + B):
        t0, pos = b * 6 * e, 0
        for m, ln in notes:
            if m > 0:
                ev.append((t0 + pos * e, "reed", mtof(m - (12 if b < 8 else 0)), ln * e * 0.90, 0.165))
                if b >= 16:
                    ev.append((t0 + pos * e, "reed", mtof(m - 12), ln * e * 0.85, 0.060))
                if b >= 32:
                    ev.append((t0 + pos * e, "fiddle", mtof(m), ln * e * 0.86, 0.085))
            pos += ln
        for k in (0, 3):
            ev.append((t0 + k * e, "bass", mtof(root[ch] - (0 if k == 0 else 5)), 1.5 * e, 0.28))
            ev.append((t0 + k * e, "kick", 0, 0.2, 0.26 if k == 0 or b >= 16 else 0.12))
        for k in (2, 5):
            for m in chord[ch]:
                ev.append((t0 + k * e, "lyre", mtof(m), e, 0.060))
        # And at the end of the line, the table.
        if b % 8 == 7:
            for k in (3, 4, 5):
                ev.append((t0 + k * e, "snare", 0, 0.1, 0.14))
                ev.append((t0 + k * e, "kick", 0, 0.2, 0.30))
    return render(ev, 48 * 6 * e)


def puppet_theme():
    """A lamp, a sheet, and a barrel organ with a cold. Three in a bar, and it slows down going uphill."""
    e = 0.30
    A = [("Dm", [(74, 1), (77, 1), (81, 1)]), ("Dm", [(82, 1), (81, 1), (77, 1)]), ("A7", [(76, 1), (79, 1), (82, 1)]), ("A7", [(81, 3)]),
         ("Gm", [(79, 1), (82, 1), (86, 1)]), ("Dm", [(84, 1), (81, 1), (77, 1)]), ("A7", [(76, 1), (77, 1), (73, 1)]), ("Dm", [(74, 3)])]
    B = [("Bb", [(77, 2), (74, 1)]), ("F", [(77, 1), (81, 2)]), ("Gm", [(82, 1), (81, 1), (79, 1)]), ("A7", [(81, 3)]),
         ("Bb", [(86, 2), (82, 1)]), ("Gm", [(79, 1), (82, 1), (79, 1)]), ("A7", [(76, 1), (73, 1), (76, 1)]), ("Dm", [(74, 3)])]
    low = {"Dm": (50, 65, 69, 74), "A7": (45, 64, 67, 73), "Gm": (43, 62, 67, 70), "Bb": (46, 62, 65, 70), "F": (41, 60, 65, 69)}
    rng = np.random.default_rng(404)
    ev = []
    for b, (ch, notes) in enumerate(A + B + A + B):
        # The man turning the handle isn't a young man.
        t0 = b * 3 * e
        pos = 0
        for m, ln in notes:
            late = rng.uniform(0, 0.03)
            ev.append((t0 + pos * e + late, "reed", mtof(m - 12), ln * e * 0.80, 0.085 if b >= 8 else 0.045))
            ev.append((t0 + pos * e + late, "lyre", mtof(m), ln * e * 1.6, 0.15))
            if b >= 16:
                ev.append((t0 + pos * e + late, "flute", mtof(m), ln * e * 0.8, 0.065))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 1.0 * e, 0.26))
        for k in (1, 2):
            for m in c[1:]:
                ev.append((t0 + k * e + rng.uniform(0, 0.012), "reed", mtof(m), 0.42 * e, 0.030))
        if b % 2 == 0:
            ev.append((t0, "kick", 0, 0.2, 0.10))
    return render(ev, 32 * 3 * e)


def after_theme():
    """What it's like when it's over, and nobody's hurt, and somebody's put the kettle on."""
    e = 0.40
    A = [("C", [(72, 1), (74, 1), (76, 2)]), ("G", [(74, 1), (71, 1), (67, 2)]), ("Am", [(69, 1), (72, 1), (76, 1), (74, 1)]), ("F", [(72, 3), (69, 1)]),
         ("C", [(67, 1), (72, 1), (76, 2)]), ("Em", [(79, 2), (76, 1), (74, 1)]), ("F", [(72, 1), (74, 1), (76, 1), (72, 1)]), ("G", [(74, 4)])]
    B = [("Am", [(76, 2), (81, 2)]), ("Em", [(79, 2), (76, 2)]), ("F", [(77, 1), (76, 1), (74, 1), (72, 1)]), ("C", [(72, 1), (67, 1), (76, 2)]),
         ("F", [(81, 2), (79, 1), (77, 1)]), ("C", [(79, 2), (76, 2)]), ("G", [(74, 1), (76, 1), (74, 1), (71, 1)]), ("C", [(72, 4)])]
    low = {"C": (48, 60, 64, 67), "G": (43, 59, 62, 67), "Am": (45, 60, 64, 69), "F": (41, 60, 65, 69), "Em": (40, 59, 64, 67)}
    rng = np.random.default_rng(55)
    ev = []
    for b, (ch, notes) in enumerate(A + B):
        t0, pos = b * 4 * e, 0
        for m, ln in notes:
            late = rng.uniform(0, 0.025)
            ev.append((t0 + pos * e + late, "flute" if b < 8 else "fiddle", mtof(m), ln * e * 0.95, 0.15 if b < 8 else 0.11))
            if b >= 8:
                ev.append((t0 + pos * e + late, "flute", mtof(m + (12 if m < 76 else 0)), ln * e * 0.9, 0.055))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 3.4 * e, 0.20))
        for k in range(8):
            i = (1, 2, 3, 2, 3, 2, 1, 2)[k]
            ev.append((t0 + k * 0.5 * e + rng.uniform(0, 0.014), "lyre", mtof(c[i] + (12 if k == 4 else 0)), 1.2 * e, 0.085 if k % 4 == 0 else 0.055))
        for m in c[1:]:
            ev.append((t0, "pad", mtof(m), 4.1 * e, 0.028 if b >= 8 else 0.020))
    return render(ev, 16 * 4 * e)


def meridian_theme():
    """Aboard the Red Meridian. It's a march, but it's been told to keep its voice down."""
    e = 0.36
    A = [("Cm", [(60, 1), (63, 1), (67, 1), (63, 1)]), ("Cm", [(68, 1), (67, 1), (63, 2)]), ("Fm", [(65, 1), (68, 1), (72, 1), (68, 1)]), ("G", [(67, 2), (62, 2)]),
         ("Cm", [(60, 1), (63, 1), (67, 1), (72, 1)]), ("Ab", [(75, 1), (72, 1), (68, 2)]), ("G", [(67, 1), (65, 1), (62, 1), (59, 1)]), ("Cm", [(60, 3), (None, 1)])]
    low = {"Cm": (36, 55, 60, 63), "Fm": (41, 56, 60, 65), "G": (43, 55, 59, 62), "Ab": (44, 56, 60, 63)}
    ev = []
    for b, (ch, notes) in enumerate(A + A):
        t0, pos = b * 4 * e, 0
        for m, ln in notes:
            if m is not None:
                ev.append((t0 + pos * e, "reed", mtof(m), ln * e * 0.55, 0.085))
                if b >= 8:
                    ev.append((t0 + pos * e, "lyre", mtof(m + 24), ln * e * 0.6, 0.070))
            pos += ln
        c = low[ch]
        for k in range(4):
            ev.append((t0 + k * e, "bass", mtof(c[0] + (7 if k % 2 else 0)), 0.6 * e, 0.26 if k % 2 == 0 else 0.17))
            ev.append((t0 + k * e, "snare", 0, 0.1, 0.030 if k % 2 == 0 else 0.018))
            if k % 2:
                for m in c[1:]:
                    ev.append((t0 + k * e, "lyre", mtof(m), 0.4 * e, 0.055))
        ev.append((t0, "kick", 0, 0.2, 0.16))
    return render(ev, 16 * 4 * e)


def night_theme():
    """The sea at night: hardly anything, and all of it a long way off."""
    e = 0.62
    A = [("Am9", [(76, 2), (71, 1)]), ("F", [(72, 3)]), ("C", [(67, 1), (72, 1), (74, 1)]), ("G", [(71, 3)]),
         ("Am9", [(76, 1), (79, 1), (83, 1)]), ("F", [(81, 2), (76, 1)]), ("Dm", [(77, 1), (74, 1), (69, 1)]), ("E", [(71, 3)]),
         ("F", [(69, 2), (72, 1)]), ("C", [(76, 3)]), ("Dm", [(74, 1), (77, 1), (81, 1)]), ("Am9", [(79, 2), (76, 1)]),
         ("F", [(72, 1), (69, 1), (65, 1)]), ("G", [(67, 2), (71, 1)]), ("Am9", [(69, 3)]), ("Am9", [(None, 3)])]
    low = {"Am9": (45, 57, 64, 71, 72), "F": (41, 57, 60, 65, 69), "C": (48, 55, 60, 64, 67), "G": (43, 55, 59, 62, 67), "Dm": (38, 57, 62, 65, 69), "E": (40, 56, 59, 64, 68)}
    rng = np.random.default_rng(8)
    ev = []
    for b, (ch, notes) in enumerate(A):
        t0, pos = b * 3 * e, 0
        for m, ln in notes:
            if m is not None:
                ev.append((t0 + pos * e + rng.uniform(0, 0.05), "vibes", mtof(m), ln * e * 1.3, 0.22))
                if ln >= 2:
                    ev.append((t0 + (pos + 1) * e + 0.18, "box", mtof(m + 12), e * 1.4, 0.035))
            pos += ln
        c = low[ch]
        ev.append((t0, "bass", mtof(c[0]), 2.6 * e, 0.17))
        for k, i in enumerate((1, 3, 2)):
            ev.append((t0 + k * e + rng.uniform(0, 0.03), "lyre", mtof(c[i]), 1.8 * e, 0.055))
        for m in c[1:4]:
            ev.append((t0, "pad", mtof(m), 3 * e, 0.034))
        if b in (4, 5, 10, 11):
            ev.append((t0, "flute", mtof(c[3]), 2.7 * e, 0.045))
    return render(ev, 16 * 3 * e)


def ember_theme():
    """Emberwick: five in a bar, because the mountain doesn't count the way you do."""
    e = 0.27
    riff = {"D": (50, 57, 62, 63, 57), "Eb": (51, 58, 63, 65, 58), "C": (48, 55, 60, 63, 55), "Bb": (46, 53, 58, 62, 53)}
    order = ["D", "D", "Eb", "D", "D", "C", "Eb", "D"] * 3 + ["Bb", "C", "D", "D"]
    tune = {8: [(74, 3), (75, 2)], 9: [(74, 5)], 10: [(70, 2), (72, 3)], 11: [(69, 5)], 12: [(74, 3), (77, 2)], 13: [(75, 3), (72, 2)], 14: [(70, 2), (67, 3)], 15: [(69, 5)],
            16: [(81, 3), (82, 2)], 17: [(81, 5)], 18: [(79, 2), (77, 3)], 19: [(74, 5)], 20: [(77, 3), (74, 2)], 21: [(75, 2), (72, 3)], 22: [(70, 2), (75, 3)], 23: [(74, 5)], 24: [(70, 5)], 25: [(72, 5)], 26: [(74, 5)]}
    rng = np.random.default_rng(5)
    ev = []
    for b, ch in enumerate(order):
        t0 = b * 5 * e
        c = riff[ch]
        for k in range(5):
            ev.append((t0 + k * e, "lyre", mtof(c[k]), 1.6 * e, 0.17 if k in (0, 3) else 0.10))
        ev.append((t0, "bass", mtof(c[0] - 12), 2.6 * e, 0.26))
        ev.append((t0 + 3 * e, "bass", mtof(c[0] - 12), 1.6 * e, 0.18))
        ev.append((t0, "drum", 60, 0.5, 0.30))
        ev.append((t0 + 3 * e, "drum", 60, 0.4, 0.20))
        if b >= 8:
            ev.append((t0 + 4.5 * e, "drum", 60, 0.2, 0.09))
        if b % 4 == 3:
            ev.append((t0 + 2 * e, "anvil", 420, 0.5, 0.030))
        for m in c[1:3]:
            ev.append((t0, "pad", mtof(m), 5 * e, 0.034))
        pos = 0
        for m, ln in tune.get(b, []):
            ev.append((t0 + pos * e + rng.uniform(0, 0.03), "horn", mtof(m - 12), ln * e * 0.95, 0.085))
            if b >= 16:
                ev.append((t0 + pos * e + rng.uniform(0, 0.03), "flute", mtof(m), ln * e * 0.9, 0.055))
            pos += ln
    return render(ev, len(order) * 5 * e)


def fort_theme():
    """The Redsail March. They wrote it themselves, and nobody's liked to say."""
    e = 0.215
    A = [("Gm", [(67, 1), (67, 1), (70, 2)]), ("Gm", [(74, 3), (70, 1)]), ("Cm", [(72, 1), (75, 1), (72, 1), (69, 1)]), ("D", [(66, 3), (62, 1)]),
         ("Gm", [(67, 1), (67, 1), (70, 2)]), ("Eb", [(75, 3), (74, 1)]), ("D", [(72, 1), (69, 1), (66, 1), (69, 1)]), ("Gm", [(67, 3), (None, 1)])]
    B = [("Bb", [(74, 1), (74, 1), (77, 2)]), ("F", [(77, 1), (75, 1), (72, 2)]), ("Bb", [(74, 1), (70, 1), (74, 1), (77, 1)]), ("F", [(81, 3), (None, 1)]),
         ("Eb", [(79, 2), (75, 2)]), ("Cm", [(75, 1), (74, 1), (72, 2)]), ("D", [(74, 1), (72, 1), (69, 1), (66, 1)]), ("D", [(62, 1), (62, 1), (62, 2)])]
    low = {"Gm": (43, 38, 58, 62), "Cm": (48, 43, 60, 63), "D": (38, 45, 57, 60), "Eb": (39, 46, 58, 63), "Bb": (46, 41, 58, 62), "F": (41, 48, 57, 60)}
    ev = []
    for b, (ch, notes) in enumerate(A + A + B + A):
        t0, pos = b * 4 * e, 0
        for m, ln in notes:
            if m is not None:
                ev.append((t0 + pos * e, "brass", mtof(m), ln * e * 0.78, 0.17))
                if b >= 16:
                    # Somebody at the back's got a clarinet, and is a bit keen.
                    ev.append((t0 + pos * e - (0.012 if pos else 0), "clarinet", mtof(m + 12), ln * e * 0.7, 0.05))
            pos += ln
        c = low[ch]
        ev.append((t0, "tuba", mtof(c[0]), e * 0.9, 0.30))
        ev.append((t0 + 2 * e, "tuba", mtof(c[1]), e * 0.9, 0.26))
        for k in (1, 3):
            for m in c[2:]:
                ev.append((t0 + k * e, "reed", mtof(m), e * 0.5, 0.055))
        ev.append((t0, "stomp", 60, 0.3, 0.20))
        ev.append((t0 + 2 * e, "stomp", 60, 0.3, 0.14))
        for k, g in ((1, 0.09), (1.5, 0.04), (3, 0.09), (3.25, 0.04), (3.5, 0.05), (3.75, 0.05)):
            ev.append((t0 + k * e, "snare", 60, 0.12, g))
    return render(ev, 32 * 4 * e)


def trial_theme():
    """Sports day. There's a band, it's been told it can stay if it plays quickly, and somebody's got a stopwatch."""
    e = 0.108
    A = [("G", [(67, 2), (71, 2), (74, 2), (71, 2)]), ("G", [(79, 3), (78, 1), (76, 2), (74, 2)]), ("C", [(76, 2), (79, 2), (76, 2), (72, 2)]), ("D", [(74, 3), (72, 1), (69, 4)]),
         ("G", [(67, 2), (71, 2), (74, 2), (71, 2)]), ("Em", [(79, 3), (78, 1), (76, 2), (71, 2)]), ("D", [(69, 2), (72, 2), (74, 1), (72, 1), (69, 2)]), ("G", [(67, 4), (-1, 2), (74, 1), (74, 1)])]
    B = [("D", [(74, 1), (74, 1), (74, 2), (78, 2), (74, 2)]), ("D", [(81, 3), (79, 1), (78, 4)]), ("G", [(79, 1), (79, 1), (79, 2), (83, 2), (79, 2)]), ("G", [(86, 3), (84, 1), (83, 4)]),
         ("C", [(84, 2), (83, 1), (84, 1), (79, 2), (76, 2)]), ("G", [(83, 2), (81, 1), (83, 1), (79, 2), (74, 2)]), ("A", [(76, 2), (73, 2), (76, 2), (79, 2)]), ("D", [(78, 2), (76, 2), (74, 2), (72, 2)])]
    root = {"G": 43, "C": 48, "D": 38, "Em": 40, "A": 45}
    chord = {"G": (59, 62, 67), "C": (60, 64, 67), "D": (57, 62, 66), "Em": (59, 64, 67), "A": (57, 61, 64)}
    ev = []
    for b, (ch, notes) in enumerate(A + A + B + A):
        t0, pos = b * 8 * e, 0
        for m, ln in notes:
            if m > 0:
                lead = "clarinet" if b < 8 or 16 <= b < 24 else "brass"
                ev.append((t0 + pos * e, lead, mtof(m), ln * e * 0.80, 0.155 if lead == "clarinet" else 0.120))
                if b >= 8:
                    ev.append((t0 + pos * e, "flute", mtof(m + 12), ln * e * 0.70, 0.050))
                if b >= 24:
                    ev.append((t0 + pos * e, "clarinet", mtof(m - 5 if (m - 5) % 12 in (0, 2, 4, 6, 7, 9, 11) else m - 4), ln * e * 0.75, 0.060))
            pos += ln
        for k in (0, 4):
            ev.append((t0 + k * e, "tuba", mtof(root[ch] - (0 if k == 0 else 5)), 1.7 * e, 0.30))
        for k in (2, 6):
            for m in chord[ch]:
                ev.append((t0 + k * e, "reed", mtof(m), 0.9 * e, 0.040))
            ev.append((t0 + k * e, "snare", 0, 0.1, 0.13))
        ev.append((t0, "kick", 0, 0.2, 0.30))
        ev.append((t0 + 4 * e, "kick", 0, 0.2, 0.18))
        for k in range(8):
            ev.append((t0 + k * e, "block", 1450 if k % 2 == 0 else 1080, 0.05, 0.070))
        if b % 8 == 7:
            for k in (4, 5, 6, 6.5, 7, 7.5):
                ev.append((t0 + k * e, "snare", 0, 0.1, 0.12))
    return render(ev, 32 * 8 * e)


def judge_theme():
    """All rise. A tune that says the same thing four times, each time from higher up, and then bangs on the desk."""
    e = 0.132
    subject = [(62, 2), (69, 2), (65, 1), (64, 1), (62, 1), (61, 1), (62, 1), (64, 1), (65, 1), (67, 1), (64, 2), (57, 2)]
    counter = [(77, 1), (76, 1), (74, 2), (73, 2), (74, 2), (69, 2), (70, 1), (69, 1), (67, 2), (69, 2)]
    prog = ["Dm", "A", "Dm", "A", "Dm", "Gm", "C", "F", "Bb", "Gm", "A", "A", "Dm", "Gm", "A", "Dm"]
    low = {"Dm": (38, 62, 65, 69), "A": (33, 61, 64, 69), "Gm": (43, 62, 67, 70), "C": (36, 60, 64, 67), "F": (41, 60, 65, 69), "Bb": (34, 62, 65, 70)}
    ev = []

    def line(notes, t0, kind, up, g):
        pos = 0
        for m, ln in notes:
            ev.append((t0 + pos * e, kind, mtof(m + up), ln * e * 0.86, g))
            pos += ln

    for b, ch in enumerate(prog + prog):
        t0 = b * 8 * e
        c = low[ch]
        heavy = b >= 16
        ev.append((t0, "tuba", mtof(c[0]), 3.4 * e, 0.24))
        ev.append((t0 + 4 * e, "tuba", mtof(c[0] + (7 if ch != "A" else 12)), 3.0 * e, 0.18))
        for k in range(8):
            ev.append((t0 + k * e, "lyre", mtof(c[1 + (0, 1, 2, 1, 0, 2, 1, 2)[k]] + 12), 0.9 * e, 0.075))
        ev.append((t0, "drum", 0, 0.4, 0.42 if heavy else 0.26))
        if heavy:
            for k in (3, 4, 6):
                ev.append((t0 + k * e, "drum", 0, 0.3, 0.20))
            for k in (2, 6):
                ev.append((t0 + k * e, "snare", 0, 0.1, 0.12))
        for m in c[1:]:
            ev.append((t0, "pad", mtof(m - 12), 7.6 * e, 0.050))
    # Everybody gets to say it. Nobody listens.
    for i, (kind, up, g) in enumerate((("lyre", 0, 0.26), ("horn", 7, 0.10), ("brass", 0, 0.13), ("horn", 12, 0.10))):
        line(subject, i * 16 * e, kind, up, g)
        if i:
            line(counter, (i * 16 + 1) * e, "lyre", 0, 0.13)
    for i, (up, at) in enumerate(((0, 8), (5, 10), (-2, 12), (0, 14))):
        line(counter, at * 8 * e, "fiddle", up, 0.080)
        line(subject, (at * 8 + 4) * e, "tuba", -12 + up, 0.14)
    for i, kind in enumerate(("brass", "brass", "brass", "brass")):
        up = (0, 5, 3, 0)[i]
        line(subject, (128 + i * 32) * e, kind, up, 0.17)
        line(subject, (128 + i * 32) * e, "horn", up + 12, 0.07)
        line(counter, (128 + i * 32 + 16) * e, "fiddle", up if up != 3 else 0, 0.11)
        line(counter, (128 + i * 32 + 18) * e, "lyre", up if up != 3 else 0, 0.13)
    # The hammer.
    for k in (15 * 8 + 4, 15 * 8 + 6, 31 * 8 + 4, 31 * 8 + 5, 31 * 8 + 6):
        ev.append((k * e, "stomp", 0, 0.3, 0.60))
        ev.append((k * e, "block", 420, 0.1, 0.45))
    return render(ev, 32 * 8 * e)


THEMES = {"trial": trial_theme, "judge": judge_theme, "puppet": puppet_theme, "after": after_theme, "meridian": meridian_theme, "hearth": hearth_theme, "pub": pub_theme, "home": home_theme, "night": night_theme, "ember": ember_theme, "fort": fort_theme, "reef": reef_theme, "sea": sea_theme, "boss": boss_theme, "cave": cave_theme, "sky": sky_theme, "frost": frost_theme, "mire": mire_theme, "market": market_theme, "quiet": quiet_theme, "fight": fight_theme, "land": land_theme, "mine": mine_theme, "attic": attic_theme, "show": show_theme, "shanty_solo": shanty_solo, "shanty_chorus": shanty_chorus}
if __name__ == "__main__":
    np.random.seed(7)
    for name in sys.argv[1:] or THEMES:
        write(name + "_theme.wav", THEMES[name]())
