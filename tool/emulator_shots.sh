#!/usr/bin/env bash
# Runs on the CI runner inside an Android emulator: installs the debug build,
# walks the app, and captures real screenshots from the device.
set -uo pipefail

pkg=com.roidnet.bedtimestories
out=build/emulator-shots
mkdir -p "$out"

shot() {
  adb exec-out screencap -p > "$out/$1.png" || true
  echo "captured $1"
}

tap() {
  adb shell input tap "$1" "$2" || true
  sleep "${3:-2}"
}

echo "waiting for device"
adb wait-for-device
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true
adb shell wm size || true

echo "installing"
adb install -r build/app/outputs/flutter-apk/app-debug.apk

echo "launching"
adb shell am start -W -n "$pkg/.MainActivity" || true
sleep 12
shot 01-first-screen

# Walk the intro: the big button at the bottom of each step.
tap 540 2250 3
shot 02-second-step
tap 540 2250 3
shot 03-third-step
tap 540 2250 4
shot 04-after-intro

# Bottom navigation: tonight, library, settings (RTL: tonight is on the right).
tap 900 2260 3
shot 05-home
tap 540 2260 3
shot 06-library
tap 180 2260 3
shot 07-settings

# Back to the library, open the first story.
tap 540 2260 3
tap 300 800 4
shot 08-story
tap 540 2250 3
shot 09-story-next-page

ls -la "$out"
