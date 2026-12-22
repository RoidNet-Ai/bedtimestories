"""Store art for bedtimestories, composed from real device captures.

Every screen inside a frame is a PNG the emulator drew (build 1.0.0+3); the
composer only puts the frame, the badge, the title and the subtitle around it.
Nothing here redraws the app, and every numeral in the copy is Latin.

Copy is wrapped to the canvas before it is drawn: a title that runs past the
edge is the one failure a screenshot set cannot survive.
"""
import os
import re
import sys
import xml.etree.ElementTree as ET

from PIL import Image, ImageDraw, ImageFilter, ImageFont

CAP = os.environ.get("CAPTURES", os.path.join("build", "store-captures"))
OUT = os.environ.get("ART_OUT", os.path.join("store", "art-out"))
FONT = os.path.join("assets", "fonts", "almarai", "Almarai-%s.ttf")

BG_TOP = (18, 21, 42)
BG_BOTTOM = (40, 44, 70)
BLOB = (44, 49, 78)
PINK = (201, 138, 168)
CREAM = (247, 239, 221)
INK = (27, 30, 51)
FRAME = (9, 11, 22)

SPEC = {
    "en": [
        ("01-onboarding", "BEDTIME STORIES",
         [("One Arabic story ", "c"), ("every night", "p")],
         "70 tales written for this app"),
        ("03-home", "TONIGHT'S PICK",
         [("Two lengths, ", "c"), ("one tap", "p")],
         "Pick 5 or 10 minutes and start"),
        ("04-library", "THE LIBRARY",
         [("Seventy original ", "c"), ("Arabic tales", "p")],
         "Every cover drawn for this app"),
        ("05-reader-page1", "ONE PAGE PER SCREEN",
         [("Read without ", "c"), ("squinting", "p")],
         "Large type, no scrolling"),
        ("07-reader-audio", "READ ALOUD",
         [("A tale ", "c"), ("read aloud", "p")],
         "Narration from 2 to 8 minutes"),
        ("10-reader-large-type", "LARGER TEXT",
         [("Big text for ", "c"), ("dim light", "p")],
         "An adult reads, the child listens"),
        ("08-settings", "PARENT SETTINGS",
         [("Text size and ", "c"), ("quiet", "p")],
         "Set it once, it stays"),
        ("12-locked-story", "MARKED BEFORE YOU TAP",
         [("A locked tale ", "c"), ("says so", "p")],
         "The lock shows before you open"),
        ("13-parental-gate", "PARENTAL GATE",
         [("Links stay behind ", "c"), ("the gate", "p")],
         "Purchases and links need an adult"),
        ("14-story-end", "A CALM ENDING",
         [("Every night ends ", "c"), ("quietly", "p")],
         "Another tale is one tap away"),
    ],
    "ar": [
        ("01-onboarding", "حكايات قبل النوم",
         [("حكاية عربية واحدة ", "c"), ("كل ليلة", "p")],
         "70 حكاية مكتوبة لهذا التطبيق"),
        ("03-home", "حكاية الليلة",
         [("طولان ", "c"), ("ولمسة واحدة", "p")],
         "اختر 5 أو 10 دقائق وابدأ"),
        ("04-library", "المكتبة",
         [("سبعون حكاية ", "c"), ("عربية أصلية", "p")],
         "كل غلاف مرسوم لهذا التطبيق"),
        ("05-reader-page1", "صفحة واحدة لكل شاشة",
         [("اقرأ دون ", "c"), ("إجهاد العين", "p")],
         "خط كبير، بلا تمرير"),
        ("07-reader-audio", "تُقرأ بصوت عالٍ",
         [("حكاية ", "c"), ("تُقرأ بصوت عالٍ", "p")],
         "الصوت من 2 إلى 8 دقائق"),
        ("10-reader-large-type", "خط أكبر",
         [("خط كبير في ", "c"), ("الضوء الخفيف", "p")],
         "الكبير يقرأ والطفل يسمع"),
        ("08-settings", "إعدادات الوالدين",
         [("حجم الخط ", "c"), ("والهدوء", "p")],
         "اضبطها مرة واحدة وتبقى"),
        ("12-locked-story", "معلّمة قبل اللمس",
         [("الحكاية المقفلة ", "c"), ("تقول ذلك", "p")],
         "القفل ظاهر قبل أن تفتح"),
        ("13-parental-gate", "بوابة الوالدين",
         [("الشراء والروابط خلف ", "c"), ("البوابة", "p")],
         "الشراء والروابط تحتاج والدًا"),
        ("14-story-end", "نهاية هادئة",
         [("كل ليلة تنتهي ", "c"), ("بهُدوء", "p")],
         "حكاية أخرى على بعد لمسة"),
    ],
}

