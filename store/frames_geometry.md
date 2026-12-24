# What the shipped designed frames measure

Read off the shipped PNGs on 24 December 2026 with a pixel scan, not estimated. The
script that redraws them should take its numbers from here and be corrected against
the frames by eye; a number below that the render disagrees with is a number this
file got wrong.

Canvas: 1080 x 1920. Background is a vertical gradient, (21, 24, 48) at the top row
to (18, 21, 42) around y=600 - not a flat colour, so any check that compares a pixel
to "the background" has to take the row's own value.

That gradient is a rule, not a detail. A check that compares a pixel to "the
background" assumes one background colour and reports a perfect score when the
canvas runs off the bottom edge into a darker band - rentledger's fill metric did
exactly that on 24 December and passed four frames with the screen off the edge.

Measured on en-US frame 01:

| element  | value |
|----------|-------|
| pill     | y 70..166 (height 97), x 287..965 (width 678), centred on 540, fill (201, 138, 168) |
| headline | two lines, ink (247, 239, 221), first line rows 235..292, second 375..448 |
| subtitle | ink (217, 201, 174), rows ~452..500 |
| card top | y 596 at the centre, (14, 18, 20) bezel |
| card x   | 74..1005 (width 932) along the straight sides |
| corner   | rounded: at y=600 the card spans 133..947, at y=620 100..980, at y=1000 74..1005, so the radius is about 45 |
| bottom   | the card runs past the frame edge and is cut, which is the look the frames ship with |

A headline is drawn as parts, and a part may span a line. Frame 05 in both
locales wraps after the accent ("Longer tales for / slow evenings", "حكايات أطول /
للأمسيات الهادئة"), so a renderer that lays out lines and colours whole lines is
wrong on the one frame a reader looks at longest. The unit of layout is the part;
the line is what falls out of it.

Still to measure, and cheaper to measure with the script than by hand: the bezel
thickness between the card edge and the capture inside it, the gap between the
subtitle and the card, and the accent/ink split of a headline line whose parts sit
on different rows (frame 05, "Longer tales for / slow evenings", wraps after the
accent).
