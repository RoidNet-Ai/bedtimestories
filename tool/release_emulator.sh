#!/usr/bin/env bash
# Release-build proof on the CI emulator: install the R8 APK, launcher icon,
# onboarding (hero art, no English notice) -> disclaimer -> first paywall
# (regular products only, Latin-digit preview prices) -> close -> discount
# offer -> close -> home with banner above the bottom bar -> app-open on
# return from background -> library (rewarded entry + labelled native) ->
# rewarded ad -> free story with audio -> finish -> interstitial -> locked
# story -> parental gate -> paywall -> close -> discount -> close -> home ->
# settings (clean, no declarative copy). Fails on any FATAL in logcat.
#
# No store keys in this build on purpose: paid must stay locked
# (fail-closed). PAYWALL_PREVIEW sample prices prove the Latin-digit
# conversion on screen; they never ship in store/Telegram builds. Ads on
# the emulator are Google test ads served to the real units.
set -uo pipefail
pkg=com.roidnet.bedtimestories
out=build/release-emulator-shots
mkdir -p "$out"
shot() { local f="$out/$1.png"; for i in 1 2; do adb exec-out screencap -p > "$f" 2>/dev/null; [ -s "$f" ] && break; sleep 2; done; [ -s "$f" ] || { echo "::error::screencap wrote nothing for $1 after two attempts; this lane's evidence would be missing that frame"; exit 1; }; echo "captured $1"; }
dump_ui() {
  adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1 || true
  adb pull /sdcard/ui.xml /tmp/ui.xml >/dev/null 2>&1 || true
}
find_node() {
  local pattern="$1"
  dump_ui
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
assert_absent() {
  local pattern="$1" label="$2"
  dump_ui
  if grep -aq "$pattern" /tmp/ui.xml; then
    echo "::error::$label present on screen: $pattern"; fail=1
  else
    echo "absent as required: $label"
  fi
}
assert_no_arabic_indic() {
  dump_ui
  python3 - <<'PY' || fail=1
import re, sys
text = open('/tmp/ui.xml', encoding='utf-8', errors='replace').read()
bad = re.findall(r'[\u0660-\u0669\u06f0-\u06f9]', text)
if bad:
    print('::error::Arabic-Indic digits on screen:', ''.join(bad[:20]))
    sys.exit(1)
print('no Arabic-Indic digits on screen')
PY
}
# Close a full-screen test ad: X sits top-right (rewarded/interstitial) or
# 'Continue to app' top-right (app-open). Never tap the ad body/CTA.
close_fullscreen_ad() {
  local label="$1"
  sleep 6
  shot "$label"
  tap_text 'Continue to app' 900 180 3
  if [ -n "$(find_node 'Test Ad|إعلان تجريبي')" ]; then
    adb shell input tap 1040 200 || true; sleep 4
  fi
  if [ -n "$(find_node 'Test Ad|إعلان تجريبي')" ]; then
    adb shell input tap 60 200 || true; sleep 4
  fi
  ensure_app_foreground
}
# If an ad tap ever opened Chrome, come straight back to the app.
ensure_app_foreground() {
  local resumed
  resumed=$(adb shell dumpsys activity activities 2>/dev/null | grep -m1 -E 'ResumedActivity|mResumedActivity' || true)
  echo "resumed: $resumed"
  case "$resumed" in
    *"$pkg"*) ;;
    *) adb shell input keyevent 4 || true; sleep 2
       adb shell am start -W -n "$pkg/.MainActivity" || true; sleep 4 ;;
  esac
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

# Launcher icon: open the app drawer and find the app by its Arabic name.
adb shell input keyevent 3 || true; sleep 3
adb shell input swipe 540 1900 540 700 400 || true; sleep 3
icon_found=""
for i in 1 2 3 4 5 6 7 8; do
  if [ -n "$(find_node 'Bedtime Sto|حكايات قبل النوم')" ]; then icon_found=1; break; fi
  adb shell input swipe 540 1900 540 800 400 || true; sleep 2
done
shot 00-launcher-icon
if [ -z "$icon_found" ]; then echo "::error::app not found in launcher drawer"; fail=1; fi

echo "cold launch"
adb shell am start -W -n "$pkg/.MainActivity" || true
wait_node 'لنبدأ' 240 || fail=1
shot 01-onboarding
assert_absent 'no English version' 'English notice'
assert_absent 'لا توجد نسخة إنجليزية' 'Arabic no-English notice'
assert_no_arabic_indic
tap_text 'لنبدأ' 540 2100 5
wait_node 'فهمت' 90 || fail=1
shot 02-disclaimer
tap_text 'فهمت' 540 1900 6

# First paywall: regular products only, Latin digits.
if wait_node 'ليس الآن' 60; then
  wait_node '2,135.99' 30 || fail=1
  shot 03-paywall-first
  assert_absent 'مخفّض' 'discount product on first paywall'
  assert_no_arabic_indic
  tap_text 'ليس الآن' 540 2100 5
else
  echo "::error::paywall did not appear once after onboarding"; fail=1
fi
# Closing it shows the discount offer immediately.
if wait_node 'عرض خاص' 60; then
  wait_node '1,525.99' 30 || fail=1
  shot 04-paywall-discount
  assert_no_arabic_indic
  tap_text 'ليس الآن' 540 2100 5
else
  echo "::error::discount offer did not appear after closing paywall"; fail=1