SIZES = {
    "iphone-6.7": (1320, 2868),
    "iphone-6.1": (1179, 2556),
    "ipad-13": (2048, 2732),
    "play": (1080, 1920),
}
# dpi the captures were taken at, for the status bar height.
DENSITY = {"iphone-6.7": 480, "iphone-6.1": 480, "ipad-13": 320, "play": 420}


def font(weight, size):
    return ImageFont.truetype(FONT % weight, size)


def direction(rtl):
    return ("rtl", "ar") if rtl else ("ltr", "en")


def text_len(d, text, f, rtl):
    dr, lang = direction(rtl)
    return d.textlength(text, font=f, direction=dr, language=lang)


def background(w, h):
    strip = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(h - 1, 1)
        strip.putpixel((0, y), tuple(int(BG_TOP[i] + (BG_BOTTOM[i] - BG_TOP[i]) * t) for i in range(3)))
    img = strip.resize((w, h), Image.BILINEAR).convert("RGBA")
    blob = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(blob)
    r = int(w * 0.70)
    d.ellipse([int(w * 0.45), -int(r * 0.66), int(w * 0.45) + 2 * r, -int(r * 0.66) + 2 * r],
              fill=BLOB + (160,))
    r2 = int(w * 0.52)
    d.ellipse([-r2, int(h * 0.82), r2, int(h * 0.82) + 2 * r2], fill=BLOB + (100,))
    return Image.alpha_composite(img, blob.filter(ImageFilter.GaussianBlur(3)))


def tokens(runs):
    """Split coloured runs into (word, colour) tokens, keeping the spaces."""
    out = []
    for text, col in runs:
        parts = text.split(" ")
        for i, p in enumerate(parts):
            if p:
                out.append((p, col, i < len(parts) - 1))
    return out


def wrap(d, toks, f, max_w, rtl):
    """Greedy wrap into lines of (word, colour) tokens."""
    lines, line, width = [], [], 0.0
    space = text_len(d, " ", f, rtl)
    for word, col, trailing in toks:
        wdt = text_len(d, word, f, rtl)
        add = wdt + (space if line else 0)
        if line and width + add > max_w:
            lines.append(line)
            line, width = [(word, col)], wdt
        else:
            line.append((word, col))
            width += add
    if line:
        lines.append(line)
    return lines


def draw_line(canvas, line, f, cx, y, rtl):
    d = ImageDraw.Draw(canvas)
    dr, lang = direction(rtl)
    space = text_len(d, " ", f, rtl)
    widths = [text_len(d, w, f, rtl) for w, _ in line]
    total = sum(widths) + space * (len(line) - 1)
    x = cx - total / 2
    if rtl:
        x = cx + total / 2
        for (w, col), wdt in zip(line, widths):
            x -= wdt
            d.text((x, y), w, font=f, fill=CREAM if col == "c" else PINK, direction=dr, language=lang)
            x -= space
    else:
        for (w, col), wdt in zip(line, widths):
            d.text((x, y), w, font=f, fill=CREAM if col == "c" else PINK, direction=dr, language=lang)
            x += wdt + space


def layout(d, runs, f, max_w, rtl, max_lines=3):
    toks = tokens(runs)
    lines = wrap(d, toks, f, max_w, rtl)
    while len(lines) > max_lines and f.size > 60:
        f = font("ExtraBold", f.size - 4)
        lines = wrap(d, toks, f, max_w, rtl)
    return lines, f


