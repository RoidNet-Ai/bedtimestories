#!/usr/bin/env bash
# Release-build proof on the CI emulator: install the R8 APK, cold launch,
# onboarding -> disclaimer -> paywall once -> close -> home, open a free
# story and play its audio, open a locked paid story (locked screen, no
# pages), settings. Fails on any FATAL in logcat. No store keys in this
# build on purpose: paid must stay locked (fail-closed).
set -uo pipefail
pkg=com.roidnet.bedtimestories
out=build/release-emulator-shots
mkdir -p "$out"
shot() { adb exec-out screencap -p > "$out/$1.png" || true; echo "captured $1"; }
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
for node in root.iter('node'):
    text = (node.get('text') or '') + ' ' + (node.get('content-desc') or '')
    m = re.match(r'\[(\d+),(\d+)\]\[(\d+),(\d+)\]', node.get('bounds') or '')
    if not (text.strip() and pat.search(text) and m):
        continue
    x = (int(m.group(1)) + int(m.group(3))) // 2
    y = (int(m.group(2)) + int(m.group(4))) // 2
    if 0 <= x <= 1080 and 0 <= y <= 2400:
        print(x, y)
        break
PY
}
wait_node() {
  local pattern="$1" limit="${2:-150}" t=0
  while [ "$t" -lt "$limit" ]; do
    if [ -n "$(find_node "$pattern")" ]; then echo "'$pattern' on screen after ${t}s"; return 0; fi
    sleep 3; t=$((t + 3))
  done
  echo "::error::'$pattern' never appeared"; return 1
}
tap_text() {
  local pattern="$1" fx="$2" fy="$3" wait="${4:-3}" coords
  coords=$(find_node "$pattern")
  if [ -n "$coords" ]; then echo "tap '$pattern' at $coords"; adb shell input tap $coords || true;
  else echo "no node for '$pattern', tapping $fx,$fy"; adb shell input tap "$fx" "$fy" || true; fi
  sleep "$wait"
}
fail=0
adb wait-for-device
for s in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$s" 0 || true
done
adb shell am force-stop com.google.android.apps.nexuslauncher || true
adb logcat -c || true
echo "installing release APK"
adb install -r build/app/outputs/flutter-apk/app-release.apk || exit 1
echo "cold launch"
adb shell am start -W -n "$pkg/.MainActivity" || true
wait_node 'لنبدأ' 240 || fail=1
shot 01-onboarding
tap_text 'لنبدأ' 540 1900 5
wait_node 'فهمت' 90 || fail=1
shot 02-disclaimer
tap_text 'فهمت' 540 1700 6
# Paywall once, after onboarding. Close it with ليس الآن.
if wait_node 'ليس الآن|كل الحكايات' 60; then
  shot 03-paywall-once
  tap_text 'ليس الآن' 540 2100 5
else
  echo "::error::paywall did not appear once after onboarding"; fail=1
fi
wait_node 'كم دقيقة|دقائق' 90 || fail=1
shot 04-home
# Library: free count visible, locks on paid covers.
tap_text '^الحكايات$' 540 2300 5
shot 05-library
# A free story opens and its audio plays (s02 is free).
tap_text 'الفيل الذي يحب المطر' 270 900 6
wait_node 'التالي' 60 || fail=1
shot 06-free-reader
tap_text 'تشغيل الحكاية' 985 2045 5
shot 07-free-audio-playing
tap_text 'إيقاف الحكاية مؤقتًا' 985 2045 2
adb shell input keyevent 4 || true
sleep 4
# A locked paid story (s09) shows the locked screen, never its pages.
tap_text '^الحكايات$' 540 2300 5
for i in 1 2 3 4 5 6 7 8; do
  [ -n "$(find_node 'رحلة إلى جزيرة الغيوم')" ] && break
  adb shell input swipe 540 1900 540 700 400 || true; sleep 2
done
tap_text 'رحلة إلى جزيرة الغيوم' 540 1200 6
if wait_node 'مقفلة|جزء من النسخة الكاملة' 60; then
  shot 08-locked-story
else
  echo "::error::locked story did not show the locked screen"; fail=1; shot 08-locked-story
fi
adb shell input keyevent 4 || true
sleep 3
tap_text '^الإعدادات$' 180 2300 5
shot 09-settings
adb logcat -d > "$out/logcat.txt" 2>/dev/null || true
if grep -a "FATAL EXCEPTION" "$out/logcat.txt" | grep -a "$pkg" ; then
  echo "::error::FATAL EXCEPTION for $pkg"; fail=1
else
  echo "no FATAL EXCEPTION for $pkg"
fi
ls -la "$out"
exit $fail
