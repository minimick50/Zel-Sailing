"""Composes and renders the Gale Isles soundtrack to audio/*.wav (dev tool)."""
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


THEMES = {"sea": sea_theme, "boss": boss_theme, "cave": cave_theme, "sky": sky_theme, "frost": frost_theme, "mire": mire_theme, "market": market_theme, "quiet": quiet_theme, "fight": fight_theme, "shanty_solo": shanty_solo, "shanty_chorus": shanty_chorus}
if __name__ == "__main__":
    np.random.seed(7)
    for name in sys.argv[1:] or THEMES:
        write(name + "_theme.wav", THEMES[name]())