# The device's status bar, and the banner slot above the bottom bar. Cropping
# both to the same fraction in every frame keeps the set consistent and keeps a
# test ad out of store art.
TOP_CROP = 0.028
BOTTOM_CROP = 0.975
# The banner slot sits at y=2406 on a 2868-tall screen; these screens carry
# it, so their frame ends just above it and the ad never ships.
AD_SCREENS = {
    "03-home",
    "04-library",
    "04b-library-scrolled",
    "08-settings",
    # A dialog over settings hides the ad from the accessibility tree but
    # not from the pixels: the banner is still drawn under it.
    "13-parental-gate",
}
AD_CROP = 0.838


# The shelf is the one screen whose own layout fights the crop: it carries an
# ad cell in the flow and a banner under it, and the row the banner covers is
# cut in half by the screen's edge. A fixed fraction therefore shipped a frame
# with an ad in it and a row of captions sliced at the bottom.
LIBRARY_SCREENS = {"04-library", "04b-library-scrolled"}
# "Test Ad" is the label Google puts on a test creative, so it marks an ad
# in a capture taken with the test units exactly as "إعلان" marks a live one.
AD_MARKERS = {"إعلان", "Advertisement", "Test Ad"}


def shelf_cut(path):
    """Where a shelf frame can end: above any ad, in the gap after a whole row.

    Read from the capture's own accessibility dump, so it holds on every device
    size instead of being a fraction tuned for one. None when the dump is
    missing or the answer would be absurdly short.
    """
    xml = path[:-4] + ".ui.xml"
    if not os.path.exists(xml):
        return None
    try:
        root = ET.parse(xml).getroot()
    except Exception:
        return None
    h = Image.open(path).height
    ads, covers, nav = [], [], []
    for node in root.iter("node"):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
        if not m:
            continue
        x0, top, x1, bottom = (int(g) for g in m.groups())
        # A node that spans the whole width is the scroll view, not a card: it
        # covers every row on the screen and would hide the paint test below.
        if not (x0 <= 2 and x1 >= shot.width - 2):
            covered.append((top, bottom))
        desc = (node.get("content-desc") or "").strip()
        text = (node.get("text") or "").strip()
        if "علامة التبويب" in desc:
            nav.append(top)
            continue
        if (desc or text) in AD_MARKERS:
            ads.append(top)
            continue
        if (node.get("clickable") == "true" and "\n" in desc):
            covers.append((top, bottom))
    # The banner ad sits above the tab bar and covers whatever row is under it,
    # so nothing within a banner's height of the tabs counts as a whole row. An
    # ad cell in the flow is a cut point of its own.
    limit = min(nav) - 200 if nav else h
    if ads:
        limit = min(limit, min(ads))
    margin = 24
    moved = True
    while moved:
        moved = False
        for top, bottom in covers:
            if top < limit and bottom > limit - margin:
                limit = top - 12
                moved = True
    if limit <= h * (TOP_CROP + 0.25):
        return None
    return limit / h


def clear_of_paint(shot, prev_bottom, cut, covered, margin_frac=0.06):
    """Pull a cut up when something the dump does not list is painted in the gap.

    The dump lists nodes, not paint: the home screen draws a scrollbar thumb
    between its last row and the next section header, and the thumb has no
    node. A cut below it kept the whole thumb inside the frame; a cut through
    it shipped a sliver. So the cut stops just above the first row that is
    neither the screen's own background nor inside any node: a card the last
    label sits on is covered by its container and is content, while the thumb
    is covered by nothing at all.
    """
    w, h = shot.size
    lo, hi = int(w * margin_frac), w - int(w * margin_frac)
    counts = {}
    for y in range(int(h * TOP_CROP), cut, 4):
        row = shot.crop((lo, y, hi, y + 1)).getcolors(maxcolors=4096)
        if row is not None and len(row) == 1:
            counts[row[0][1]] = counts.get(row[0][1], 0) + 1
    if not counts:
        return cut
    bg = max(counts, key=counts.get)
    floor = prev_bottom + 2
    for y in range(floor, cut):
        row = shot.crop((lo, y, hi, y + 1)).getcolors(maxcolors=4096)
        if row is not None and len(row) == 1 and row[0][1] == bg:
            continue
        if any(t <= y < b for t, b in covered):
            continue
        return max(floor, y - 2)
    return cut


