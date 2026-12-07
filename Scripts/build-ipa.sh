#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
if ! command -v xcodebuild >/dev/null || ! xcodebuild -version >/dev/null 2>&1; then
  printf '%s\n' 'Für den IPA-Build ist macOS mit ausgewähltem Xcode erforderlich.' >&2
  exit 1
fi

build_dir="$root/build"
derived_data="$build_dir/xcode"
mkdir -p "$build_dir"

xcodebuild -project "$root/AssistenzarztLernen.xcodeproj" \
  -scheme AssistenzarztLernen -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO build

app="$derived_data/Build/Products/Release-iphoneos/AssistenzarztLernen.app"
plist="$app/Info.plist"
test -f "$app/Content/curriculum.json"
test -f "$app/Content/cases.json"
test -f "$app/Content/drills.json"
test -f "$app/Content/pager.json"
test -f "$app/Content/reference.json"
test -f "$app/Content/lessons/ecg-basics.json"
test "$(/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$plist")" = "16.0"
xcrun lipo "$app/AssistenzarztLernen" -verify_arch arm64

staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
mkdir "$staging/Payload"
ditto "$app" "$staging/Payload/AssistenzarztLernen.app"
ditto -c -k --norsrc --keepParent "$staging/Payload" "$staging/AssistenzarztLernen.ipa"
mv "$staging/AssistenzarztLernen.ipa" "$build_dir/"
printf '\n%s\n' "$build_dir/AssistenzarztLernen.ipa"
