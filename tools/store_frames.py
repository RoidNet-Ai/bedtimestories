#!/usr/bin/env python3
"""Draw this app's designed store frames from the repo's own captures and copy.

Input: store/frames_copy.json (the copy, transcribed from the frames the app
shipped) and test/screenshots/<locale>/<capture>.png (the app's own renders).
Output: fastlane/metadata/android/<locale>/images/phoneScreenshots/designed/NN.png

Run: python3 tools/store_frames.py [--locale en-US] [--frame 1] [--out DIR]

Every number here is measured off the shipped frames and recorded in
store/frames_geometry.md. If the render disagrees with a frame, the number is
wrong and the doc gets corrected with it - the constants are not to be tuned
until the picture looks nice.
"""
import argparse
import json
import os

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
# The copy is read from store/sheet_config.py, the same file the copy gates read.
CONFIG_PATH = os.path.join(ROOT, "store", "sheet_config.py")
CAPTURES = os.path.join(ROOT, "test", "screenshots")
OUT = os.path.join(ROOT, "fastlane", "metadata", "android")

W, H = 1080, 1920
BG_TOP = (21, 24, 48)
BG_LOW = (18, 21, 42)
BG_GRADIENT_TO = 600

# The bloom in the upper right, measured off the shipped frames. It is not a
# radial gradient: the lift is flat at about 10 per channel along the top, rises
# to about 16 by y=490, and its edge is a straight diagonal - x=620 down to
# y~370, and y~545 at the right edge - with a soft falloff. Sampled points:
# (650,6)=10.4, (620..1080,200)=12.3, (950,480)=16.2, (760,425)=1.3.
GLOW_LIFT_TOP, GLOW_LIFT_BOTTOM = 10.4, 16.3
GLOW_EDGE = [(620, 0), (1080, 0), (1080, 545), (620, 370)]
GLOW_FEATHER = 4

PILL = (201, 138, 168)
PILL_INK = (33, 36, 56)
PILL_TOP, PILL_H = 70, 97
PILL_SIZE = 43
PILL_PAD_X = 134

INK = (247, 239, 221)
ACCENT = (201, 138, 168)
SUB = (217, 201, 174)

HEAD_TOP = 210
HEAD_SIZE = 111
HEAD_PITCH = 138
HEAD_MAX_W = 940

SUB_TOP = 485
SUB_SIZE = 52

BEZEL = (14, 18, 20)
CARD_X0, CARD_X1 = 74, 1005
CARD_TOP = 596
CARD_R = 45
BEZEL_W = 16
SCREEN_INSET = 35
SCREEN_R = 40

FONT_BOLD = os.path.join(ROOT, "assets", "fonts", "almarai", "Almarai-ExtraBold.ttf")
FONT_REG = os.path.join(ROOT, "assets", "fonts", "almarai", "Almarai-Regular.ttf")
RTL = {"ar", "ur"}


def background():
    img = Image.new("RGB", (W, H), BG_LOW)
    px = img.load()
    for y in range(H):
        t = min(1.0, y / float(BG_GRADIENT_TO))
        base = [BG_TOP[i] + (BG_LOW[i] - BG_TOP[i]) * t for i in range(3)]
        for x in range(W):
            px[x, y] = tuple(int(v) for v in base)
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).polygon(GLOW_EDGE, fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(GLOW_FEATHER))
    glow = Image.new("RGB", (W, H))
    gp = glow.load()
    for y in range(H):
        lift = int(GLOW_LIFT_TOP + (GLOW_LIFT_BOTTOM - GLOW_LIFT_TOP) * min(1.0, y / 500.0))
        for x in range(W):
            gp[x, y] = (lift, lift, lift)
    return Image.composite(ImageChops.add(img, glow), img, mask)


def tokens(parts):
    """Flatten headline parts into (word, colour) tokens, keeping the accent.

    The unit of layout is the part, not the line: a part may span a wrap, so
    each word carries the colour of the part it came from.
    """
    out = []
    for part in parts:
        colour = ACCENT if part.get("accent") else INK
        for word in part["text"].split(" "):
            if word:
                out.append((word, colour))
    return out


def wrap(toks, font, max_w):
    lines, cur, cur_w = [], [], 0
    space = font.getlength(" ")
    for word, colour in toks:
        w = font.getlength(word)
        add = w if not cur else space + w
        if cur and cur_w + add > max_w:
            lines.append(cur)
            cur, cur_w = [(word, colour)], w
        else:
            cur.append((word, colour))
            cur_w += add
    if cur:
        lines.append(cur)
    return lines


