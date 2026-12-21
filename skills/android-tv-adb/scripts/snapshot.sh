#!/usr/bin/env bash
# Read-only snapshot of an Android device's state, for rollback and before/after comparison.
# Usage: ANDROID_SERIAL=<serial> snapshot.sh <out-dir>
set -uo pipefail

out=${1:?usage: ANDROID_SERIAL=<serial> snapshot.sh <out-dir>}
mkdir -p "$out"

grab() { # grab <file> <shell command>
  adb shell "$2" 2>&1 | tr -d '\r' > "$out/$1"
}

grab packages-all.txt      'pm list packages -f'
grab packages-disabled.txt 'pm list packages -d'
grab packages-system.txt   'pm list packages -s'
grab packages-user.txt     'pm list packages -3'
grab getprop.txt           'getprop'
grab settings-global.txt   'settings list global'
grab settings-secure.txt   'settings list secure'
grab settings-system.txt   'settings list system'
grab home.txt              'cmd package resolve-activity -a android.intent.action.MAIN -c android.intent.category.HOME'
grab boot-receivers.txt    'cmd package query-receivers --brief -a android.intent.action.BOOT_COMPLETED'
grab meminfo.txt           'dumpsys meminfo'
grab proc-meminfo.txt      'cat /proc/meminfo'
grab cpuinfo.txt           'dumpsys cpuinfo'
grab top.txt               'top -b -n 1 2>/dev/null || top -n 1'
grab df.txt                'df -h'

# An empty or error-only package list means the snapshot is useless (wrong serial, offline, zsh word splitting).
if ! grep -q '^package:' "$out/packages-all.txt"; then
  echo "FAIL: no packages captured — check 'adb devices' and ANDROID_SERIAL" >&2
  exit 1
fi
echo "snapshot: $out ($(grep -c '^package:' "$out/packages-all.txt") packages, $(grep -c '^package:' "$out/packages-disabled.txt") disabled)"
