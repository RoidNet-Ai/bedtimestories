# Narration

One file per story, named after the story id: `s01.m4a`, `s02.m4a`, … A long
story arrives as parts, `s40_1.m4a`, `s40_2.m4a`, and plays as one reading.

## What is in this folder now

**Every story in the bank ships inside the app.** There is no download, no
cache and no connection: `NarrationConfig.downloadEnabled` is `false`, so
`lib/core/audio/narration_source.dart` can only read from `assets/`.

Measured on 2026-12-13, at 71 files and 67 stories:

- this folder: 132,544,237 bytes, 126.4 MiB, 71 clips
- the masters in `narration/`: about 250 MB

## These copies are deliberately re-encoded

The files here are **not** byte-identical to the masters. They are a delivery
encode of the same performance: AAC mono at 64k, made with
`ffmpeg -c:a aac -b:a 64k -ac 1`. Measured on one clip, s67:

- `assets/stories/audio/s67.m4a`: 1,525,756 bytes, 66,694 bps, 183.013 s
- `narration/s67.m4a`: 2,989,071 bytes, 130,669 bps, 183.000 s

Same reading, same duration within a tenth of a second, about half the size.
`scripts/bundle_all_inside.py` refuses to place a copy whose duration moved
more than 50 ms from its master, because a duration that moves means something
re-rendered the clip rather than re-encoded it. `test/offline_bank_test.dart`
asserts the same two things for every shipped file: smaller than its master,
same length.

**The masters in `narration/` are never re-encoded.** They are the library.
Everything here is derived from them and can be rebuilt from them.

## Why 64k and not 128k

At 128k the bundled set would be about 250 MB instead of 126.4 MiB, and the
whole point of shipping inside the app is that the download stays small. 64k
mono AAC at this speech, one voice, no music, is the encode where the size
halves and the reading still sounds like the same person. That is a measured
trade, taken on 2026-12-13, not a default: the numbers above are the two sides
of it.

What it buys, against Google Play's limits as Play Console Help states them
today (all limits are on the compressed download Play generates per device, not
on the `.aab` we upload): the base module limit is 500MB, and an app above
200MB shows a non-blocking "large app" dialog to users on mobile data. The
arm64 APK is 172.5 MB, so it is inside both, and inside the older 200MB figure
that `developer.android.com` still quotes. At 128k it would not have been.
Source: https://support.google.com/googleplay/android-developer/answer/9859372

## The two copies, and which one is the defect

A bundled story has a copy here **and** a master in `narration/`. That is
correct, not a duplicate to clean up: the master is the library, this is the
delivery format. A file here with no master is the defect.

## History of this file, because it was wrong for part of 2026-12-13

Until 66d6f6c this README was right: only the eight shortest stories were
bundled, the rest were fetched once on first open, and the copies here were
byte-identical to the masters because nothing was re-encoded.

2457fcc changed all of that in one commit, at the owner's direction that
nothing should be fetched: every story ships inside the app, the copies are
re-encoded at 64k, and the download path was switched off. This README was not
updated with it, so for several hours it described the opposite of the tree.
QA caught it on 2026-12-13 and this rewrite is the fix. If you are reading this
and the tree disagrees with it again, the tree is right and this file is the
thing to fix.
