"""The copy on each designed store frame, and the geometry the compositor draws it in.

One file holds the words and the pixels: tools/store_frames.py draws from CONFIG here,
and store-sheet/checks/price_gate.py reads the same CONFIG to check that no frame carries
a price or a free claim. The copy used to live in store/frames_copy.json, which the gate
could not read.

A change to a headline is a change here and a re-run. A change to the app is a
re-capture first: the compositor never runs the app.
"""

CONFIG = {
    "frame": {'canvas': [1080, 1920], 'card': {'sides': 'full-bleed', 'bottom': 'cut', 'corner': 'rounded-top'}},
    "frames": {
        'en-US': [
            {
                "capture": 'home',
                "pill": 'BEDTIME STORIES',
                "lines": [[('One story ', False), ('every', True), (' night', False)]],
                "sub": 'Pick 5 or 10 minutes and start',
            },
            {
                "capture": 'library',
                "pill": 'ORIGINAL STORIES ONLY',
                "lines": [[('Seventy stories, ', False), ('all original', True)]],
                "sub": 'No borrowed characters, ever',
            },
            {
                "capture": 'reader',
                "pill": 'LARGE TYPE READER',
                "lines": [[('Read without ', False), ('squinting', True)]],
                "sub": 'One page per screen, no scrolling',
            },
            {
                "capture": 'reader_resume',
                "pill": 'PICK UP WHERE YOU LEFT',
                "lines": [[('Back to the ', False), ('same', True), (' page', False)]],
                "sub": "It remembers tonight's story",
            },
            {
                "capture": 'reader_long',
                "pill": 'TEN MINUTE STORIES',
                "lines": [[('Longer tales', True), (' for slow evenings', False)]],
                "sub": 'Full-length stories when there is time',
            },
            {
                "capture": 'home',
                "pill": 'MADE FOR READING ALOUD',
                "lines": [[('Big text', True), (' for dim light', False)]],
                "sub": 'An adult reads, the child listens',
            },
            {
                "capture": 'settings',
                "pill": 'PARENT SETTINGS',
                "lines": [[('Text size, sound, ', False), ('quiet', True)]],
                "sub": 'Set it once, it stays',
            },
            {
                "capture": 'parental_gate',
                "pill": 'PARENTAL GATE',
                "lines": [[('Links stay ', False), ('behind', True), (' the gate', False)]],
                "sub": 'Purchases and links need an adult',
            },
        ],
        'ar': [
            {
                "capture": 'home',
                "pill": 'حكايات ما قبل النوم',
                "lines": [[('حكاية', True), (' واحدة كل ليلة', False)]],
                "sub": 'اختر 5 أو 10 دقائق وابدأ',
            },
            {
                "capture": 'library',
                "pill": 'حكايات أصلية فقط',
                "lines": [[('سبعون حكاية ', False), ('أصلية', True)]],
                "sub": 'بلا شخصيات معروفة، أبدًا',
            },
            {
                "capture": 'reader',
                "pill": 'قارئ بخط كبير',
                "lines": [[('اقرأ', True), (' دون إجهاد العين', False)]],
                "sub": 'صفحة واحدة لكل شاشة بلا تمرير',
            },
            {
                "capture": 'reader_resume',
                "pill": 'أكمل من حيث توقفت',
                "lines": [[('عودة إلى الصفحة ', False), ('نفسها', True)]],
                "sub": 'يتذكر حكاية الليلة',
            },
            {
                "capture": 'reader_long',
                "pill": 'حكايات عشر دقائق',
                "lines": [[('حكايات أطول', True), (' للأمسيات الهادئة', False)]],
                "sub": 'قصص كاملة عندما يتسع الوقت',
            },
            {
                "capture": 'home',
                "pill": 'مصمم للقراءة بصوت عالٍ',
                "lines": [[('خط ', False), ('كبير', True), (' في الضوء الخفيف', False)]],
                "sub": 'الكبير يقرأ والطفل يسمع',
            },
            {
                "capture": 'settings',
                "pill": 'إعدادات الوالدين',
                "lines": [[('حجم الخط والصوت ', False), ('والهدوء', True)]],
                "sub": 'اضبطها مرة وتبقى',
            },
            {
                "capture": 'parental_gate',
                "pill": 'بوابة الوالدين',
                "lines": [[('الروابط ', False), ('خلف', True), (' البوابة', False)]],
                "sub": 'الشراء والروابط تحتاج شخصًا كبيرًا',
            },
        ],
    },
}


def as_frames():
    """The frame copy per locale, for a caller that wants only the words."""
    return CONFIG["frames"]
