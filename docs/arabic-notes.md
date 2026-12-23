# Arabic notes - Bedtime stories

Read this before adding or changing an Arabic string in this app.

## This app is Arabic-only, so "pairs" is the wrong unit

`lib/core/l10n/strings.dart` holds one locale table, `ar`, and `t()` reads
`_table['ar']` and nothing else. There is no English UI to compare against, which
is why an English/Arabic extractor produced almost nothing here and why the app
was listed as unread. The honest measure is strings read, not pairs: 139 of 139
keys.

The story content is different. `assets/stories/stories.json` holds 70 stories,
and each one carries its Arabic and its English in the same object - titleAr /
titleEn, pages / pagesEn, promptsAr / promptsEn, moralAr / moralEn. That pairs by
construction, the way a positional dump cannot.

## What an audit found (20 December 2026)

Strings changed: 1, and it is in a place nobody looks at.

The prefilled WhatsApp message in `lib/core/config/app_config.dart` was
ungrammatical: "أنا قادم من تطبيق (X) وأرغب في الاستفسار عن خدمات تطوير التطبيقات
مخصصة" - the adjective مخصصة stranded at the end of the sentence with nothing to
agree with, and "أنا قادم من تطبيق" a word-for-word calque of "I am coming from
the app". It is the first thing a reader sees when they tap support. Now:
"أتواصل معكم من تطبيق (X) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة".

The same sentence, identical to the letter, is in yds and in collage.arabic - and
probably in every app in the fleet, because it is boilerplate copied per app
rather than a shared table. Fixed in the apps this audit touched; the rest is a
fleet sweep for whoever owns the chrome.

Nothing else was changed. The UI table is MSA throughout and the parent-and-child
address is consistent (تحدّثا عنها معًا, اقرأها مرة أخرى); the count strings use
the app's own `tn()` forms rather than a singular/plural pair, and
`arCountForm` handles 101 correctly, which is the case most Arabic plurals get
wrong.

## The story content: what was read and what was not

Read in full, in both languages: one story end to end (s01, eight pages, three
prompts, the moral), and all 70 title pairs and all 70 moral pairs.

Checked structurally across all 70: page counts match between languages (70 of
70), prompt counts match (70 of 70), no empty Arabic field, no Latin word left
inside an Arabic page, and the Arabic/English character ratio sits in a tight
0.68-0.84 band - which is what parallel Arabic-English prose looks like. An
outlier in that band would have meant a dropped or an added paragraph; there was
none.

NOT read: the body text of the other 69 stories. That is roughly 115,000 Arabic
characters, and the structural pass cannot catch a wrong word inside a
well-formed paragraph. Two things point the other way - the sample read is clean
prose, not translation, and the morals and titles all match - but this is a
sample, and it is stated as one.

