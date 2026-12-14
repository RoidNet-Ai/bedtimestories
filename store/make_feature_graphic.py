#!/usr/bin/env python3
"""Feature graphic (1024x500) for the Play listing, one per shipping locale.

Arabic is the only locale this app ships, so the phone sits on the left and the
copy on the right. The count line is read from the story bank, never typed twice:
a bank under a hundred reads stronger as its exact number than as a floored
number with a plus.
"""
import hashlib
import json
import os
import shutil

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FW, FH = 1024, 500
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SHOTS = os.path.join(ROOT, "test", "screenshots")
FONTS = os.path.join(ROOT, "assets", "fonts", "almarai")
OUT = os.path.join(ROOT, "store", "out")
PLAY_LOCALE = {"ar": "ar"}
SHIP = "fastlane/metadata/android/{locale}/images/featureGraphic.png"
MANIFEST = "store/art_manifest.txt"

NIGHT = (18, 22, 48)
DUSK = (46, 38, 92)
AMBER = (255, 199, 120)
WHITE = (255, 255, 255)

AR_DIGITS = str.maketrans("0123456789", "٠١٢٣٤٥٦٧٨٩")


def bank_count():
    data = json.load(open(os.path.join(ROOT, "assets", "stories", "stories.json"), encoding="utf-8"))
    return len(data["stories"])


def painted_count(bank):
    """The number the art states: exact under a hundred, floored above it."""
    return bank if bank < 100 else (bank // 100) * 100


def count_line(bank):
    n = painted_count(bank)
    word = "حكاية" if 11 <= n <= 99 else "حكايات"
    return f"{str(n).translate(AR_DIGITS)} {word} مكتوبة لهذا التطبيق"


def font(size, heavy=True):
    name = "Almarai-ExtraBold.ttf" if heavy else "Almarai-Bold.ttf"
    return ImageFont.truetype(os.path.join(FONTS, name), size)


def fit(draw, text, max_w, start):
    size = start
    while size > 18:
        f = font(size)
        if draw.textlength(text, font=f) <= max_w:
            return f
        size -= 2
    return font(18)


def build(lang):
    bank = bank_count()
    title = "حكايات هادئة لطفلك كل ليلة"
    line = count_line(bank)

    img = Image.new("RGB", (FW, FH))
    d = ImageDraw.Draw(img)
    for x in range(FW):
        u = x / FW
        d.line([(x, 0), (x, FH)],
               fill=tuple(int(NIGHT[i] + (DUSK[i] - NIGHT[i]) * u) for i in range(3)))
    img = img.convert("RGBA")

    shot = Image.open(os.path.join(SHOTS, lang, "home.png")).convert("RGB")
    shot = shot.crop((0, 200, 1170, 2532))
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
    f1 = fit(d, title, mw, 62)
    f2 = fit(d, line, mw, 40)
    y = 150
    d.text((cx, y), title, font=f1, fill=WHITE, anchor="ma")
    y2 = y + f1.size + 46
    d.text((cx, y2), line, font=f2, fill=AMBER, anchor="ma")
    d.rounded_rectangle([cx - 56, y2 + f2.size + 40, cx + 56, y2 + f2.size + 48], 4, fill=AMBER)

    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, f"{lang}_feature_graphic.png")
    img.convert("RGB").save(path, "PNG")
    return path, painted_count(bank)


def ship():
    rows = []
    for lang, locale in PLAY_LOCALE.items():
        src = os.path.join(OUT, f"{lang}_feature_graphic.png")
        dst = SHIP.format(locale=locale)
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
    for lang in PLAY_LOCALE:
        build(lang)
    ship()
