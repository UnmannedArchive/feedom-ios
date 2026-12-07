"""Draws the Feedom app icon (1024 px): indigo-violet gradient, three feed lines with slider knobs."""
import sys
from PIL import Image, ImageDraw, ImageFilter

S = 2048  # draw at 2x, then downsample
out = sys.argv[1]

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))

A, B = (0x3B, 0x3F, 0x9E), (0x6B, 0x46, 0xC1)
grad = Image.new("RGB", (S, S))
px = grad.load()
for y in range(S):
    for x in range(S):
        t = (x + y) / (2 * S)
        px[x, y] = lerp(A, B, t)

# Soft glows like the popup's mesh background.
glow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
g = ImageDraw.Draw(glow)
g.ellipse((-S * 0.3, -S * 0.35, S * 0.75, S * 0.6), fill=(150, 175, 255, 90))
g.ellipse((S * 0.45, S * 0.5, S * 1.35, S * 1.4), fill=(255, 120, 200, 70))
glow = glow.filter(ImageFilter.GaussianBlur(S * 0.16))
img = Image.alpha_composite(grad.convert("RGBA"), glow)

d = ImageDraw.Draw(img)
track_w, track_h = S * 0.56, S * 0.062
left = (S - track_w) / 2
rows = [0.33, 0.5, 0.67]
knobs = [0.72, 0.22, 0.52]
knob_r = S * 0.085

shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
sd = ImageDraw.Draw(shadow)
for cy, k in zip(rows, knobs):
    cx = left + track_w * k
    sd.ellipse((cx - knob_r, cy * S - knob_r + S * 0.02, cx + knob_r, cy * S + knob_r + S * 0.02), fill=(20, 10, 60, 110))
shadow = shadow.filter(ImageFilter.GaussianBlur(S * 0.018))
img = Image.alpha_composite(img, shadow)
layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
d = ImageDraw.Draw(layer)

for cy, k in zip(rows, knobs):
    y = cy * S
    d.rounded_rectangle((left, y - track_h / 2, left + track_w, y + track_h / 2), radius=track_h / 2, fill=(255, 255, 255, 95))
    cx = left + track_w * k
    d.rounded_rectangle((left, y - track_h / 2, cx, y + track_h / 2), radius=track_h / 2, fill=(255, 255, 255, 230))
    d.ellipse((cx - knob_r, y - knob_r, cx + knob_r, y + knob_r), fill=(255, 255, 255, 255))

img = Image.alpha_composite(img, layer)
img.convert("RGB").resize((1024, 1024), Image.LANCZOS).save(out)
print("wrote", out)
