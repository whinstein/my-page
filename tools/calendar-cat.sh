#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
app="予定の猫.app"
mkdir -p "$app/Contents/MacOS"
cp tools/calendar-cat.plist "$app/Contents/Info.plist"
TMPDIR="$PWD" clang -fobjc-arc -framework AppKit -framework EventKit \
    tools/calendar-cat.m -o "$app/Contents/MacOS/calendar-cat"
codesign --sign - --force "$app"
exec open "$app"
