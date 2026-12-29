#!/usr/bin/env python3
"""Generate the default wallpaper "Sierra Ridge": an original, procedurally drawn
mountain-ridge scene. It is the project's own artwork, not derived from any
Apple asset. Requires: python-pillow, python-numpy.

Usage: generate-wallpaper.py [OUTPUT] [WIDTH HEIGHT]
"""
import os
import sys
import numpy as np
from PIL import Image

out = sys.argv[1] if len(sys.argv) > 1 else "sierra-ridge.jpg"
W = int(sys.argv[2]) if len(sys.argv) > 3 else 3840
H = int(sys.argv[3]) if len(sys.argv) > 3 else 2160
rng = np.random.default_rng(1963)
# float32 everywhere: the picture has W x H x 3 values and float64 needed about 1 GB of memory at 4K.
F = np.float32


def lerp(a, b, t):
    return a + (b - a) * t


def ridge(seed, base, amp, rough):
    """1-D ridge line (y per column) from layered smooth noise."""
    r = np.random.default_rng(seed)
    x = np.linspace(0, 1, W)  # the ridge lines are small: kept in float64
    y = np.zeros(W)
    for octave in range(7):
        freq = 2 ** octave * rough
        phase = r.uniform(0, 2 * np.pi, 3)
        wave = (np.sin(2 * np.pi * freq * x + phase[0]) +
                0.5 * np.sin(4 * np.pi * freq * x + phase[1]) +
                0.25 * np.sin(8 * np.pi * freq * x + phase[2]))
        y += wave * amp / (2.3 ** octave)
    return base + y


yy = np.linspace(0, 1, H, dtype=F)[:, None]
xx = np.linspace(0, 1, W, dtype=F)[None, :]

# Sky: deep indigo to warm dusk near the horizon, with a soft sun glow.
top = np.array([0.08, 0.12, 0.27], dtype=F)
mid = np.array([0.45, 0.33, 0.48], dtype=F)
low = np.array([0.98, 0.66, 0.45], dtype=F)
t = np.clip(yy / 0.62, 0, 1)
sky = np.where(t[..., None] < 0.55,
               lerp(top, mid, (t / 0.55)[..., None]),
               lerp(mid, low, ((t - 0.55) / 0.45)[..., None]))
img = np.broadcast_to(sky.astype(F), (H, W, 3)).copy()
del sky
glow = np.exp(-(((xx - 0.68) / 0.30) ** 2 + ((yy - 0.60) / 0.16) ** 2))
img += glow[..., None] * np.array([0.40, 0.22, 0.05], dtype=F)
del glow
np.clip(img, 0, 1, out=img)

# Ridges, far to near. Far ridges are hazy and light; near ones are dark.
haze = np.array([0.80, 0.55, 0.52], dtype=F)
layers = [
    (11, 0.60, 0.085, 0.9, np.array([0.55, 0.38, 0.52], dtype=F)),
    (23, 0.67, 0.105, 1.1, np.array([0.38, 0.27, 0.45], dtype=F)),
    (37, 0.75, 0.120, 1.3, np.array([0.24, 0.19, 0.37], dtype=F)),
    (53, 0.83, 0.120, 1.6, np.array([0.14, 0.12, 0.27], dtype=F)),
    (71, 0.92, 0.100, 2.0, np.array([0.07, 0.07, 0.16], dtype=F)),
]
rows = np.arange(H, dtype=F)[:, None]
for seed, base, amp, rough, color in layers:
    line = ridge(seed, base * H, amp * H, rough).astype(F)[None, :]
    mask = (rows >= line).astype(F)
    depth = np.clip((rows - base * H) / (0.30 * H), 0, 1)
    shade = lerp(color + (haze - color) * 0.35, color, depth[..., None])
    # Soft 2px anti-aliased edge.
    edge = np.clip((rows - line) / 2.0 + 0.5, 0, 1)
    alpha = (edge * mask.clip(0, 1))[..., None]
    # img = img * (1 - alpha) + shade * alpha, worked out in place (no full-size temporaries).
    img *= 1 - alpha
    img += shade * alpha

# Fine noise to prevent colour banding in the gradients.
img += rng.standard_normal(img.shape, dtype=F) * F(0.004)
np.clip(img, 0, 1, out=img)
img *= 255
folder = os.path.dirname(os.path.abspath(out))
os.makedirs(folder, exist_ok=True)
# Written under another name and renamed, so an interrupted run never leaves half a picture behind.
tmp = out + ".part"
ext = os.path.splitext(out)[1].lower()
Image.fromarray(img.astype(np.uint8)).save(tmp, format="PNG" if ext == ".png" else "JPEG", quality=90, optimize=True)
os.replace(tmp, out)
print(f"wrote {out} ({W}x{H})")
