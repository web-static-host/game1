#!/usr/bin/env bash
set -euo pipefail

package=ru.vertikal.game.adtest
mkdir -p android-smoke
adb install -r test-apk/vertikal.apk
activity="$(adb shell cmd package resolve-activity --brief "$package" | tail -n 1 | tr -d '\r')"
case "$activity" in
  "$package"/*) ;;
  *) printf 'Could not resolve app activity: %s\n' "$activity"; exit 1 ;;
esac
adb shell run-as "$package" mkdir -p files
adb shell -T "run-as $package sh -c 'cat > files/rewarded_smoke.gd'" < ci/android/rewarded_smoke.gd
adb logcat -c
adb shell am start -W -n "$activity" --esa command_line_params '--script,user://rewarded_smoke.gd'

closed_after_reward=false
for attempt in $(seq 1 43); do
  adb logcat -d -v brief -s GavrikiRewardedAds godot AndroidRuntime > android-smoke/logcat.txt
  if grep -Fq 'RSYA_SMOKE finished showing=false rewards=1' android-smoke/logcat.txt; then
    echo 'РСЯ: деморолик показан, получена одна награда, ролик закрыт.' >> "$GITHUB_STEP_SUMMARY"
    exit 0
  fi
  if grep -Fq 'RSYA_SMOKE finished' android-smoke/logcat.txt \
    || grep -Fq 'RSYA_SMOKE no demo ad available' android-smoke/logcat.txt \
    || grep -Fq 'RSYA_SMOKE Godot plugin missing' android-smoke/logcat.txt; then
    break
  fi
  if ! $closed_after_reward && grep -Fq 'RSYA_SMOKE reward count 1' android-smoke/logcat.txt; then
    adb exec-out screencap -p > android-smoke/reward.png
    adb shell input keyevent KEYCODE_BACK
    closed_after_reward=true
  fi
  sleep 4
done

adb exec-out screencap -p > android-smoke/last.png
tail -n 60 android-smoke/logcat.txt
diagnosis=$(grep -E 'RSYA_SMOKE|GavrikiRewardedAds|SCRIPT ERROR|FATAL EXCEPTION|Parse Error' android-smoke/logcat.txt | tail -n 10 || true)
diagnosis=${diagnosis//%/%25}
diagnosis=${diagnosis//$'\n'/%0A}
printf '::error::Android smoke test incomplete. %s\n' "$diagnosis"
exit 1
