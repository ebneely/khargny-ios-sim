---
title: Simulator builds come from GitHub Actions on the private app repo and reach this check through a draft release
author: Youssef.hosny
date: 2026-12-08
branch: main
id: l-40b80512
scope: repo
status: active
src: agent
touches:
  - ".github/workflows/iphone-check.yml"
  - scripts/walk.sh
---

## Decided
Codemagic has no billing and Expo free iOS builds are used up, so the Simulator app is built on GitHub Actions in the private khargny-app repo (push to a sim-build/* branch; plain expo prebuild + xcodebuild, no Expo token, no signing, OTA turned off so the check runs that commit's JS). The .app is handed here through a draft release, and the flows run here because this public repo has free macOS minutes and already holds the test logins (no secrets copied to the app repo).
Build 48's 7 flow failures were all the flows lagging the app, not app bugs: an unread badge adds ", N unread" to tab labels, the own-trip booking block, a filter group that hides with no data, a sheet that scrolls to its error. Match tab labels with a regex, not exact text.
Every wait in the check has a ceiling: job 100 min, flow step 90 min, the retry 20 min, and a watchdog that kills Maestro when its streamed debug log stops growing for 8 min. A hung retry once burned 80+ minutes and proved nothing. Don't sit polling a run's status: read the live job log (it prints each finished flow) and cancel a hang.

## Tried and ruled out
- Copying the test logins into khargny-app to run the flows there: not needed, and it would spend private macOS minutes (10x multiplier on the free plan).
- macos-15 runners for the build: Xcode 26.3 there rejects expo-modules-jsi Swift; use macos-26.
- Watching out/maestro.txt for growth: in suite mode it gets one line per FINISHED flow, so a normal 10-min flow looks stalled.
- Watching device-simulator.log: it keeps growing while the driver is dead.

## Watch out
- macos-26 Apple-chip runners can sit unassigned and get cancelled ("not acquired by Runner"); a plain rerun picked one up.
- gh release create with a 54 MB asset from this PC stalled for 30 min; create the draft, then `gh release upload --clobber` under a timeout worked.
- A full flows_only run of 33 flows takes about 3 h; a dead iOS driver fails many flows in ~20-30 s each and the built-in retry recovers most of them.
- Customer flows "pass" in seconds when TEST_CUSTOMER_* secrets are missing: that is a skip, not a pass.

In the code:
- khargny-app .github/workflows/ios-sim-build.yml (branch sim-build/b48)
- .github/workflows/iphone-check.yml input `tag` (draft release with *.tar.gz), else APP_URL
- gh workflow run iphone-check.yml -R ebneely/khargny-ios-sim -f tag=sim-<name> -f flows_only=true
- centerElement: true on scrollUntilVisible times out when the element sits in the top half (scrolling down moves it away).
- After a sheet shows a validation error it scrolls to the end; rows above can sit under the header and a tap there misses.
- Toasts are short; a slow runner can miss them inside a 10 s wait.
- Elements in the screen dump can have on-screen bounds while covered by a header.

- results: out/maestro-retry/<date>/<flow>/screenshots + screen-hierarchy/*.json (bounds) + commands.json (status FAILED)
- input `only` ("08 20 24") runs a flow subset: gh workflow run iphone-check.yml -f tag=sim-b48 -f flows_only=true -f only="08 20"
- A silent iOS driver startup over 8 min would be killed (normal is about 4 min).
- Flows take 4-10 min each mostly from setup (clearState + onboarding + UI sign-in on every flow), the 3 s busy-wait pause subflow, and long waits that run to their timeout.

- scripts/walk.sh watch_maestro <pid> <report 0|1> <deadline s>; size = out/maestro*.txt + ~/.maestro/tests/*/maestro.log
- quick verdict: gh workflow run iphone-check.yml -f tag=sim-b48 -f flows_only=true -f only="24 20"