def content_cut(path, default, floor=0):
    """Where a frame can end: above the ads, and on a line that cuts nothing.

    A fixed fraction is a guess about the device's layout, and it was wrong
    three times: an ad inside the shelf, a sliced row of covers, and a tablet
    taskbar along the bottom edge. This reads the capture's own accessibility
    dump and picks the lowest line under the ads that no piece of content
    crosses, so the frame ends in a gap instead of through a caption.
    """
    xml = path[:-4] + ".ui.xml"
    if not os.path.exists(xml):
        return None
    try:
        root = ET.parse(xml).getroot()
    except Exception:
        return None
    shot = Image.open(path)
    h = shot.height
    limit = int(h * default)
    ad_top = None
    spans, controls, covered = [], [], []
    for node in root.iter("node"):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
        if not m:
            continue
        x0, top, x1, bottom = (int(g) for g in m.groups())
        # A node that spans the whole width is the scroll view, not a card: it
        # covers every row on the screen and would hide the paint test below.
        if not (x0 <= 2 and x1 >= shot.width - 2):
            covered.append((top, bottom))
        desc = (node.get("content-desc") or "").strip()
        text = (node.get("text") or "").strip()
        if (desc or text) in AD_MARKERS:
            limit = min(limit, top)
            # The ad is a boundary like any other node: without this the gap
            # test reads the ad's own pixels as free space.
            ad_top = top if ad_top is None else min(ad_top, top)
            continue
        if node.get("clickable") == "true" and "علامة التبويب" not in desc:
            controls.append(bottom)
        if not (desc or text) or "علامة التبويب" in desc:
            continue
        # Only leaves are content. A container that holds other nodes spans
        # them all, and counting it would make every line under it dirty and
        # push the cut far too high. The app bar is the screen's own header,
        # not something to cut above.
        if len(list(node)) > 0 or bottom < h * 0.12:
            continue
        spans.append((top, bottom))
    # The device's own bar under the app: the tablet draws a taskbar, the
    # phone a gesture bar. Found from the capture, never from the size: a thin
    # empty leaf that touches the bottom edge is that bar, whatever device
    # drew it, so a different tablet needs no new constant here.
    bars = []
    for node in root.iter("node"):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
        if not m:
            continue
        top, bottom = int(m.group(2)), int(m.group(4))
        if bottom < h - 2 or top < h * 0.85 or len(list(node)) > 0:
            continue
        if (node.get("text") or "").strip() or (node.get("content-desc") or "").strip():
            continue
        if 0.015 * h <= bottom - top <= 0.06 * h:
            bars.append(top)
    if bars:
        limit = min(limit, min(bars))

    lines = sorted({b for _, b in spans} | {t for t, _ in spans})
    clean = [ln for ln in lines
             if floor <= ln <= limit and not any(t < ln < b for t, b in spans)]
    if not clean:
        return None
    # Walk down from the lowest line and take the first one that leaves a gap
    # on both sides. A line with no gap is a boundary the capture itself
    # clipped: on the 6.1 shelf the ad slot starts exactly where the next row
    # of covers is cut off, so that row's own edge is not a place to end - the
    # frame would open on a sliced row. The gap test sends the cut up to the
    # row above it, which is whole.
    gap_min = max(12, int(h * 0.006))
    cut = None
    for line in reversed(clean):
        above = [b for _, b in spans if b <= line]
        below = [t for t, _ in spans if t >= line]
        prev_bottom = max(above) if above else 0
        next_top = min(below) if below else limit
        if ad_top is not None:
            next_top = min(next_top, ad_top)
        if next_top - prev_bottom < gap_min:
            continue
        # End in the gap after the last whole element, never on top of it: the
        # line is a node's own edge, and a margin on the wrong side of it
        # shaves the element the line belongs to.
        cut = min(prev_bottom + 16, next_top - 4)
        if cut <= prev_bottom:
            cut = (prev_bottom + next_top) // 2
        break
    if cut is None:
        return None
    # A frame must not lose the control that does the work: the button the
    # screen is for. When the cut lands above one, end just below it instead,
    # as long as that still clears the ads and the device bar.
    cut_gap = cut
    below = [c for c in controls if cut < c and c + 16 <= limit]
    if below:
        cut = max(cut, max(below) + 16)
        # ...unless that lands inside something. A list row the ad slot cut off
        # is clickable too, so the row is not a control the frame must keep;
        # ending below it would open on the slice the gap test just avoided.
        if any(t < cut < b for t, b in spans):
            cut = cut_gap
    cut = clear_of_paint(shot, prev_bottom, cut, covered)
    if cut <= h * (TOP_CROP + 0.25):
        return None
    return cut / h


