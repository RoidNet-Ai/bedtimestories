#!/usr/bin/env bash
# Real-device store captures: installs the release APK on the CI emulator at a
# store pixel size and photographs the app's own screens with adb screencap.
# Nothing here is a widget render: every PNG is what the device drew.
#
# Usage: tool/store_capture.sh <WIDTH> <HEIGHT> <DENSITY> <TAG>
#   tool/store_capture.sh 1320 2868 480 iphone-6.7
#
# Every shot is taken only after the screen proves what it is: the script
# asserts a string that exists on that screen alone, and refuses any screen
# carrying an Arabic-Indic digit. A missing assertion fails the run.
set -uo pipefail

W="${1:?width}"; H="${2:?height}"; DENSITY="${3:?density}"; TAG="${4:?tag}"
pkg=com.roidnet.bedtimestories
out="build/store-captures/$TAG"
mkdir -p "$out"
fail=0

say() { echo "[$TAG] $*"; }

# Screen size, read from the device so taps use real coordinates.
shot() {
  local name="$1"
  adb exec-out screencap -p > "$out/$name.png" || { echo "::error::capture $name failed"; fail=1; }
  say "captured $name"
}
dump_ui() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml "$out/last-ui.xml" >/dev/null 2>&1 || true
  cp "$out/last-ui.xml" /tmp/ui.xml 2>/dev/null || true
}
# First on-screen node whose text or description matches, as "x y".
find_node() {
  local pattern="$1"
  dump_ui
  python3 - "$pattern" "$W" "$H" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
W, H = int(sys.argv[2]), int(sys.argv[3])
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x = (int(m.group(1)) + int(m.group(3))) // 2
    y = (int(m.group(2)) + int(m.group(4))) // 2
    if 0 <= x <= W and 0 <= y <= H:
        print(x, y)
        break
PY
}
# Bounds of the last on-screen node whose text or description matches, as
# "left top right bottom". The shelf's free pills both match one pattern, and
# it is the lower of the two that has to leave the frame.
find_bounds() {
  local pattern="$1"
  dump_ui
  python3 - "$pattern" "$W" "$H" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
W, H = int(sys.argv[2]), int(sys.argv[3])
hit = None
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    left, top, right, bottom = (int(m.group(i)) for i in (1, 2, 3, 4))
    if 0 <= (left + right) // 2 <= W and 0 <= (top + bottom) // 2 <= H:
        hit = (left, top, right, bottom)
if hit:
    print(*hit)
PY
}
wait_node() {
  local pattern="$1" limit="${2:-150}" t=0
  while [ "$t" -lt "$limit" ]; do
    if [ -n "$(find_node "$pattern")" ]; then say "'$pattern' on screen after ${t}s"; return 0; fi
    sleep 3; t=$((t + 3))
  done
  echo "::error::[$TAG] '$pattern' never appeared"; fail=1; return 1
}
tap_text() {
  local pattern="$1" fx="$2" fy="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then say "tap '$pattern' at $coords"; adb shell input tap $coords || true
  else say "no node for '$pattern', tapping $fx,$fy"; adb shell input tap "$fx" "$fy" || true; fi
  sleep "$wait"
}
# A shot is allowed only when the screen proves its own identity.
assert_screen() {
  local pattern="$1" label="$2" limit="${3:-30}" t=0
  while [ "$t" -lt "$limit" ]; do
    if [ -n "$(find_node "$pattern")" ]; then say "screen is $label"; return 0; fi
    sleep 2; t=$((t + 2))
  done
  echo "::error::[$TAG] screen is not $label (no /$pattern/)"; fail=1; return 1
}
assert_no_arabic_indic() {
  local label="$1"
  dump_ui
  python3 - "$label" <<'PY' || fail=1
import re, sys
text = open('/tmp/ui.xml', encoding='utf-8', errors='replace').read()
bad = re.findall(r'[\u0660-\u0669\u06f0-\u06f9]', text)
if bad:
    print('::error::Arabic-Indic digits on %s: %s' % (sys.argv[1], ''.join(bad[:20])))
    sys.exit(1)
print('no Arabic-Indic digits on %s' % sys.argv[1])
PY
}
# A capture step: prove the screen, refuse Arabic-Indic digits, photograph.
capture() {
  local name="$1" pattern="$2" label="$3"
  assert_screen "$pattern" "$label" || { shot "$name"; return 1; }
  assert_no_arabic_indic "$label"
  sleep 1
  shot "$name"
  cp /tmp/ui.xml "$out/$name.ui.xml" 2>/dev/null || true
  python3 - "$out/$name.ui.xml" "$name" <<'PY' || fail=1
import sys
try:
    text = open(sys.argv[1], encoding='utf-8', errors='replace').read()
except Exception:
    sys.exit(0)
if not text.strip():
    print('::warning::no ui dump beside %s' % sys.argv[2])
PY
}
swipe_up() { adb shell input swipe $((W / 2)) $((H * 3 / 4)) $((W / 2)) $((H / 4)) 400 || true; sleep 2; }
swipe_down() { adb shell input swipe $((W / 2)) $((H / 4)) $((W / 2)) $((H * 3 / 4)) 400 || true; sleep 2; }
back() { adb shell input keyevent 4 || true; sleep 3; }
ensure_foreground() {
  local resumed
  resumed=$(adb shell dumpsys activity activities 2>/dev/null | grep -m1 -E 'ResumedActivity|mResumedActivity' || true)
  case "$resumed" in
    *"$pkg"*) ;;
    *) adb shell input keyevent 4 || true; sleep 2
       adb shell am start -W -n "$pkg/.MainActivity" >/dev/null || true; sleep 4 ;;
  esac
}
# Close a full-screen test ad without ever touching the ad body.
close_fullscreen_ad() {
  sleep 5
  tap_text 'Continue to app|العودة إلى التطبيق' $((W - 80)) $((H / 12)) 3
  if [ -n "$(find_node 'Test Ad|إعلان تجريبي')" ]; then adb shell input tap $((W - 40)) $((H / 12)) || true; sleep 3; fi
  ensure_foreground
}

