#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.bedtimestories
out=build/emulator-shots
mkdir -p "$out"

shot() { local f="$out/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

# The first on-screen node whose text or description matches, printed as "x y".
find_node() {
  local pattern="$1"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  python3 - "$pattern" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
W, H = 1080, 2400
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x = (int(m.group(1)) + int(m.group(3))) // 2
    y = (int(m.group(2)) + int(m.group(4))) // 2
    # A dump lists nodes that are scrolled out of view too; tapping one lands
    # nowhere, so only take what is really on screen.
    if 0 <= x <= W and 0 <= y <= H:
        print(x, y)
        break
PY
}

# A cold debug build on a slow emulator can take a minute to become tappable,
# so wait for the node instead of tapping a screen that is still drawing.
wait_node() {
  local pattern="$1" limit="${2:-150}" t=0 coords
  while [ "$t" -lt "$limit" ]; do
    coords=$(find_node "$pattern")
    if [ -n "$coords" ]; then
      echo "'$pattern' is on screen after ${t}s"
      return 0
    fi
    sleep 3
    t=$((t + 3))
  done
  echo "'$pattern' never appeared"
  return 1
}

# The shelf is a grid and the story wanted here is not on the first screen, so
# swipe up until its title is on screen. Every swipe is a real gesture on the
# list, not a jump, because a lazy grid has to be scrolled to build its cells.
scroll_to() {
  local pattern="$1" tries="${2:-10}" i=0
  while [ "$i" -lt "$tries" ]; do
    if [ -n "$(find_node "$pattern")" ]; then
      echo "'$pattern' found after $i swipes"
      return 0
    fi
    adb shell input swipe 540 1900 540 700 400 || true
    sleep 2
    i=$((i + 1))
  done
  echo "'$pattern' not found after $tries swipes"
  return 1
}

tap_text() {
  local pattern="$1" fallback_x="$2" fallback_y="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then
    echo "tap '$pattern' at $coords"
    adb shell input tap $coords || true
  else
    echo "no node for '$pattern', tapping $fallback_x,$fallback_y"
    adb shell input tap "$fallback_x" "$fallback_y" || true
  fi
  sleep "$wait"
}

echo "waiting for device"
adb wait-for-device
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell wm size || true
# The stock launcher ANRs on a cold, slow emulator and covers the app with a
# dialog. Our app does not need it.
adb shell am force-stop com.google.android.apps.nexuslauncher || true
# Arabic, the way a parent here will run it. The framework restarts once.
adb root >/dev/null 2>&1 || true
sleep 2
adb shell setprop persist.sys.locale ar-SA || true
adb shell setprop persist.sys.language ar || true
adb shell setprop persist.sys.country SA || true
adb shell stop || true
sleep 2
adb shell start || true
adb wait-for-device
sleep 20
adb shell settings put global anr_show_background 0 || true

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

echo "launching"
adb shell monkey -p "$pkg" -c android.intent.category.LAUNCHER 1 || adb shell am start -W -n "$pkg/.MainActivity" || true

# Welcome, the one-time disclaimer, then home.
wait_node 'لنبدأ|Start' 240
shot 01-first-screen
tap_text 'لنبدأ|Start' 540 1900 5
wait_node 'فهمت|I understand|أوافق' 90
shot 02-second-step
tap_text 'فهمت|I understand|أوافق' 540 1700 6

# Tonight's story: the hero card opens the reader, then a page turn.
wait_node 'كم دقيقة|دقائق|tonight' 120
shot 03-home
tap 540 760 6
wait_node 'التالي|Next' 90
shot 04-reader
# The heart in the reader bar keeps this story, so the shelf filter below has
# something real to show.
tap_text 'أضف إلى المفضلة|Add to favorites' 100 150 3
shot 04b-reader-favorite
# Press play, so the label is the elapsed / total pair rather than the length,
# and prove the pair on a device. Then pause it again for the page turn.
tap_text 'تشغيل الحكاية|Play the story' 985 2045 4
shot 04c-reader-playing
tap_text 'إيقاف الحكاية مؤقتًا|Pause the story' 985 2045 2
tap_text 'التالي|Next' 900 2250 4
shot 05-reader-page2
adb shell input keyevent 4 || true
sleep 4

# Library, then a locked cover, which should open the purchase sheet.
tap_text '^الحكايات$|^Library$' 540 2300 5
wait_node 'مقفل|locked' 90
shot 06-library
# One heart in the bar: the shelf shows only the story kept in the reader.
tap_text 'المفضلة فقط|Favorites only' 100 150 4
shot 06b-library-favorites
tap_text 'كل الحكايات|All stories' 100 150 3
# Back to tonight, where the kept story should now offer a way to its shelf.
tap_text '^الليلة$|^Tonight$' 900 2300 5
shot 07-home-after-heart
# Nothing is locked in a debug build: with no store keys billing is
# unconfigured and storyLocked() is false for every story, so the purchase
# sheet cannot be opened from here by design. It is rendered instead by
# test/screenshot_test.dart (screenshots/ar/paywall.png).
echo "gating is off without store keys; the purchase sheet is rendered by the golden test"

tap_text '^الإعدادات$|^Settings$' 180 2300 5
shot 08-settings

# s40 is read in two clips: s40_1.m4a then s40_2.m4a, held by the player as one
# playlist. That the files are two and the reading is one is a claim about what
# a listener hears, and the only way to prove it is to let it play past the
# boundary and photograph the bar either side of it. The boundary is at 2:05.
tap_text '^الحكايات$|^Library$' 540 2300 5
scroll_to 'الصوت الصغير|Small Voice' 14
tap_text 'الصوت الصغير|Small Voice' 540 1200 6
wait_node 'تشغيل الحكاية|Play the story' 90
shot 09-s40-reader
# The pair under the scrubber is read from the app, not from the screenshot.
# Twenty-five-pixel Arabic-Indic digits are not evidence; the debug build prints
# the position and duration it is showing, and this log is the record.
adb logcat -c || true
tap_text 'تشغيل الحكاية|Play the story' 985 2045 4
sleep 105
shot 10-s40-before-boundary
sleep 40
shot 11-s40-after-boundary
tap_text 'إيقاف الحكاية مؤقتًا|Pause the story' 985 2045 2
shot 12-s40-paused-after

echo "the narration clock, as the app printed it"
adb logcat -d -s flutter:I > "$out/s40-narration.log" 2>/dev/null || true
grep -a NARRATION "$out/s40-narration.log" | tail -40 || true
# Two numbers settle the boundary: the position just before it and just after,
# and the total on both sides. Printed, so the check is arithmetic.
grep -a NARRATION "$out/s40-narration.log" \
  | sed -n 's/.*position=\([0-9]*\)s duration=\([0-9]*\)s.*/\1 \2/p' \
  | awk 'NR==1{min=$1;max=$1} {if($1<prev && started){print "POSITION WENT BACKWARDS: " prev " -> " $1; bad=1} prev=$1; started=1; if($1<min)min=$1; if($1>max)max=$1; tot[$2]=1} END{printf "positions %d..%d s, totals seen: ", min, max; for(t in tot) printf "%s ", t; print ""; exit bad?1:0}'

ls -la "$out"