# A dialog sits in the middle of the screen, so a cut that dodges a list's
# rows would run through the dialog instead. Those end below the dialog card
# itself, which the dump gives: the smallest text-free container that holds
# every line of the dialog. A fixed fraction of the screen was measured on one
# device and shipped a strip of the ad under it on a shorter one.
DIALOG_SCREENS = {"13-parental-gate"}


# Sizes whose own layout fights a fixed fraction. The number for the bar is
# never a constant: it is read from the capture's chrome node, so another
# tablet needs no entry here.
MEASURED_SIZES = {"ipad-13"}


def dialog_cut(path, default):
    """End below the dialog card, wherever the device put it."""
    xml = path[:-4] + ".ui.xml"
    if not os.path.exists(xml):
        return None
    try:
        root = ET.parse(xml).getroot()
    except Exception:
        return None
    im = Image.open(path)
    h, w = im.height, im.width
    buttons, boxes = [], []
    for node in root.iter("node"):
        m = re.match(r"\[(\d+),(\d+)\]\[(\d+),(\d+)\]", node.get("bounds") or "")
        if not m:
            continue
        x0, top, x1, bottom = (int(g) for g in m.groups())
        desc = (node.get("content-desc") or "").strip()
        text = (node.get("text") or "").strip()
        if not (desc or text):
            boxes.append((x0, top, x1, bottom))
        elif (node.get("clickable") == "true"
              and top > h * 0.2 and bottom < h * 0.85):
            # The dialog's own buttons. The dimmed screen behind carries rows
            # of text too, so the card is found from the controls it holds.
            buttons.append((x0, top, x1, bottom))
    if not buttons:
        return None
    lo = min(b[1] for b in buttons)
    hi = max(b[3] for b in buttons)
    lx = min(b[0] for b in buttons)
    rx = max(b[2] for b in buttons)
    cards = [b for b in boxes
             if b[1] <= lo and b[3] >= hi and b[0] <= lx and b[2] >= rx
             and (b[2] - b[0]) < w * 0.95]
    if not cards:
        return None
    card = min(cards, key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))
    # End on the card's own edge: a margin below it lands in whatever the
    # dimmed screen behind happens to put there, and that row ships sliced.
    return min(default, card[3] / h)


def bottom_crop(name, path=None, tag=None):
    default = AD_CROP if name in AD_SCREENS else BOTTOM_CROP
    if path and name in DIALOG_SCREENS:
        # The dialog stays whole, and the dimmed screen behind it is still
        # content: below the card, the frame ends in a gap of that screen too.
        card = dialog_cut(path, default)
        if card:
            cut = content_cut(path, default, floor=int(card * Image.open(path).height))
            return cut or card
    if path:
        cut = content_cut(path, default)
        if cut:
            return cut
    return default


def top_crop(tag, h):
    """The status bar, in this device's own pixels.

    A fixed fraction left a sliver of the clock and the signal icons along the
    top edge on the phones and cleared the tablet by luck. The bar is 24dp, so
    its height in pixels follows the density, and the frame starts below it.
    """
    dpi = DENSITY.get(tag, 480)
    return max(TOP_CROP, (24 * dpi / 160.0 * 1.4) / h)