fi
wait_node 'كم دقيقة|دقائق' 90 || fail=1
sleep 10
shot 05-home-banner
assert_no_arabic_indic

# App-open on return from background.
adb shell input keyevent 3 || true; sleep 6
adb shell am start -W -n "$pkg/.MainActivity" || true
sleep 8
shot 06-app-open
if [ -n "$(find_node 'Test Ad|إعلان تجريبي')" ]; then
  echo "app-open test ad on screen"
  close_fullscreen_ad 06b-app-open-close
else
  echo "::warning::app-open ad not detected in UI dump; see 06-app-open.png"
fi
wait_node 'كم دقيقة|دقائق' 60 || fail=1

# Library: rewarded entry visible, native ad labelled in the grid.
tap_text '^الحكايات$' 540 2300 6
shot 07-library-rewarded-entry
wait_node 'شاهد إعلانًا وافتح حكاية مقفلة' 30 || fail=1
assert_no_arabic_indic
for i in 1 2 3 4; do
  [ -n "$(find_node '^إعلان$')" ] && break
  adb shell input swipe 540 1700 540 1050 400 || true; sleep 4
done
shot 08-library-native
if [ -z "$(find_node '^إعلان$')" ]; then
  echo "::warning::native ad label not detected; see 08-library-native.png"
fi
# Back to the top for the rewarded entry.
for i in 1 2 3 4; do adb shell input swipe 540 800 540 1900 400 || true; sleep 1; done
tap_text 'شاهد إعلانًا وافتح حكاية مقفلة' 540 700 12
shot 09-rewarded
if [ -n "$(find_node 'Test Ad|إعلان تجريبي|Reward')" ]; then
  echo "rewarded test ad on screen"
else
  echo "::warning::rewarded ad not detected in UI dump; see 09-rewarded.png"
fi
sleep 20
close_fullscreen_ad 09b-rewarded-close
wait_node 'كل الحكايات|كم دقيقة' 60 || true

# A free story opens and its audio plays (s02 is free).
tap_text '^الليلة$' 900 2300 5
tap_text '^5 دقائق$' 800 700 6
wait_node 'التالي' 60 || fail=1
shot 10-free-reader
tap_text 'تشغيل الحكاية' 985 2045 5
shot 11-free-audio-playing
tap_text 'إيقاف الحكاية مؤقتًا' 985 2045 2
# Finish the story: Next until the end screen.
for i in $(seq 1 16); do
  [ -n "$(find_node 'النهاية')" ] && break
  tap_text '^التالي$' 540 2200 2
done
wait_node 'النهاية' 30 || fail=1
shot 12-story-end
# Leaving a finished story is the interstitial break.
tap_text 'حكاية أخرى' 540 2100 10
shot 13-interstitial
if [ -n "$(find_node 'Test Ad|إعلان تجريبي')" ]; then
  echo "interstitial test ad on screen"
  close_fullscreen_ad 13b-interstitial-close
else
  echo "::warning::interstitial not detected in UI dump; see 13-interstitial.png"
fi
wait_node 'كم دقيقة|دقائق' 60 || fail=1

# A locked paid story on the home shelf (s44) shows the locked screen,
# never its pages.
tap_text '^الليلة$' 900 2300 5
wait_node 'النبتة التي انتظرت' 60 || fail=1
tap_text 'النبتة التي انتظرت' 540 1200 6
if wait_node 'في النسخة الكاملة' 60; then
  shot 14-locked-story
else
  echo "::error::locked story did not show the locked screen"; fail=1; shot 14-locked-story
fi
# Paywall from the locked story: parental gate first, then the same
# first-paywall -> discount -> home sequence, no loop.
tap_text '^كل الحكايات$' 540 2000 4
wait_node 'للآباء فقط' 30 || fail=1
dump_ui
answer=$(python3 - <<'PY'
import re
text = open('/tmp/ui.xml', encoding='utf-8', errors='replace').read()
m = re.search(r'(\d+) × (\d+)', text)
print(int(m.group(1)) * int(m.group(2)) if m else '')
PY
)
echo "gate answer computed: ${answer:+yes}"
adb shell input tap 540 1220 || true; sleep 2
adb shell input text "$answer" || true; sleep 2
shot 14b-parental-gate
tap_text 'متابعة' 540 1200 6
if wait_node 'افتح كل الحكايات' 60; then
  shot 15-paywall-from-locked
  tap_text 'إغلاق' 100 130 5
else
  echo "::error::paywall from locked story did not open"; fail=1
fi
if wait_node 'عرض خاص' 60; then
  shot 16-discount-from-locked
  tap_text 'إغلاق' 100 130 5
else
  echo "::error::discount after locked-story paywall did not appear"; fail=1
fi
wait_node 'كم دقيقة|دقائق' 60 || fail=1
shot 17-home-after-discount

tap_text '^الإعدادات$' 180 2300 5
shot 18-settings
assert_absent 'no English version' 'English notice in settings'
assert_absent 'بلا حساب' 'declarative no-account copy'
assert_absent 'قرأت حكاية' 'read-count copy'
assert_no_arabic_indic
adb logcat -d > "$out/logcat.txt" 2>/dev/null || true
if grep -a "FATAL EXCEPTION" "$out/logcat.txt" | grep -a "$pkg" ; then
  echo "::error::FATAL EXCEPTION for $pkg"; fail=1
else
  echo "no FATAL EXCEPTION for $pkg"
fi
ls -la "$out"
exit $fail
