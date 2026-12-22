"""Bakes shaders/sea_noise.png, the one tiling texture the sea, surf, wakes and
clouds all read. Each channel is spread evenly over 0..1, so a threshold of
0.8 always covers a fifth of the area.
  R  soft blobs, about 16 to a side      G  cloudy noise at several sizes
  B  foam lace, bright on the strands    A  wind streaks running along x
"""
import os, sys
import numpy as np
from PIL import Image

N = 256
rng = np.random.default_rng(11)
f = np.fft.fftfreq(N) * N
FX, FY = np.meshgrid(f, f)


def even(a):
    r = np.empty(a.size)
    r[np.argsort(a, axis=None)] = np.arange(a.size) / (a.size - 1)
    return r.reshape(a.shape)


def shaped(weight):
    return np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * weight).real


def band(k, w):
    r = np.hypot(FX, FY)
    return np.exp(-((r - k) / w) ** 2)


def blur(a, sx, sy):
    return np.fft.ifft2(np.fft.fft2(a) * np.exp(-2 * (np.pi / N) ** 2 * ((FX * sx) ** 2 + (FY * sy) ** 2))).real


def cells(count, warp):
    """Distance from the nearest cell border, on a torus."""
    pts = rng.random((count, 2)) * N
    y, x = np.mgrid[0:N, 0:N].astype(float)
    x = x + warp[0]
    y = y + warp[1]
    d1 = np.full((N, N), 1e9)
    d2 = d1.copy()
    for px, py in pts:
        dx = (x - px + N / 2) % N - N / 2
        dy = (y - py + N / 2) % N - N / 2
        d = np.hypot(dx, dy)
        d2 = np.where(d < d1, d1, np.minimum(d2, d))
        d1 = np.minimum(d, d1)
    return d2 - d1


soft = shaped(band(8, 7))
r = np.hypot(FX, FY)
fbm = shaped(np.where(r > 0, 1 / np.maximum(r, 3.5) ** 1.5, 0) * (r < 70))
wx = shaped(band(6, 4)); wy = shaped(band(6, 4))
warp = (wx / wx.std() * 5, wy / wy.std() * 5)
big = cells(46, warp)
small = cells(190, (warp[0] * 0.6, warp[1] * 0.6))
lace = np.exp(-big / 3.2) + 0.75 * np.exp(-small / 1.7) + even(shaped(band(5, 4))) * 0.75
streak = blur(rng.standard_normal((N, N)), 22, 1.1)
streak = streak / streak.std() + 0.8 * (lambda s: s / s.std())(blur(rng.standard_normal((N, N)), 9, 1.6))
out = np.stack([even(soft), even(fbm), even(blur(lace, 0.7, 0.7)), even(streak)], -1)
here = os.path.dirname(os.path.abspath(__file__))
dst = os.path.join(here, "..", "shaders", "sea_noise.png")
Image.fromarray((out * 255 + 0.5).astype(np.uint8), "RGBA").save(dst, optimize=True)
if len(sys.argv) > 1:
    Image.fromarray(np.concatenate([np.tile((out[:, :, k] * 255).astype(np.uint8), (1, 1)) for k in range(4)], 1)).save(sys.argv[1])
print(os.path.getsize(dst))
