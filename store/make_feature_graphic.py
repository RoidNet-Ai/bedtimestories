#!/usr/bin/env python3
"""Feature graphic (1024x500) for the Play listing, one per shipping locale.

The app itself is Arabic only, so both graphics show the same Arabic screen.
The difference is the copy: the Arabic listing sets it right to left under the
screen, the English listing sets it left to right beside it. Without the English
one, an English listing shows no graphic at all.

The screen is a real capture: a PNG the emulator drew from the release build
(see tool/store_capture.sh). It is never a golden render and never a redraw.

The count line is read from the story bank, never typed twice, and every digit
it prints is Latin: the owner's rule (2026-12-15) is Latin digits in every
language, so the Arabic line says 70, not ٧٠.
"""
import hashlib
import json
import os
import shutil
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FW, FH = 1024, 500
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONTS = os.path.join(ROOT, "assets", "fonts", "almarai")
OUT = os.path.join(ROOT, "store", "out")
PLAY_LOCALE = {"ar": "ar", "en-US": "en-US"}
SHIP = "fastlane/metadata/android/{locale}/images/featureGraphic.png"
MANIFEST = "store/art_manifest.txt"

# The capture both graphics use: the home screen, straight off the device.
DEFAULT_CAPTURE = os.path.join("build", "store-captures", "iphone-6.7", "03-home.png")

NIGHT = (18, 22, 48)
DUSK = (46, 38, 92)
AMBER = (255, 199, 120)
WHITE = (255, 255, 255)


def bank_count():
    data = json.load(open(os.path.join(ROOT, "assets", "stories", "stories.json"), encoding="utf-8"))
    return len(data["stories"])


def painted_count(bank):
    """The number the art states: exact under a hundred, floored above it."""
    return bank if bank < 100 else (bank // 100) * 100


def count_line(bank):
    n = painted_count(bank)
    word = "حكاية" if 11 <= n <= 99 else "حكايات"
    return f"{n} {word} مكتوبة لهذا التطبيق"


def count_line_en(bank):
    n = painted_count(bank)
    word = "story" if n == 1 else "stories"
    return f"{n} {word} written for this app"


def font(size, heavy=True):
    name = "Almarai-ExtraBold.ttf" if heavy else "Almarai-Bold.ttf"
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def fit(draw, text, max_w, start, rtl=False):
    size = start
    while size > 18:
        f = font(size)
        if draw.textlength(text, font=f, direction="rtl" if rtl else "ltr",
                           language="ar" if rtl else "en") <= max_w:
            return f
        size -= 2
    return font(18)


COPY = {
    "ar": ("حكايات عربية تُقرأ بصوت عالٍ كل ليلة", None, True),
    "en-US": ("Arabic tales to read aloud, every night", None, False),
}


def build(lang, capture):
    bank = bank_count()
    title, _, rtl = COPY[lang]
    line = count_line(bank) if rtl else count_line_en(bank)

    img = Image.new("RGB", (FW, FH))
    d = ImageDraw.Draw(img)
    for x in range(FW):
        u = x / FW
        d.line([(x, 0), (x, FH)],
               fill=tuple(int(NIGHT[i] + (DUSK[i] - NIGHT[i]) * u) for i in range(3)))
    img = img.convert("RGBA")

    shot = Image.open(capture).convert("RGB")
    # The device's status bar is not part of the app.
    shot = shot.crop((0, int(shot.height * 0.028), shot.width, shot.height))
    pw = 300
    r = pw / shot.width
    shot = shot.resize((pw, int(shot.height * r)), Image.LANCZOS)
    px, py = 64, 48
    shadow = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle(
        [px - 12, py - 6, px + pw + 12, py + 700], 48, fill=(0, 0, 0, 150))
    img.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(16)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([px - 12, py - 12, px + pw + 12, py + 700], 48, fill=(8, 10, 24))
    mask = Image.new("L", (pw, shot.height), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, pw, shot.height + 80], 36, fill=255)
    img.paste(shot, (px, py), mask)

    d = ImageDraw.Draw(img)
    tx0, tx1 = px + pw + 56, FW - 56
    cx, mw = (tx0 + tx1) / 2, tx1 - tx0
    anchor = "ma" if rtl else "la"
    direction = "rtl" if rtl else "ltr"
    language = "ar" if rtl else "en"
    x = cx if rtl else tx0
    f1 = fit(d, title, mw, 62, rtl)
    f2 = fit(d, line, mw, 40, rtl)
    y = 150
    d.text((x, y), title, font=f1, fill=WHITE, anchor=anchor,
           direction=direction, language=language)
    y2 = y + f1.size + 46
    d.text((x, y2), line, font=f2, fill=AMBER, anchor=anchor,
           direction=direction, language=language)
    rule_x = cx - 56 if rtl else tx0
    d.rounded_rectangle([rule_x, y2 + f2.size + 40, rule_x + 112, y2 + f2.size + 48], 4, fill=AMBER)

    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, f"{lang}_feature_graphic.png")
    img.convert("RGB").save(path, "PNG")
    return path, painted_count(bank)


def ship(langs=None):
    """Copy the graphics to the shipping paths, for [langs] only when given.

    A language that is not shipped keeps its committed row: its file is left
    alone, and the manifest still pins the bytes the store would upload, so the
    guard keeps checking it instead of silently dropping it. That is how the
    English graphic waits for the English shell: an English headline over an
    Arabic screen is the mismatch the whole hold is about.
    """
    langs = set(langs) if langs else set(PLAY_LOCALE)
    old = {}
    if os.path.exists(os.path.join(ROOT, MANIFEST)):
        for line in open(os.path.join(ROOT, MANIFEST), encoding="utf-8"):
            if line.strip() and not line.startswith("#"):
                path, digest, count = line.rstrip("\n").split("\t")
                old[path] = (path, digest, count)
    rows = []
    for lang, locale in PLAY_LOCALE.items():
        dst = SHIP.format(locale=locale)
        if lang not in langs:
            if dst in old:
                rows.append(old[dst])
                print("kept", dst, "unchanged: this language is not shipped yet")
            continue
        src = os.path.join(OUT, f"{lang}_feature_graphic.png")
        os.makedirs(os.path.dirname(os.path.join(ROOT, dst)), exist_ok=True)
        shutil.copyfile(src, os.path.join(ROOT, dst))
        digest = hashlib.sha256(open(os.path.join(ROOT, dst), "rb").read()).hexdigest()
        rows.append((dst, digest, painted_count(bank_count())))
        print("shipped", dst, digest[:12])
    with open(os.path.join(ROOT, MANIFEST), "w", encoding="utf-8") as fh:
        fh.write("# Feature graphics the store uploads, written by store/make_feature_graphic.py.\n")
        fh.write("# path<TAB>sha256<TAB>painted count. test/art_manifest_test.dart fails when a\n")
        fh.write("# shipping file does not match its hash, or the painted count is not the bank\n")
        fh.write("# floored above a hundred and stated exactly below it.\n")
        for path, digest, count in rows:
            fh.write(f"{path}\t{digest}\t{count}\n")
    print("wrote", MANIFEST)


if __name__ == "__main__":
    capture = sys.argv[1] if len(sys.argv) > 1 else DEFAULT_CAPTURE
    if not os.path.isabs(capture):
        capture = os.path.join(ROOT, capture)
    if not os.path.exists(capture):
        sys.exit(f"no device capture at {capture}: run tool/store_capture.sh first")
    for lang in PLAY_LOCALE:
        build(lang, capture)
    ship(sys.argv[2:])
