#!/usr/bin/env python3
"""Feedom launch-style demo video.

Usage: python3 make_demo.py <raw simulator recording.mp4> <output.mp4>

Intro: white screen, two lines draw out from the center, part, and "Feedom" rises out
from between them. Then the phone with a headline per feature, then a logo end card.
"""
import math
import os
import shutil
import subprocess
import sys
import tempfile

from PIL import Image, ImageDraw, ImageFilter, ImageFont

RAW, OUT = sys.argv[1], sys.argv[2]
HERE = os.path.dirname(os.path.abspath(__file__))
ICON = os.path.join(HERE, "..", "..", "Feedom", "Assets.xcassets", "AppIcon.appiconset", "icon-1024.png")
FONT = "/System/Library/Fonts/SFNS.ttf"

W, H, FPS = 1920, 1080, 30
INK = (15, 23, 40)
MUTED = (68, 80, 106)
ACCENT = (59, 63, 158)
ACCENT2 = (107, 70, 193)
COLORS = {
    "neutral": (59, 63, 158),
    "relax": (47, 95, 208),
    "discover": (168, 75, 0),
    "accessibility": (11, 117, 96),
    "guest": (107, 70, 193),
}

# Phone geometry (screen keeps the recording's 1206x2622 shape).
SCREEN_H = 960
SCREEN_W = round(SCREEN_H * 1206 / 2622)
BEZEL = 13
PHONE_W, PHONE_H = SCREEN_W + 2 * BEZEL, SCREEN_H + 2 * BEZEL
PHONE_X = 1180
PHONE_Y = (H - PHONE_H) // 2
TEXT_X = 190
TEXT_W = 900

# Clips from the raw recording (seconds) and the caption section each belongs to.
CLIPS = [
    (3.0, 12.0, "A"),
    (12.4, 20.4, "B"),
    (24.2, 25.9, "C"), (27.9, 33.0, "C"),
    (33.0, 38.6, "D"),
    (39.0, 44.9, "E"), (45.9, 51.9, "E"),
    (58.0, 64.6, "F"), (67.6, 71.9, "F"),
    (77.0, 80.9, "G"), (82.9, 88.9, "G"),
    (95.0, 99.9, "H"),
]
SECTIONS = {
    "A": ("neutral", "MEET FEEDOM", "YouTube,\non your terms.",
          "One tap changes how YouTube treats you. You pick the mode."),
    "B": ("relax", "HOW IT WORKS", "Pick a mode.\nSee every change.",
          "Choose how long it lasts. Nothing starts until you confirm."),
    "C": ("relax", "RELAX", "Wind down\nwithout the pull.",
          "Shorts, comments and autoplay are gone while it's on."),
    "D": ("relax", "IT ENDS ON ITS OWN", "It turns\nitself off.",
          "Add 15 minutes or end it anytime. YouTube goes back to how it was."),
    "E": ("discover", "DISCOVER", "Step outside\nyour usual feed.",
          "Eight topics you don't usually watch replace your home feed."),
    "F": ("accessibility", "ACCESSIBILITY", "Captions,\nalways on.",
          "Captions turn on for every video that has them, with larger text."),
    "G": ("guest", "GUEST", "A clean slate\nfor a friend.",
          "A private, signed-out YouTube. Nothing they watch is kept."),
    "H": ("neutral", "THE YOUTUBE APP", "Works with the\nYouTube app.",
          "Set it up once, and opening YouTube during a mode brings you back to Feedom."),
}

INTRO = 4.4          # seconds before the phone arrives
XFADE = 0.3          # crossfade between clips inside the phone
OUTRO = 5.2


def font(size, weight="Bold"):
    f = ImageFont.truetype(FONT, size)
    f.set_variation_by_name(weight)
    return f


def ease_out(t):
    t = min(1, max(0, t))
    return 1 - (1 - t) ** 3


def ease_in_out(t):
    t = min(1, max(0, t))
    return 4 * t ** 3 if t < 0.5 else 1 - (-2 * t + 2) ** 3 / 2


def prog(t, start, dur):
    return min(1, max(0, (t - start) / dur))


def with_alpha(img, k):
    if k >= 0.999:
        return img
    out = img.copy()
    out.putalpha(img.getchannel("A").point(lambda a: int(a * max(0, k))))
    return out