def crop_capture(img, bottom=BOTTOM_CROP, top=TOP_CROP):
    w, h = img.size
    return img.crop((0, int(h * top), w, int(h * bottom)))


def framed(canvas, shot, box, radius, bezel, bottom=BOTTOM_CROP, top=TOP_CROP):
    x0, y0, x1, y1 = box
    sh = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([x0, y0 + bezel, x1, y1 + bezel],
                                         radius=radius, fill=(0, 0, 0, 110))
    canvas = Image.alpha_composite(canvas, sh.filter(ImageFilter.GaussianBlur(bezel * 3)))
    d = ImageDraw.Draw(canvas)
    d.rounded_rectangle([x0, y0, x1, y1], radius=radius, fill=FRAME)
    inner = (x0 + bezel, y0 + bezel, x1 - bezel, y1 - bezel)
    iw, ih = inner[2] - inner[0], inner[3] - inner[1]
    s = crop_capture(shot, bottom, top)
    scale = iw / s.width
    img = s.resize((iw, max(int(s.height * scale), ih)), Image.LANCZOS)
    mask = Image.new("L", (iw, ih), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, iw - 1, ih - 1], radius=max(radius - bezel, 2), fill=255)
    canvas.paste(img.crop((0, 0, iw, ih)), (inner[0], inner[1]), mask)
    return canvas