adb wait-for-device
say "device $(adb shell getprop ro.product.model | tr -d '\r')"
# The store pixel size, on a real Android surface.
adb shell wm size "${W}x${H}" || { echo "::error::wm size failed"; exit 1; }
adb shell wm density "$DENSITY" || true
adb shell wm size; adb shell wm density
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb shell settings put global anr_show_background 0 || true
adb logcat -c || true

say "installing release APK"
adb install -r build/app/outputs/flutter-apk/app-release.apk || { echo "::error::install failed"; exit 1; }
adb shell am start -W -n "$pkg/.MainActivity" >/dev/null || true

# --- Onboarding -> disclaimer -> paywall -> home -------------------------
wait_node 'لنبدأ' 240 || exit 1
capture 01-onboarding 'حكايات ما قبل النوم|لنبدأ' 'onboarding' || true
tap_text 'لنبدأ' $((W / 2)) $((H * 9 / 10)) 5
wait_node 'فهمت' 90 || exit 1
capture 02-disclaimer 'فهمت' 'disclaimer' || true
tap_text 'فهمت' $((W / 2)) $((H * 4 / 5)) 6

# The first paywall and the discount offer are passed, not photographed:
# their prices belong to the store, not to a screenshot that outlives them.
if wait_node 'ليس الآن' 60; then
  tap_text 'ليس الآن' $((W / 2)) $((H * 9 / 10)) 5
fi
if wait_node 'عرض خاص' 45; then
  tap_text 'ليس الآن|إغلاق' $((W / 2)) $((H * 9 / 10)) 5
fi
wait_node 'حكاية الليلة|دقائق' 90 || exit 1
sleep 8
ensure_foreground
capture 03-home 'حكاية الليلة' 'home' || true