def gradient_bar(w, h, c1=ACCENT, c2=ACCENT2):
    bar = Image.new("RGBA", (max(1, w), h))
    d = ImageDraw.Draw(bar)
    for x in range(max(1, w)):
        k = x / max(1, w - 1)
        d.line([(x, 0), (x, h)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * k) for i in range(3)) + (255,))
    mask = Image.new("L", bar.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, bar.width - 1, h - 1], radius=h // 2, fill=255)
    bar.putalpha(mask)
    return bar


def balanced(text, f, width):
    """Wrap so lines are similar in length (no single word left on the last line)."""
    lines = wrap(text, f, width)
    if len(lines) != 2:
        return lines
    words = text.split()
    best = min(range(1, len(words)),
               key=lambda i: max(f.getlength(" ".join(words[:i])), f.getlength(" ".join(words[i:]))))
    return [" ".join(words[:best]), " ".join(words[best:])]


def wrap(text, f, width):
    words, lines, line = text.split(), [], ""
    for word in words:
        trial = (line + " " + word).strip()
        if f.getlength(trial) <= width:
            line = trial
        else:
            lines.append(line)
            line = word
    lines.append(line)
    return lines


# ---------- static pieces ----------

def rounded_mask(size, radius):
    m = Image.new("L", size, 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=255)
    return m


SCREEN_MASK = rounded_mask((SCREEN_W, SCREEN_H), 58)

phone = Image.new("RGBA", (PHONE_W, PHONE_H), (0, 0, 0, 0))
ImageDraw.Draw(phone).rounded_rectangle([0, 0, PHONE_W - 1, PHONE_H - 1], radius=70, fill=(22, 24, 30, 255))
ImageDraw.Draw(phone).rounded_rectangle([2, 2, PHONE_W - 3, PHONE_H - 3], radius=68, outline=(70, 74, 86, 255), width=2)

