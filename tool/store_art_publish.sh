#!/usr/bin/env bash
# Compose the store art from the downloaded device captures and put it in the
# paths the two stores read. Run from the repo root, with the artifacts
# unpacked under build/store-captures/<tag>/.
set -euo pipefail

CAPTURES=build/store-captures python3 tool/store_art.py iphone-6.7 iphone-6.1 ipad-13 play

# Arabic only for now: the English shell is not shipped yet, so an en-US frame
# would be an Arabic screen under an English listing. Add "en" here the day the
# localisation PR lands.
for loc in ar; do
  apple=$( [ "$loc" = en ] && echo en-US || echo ar-SA )
  mkdir -p "fastlane/screenshots/$apple/designed" \
           "fastlane/screenshots/$apple/designed-1179x2556" \
           "fastlane/screenshots/$apple/ipad13"
  cp store/art-out/iphone-6.7/$loc/*.png "fastlane/screenshots/$apple/designed/"
  cp store/art-out/iphone-6.1/$loc/*.png "fastlane/screenshots/$apple/designed-1179x2556/"
  cp store/art-out/ipad-13/$loc/*.png "fastlane/screenshots/$apple/ipad13/"
done

# Play: eight frames per locale plus the feature graphic, Arabic only for now.
for loc in ar; do
  play=$( [ "$loc" = en ] && echo en-US || echo ar )
  mkdir -p "fastlane/metadata/android/$play/images/phoneScreenshots/designed"
  for i in 01 02 03 04 05 06 07 08; do
    cp "store/art-out/play/$loc/$i.png" \
       "fastlane/metadata/android/$play/images/phoneScreenshots/designed/$i.png"
  done
done

# The feature graphic reads the same real capture and writes its own manifest.
python3 store/make_feature_graphic.py build/store-captures/iphone-6.7/03-home.png

echo "art in place"
