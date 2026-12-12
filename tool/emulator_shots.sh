#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.bedtimestories
out=build/emulator-shots
mkdir -p "$out"

shot() { adb exec-out screencap -p > "$out/$1.png" || true; echo "captured $1"; }
tap() { adb shell input tap "$1" "$2" || true; sleep "${3:-2}"; }

# Tap the first on-screen node whose text or description matches, so the walk
# survives small layout changes. Falls back to coordinates when semantics are
# not exposed.
tap_text() {
  local pattern="$1" fallback_x="$2" fallback_y="$3" wait="${4:-3}"
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
  local coords
  coords=$(python3 - "$pattern" <<'PY'
import re, sys, xml.etree.ElementTree as ET
try:
    root = ET.parse('/tmp/ui.xml').getroot()
except Exception:
    sys.exit(0)
pat = re.compile(sys.argv[1])
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if text.strip() and pat.search(text) and m:
        print((int(m.group(1)) + int(m.group(3))) // 2,
              (int(m.group(2)) + int(m.group(4))) // 2)
        break
PY
)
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
sleep 14
shot 01-first-screen

# Intro, then the main screens. Coordinates are for a 1080x2400 emulator.
tap_text 'لنبدأ|Start' 540 2150 4
shot 02-second-step
tap_text 'أوافق|I understand|فهمت|Accept' 540 1800 4
shot 03-after-intro

tap 900 2300 3; shot 04-home

# The hero card is tonight's story: open it and turn a page.
tap 540 760 5
shot 05-reader
tap 900 1200 3
shot 06-reader-page2
adb shell input keyevent 4 || true
sleep 3

# Library: the first locked cover opens the purchase sheet.
tap 540 2300 3; shot 07-library
tap_text 'مقفل|locked' 800 700 5
shot 08-purchase
adb shell input keyevent 4 || true
sleep 3

tap 180 2300 3; shot 09-settings

ls -la "$out"