def draw_headline(d, parts, locale):
    font = ImageFont.truetype(FONT_BOLD, HEAD_SIZE)
    rtl = locale in RTL
    lines = wrap(tokens(parts), font, HEAD_MAX_W)
    y = HEAD_TOP
    for line in lines:
        space = font.getlength(" ")
        width = sum(font.getlength(w) for w, _ in line) + space * (len(line) - 1)
        x = (W - width) / 2.0
        seq = list(reversed(line)) if rtl else line
        # Anchor on the ink, not the em box: the measured rows are ink rows.
        top = min(font.getbbox(w)[1] for w, _ in line)
        for word, colour in seq:
            d.text((x, y - top), word, font=font, fill=colour,
                   direction="rtl" if rtl else "ltr", language=locale.split("-")[0])
            x += font.getlength(word) + space
        y += HEAD_PITCH
    return y


def draw_pill(d, label, locale):
    font = ImageFont.truetype(FONT_BOLD, PILL_SIZE)
    rtl = locale in RTL
    tw = font.getlength(label)
    pw = int(min(tw + PILL_PAD_X * 2, 940))
    x0 = (W - pw) // 2
    d.rounded_rectangle([x0, PILL_TOP, x0 + pw, PILL_TOP + PILL_H],
                        radius=PILL_H // 2, fill=PILL)
    d.text((W / 2.0, PILL_TOP + PILL_H / 2.0), label, font=font, fill=PILL_INK,
           anchor="mm", direction="rtl" if rtl else "ltr",
           language=locale.split("-")[0])


def capture_path(locale, name):
    for cand in (os.path.join(CAPTURES, locale, name + ".png"),
                 os.path.join(CAPTURES, "ar", name + ".png")):
        if os.path.exists(cand):
            return cand
    raise SystemExit("no capture %s for %s under %s" % (name, locale, CAPTURES))


def draw_card(img, locale, capture):
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([CARD_X0, CARD_TOP, CARD_X1, H + CARD_R],
                        radius=CARD_R, fill=BEZEL)
    inner = [CARD_X0 + BEZEL_W, CARD_TOP + BEZEL_W, CARD_X1 - BEZEL_W, H + CARD_R]
    d.rounded_rectangle(inner, radius=CARD_R - BEZEL_W,
                        fill=tuple(int(BG_TOP[i] + (BG_LOW[i] - BG_TOP[i]) * 0.9) for i in range(3)))
    shot = Image.open(capture).convert("RGB")
    sx0 = CARD_X0 + BEZEL_W + SCREEN_INSET
    sx1 = CARD_X1 - BEZEL_W - SCREEN_INSET
    sw = sx1 - sx0
    scale = sw / float(shot.width)
    shot = shot.resize((sw, int(shot.height * scale)), Image.LANCZOS)
    top = CARD_TOP + BEZEL_W + SCREEN_INSET
    avail = H - top
    shot = shot.crop((0, 0, sw, min(avail, shot.height)))
    mask = Image.new("L", shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, shot.width - 1, shot.height + SCREEN_R * 2],
                                           radius=SCREEN_R, fill=255)
    img.paste(shot, (sx0, top), mask)


def render(locale, index, frame, out_dir):
    img = background()
    d = ImageDraw.Draw(img)
    draw_pill(d, frame["label"], locale)
    draw_headline(d, frame["headline"], locale)
    sub = ImageFont.truetype(FONT_REG, SUB_SIZE)
    rtl = locale in RTL
    top = sub.getbbox(frame["sub"])[1]
    d.text((W / 2.0, SUB_TOP - top), frame["sub"], font=sub, fill=SUB, anchor="ma",
           direction="rtl" if rtl else "ltr", language=locale.split("-")[0])
    draw_card(img, locale, capture_path(locale, frame["capture"]))
    path = os.path.join(out_dir, "%02d.png" % index)
    img.save(path)
    return path


def load_config():
    """CONFIG from store/sheet_config.py, loaded by path so no package is needed."""
    import importlib.util
    spec = importlib.util.spec_from_file_location("sheet_config", CONFIG_PATH)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod.CONFIG


def as_render_frame(frame):
    """A config frame in the shape render() draws."""
    lines = frame["lines"]
    assert len(lines) == 1, "render() draws a single headline line; %r has %d" % (frame["capture"], len(lines))
    return {
        "label": frame["pill"],
        "headline": [{"text": text, "accent": accent} for text, accent in lines[0]],
        "sub": frame["sub"],
        "capture": frame["capture"],
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--locale")
    ap.add_argument("--frame", type=int)
    ap.add_argument("--out", help="write here instead of the fastlane folders")
    args = ap.parse_args()
    copy = load_config()["frames"]
    locales = [args.locale] if args.locale else list(copy)
    made = []
    for locale in locales:
        frames = [as_render_frame(f) for f in copy[locale]]
        if args.frame:
            frames = [frames[args.frame - 1]]
        out_dir = args.out or os.path.join(OUT, locale, "images", "phoneScreenshots", "designed")
        os.makedirs(out_dir, exist_ok=True)
        for i, frame in enumerate(frames, start=args.frame or 1):
            made.append(render(locale, i, frame, out_dir))
    print("frames: %d" % len(made))
    for p in made[:4]:
        print("  " + os.path.relpath(p, ROOT))


if __name__ == "__main__":
    main()