One observation, not a defect: the Arabic moral sometimes carries a clause the
English does not (s01: "والنوم يأتي حين نسأل بهدوء" after "بعض الأسئلة أحلى من
جوابها"). The Arabic is the fuller text here; the English is the summary.

## The three cross-string checks

One word for two things: none found. One thing with two names: none found -
حكاية is the story everywhere, النسخة الكاملة is the paid version, مقفلة is
locked, and the paywall does not invent a second word for either. Register: MSA
throughout, including the parental gate, the disclaimer and the paywall legal
line.

## How much was looked at

UI: 139 of 139 keys, complete. Content: 70 of 70 titles, 70 of 70 morals, 1 of
70 stories read end to end, plus the structural pass over all 70.

Gates, run here: Flutter 3.50.3, `flutter analyze` no issues, `flutter test` 133
passed, 2 skipped. No l10n generation in this repo (the table is hand-written).

## Traps for the next reader

- Parse the string table as Dart, not line by line. An entry written across two
  lines read singly invents a missing key, and adding it back breaks the build
  with a duplicate.
- The goldens in this fleet reproduce exactly on Flutter 3.50.3 (download the
  linux stable tarball, unpack, put bin on PATH, set PUB_CACHE), so a golden that
  moves moved because of an edit and not because of the machine.

## Third read, 21 December 2026 (a third reader, no strings changed)

UI: all 140 keys of the single `ar` table were read again, as Arabic (there is no
English UI to pair with - see the top of this file). No defect found. The support
message fix recorded above is in: `app_config.dart` reads أتواصل معكم من تطبيق
($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات المخصصة.

Content: all 70 title pairs and all 70 moral pairs were read again against their
English, and two stories were read end to end in both languages - s49 (Tap Tap at
the Window) and s67 (The Clock That Got Tired). Both match their English page for
page: the bird's reflection, the grandmother's diagnosis, the red cloth; the
clock's key, the father's "it runs out, it does not stop". No meaning error found
in either.

Strings changed: 0. This pass found nothing it was entitled to change.

One observation, not a change, and it corrects a claim made above: the register is
NOT uniformly MSA. s67 narrates in a colloquial-leaning voice - كانت تعبانة,
الشيء التعبان, كان تعبانًا فقط - where the other 69 stories are MSA (كانت متعبة,
الشيء المتعب). It is consistent inside that story and it is the voice of a child
telling what she did to a clock, so this pass left it alone: changing it would be
style, not a defect. A reader who wants one register for the whole library should
decide that for all 70 at once, not story by story.

## How much was looked at (third read)

UI: 140 of 140 keys, complete. Content: 70 of 70 titles, 70 of 70 morals, 2 of 70
stories read end to end in this pass (s49, s67) on top of the one the earlier pass
read (s01). That leaves 67 of 70 story bodies still unread - roughly 110,000
Arabic characters - and the structural pass recorded above is all that stands
behind them. Stated as a gap, not as coverage.

Gates: no string and no content changed, so nothing needed re-running; the tree
commits exactly as the earlier pass left it apart from this file.

## A class half-fixed looks done

Read the strings as a class, not one at a time. Three classes have bitten this
audit four separate times: a count with its noun dropped ("{n}" where the English
says "{n} questions"), one label for two different actions, and one thing named
two ways in the same app. When you fix one member of a class, find every other
member in the same file before you close the app - the next reader will not
re-open it, and a half-fixed class reads exactly like a finished one. In this
fleet the count strings are the ones most often left half-fixed: check every
string whose English contains a number.

## Third read, continued: six more stories

Read end to end in both languages in this pass: s02 (The Elephant Who Loved
Rain), s24 (Samir's Umbrella), s43 (The Wet Book), s55 (Rain on the Roof), s63
(The Goat That Cried in the Night), s70 (A Door the Size of Lamis), s17 (The
Sheep Who Could Not Sleep), s33 (A Warm Loaf), s47 (The Nest That Held the
Water), s58 (The Water Share), s64 (A Small Finger in My Hand) and s68 (The Cat
That Waits for the Sun). With s49 and s67 from the earlier pass and s01 from the
first, that is 15 of 70 stories read page by page against their English.

Strings changed: 2, both in one story and both the same wrong word.

s55 is a story about the sounds rain makes on different things. The English has
"the tin, the leaves, the clay, and the big water jar", and the Arabic said
الحديد، والورق، والطين - ورق is paper, not leaves. A page later the mother says
"the leaves are soft" and it read والورق صوته خفيف, paper again, while two pages
earlier the same story says أوراق الشجر correctly. Now أوراق الشجر in both places,
and the adjective agrees with it (صوتها خفيف).

Nothing else changed. The eleven other stories track their English page for page,
including the small things that are easy to drop: the hole worn in Samir's
umbrella, the librarian's "that is not a fault, but the silence would have been",
the goat's leg jammed between two posts.

## How much was looked at (updated)

UI: 140 of 140 keys. Content: 70 of 70 titles, 70 of 70 morals, 15 of 70 story
bodies read end to end in both languages. 55 of 70 bodies - roughly 85,000 Arabic
characters - are still unread, and the structural pass recorded above is all that
stands behind them. That is the gap, stated as a number.

Gates: `flutter test` in two batches at three workers - 48 and 85 tests, all
passing, 2 skipped. analyze was not re-run in this pass; the change is inside a
JSON asset and the test suite covers it.

## Batch one of the remaining bodies (s03-s13), ten read

Read end to end in both languages: s03, s04, s05, s06, s07, s08, s09, s11, s12,
s13. Three defects, all wrong words rather than grammar.

- s04, the letter in Grandmother's box. The English letter says "tell her I
  arrived safely" - the one thing the letter exists to say - and the Arabic said
  only سلّم على أمي, greet my mother. The arrival was missing. Now وأخبرها أني
  وصلت سالمًا.
- s09, first page: "let her legs dangle in the air" read وترجّل ساقيها. ترجّل is
  to dismount from a horse; the verb is not transitive and does not mean dangle.
  Now وتترك ساقيها تتدلّى.
- s13, the old man's book: "he described the cover to her" read وصف له الغلاف -
  the pronoun points the wrong way, so the Arabic has the girl describing the
  cover to the man who came to ask. Now وصف لها الغلاف.

So the rate in this batch is 3 in 10, higher than the 1 in 15 the first stories
suggested, and all three are the same shape: a small word carrying the point of
the scene.

Running total: 25 of 70 bodies read; 45 remain, about 70,000 characters.

Gates: `flutter test` in two batches at three workers - 48 and 85, all passing,
2 skipped.

## Batch two of the remaining bodies (s14-s26), ten read

Read end to end in both languages: s14, s15, s16, s18, s20, s21, s22, s23, s25,
s26.

Strings changed: 0. No Arabic defect found in these ten.

Two defects in the ENGLISH, reported and not changed here, because in both the
Arabic says exactly what the English says and the English is what is wrong:

- s23 (Two Small Hands), page 10: the paragraph about the neighbour's cat and the
  empty plate is a near-verbatim repeat of the same paragraph on page 7, in both
  languages. Page 10 already carries the butterfly, so the repeat adds nothing and
  a reader hears the same sentence twice in three pages.
- s25 (The Forgotten Bag), page 7: Karim speaks ("But the money was a lot") and
  then is named again in the next line, but he has never been introduced - no
  earlier page mentions him, in either language. A character appears out of
  nowhere in the middle of a scene about honesty.

Both belong to whoever owns the story text; changing them is a content edit, not
a translation fix.

## The shape of the defects so far, labelled

Batch one, three defects: one dropped clause that carried the point of the scene
(s04, the arrival), one verb whose sense is wrong (s09, ترجّل for dangling), one
subject and object swapped so the scene says the opposite (s13, the cover
described to the man who asked about it).

Batch two: none.

Running total: 35 of 70 bodies read; 35 remain, about 55,000 characters. The rate
went 1 in 15, then 3 in 10, then 0 in 10 - so the corpus is uneven rather than
uniformly weak, and the three defects so far are three different shapes rather
than one bad habit.

Gates: `flutter test` in two batches at three workers, 48 and 85, all passing, 2
skipped.

## The English defects, fixed in both languages

The README says these stories were written for this app and adapt nothing, so the
English is ours to edit. Three defects, each fixed in both languages so the Arabic
stays a translation of the same scene rather than of a different one:

- s23 page 10: the neighbour's-cat paragraph repeated from page 7 was cut. The
  butterfly paragraph, which is that page's own event, stays.
- s25 page 7: Karim now arrives before he speaks - فلحقه كريم، زميله في الصف - in
  both languages. Before this, a character talked in the middle of a scene about
  honesty without ever having been introduced.
- s27 page 5: the mother's "No. But let us wait, and do nothing" was answering a
  question nobody asked. The question is there now, in both languages: shall I dig
  it up to see?

## Batch three, in progress

Read fully in this pass: s27, s28, s30, s31. s32 started. No Arabic defect so far
in these; the only defect is the s27 dangling answer above, which was in the
English.

## Tally, one number rather than two

Defects found in 39 bodies read so far: 6. Three Arabic (a dropped clause, a
verb whose sense is wrong, a subject and object swapped), three English (a
repeated paragraph, an unintroduced character, an answer with no question).

Gates after the English edits: `flutter test` in two batches at three workers, 48
and 85, all passing, 2 skipped.

## Batch three, continued, and one structural defect worth naming

Read fully: s32, s34. s35, s37, s38, s39 next.

s32 (The Tortoise and Her House) is out of order, and it is out of order in both
languages, so it is a defect in the story rather than in the translation. Page 5
has them reaching the stream in the afternoon; page 9 has the night walk and the
light of the new field; page 10 repeats page 5 almost word for word (stream,
Bateeta last, "You made it"); page 11 repeats the guiding paragraph and arrives at
the new field a second time; page 12 is the ending. A reader meets the same arrival
twice and the same stream twice.

FIXED in the next pass, with the whole story in view. Page 10 (the repeated
stream) is cut; the old page 11 is split - its walking-and-naming-the-marks half
now comes before the darkness page, and its arrival half after it - so the order is
intro, the decision to move, the stone, the tired rabbit, the stream, the dog, the
food, the stone left as a mark, Bateeta naming what she sees, the darkness and the
hand on her back, the arrival, the ending. Twelve pages before and after; the
story lost one repeated page and gained a split one. Both languages changed the
same way.

Tally so far: 7 defects in 41 bodies read. Four in the English (a repeated
paragraph, an unintroduced character, an answer with no question, and this
out-of-order story), three in the Arabic (a dropped clause, a wrong-sense verb, a
swapped subject and object).

## Batch four (s35-s46), ten read

Read end to end in both languages: s35, s37, s38, s39, s40, s41, s42, s44, s45,
s46.

One defect, in the English: s41 (The Street's Tree), the broken branch. The Arabic
says she brought a خيط - a string - to tie the branch to a stick, which is what the
scene needs; the English said "a piece of cloth". A cloth cannot tie a branch.
English now says string; the Arabic was already right, so it was not touched.

Nothing else changed. These ten read well: the radio carried from the city on a
shoulder, the cat counting lit windows, the oven that "lies while it is young",
the grandmother's card with no numbers on it.

Tally: 8 defects in 51 bodies read. Five in the English (a repeated paragraph, an
unintroduced character, an answer with no question, an out-of-order story, a cloth
where a string was needed), three in the Arabic.

Gates: `flutter test` in two batches at three workers, 48 and 85, all passing, 2
skipped.

## Batch five, and the end of the bank (s48-s69 plus five read to close gaps)

Read end to end in both languages: s48, s51, s52, s53, s54, s56, s57, s59, s60,
s61, s62, s65, s66, s69. Five more were read to close gaps left by the earlier
batches, which had counted them inside ranges without naming them: s10, s19, s29,
s36, s50.

That is 70 of 70 story bodies read in both languages, end to end. Nothing in the
bank is now unread except the per-page prompts, which were read only for the
sample story (s01); the titles and the morals were read as pairs for all 70.

Three defects in these nineteen, all in the English.

s50 (The Lemon Tree), page 1. The Arabic opens in the first person - "every visit
to my grandmother's house ... she sets the tea in front of us" - and then names
Adam in the third person from page 2 on, which is how an oral teller works. The
English flattened the opening to the third person and left the plural pronoun
stranded: "his grandmother's house ... in front of them", with no "them" anywhere
in the story. English put back to the first person it was translated from.

s69 (My Mother's Handwriting) has two dropped clauses, both in the English, and
both at the point where the page turns:
- page 1, the Arabic says the mother's hand is the one she writes the market list
  with on a small sheet, everything on it in order. The English stopped at "like
  my mother's", so the reader never sees the hand at work before the notebook is
  found.
- page 8, the Arabic ends the teacher's moment with "and she did not ask me how I
  wrote it". The English ended at "went on to someone else". That clause is the
  story's quiet point: the mark was not the thing, and neither was the asking.

## The tally, and where the defects actually are

Eleven defects in 70 bodies: eight in the English, three in the Arabic.

By shape:
- English, repetition: 2 (a repeated paragraph in s23; s32's arrival told twice)
- English, omission: 3 (s25 introduces Karim without introducing him; s27 answers
  a question nobody asked; s69's two dropped clauses, counted as one defect here
  and as two pages above)
- English, structure: 1 (s32 told out of order)
- English, wrong thing in the scene: 1 (s41's cloth where the Arabic's string ties
  a branch)
- English, person: 1 (s50's stranded "them")
- Arabic, dropped clause: 1 (s04 loses the arrival clause)
- Arabic, wrong-sense verb: 1 (s09's ترجّل for dangling)
- Arabic, swapped subject and object: 1 (s13)

The finding worth carrying out of this repo: the English source is the weaker
text, and the Arabic has been faithful to it. Eight of eleven defects are in the
language this bank was written in, and in the last three batches the Arabic had
no defect at all.

Is there one authoring pattern? Partly. Four of the eight English defects are
omissions or duplications - a paragraph repeated, an arrival told twice, a
question never asked, a clause dropped at a page turn - and those are what
writing page by page and never reading the story back as one piece produces. That
group is predictable and sweepable: read each story's English straight through
and look for a beat that arrives twice or a beat that is never set up.

The other four have no common cause and are not sweepable: a character who
appears without an introduction, a concrete noun that cannot do what the sentence
needs it to do, a pronoun with no referent, and a story told out of order. Those
are four separate accidents, and finding the rest of them is a reading job, not a
search.

## The parent prompts, and a class the earlier pass left half-fixed (23 December 2026)

The 220 prompts (three or four per story, rendered on the reader page under
`promptsTitle`) had never been read: the earlier passes read s01's prompts and
none of the other 69 stories'. All 220 were read in both languages in this pass.

Nine meaning defects and twelve polish items. The meaning ones, worst first:

- s55 prompt 2 and pages 6 and 9, the leaves. The December pass fixed أوراق الشجر
  on pages 3 and 5 and stopped there: page 6 still counted «اثنان على الورق»,
  page 9 still said «والورق يلمع تحت المطر», and the prompt still asked about the
  rain's sound «على الورق» - paper, in a story whose whole subject is the
  different sounds rain makes on different things. Same wrong word, same story,
  three places the earlier fix did not reach. This is the "class half-fixed looks
  done" rule biting in the app that states the rule.
- s64 prompt 2, «لماذا قامت ريما قبل أمّي في الليل؟» against "why did Rima get up
  before her mother". أمّي is the asker's mother; the sentence needs أمّها. A
  parent reading the prompt aloud says "my mother" about a character.
- s19 page 12, «كبرت الدراجة على كريم» against "the bicycle grew too small for
  Karim". The Arabic has the bicycle outgrowing him, which is the opposite
  relation; now «صارت الدراجة صغيرة على كريم».
- s03 page 1, «ريشة تفقأ أنفها» against "a feather that pricked her nose". فقأ is
  for gouging an eye out, not for a feather in a nose; now «وخزت أنفها».
- s46 prompt 3, «ماذا يقول القمر لنا في الليل؟» against "what does the moon do
  for us at night" - says instead of does.
- s08 prompt 1, «ثم جرّبه وصار يحبه» against "then turned out fine"; the Arabic
  asks a different question from the one the English asks.
- s06 prompt 2 dropped "is not quite a button" and replaced it with "nobody knows
  what it is", which loses the only specific thing in the question.

Polish, changed but not counted as defects: a Persian keheh in s32 prompt 1
(«تترک» for «تترك»), a shadda on the wrong letter in s22 prompt 2 («ثلاثّة»),
s66 prompt 1 calling the kite «الطائرة» when the story's own text says طائرة
ورقية, s37 prompt 3 calquing "switch the window off" as «تطفئا النافذة», and six
prompts that had dropped one word the English carries (the elephant in s02, "old"
in s13, "boy" for hero in s35, room for house in s14, chalk in s20, "fair" in
s19's rule, "quiet inside" in s31).

Left alone as voice, not defects: s65 prompt 1 says «ستّي سُهى» and s45 prompt 2
says «تيتا» where the library elsewhere says جدّة. A colloquial word for
grandmother inside one story is a narrator's voice, the same call this file
already made for s67.

### How much was looked at in this pass

Prompts: 220 of 220, both languages. Titles and morals: not re-read here (all 70
pairs were read twice in December and nothing was found). Story bodies: s01-s07,
s10, s19, s29, s36 and s50 read end to end in both languages in this pass - 12 of
70, chosen because s10, s19, s29, s36 and s50 were the five the earlier pass read
only to close a gap in its own batch list. The other 58 bodies rest on the 21
December bilingual pass and were not re-derived; what was checked here is that
its eleven fixes are all present in the tree, and one of its classes was not.

Gates: `tools/l10n_content_gate.py` 280 of 280 content units in Arabic, 100%. The
JSON parses. Flutter is not installed in this environment, so `flutter test` was
not run; the change is inside one JSON asset.