shadow = Image.new("RGBA", (PHONE_W + 240, PHONE_H + 240), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rounded_rectangle([120, 150, 120 + PHONE_W, 150 + PHONE_H], radius=70, fill=(20, 24, 60, 70))
shadow = shadow.filter(ImageFilter.GaussianBlur(40))


def glow(color):
    g = Image.new("RGBA", (1100, 1100), (0, 0, 0, 0))
    ImageDraw.Draw(g).ellipse([150, 150, 950, 950], fill=color + (52,))
    return g.filter(ImageFilter.GaussianBlur(120))


GLOWS = {k: glow(c) for k, c in COLORS.items()}


def caption_layer(key):
    color_key, eyebrow, head, sub = SECTIONS[key]
    color = COLORS[color_key]
    f_eye, f_head, f_sub = font(26, "Bold"), font(88, "Bold"), font(34, "Medium")
    head_lines = head.split("\n")
    sub_lines = balanced(sub, f_sub, TEXT_W - 220)
    height = 40 + 30 + len(head_lines) * 102 + 26 + len(sub_lines) * 48
    layer = Image.new("RGBA", (TEXT_W + 40, height + 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    x, y = 0, 0
    # eyebrow with letter spacing
    for ch in eyebrow:
        d.text((x, y), ch, font=f_eye, fill=color + (255,))
        x += f_eye.getlength(ch) + 4
    y += 58
    for line in head_lines:
        d.text((0, y), line, font=f_head, fill=INK + (255,))
        y += 102
    y += 22
    for line in sub_lines:
        d.text((0, y), line, font=f_sub, fill=MUTED + (255,))
        y += 48
    return layer


CAPTIONS = {k: caption_layer(k) for k in SECTIONS}

icon = Image.open(ICON).convert("RGBA").resize((200, 200), Image.LANCZOS)
icon.putalpha(rounded_mask((200, 200), 46))

# ---------- footage ----------

tmp = tempfile.mkdtemp(prefix="feedom-video-")
# One pass with the fps filter (not -ss seeks): frame N is at N/FPS seconds, the same timing
# as the one-frame-per-second map used to pick the clip times above.
subprocess.run(["ffmpeg", "-v", "error", "-i", RAW, "-vf",
                f"fps={FPS},scale={SCREEN_W}:{SCREEN_H}:flags=lanczos", "-q:v", "2", f"{tmp}/%05d.jpg"], check=True)
all_frames = sorted(os.path.join(tmp, f) for f in os.listdir(tmp))
clip_frames = [all_frames[int(a * FPS):int(b * FPS)] for a, b, _ in CLIPS]

# Place clips on the timeline, overlapping by XFADE.
timeline, t = [], INTRO - 0.2
for i, frames in enumerate(clip_frames):
    dur = len(frames) / FPS
    timeline.append((t, t + dur, i))
    t += dur - XFADE
FOOTAGE_END = timeline[-1][1]
TOTAL = FOOTAGE_END + OUTRO

# Caption sections: start/end from their clips.
section_span = {}
for start, end, i in timeline:
    key = CLIPS[i][2]
    s, e = section_span.get(key, (start, end))
    section_span[key] = (min(s, start), max(e, end))

cache = {}


def frame_of(i, local_t):
    frames = clip_frames[i]
    idx = min(len(frames) - 1, max(0, int(local_t * FPS)))
    key = (i, idx)
    if key not in cache:
        if len(cache) > 120:
            cache.clear()
        cache[key] = Image.open(frames[idx]).convert("RGB")
    return cache[key]


def screen_at(t):
    active = [(s, e, i) for s, e, i in timeline if s <= t < e]
    if not active:
        s, e, i = timeline[-1] if t >= FOOTAGE_END else timeline[0]
        return frame_of(i, (t - s) if t >= s else 0)
    if len(active) == 1:
        s, _, i = active[0]
        return frame_of(i, t - s)
    (s1, e1, i1), (s2, _, i2) = active[0], active[1]
    k = ease_in_out((t - s2) / XFADE)
    return Image.blend(frame_of(i1, t - s1), frame_of(i2, t - s2), k)


def section_at(t):
    for key, (s, e) in section_span.items():
        if s <= t < e:
            return key
    return "H" if t >= FOOTAGE_END else "A"


# ---------- frame drawing ----------

f_word = font(150, "Bold")
f_tag = font(40, "Medium")
f_small = font(26, "Medium")
WORD = "Feedom"


def draw_intro(img, t):
    """Two lines grow from the center, part, and the word rises out from between them."""
    cx, cy = W // 2, H // 2 - 20
    fade_out = 1 - ease_in_out(prog(t, 3.7, 0.6))
    if fade_out <= 0:
        return
    grow = ease_out(prog(t, 0.35, 0.75))
    part = ease_in_out(prog(t, 1.05, 0.8))
    line_w = int(560 * grow)
    gap = int(96 * part)
    lift = int(-18 * ease_in_out(prog(t, 3.7, 0.6)))
    if line_w > 2:
        bar = with_alpha(gradient_bar(line_w, 5), fade_out)
        img.alpha_composite(bar, (cx - line_w // 2, cy - gap - 2 + lift))
        img.alpha_composite(bar, (cx - line_w // 2, cy + gap - 2 + lift))
    if gap > 8:
        # Word rises from the lower line into the window between the lines.
        word_w = int(f_word.getlength(WORD))
        layer = Image.new("RGBA", (word_w + 20, 220), (0, 0, 0, 0))
        rise = ease_out(prog(t, 1.25, 0.9))
        ImageDraw.Draw(layer).text((10, 40 + int(120 * (1 - rise))), WORD, font=f_word, fill=INK + (255,))
        clip = Image.new("L", layer.size, 0)
        top = 110 - gap + 6
        ImageDraw.Draw(clip).rectangle([0, max(0, top), layer.width, min(layer.height, 110 + gap - 6)], fill=255)
        alpha = Image.composite(layer.getchannel("A"), Image.new("L", layer.size, 0), clip)
        layer.putalpha(alpha.point(lambda a: int(a * fade_out)))
        img.alpha_composite(layer, (cx - layer.width // 2, cy - 110 - 18 + lift))
    tag_k = ease_out(prog(t, 2.25, 0.7)) * fade_out
    if tag_k > 0:
        tag = "Modes, not settings."
        tw = f_tag.getlength(tag)
        layer = Image.new("RGBA", (int(tw) + 10, 60), (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((0, 0), tag, font=f_tag, fill=MUTED + (int(255 * tag_k),))
        img.alpha_composite(layer, (int(cx - tw / 2), cy + gap + 40 + int(16 * (1 - tag_k)) + lift))


def draw_footage(img, t):
    enter = ease_out(prog(t, INTRO - 0.2, 0.9))
    leave = ease_in_out(prog(t, FOOTAGE_END - 0.1, 0.7))
    if enter <= 0 or leave >= 1:
        return
    vis = enter * (1 - leave)
    key = section_at(t)
    # colored glow behind the phone, crossfading between sections
    color_key = SECTIONS[key][0]
    g = with_alpha(GLOWS[color_key], vis)
    img.alpha_composite(g, (PHONE_X + PHONE_W // 2 - 550, H // 2 - 550))

    dy = int(260 * (1 - enter) + 220 * leave)
    px, py = PHONE_X, PHONE_Y + dy
    img.alpha_composite(with_alpha(shadow, vis), (px - 120, py - 120))
    img.alpha_composite(with_alpha(phone, vis), (px, py))
    screen = screen_at(t).convert("RGBA")
    m = SCREEN_MASK if vis >= 0.999 else SCREEN_MASK.point(lambda a: int(a * vis))
    screen.putalpha(m)
    img.alpha_composite(screen, (px + BEZEL, py + BEZEL))

    # caption for the current section, with a quick fade/slide between sections
    s, e = section_span[key]
    k_in = ease_out(prog(t, s + 0.15, 0.55))
    k_out = 1 - ease_in_out(prog(t, e - 0.45, 0.35)) if key != "H" else 1
    k = min(k_in, k_out) * vis
    if k > 0:
        cap = CAPTIONS[key]
        y = (H - cap.height) // 2 + int(28 * (1 - k_in))
        img.alpha_composite(with_alpha(cap, k), (TEXT_X, y))


def draw_outro(img, t):
    lt = t - FOOTAGE_END
    if lt < 0.2:
        return
    cx, cy = W // 2, H // 2 - 60
    k_icon = ease_out(prog(lt, 0.3, 0.7))
    k_word = ease_out(prog(lt, 0.6, 0.7))
    k_tag = ease_out(prog(lt, 0.9, 0.7))
    k_credit = ease_out(prog(lt, 1.3, 0.7))
    fade = 1 - ease_in_out(prog(lt, OUTRO - 0.6, 0.6))
    if k_icon > 0:
        size = int(200 * (0.85 + 0.15 * k_icon))
        ic = icon.resize((size, size), Image.LANCZOS)
        img.alpha_composite(with_alpha(ic, k_icon * fade), (cx - size // 2, cy - 200 - (size - 200) // 2))
    for text, f, color, k, y in [
        ("Feedom", font(96, "Bold"), INK, k_word, cy + 30),
        ("Modes, not settings.", f_tag, MUTED, k_tag, cy + 150),
        ("Team Pumpkin Streusel  ·  IDSN 540  ·  USC", f_small, MUTED, k_credit, cy + 260),
    ]:
        if k <= 0:
            continue
        tw = f.getlength(text)
        layer = Image.new("RGBA", (int(tw) + 10, 140), (0, 0, 0, 0))
        ImageDraw.Draw(layer).text((0, 0), text, font=f, fill=color + (int(255 * k * fade),))
        img.alpha_composite(layer, (int(cx - tw / 2), y + int(18 * (1 - k))))
    if k_tag > 0:
        bw = int(120 * k_tag)
        img.alpha_composite(with_alpha(gradient_bar(max(2, bw), 4), fade), (cx - bw // 2, cy + 225))


# ---------- render ----------

enc = subprocess.Popen(
    ["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS),
     "-i", "-", "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-pix_fmt", "yuv420p",
     "-movflags", "+faststart", OUT],
    stdin=subprocess.PIPE)

base = Image.new("RGBA", (W, H), (255, 255, 255, 255))
n = int(TOTAL * FPS)
for fi in range(n):
    t = fi / FPS
    img = base.copy()
    if t < INTRO + 0.5:
        draw_intro(img, t)
    draw_footage(img, t)
    if t >= FOOTAGE_END:
        draw_outro(img, t)
    enc.stdin.write(img.convert("RGB").tobytes())
    if fi % 300 == 0:
        print(f"{fi}/{n}", flush=True)
enc.stdin.close()
enc.wait()
shutil.rmtree(tmp)
print(f"done: {OUT} ({TOTAL:.1f}s)")