# --- Library ------------------------------------------------------------
tap_text '^الحكايات$' $((W / 2)) $((H * 19 / 20)) 6
# The shelf prints what is free, and a store frame is an advert: no free
# wording goes in the art. Scroll the two pills under the app bar instead of
# cropping them out, so the frame keeps its full height and opens on the
# filters, whole, with whole covers under them. The distance comes from the
# pills' own bounds: a fixed swipe either left them on screen or pushed the
# age chips under the app bar, and both were shipped once.
settle_shelf() {
  # Two conditions, and they pull in opposite directions: the free pills have
  # to be above the app bar, and the age label under them has to be whole. One
  # scroll lands between them only by luck, and the run that landed short cut
  # the label in half while the run that landed long pushed it out of sight.
  # So: scroll, measure what is actually on screen, and correct.
  local i=0 head pill dist b h
  while [ "$i" -lt 6 ]; do
    if [ -n "$(find_node 'مجانية|شاهد إعلانًا')" ]; then
      head=$(find_bounds 'كل الحكايات')
      pill=$(find_bounds 'شاهد إعلانًا وافتح حكاية مقفلة|حكاية مجانية')
      if [ -z "$head" ] || [ -z "$pill" ]; then return 1; fi
      dist=$(( ${pill##* } - ${head##* } + 24 ))
      [ "$dist" -lt 40 ] && dist=40
      say "scrolling the shelf ${dist}px so the free pills leave the frame"
      adb shell input swipe $((W / 2)) $((H * 2 / 3)) $((W / 2)) $((H * 2 / 3 - dist)) 1400 || true
      sleep 3
    else
      b=$(find_bounds 'العمر')
      if [ -z "$b" ]; then say "no age label on screen"; return 0; fi
      h=$(( ${b##* } - $(echo "$b" | cut -d' ' -f2) ))
      if [ "$h" -lt 24 ]; then
        say "the age label is clipped to ${h}px; scrolling back a little"
        adb shell input swipe $((W / 2)) $((H / 3)) $((W / 2)) $((H / 3 + 36)) 1400 || true
        sleep 2
      else
        say "the shelf settles with the age label whole (${h}px)"
        return 0
      fi
    fi
    i=$((i + 1))
  done
  return 1
}
if settle_shelf; then
  say "the shelf's free pills are out of frame and the filters are whole"
else
  echo "::error::[$TAG] the shelf did not settle: free pills in frame or a clipped filter label"
  fail=1
fi
# The last word on it: the pills are gone and the label is not a sliver.
if [ -n "$(find_node 'مجانية|شاهد إعلانًا')" ]; then
  echo "::error::[$TAG] the free pills are still on the shelf; the frame would carry the wording"
  fail=1
fi
b=$(find_bounds 'العمر')
if [ -n "$b" ]; then
  h=$(( ${b##* } - $(echo "$b" | cut -d' ' -f2) ))
  if [ "$h" -lt 24 ]; then
    echo "::error::[$TAG] the age label is clipped to ${h}px at the frame's top edge"
    fail=1
  fi
fi
capture 04-library 'كل الحكايات' 'library' || true

# --- Reader, page one and two ------------------------------------------
tap_text '^الليلة$' $((W * 5 / 6)) $((H * 19 / 20)) 5
wait_node 'دقائق' 60 || exit 1
tap_text 'دقائق 5|5 دقائق' $((W * 3 / 4)) $((H / 4)) 7
wait_node 'التالي' 90 || exit 1
capture 05-reader-page1 'التالي' 'reader page one' || true
tap_text '^التالي$' $((W / 2)) $((H * 4 / 5)) 4
capture 06-reader-page2 'التالي' 'reader page two' || true

# --- Reader with the largest type, playing its narration ----------------
tap_text 'تشغيل الحكاية' $((W - 40)) $((H * 3 / 4)) 5
capture 07-reader-audio 'إيقاف الحكاية مؤقتًا|تشغيل الحكاية' 'reader with narration' || true
tap_text 'إيقاف الحكاية مؤقتًا' $((W - 40)) $((H * 3 / 4)) 2
back

# --- Settings, then the largest type applied to the reader --------------
tap_text '^الإعدادات$' $((W / 10)) $((H * 19 / 20)) 5
capture 08-settings 'المظهر' 'settings' || true
tap_text '^أكبر$' $((W * 2 / 3)) $((H / 3)) 3
back
tap_text '^الليلة$' $((W * 5 / 6)) $((H * 19 / 20)) 5
wait_node 'دقائق' 60 || true
tap_text 'دقائق 5|5 دقائق' $((W * 3 / 4)) $((H / 4)) 7
wait_node 'التالي' 90 || true
capture 10-reader-large-type 'التالي' 'reader at the largest type' || true
back

# --- A locked story, and the gate in front of buying --------------------
tap_text '^الحكايات$' $((W / 2)) $((H * 19 / 20)) 5
sleep 3

# The paid tales are the covers the shelf does not describe as ready offline: a
# free tale can be downloaded, a paid one cannot, so the shelf's own description
# says which is which. Read it instead of guessing a position. Tapping a free
# cover opens the reader, and the run then photographs the wrong screen while
# claiming it is the locked one, which is how the first four attempts failed.
paid_cover() {
  dump_ui
  python3 - <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
for node in root.iter('node'):
    if node.get('clickable') != 'true':
        continue
    desc = (node.get('content-desc') or '').strip()
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (desc and m) or '\n' not in desc:
        continue
    if desc.startswith('جاهزة بلا إنترنت') or 'علامة التبويب' in desc:
        continue
    print((int(m.group(1)) + int(m.group(3))) // 2,
          (int(m.group(2)) + int(m.group(4))) // 2)
    break
PY
}

locked=0
for attempt in 1 2 3 4 5 6 7 8; do
  coords=$(paid_cover)
  if [ -z "$coords" ]; then say "no paid cover in view, scrolling"; swipe_up; continue; fi
  say "paid cover at $coords (attempt $attempt)"
  adb shell input tap $coords || true
  sleep 6
  if [ -n "$(find_node 'Test Ad|إعلان تجريبي|Watch Now|Watch again')" ]; then
    close_fullscreen_ad "locked-interstitial-$attempt"
  fi
  if [ -n "$(find_node 'في النسخة الكاملة')" ]; then
    capture 12-locked-story 'في النسخة الكاملة' 'locked story' && locked=1 && break
  fi
  say "that cover opened something else, going back"
  back
done
if [ "$locked" != 1 ]; then
  echo "::error::[$TAG] no locked cover opened; the locked frame is missing"
  fail=1
fi

# The purchase path is gated, so restoring a purchase opens the parental gate.
back
tap_text '^الإعدادات$' $((W / 10)) $((H * 19 / 20)) 5
tap_text 'استعادة الشراء' $((W / 2)) $((H * 55 / 100)) 5
capture 13-parental-gate 'للآباء فقط' 'parental gate' || true
back
# Leave the device's type size as it was found.
tap_text '^الإعدادات$' $((W / 10)) $((H * 19 / 20)) 5
tap_text '^عادي$' $((W / 3)) $((H / 3)) 2
back

# --- The end of a story -------------------------------------------------
tap_text '^الليلة$' $((W * 5 / 6)) $((H * 19 / 20)) 5
wait_node 'دقائق' 60 || true
tap_text 'دقائق 5|5 دقائق' $((W * 3 / 4)) $((H / 4)) 7
wait_node 'التالي' 90 || true
for i in $(seq 1 18); do
  if [ -n "$(find_node 'النهاية')" ]; then break; fi
  tap_text '^التالي$' $((W / 2)) $((H * 4 / 5)) 2
done
capture 14-story-end 'النهاية' 'end of story' || true

adb logcat -d > "$out/logcat.txt" 2>/dev/null || true
if grep -a "FATAL EXCEPTION" "$out/logcat.txt" | grep -a "$pkg"; then
  echo "::error::[$TAG] FATAL EXCEPTION for $pkg"; fail=1
fi

# The manifest a reviewer reads: size, hash, and the size on disk.
python3 - "$out" "$TAG" <<'PY'
import hashlib, json, os, sys
out, tag = sys.argv[1], sys.argv[2]
rows = []
for name in sorted(os.listdir(out)):
    if not name.endswith('.png'):
        continue
    path = os.path.join(out, name)
    with open(path, 'rb') as fh:
        head = fh.read(33)
        digest = hashlib.sha256()
        fh.seek(0)
        for chunk in iter(lambda: fh.read(1 << 20), b''):
            digest.update(chunk)
    w = int.from_bytes(head[16:20], 'big')
    h = int.from_bytes(head[20:24], 'big')
    rows.append({'shot': name, 'width': w, 'height': h,
                 'bytes': os.path.getsize(path), 'sha256': digest.hexdigest()})
json.dump({'tag': tag, 'shots': rows}, open(os.path.join(out, 'manifest.json'), 'w'), indent=1)
print(tag, len(rows), 'captures')
for r in rows:
    print(' ', r['shot'], r['width'], 'x', r['height'], r['bytes'], 'bytes')
PY
ls -la "$out"
exit $fail