def portrait(locale, tag, w, h, outdir):
    os.makedirs(outdir, exist_ok=True)
    s = w / 1320.0
    rtl = locale == "ar"
    margin = int(w * 0.055)
    max_w = w - 2 * margin
    badge_font = font("ExtraBold", int(42 * s))
    title_size = int(112 * s)
    sub_font = font("Bold", int(44 * s))
    title_gap_ratio = 1.16

    probe = ImageDraw.Draw(Image.new("RGBA", (10, 10)))
    plans = []
    tallest = 0
    for cap, btext, runs, sub in SPEC[locale]:
        tf = font("ExtraBold", title_size)
        lines, tf = layout(probe, runs, tf, max_w, rtl)
        sub_lines = wrap(probe, tokens([(sub, "c")]), sub_font, max_w, rtl)
        block = (badge_font.size * 1.42 + int(22 * s)
                 + len(lines) * int(tf.size * title_gap_ratio)
                 + int(10 * s) + len(sub_lines) * int(sub_font.size * 1.32))
        tallest = max(tallest, block)
        plans.append((cap, btext, lines, tf, sub_lines))

    top = int(40 * s)
    frame_top = max(int(560 * s), top + int(tallest) + int(44 * s))
    frame_top = min(frame_top, int(760 * s))
    room = h - frame_top - int(40 * s)
    # The tallest screen in the set is a full-height one, cropped at BOTTOM_CROP.
    tallest_aspect = (h * (BOTTOM_CROP - TOP_CROP)) / w
    frame_width = int(room / tallest_aspect)
    frame_width = min(frame_width, w - 2 * margin)

    made = []
    for idx, (cap, btext, lines, tf, sub_lines) in enumerate(plans, start=1):
        path = os.path.join(CAP, tag, f"{cap}.png")
        if not os.path.exists(path):
            print("missing capture", path)
            continue
        shot = Image.open(path).convert("RGB")
        canvas = background(w, h)
        cx = w // 2

        d = ImageDraw.Draw(canvas)
        bw = text_len(d, btext, badge_font, rtl)
        pad_x, pad_y = int(badge_font.size * 0.78), int(badge_font.size * 0.34)
        asc, desc = badge_font.getmetrics()
        box_h = asc + desc + 2 * pad_y
        d.rounded_rectangle([cx - bw / 2 - pad_x, top, cx + bw / 2 + pad_x, top + box_h],
                            radius=int(box_h / 2), fill=PINK)
        dr, lang = direction(rtl)
        d.text((cx - bw / 2, top + pad_y), btext, font=badge_font, fill=INK,
               direction=dr, language=lang)

        y = top + box_h + int(22 * s)
        gap = int(tf.size * title_gap_ratio)
        for line in lines:
            draw_line(canvas, line, tf, cx, y, rtl)
            y += gap
        y += int(10 * s)
        for line in sub_lines:
            draw_line(canvas, line, sub_font, cx, y, rtl)
            y += int(sub_font.size * 1.32)

        cw, ch = shot.size
        bottom = bottom_crop(cap, path, tag)
        aspect = (ch * (bottom - TOP_CROP)) / cw
        # One width for the whole set: the tallest frame (a full-height screen)
        # decides it, so every phone in the set is the same size on the page.
        fw = frame_width
        fh = int(fw * aspect)
        top_here = frame_top + max(0, (room - fh) // 2)
        fx = (w - fw) // 2
        canvas = framed(canvas, shot, (fx, top_here, fx + fw, top_here + fh),
                        int(fw * 0.06), max(6, int(fw * 0.011)), bottom,
                        top_crop(tag, h))
        out = os.path.join(outdir, f"{idx:02d}.png")
        canvas.convert("RGB").save(out, "PNG")
        made.append(out)
    print(tag, locale, "frame top", frame_top)
    return made


if __name__ == "__main__":
    tags = sys.argv[1:] or list(SIZES)
    for tag in tags:
        w, h = SIZES[tag]
        for loc in ("en", "ar"):
            portrait(loc, tag, w, h, os.path.join(OUT, tag, loc))


def wide(locale, w, h, outdir, name, capture, runs, sub, badge_text, header):
    """Apple header or search: the capture in a frame at one side, copy at the other."""
    os.makedirs(outdir, exist_ok=True)
    rtl = locale == "ar"
    dr, lang = direction(rtl)
    canvas = background(w, h)
    shot = Image.open(capture).convert("RGB")

    fh = int(h * (0.78 if header else 0.70))
    fw = int(fh * 0.462)
    margin = int(w * (0.075 if header else 0.055))
    x0 = (w - margin - fw) if rtl else margin
    y0 = (h - fh) // 2
    canvas = framed(canvas, shot, (x0, y0, x0 + fw, y0 + fh),
                    int(fw * 0.055), max(6, int(fw * 0.012)))

    text_span = w - 2 * margin - fw - int(w * 0.055)
    if rtl:
        right, left = margin, margin + text_span
    else:
        left, right = w - margin - text_span, w - margin

    d = ImageDraw.Draw(canvas)
    badge_font = font("ExtraBold", int(h * (0.030 if header else 0.026)))
    title_size = int(h * (0.098 if header else 0.076))
    sub_font = font("Bold", int(h * (0.038 if header else 0.031)))

    tf = font("ExtraBold", title_size)
    lines, tf = layout(d, runs, tf, text_span, rtl)
    sub_lines = wrap(d, tokens([(sub, "c")]), sub_font, text_span, rtl)

    pad_x, pad_y = int(badge_font.size * 0.78), int(badge_font.size * 0.34)
    asc, desc = badge_font.getmetrics()
    box_h = asc + desc + 2 * pad_y
    title_gap = int(tf.size * 1.16)
    block = box_h + int(h * 0.028) + len(lines) * title_gap + int(h * 0.012) + \
        len(sub_lines) * int(sub_font.size * 1.3)
    y = (h - block) // 2

    bw = text_len(d, badge_text, badge_font, rtl)
    bx = (right - bw - pad_x) if rtl else left
    d.rounded_rectangle([bx, y, bx + bw + 2 * pad_x, y + box_h], radius=int(box_h / 2), fill=PINK)
    d.text((bx + pad_x, y + pad_y), badge_text, font=badge_font, fill=INK, direction=dr, language=lang)
    y += box_h + int(h * 0.028)

    for line in lines:
        draw_line(canvas, line, tf, (left + right) / 2, y, rtl)
        y += title_gap
    y += int(h * 0.012)
    for line in sub_lines:
        draw_line(canvas, line, sub_font, (left + right) / 2, y, rtl)
        y += int(sub_font.size * 1.3)

    out = os.path.join(outdir, name)
    canvas.convert("RGB").save(out, "PNG")
    return out
