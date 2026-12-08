#!/usr/bin/env bash
# Opens the app in each variant (language, text size, dark mode) and screenshots it, records one video,
# keeps the app's log, then runs any Maestro flows in flows/. Everything lands in out/ (encrypted later).
set -u
MRC=0
mkdir -p out
EXE=$(plutil -extract CFBundleExecutable raw "$APP/Info.plist")

REC=
if [ "${FLOWS_ONLY:-false}" != true ]; then   # $! must be recordVideo itself so kill -INT finalizes the video
  xcrun simctl io "$UDID" recordVideo --codec=h264 --force out/run.mp4 > /dev/null 2>&1 &
  REC=$!
fi
xcrun simctl spawn "$UDID" log stream --style compact --predicate "process == \"$EXE\" OR ((process == \"runningboardd\" OR process == \"SpringBoard\" OR process == \"ReportCrash\") AND eventMessage CONTAINS[c] \"khargny\")" > out/app.log 2>&1 &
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

if [ "${FLOWS_ONLY:-false}" != true ]; then
# first: one launch with the app's own stdout/stderr (a JS or native fatal prints here)
xcrun simctl launch --console-pty "$UDID" "$BUNDLE_ID" > out/console.txt 2>&1 &
CON=$!
sleep 20; kill "$CON" 2> /dev/null

variant en-light   en en_US large light
variant ar-light   ar ar_EG large light
variant ar-dark    ar ar_EG large dark
variant en-maxtext en en_US accessibility-extra-extra-extra-large light
fi

