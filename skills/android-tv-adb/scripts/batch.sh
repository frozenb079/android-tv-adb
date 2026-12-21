#!/usr/bin/env bash
# Apply (pm disable-user) or undo (pm enable) package batch files, then verify the result on the device.
# Batch file: one package per line; '#' starts a comment. Packages that are not installed are skipped.
# Usage: ANDROID_SERIAL=<serial> batch.sh apply|undo <batch.txt>...
set -uo pipefail

usage() { echo "usage: ANDROID_SERIAL=<serial> batch.sh apply|undo <batch.txt>..." >&2; exit 2; }
[ $# -ge 2 ] || usage
mode=$1; shift
case $mode in apply|undo) ;; *) usage ;; esac

list() { adb shell pm list packages "$@" | tr -d '\r' | sed -n 's/^package://p'; }

pkgs=$(sed 's/#.*//' "$@" | awk 'NF { print $1 }')
installed=$(list)
[ -n "$installed" ] || { echo "FAIL: device returned no packages — check 'adb devices' and ANDROID_SERIAL" >&2; exit 1; }

targets=()
for p in $pkgs; do
  if grep -qxF "$p" <<<"$installed"; then targets+=("$p"); else echo "skip (not installed): $p"; fi
done

for p in "${targets[@]}"; do
  if [ "$mode" = apply ]; then adb shell pm disable-user --user 0 "$p"; else adb shell pm enable "$p"; fi
done
adb shell sync  # a reboot right after disable-user can lose the state; also wait ~20 s before rebooting

disabled=$(list -d)
fail=0
for p in "${targets[@]}"; do
  if grep -qxF "$p" <<<"$disabled"; then state=disabled; else state=enabled; fi
  if { [ "$mode" = apply ] && [ "$state" = enabled ]; } || { [ "$mode" = undo ] && [ "$state" = disabled ]; }; then
    echo "FAIL: $p is still $state"; fail=1
  fi
done
[ "$fail" = 0 ] && echo "ok: $mode ${#targets[@]} package(s)"
exit "$fail"
