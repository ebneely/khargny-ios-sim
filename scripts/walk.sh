#!/usr/bin/env bash
# Opens the app in each variant (language, text size, dark mode) and screenshots it, records one video,
# keeps the app's log, then runs any Maestro flows in flows/. Everything lands in out/ (encrypted later).
set -u
mkdir -p out
EXE=$(plutil -extract CFBundleExecutable raw "$APP/Info.plist")

xcrun simctl io "$UDID" recordVideo --codec=h264 --force out/run.mp4 > /dev/null 2>&1 &
REC=$!
xcrun simctl spawn "$UDID" log stream --style compact --predicate "process == \"$EXE\"" > out/app.log 2>&1 &
LOG=$!

shot() { xcrun simctl io "$UDID" screenshot "out/$1.png" > /dev/null 2>&1 || echo "screenshot $1 failed"; }

variant() { # name lang locale content_size appearance
  xcrun simctl terminate "$UDID" "$BUNDLE_ID" > /dev/null 2>&1
  xcrun simctl ui "$UDID" content_size "$4"
  xcrun simctl ui "$UDID" appearance "$5"
  xcrun simctl launch "$UDID" "$BUNDLE_ID" -AppleLanguages "($2)" -AppleLocale "$3" > /dev/null
  sleep 5;  shot "$1-05s"
  sleep 10; shot "$1-15s"
  sleep 15; shot "$1-30s"
  echo "variant $1 done"
}

variant en-light   en en_US large light
variant ar-light   ar ar_EG large light
variant ar-dark    ar ar_EG large dark
variant en-maxtext en en_US accessibility-extra-extra-extra-large light

if ls flows/*.yaml > /dev/null 2>&1; then
  curl -fsSL https://get.maestro.mobile.dev | bash > /dev/null
  export PATH="$PATH:$HOME/.maestro/bin"
  xcrun simctl ui "$UDID" content_size large
  xcrun simctl ui "$UDID" appearance light
  maestro --device "$UDID" test flows --test-output-dir out/maestro > out/maestro.txt 2>&1 \
    && echo "maestro flows passed" || echo "maestro flows failed (details in the encrypted results)"
fi

kill -INT "$REC" 2> /dev/null; kill "$LOG" 2> /dev/null; wait 2> /dev/null
ls out | wc -l | xargs echo "files saved:"