[ "$WRITES" = true ] && cp flows-write/*.yaml flows/   # real-write flows, only against the test database
if [ -n "${ONLY:-}" ]; then   # keep only the flows whose number prefix is listed
  for f in flows/*.yaml; do n=$(basename "$f"); keep=; for p in $ONLY; do case "$n" in "$p"-*) keep=1;; esac; done; [ -n "$keep" ] || rm "$f"; done
fi
if ls flows/*.yaml > /dev/null 2>&1; then
  curl -fsSL https://get.maestro.mobile.dev | bash > /dev/null
  export PATH="$PATH:$HOME/.maestro/bin" MAESTRO_DRIVER_STARTUP_TIMEOUT=900000   # the runner needs about 4 min to start the iOS driver
  xcrun simctl ui "$UDID" content_size large
  xcrun simctl ui "$UDID" appearance light
  PHONE=$(printf %s "$TEST_PHONE" | tr -dc 0-9 | sed -E 's/^(20)?0?//')   # the app adds +20 itself
  TOTAL=$(ls flows/*.yaml | wc -l | tr -d ' ')
  maestro --device "$UDID" test flows -e PHONE="$PHONE" -e EMAIL="$TEST_EMAIL" -e PASSWORD="$TEST_PASSWORD" -e CUSTOMER_EMAIL="${TEST_CUSTOMER_EMAIL:-}" -e CUSTOMER_PASSWORD="${TEST_CUSTOMER_PASSWORD:-}" --test-output-dir out/maestro > out/maestro.txt 2>&1 &
  MPID=$!
  # Live progress in this public log: flow names, pass/fail and each step (typed text and env values masked by flow_steps.py).
  SEEN=0
  report_new() {
    local n
    n=$(grep -cE '^\[(Passed|Failed)\]' out/maestro.txt 2> /dev/null || true)
    [ "${n:-0}" -gt "$SEEN" ] || return 0
    grep -E '^\[(Passed|Failed)\]' out/maestro.txt | sed -n "$((SEEN + 1)),${n}p" | sed -E 's/^\[(Passed|Failed)\] ([A-Za-z0-9._-]+) ?(\([^)]*\))?.*/\1 \2 \3/' |
      while read -r RESULT NAME TOOK; do
        echo "::group::$RESULT $NAME $TOOK"
        CJ=
        for _ in 1 2 3 4 5 6; do   # the step file can land a few seconds after the result line
          CJ=$(ls out/maestro/*/"$NAME"/commands.json 2> /dev/null | head -1)
          [ -n "$CJ" ] && break
          sleep 5
        done
        if [ -n "$CJ" ]; then python3 scripts/flow_steps.py "$CJ" || echo "  (could not read the steps)"; else echo "  (no step file)"; fi
        echo "::endgroup::"
      done
    SEEN=$n
    echo "progress: $SEEN/$TOTAL flows ($((SEEN * 100 / TOTAL))%), failed so far: $(grep -cE '^\[Failed\]' out/maestro.txt || true)"
  }
  # Watchdog: Maestro streams every command to ~/.maestro/tests/*/maestro.log (out/maestro.txt only gets a line per
  # finished flow, and a 10-min flow is normal). No growth there for 8 min = hung: kill it so encrypt + upload still run.
  # Not device-simulator.log: it keeps growing while the driver is dead. $3 = a hard deadline in seconds (0 = none).
  HUNG=0
  watch_maestro() {
    local pid=$1 report=$2 limit=$3 last=-1 still=0 start=$SECONDS size
    while kill -0 "$pid" 2> /dev/null; do
      sleep 20
      [ "$report" = 1 ] && report_new
      size=$( { cat out/maestro*.txt; find ~/.maestro/tests -name maestro.log -exec cat {} +; } 2> /dev/null | wc -c | tr -d ' ')
      if [ "$size" = "$last" ]; then still=$((still + 1)); else still=0; last=$size; fi
      if [ "$still" -ge 24 ] || { [ "$limit" -gt 0 ] && [ $((SECONDS - start)) -ge "$limit" ]; }; then
        [ "$still" -ge 24 ] && echo "HUNG: no Maestro output for 8 min" || echo "HUNG: past the $((limit / 60))-min deadline"
        echo "last finished: $(grep -hE '^\[(Passed|Failed)\]' out/maestro*.txt 2> /dev/null | tail -1)"
        tail -5 "$(ls -t ~/.maestro/tests/*/maestro.log 2> /dev/null | head -1)" 2> /dev/null | cut -c1-200
        pkill -P "$pid" 2> /dev/null; kill "$pid" 2> /dev/null; pkill -f 'maestro.*test' 2> /dev/null
        HUNG=1; break
      fi
    done
  }
  watch_maestro "$MPID" 1 0
  report_new   # flows that finished after the last poll
  wait "$MPID"; MRC=$?
  [ "$HUNG" = 1 ] && MRC=1
  # A dead iOS driver fails every later flow at launchApp (run 47856987606): retry the failed ones once in a fresh session.
  RETRY=$(grep -E '^\[Failed\]' out/maestro.txt | sed -E 's/^\[Failed\] ([A-Za-z0-9._-]+).*/flows\/\1.yaml/' | while read -r f; do [ -f "$f" ] && echo "$f"; done)
  if [ "$MRC" -ne 0 ] && [ -n "$RETRY" ]; then
    echo "retrying $(echo "$RETRY" | wc -l | tr -d ' ') failed flows in a fresh driver session"
    # shellcheck disable=SC2086
    maestro --device "$UDID" test $RETRY -e PHONE="$PHONE" -e EMAIL="$TEST_EMAIL" -e PASSWORD="$TEST_PASSWORD" -e CUSTOMER_EMAIL="${TEST_CUSTOMER_EMAIL:-}" -e CUSTOMER_PASSWORD="${TEST_CUSTOMER_PASSWORD:-}" --test-output-dir out/maestro-retry > out/maestro-retry.txt 2>&1 &
    RPID=$!; HUNG=0
    watch_maestro "$RPID" 0 1200   # the retry also gets a 20-min deadline
    wait "$RPID"; MRC=$?; [ "$HUNG" = 1 ] && MRC=1
    grep -E '^\[(Passed|Failed)\]' out/maestro-retry.txt | sed -E 's/^\[(Passed|Failed)\] ([A-Za-z0-9._-]+) ?(\([^)]*\))?.*/retry: \1 \2 \3/'
    for CJ in $(grep -E '^\[Failed\]' out/maestro-retry.txt | sed -E 's/^\[Failed\] ([A-Za-z0-9._-]+).*/\1/' | while read -r n; do ls out/maestro-retry/*/"$n"/commands.json 2> /dev/null | head -1; done); do
      echo "::group::retry failed $(basename "$(dirname "$CJ")")"; python3 scripts/flow_steps.py "$CJ" || true; echo "::endgroup::"
    done
  fi
  [ "$MRC" -eq 0 ] && echo "maestro flows passed" || echo "maestro flows failed (details in the encrypted results)"
  [ -n "${GITHUB_STEP_SUMMARY:-}" ] && python3 scripts/flow_steps.py --summary out/maestro >> "$GITHUB_STEP_SUMMARY" || true
fi

[ -n "$REC" ] && kill -INT "$REC" 2> /dev/null; kill "$LOG" 2> /dev/null; wait 2> /dev/null
mkdir -p out/crash; cp ~/Library/Logs/DiagnosticReports/*5argny* ~/Library/Logs/DiagnosticReports/*.ips out/crash/ 2> /dev/null; ls out/crash | wc -l | xargs echo "crash reports:"
ls out | wc -l | xargs echo "files saved:"
exit "$MRC"   # a failed flow fails the job (encrypt + upload still run: if: always())
