#!/usr/bin/env bash
# Runs scripts/batch.sh and scripts/snapshot.sh against a fake adb that keeps package state in a file.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
scripts=$here/skills/android-tv-adb/scripts
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

printf 'com.a\ncom.b\ncom.keep\n' > "$tmp/installed"; : > "$tmp/disabled"
cat > "$tmp/adb" <<FAKE
#!/usr/bin/env bash
[ "\$1" = shell ] && shift
case "\$*" in
  "pm list packages -d") sed 's/^/package:/' "$tmp/disabled" ;;
  "pm list packages"*)   sed 's/^/package:/' "$tmp/installed" ;;
  "pm disable-user --user 0 "*) echo "\$5" >> "$tmp/disabled" ;;
  "pm enable "*) grep -vxF "\$3" "$tmp/disabled" > "$tmp/d2" || true; mv "$tmp/d2" "$tmp/disabled" ;;
  *) echo "fake: \$*" ;;
esac
FAKE
chmod +x "$tmp/adb"; export PATH="$tmp:$PATH"

printf '# comment\ncom.a   # telemetry\n\ncom.b\ncom.missing\n' > "$tmp/batch.txt"

out=$("$scripts/batch.sh" apply "$tmp/batch.txt")
grep -q 'skip (not installed): com.missing' <<<"$out"
grep -q 'ok: apply 2 package(s)' <<<"$out"
[ "$(sort "$tmp/disabled" | tr '\n' ' ')" = "com.a com.b " ]

"$scripts/batch.sh" undo "$tmp/batch.txt" >/dev/null
[ ! -s "$tmp/disabled" ]

"$scripts/snapshot.sh" "$tmp/snap" | grep -q '3 packages, 0 disabled'
! "$scripts/batch.sh" bogus "$tmp/batch.txt" 2>/dev/null
echo "PASS"
