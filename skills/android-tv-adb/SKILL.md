---
name: android-tv-adb
description: Clean up, speed up and set up an Android TV, Google TV, Yandex TV (YaOS), Xiaomi Mi TV, set-top box or weak Android phone over network ADB — connect and pair, back up first, diagnose RAM/CPU/autostart with numbers, disable bloat in reversible batches, replace the stock launcher, stop apps from autostarting, get YouTube working (SmartTube, proxy-only or always-on VPN), remap remote buttons, then close ADB. Use for any task on a TV or Android device reached with adb, even when the user just says the TV is slow or YouTube does not load. Triggers: Android TV, Google TV, smart TV, set-top box, debloat, adb connect, slow TV, launcher, SmartTube, remote button, телик, телевизор, ТВ, приставка, тормозит, почисти, яндекс тв.
---

# Android TV over ADB

Field-tested workflow for tuning TVs and boxes of family and friends over Wi‑Fi. The owner is usually standing at the TV with the remote: answer short, ask one question at a time, never leave the device in a broken state.

## Hard rules

- **Back up before any change.** `scripts/snapshot.sh <dir>` (packages, settings, getprop, memory, boot receivers).
- **`pm disable-user --user 0`, never `pm uninstall`.** Rollback must be one command (`pm enable`). Uninstall only after an explicit "yes" from the owner — it loses app data.
- **Change in batches**, each batch a text file with a comment per package (`scripts/batch.sh apply|undo`). After each batch: screenshot, Home works, then the next one.
- **Ask before touching apps people use.** Show the diagnosis with numbers, get the list of what is needed, then act.
- **Never on a low-RAM TV:** `cmd package compile`, `bg-dexopt-job`, `am kill-all`, task-killer apps, scheduled reboots. They cause black screens, kill the VPN, and Android may delay a crashed service restart by hours.
- **Never launch factory/test packages** (`*.factory*`, `*.fac.menu`, `*burn*`, `*license.at`, MediaTek/CVTE factory menus).
- **Secrets stay on the device:** VPN subscription links, pairing codes, account names, notification text and contacts on screenshots are not printed, saved to files or sent anywhere. Delete screenshots that show them.
- **Close ADB at the end** (see `references/connect.md`). Many TVs ship with `ro.adb.secure=0`: an open port is an unauthenticated shell for the whole LAN.

## Workflow

1. **Connect.** `adb connect <ip>:5555` (TV) or `adb pair` (phone, Android 11+). Then `export ANDROID_SERIAL=<serial>` in every Bash call — not a `S="adb -s X shell"` variable, zsh does not split it. Details, discovery and sandbox/WSL traps: `references/connect.md`.
2. **Identify.** `getprop ro.product.model ro.product.cpu.abilist ro.build.version.sdk`, `cat /proc/meminfo | head -3`, current Home: `cmd package resolve-activity -a android.intent.action.MAIN -c android.intent.category.HOME`. Keep `svc power stayon true` while working.
3. **Back up.** `scripts/snapshot.sh backup/before` — check that files are non-empty.
4. **Diagnose with numbers** (`references/debloat.md`): top PSS in `dumpsys meminfo`, CPU in `top -n 1`, what starts on boot, duplicates (2 launchers, 3 keyboards, 3 stores), vendor telemetry, storage hogs. Measure again one minute after a reboot — that is where autostart junk shows.
5. **Propose → owner picks → apply in batches.** Stock launcher is disabled last, only after the new one survived a reboot.
6. **Reboot check.** `sync; sleep 20` before `reboot` (otherwise disable state can be lost), then: `pm list packages -d` matches, Home is right, `logcat -b crash -d` is empty, take PSS/CPU again and compare with the backup.
7. **Write down** what was done, how it was verified, what is left and the rollback command — in the project's notes for this device.
8. **Finish:** `svc power stayon false`, close ADB, remove temp files. Report: done → verified by → left.

## Verification habits

- Look at a screenshot after every UI action (`references/connect.md` → screenshots). On TVs `input tap` only moves focus — follow with `KEYCODE_DPAD_CENTER`.
- "Video plays" = `dumpsys media_session | grep -m1 state=` shows `state=3` **and** a frame on a screenshot, not just "app opened".
- Network on device works = `adb forward` + `curl` through it (see `references/streaming.md`), not `ping` (DPI blocks pass ping).
- A remote button works = a physical press leaves a line in logcat; `input keyevent` does not prove it.

## References

| File | When |
|---|---|
| `references/connect.md` | Enabling debugging, finding the device, pairing, sandbox/WSL traps, screenshots, input, waits, closing ADB |
| `references/debloat.md` | Diagnosis, never-touch and verified safe lists (Yandex TV, Xiaomi, Google TV), autostart and background limits, launcher swap, settings tweaks, weak phones |
| `references/streaming.md` | YouTube via SmartTube, DPI blocks, proxy-only vs always-on VPN, apps that detect VPN, 403 / "source error", live TV playlists |
| `references/apps-and-keys.md` | Installing APKs (ABI, signatures), remapping remote buttons with an accessibility service, keyboards, widgets, debugging your own app on a TV |
| `scripts/snapshot.sh` | Full read-only backup of device state into a folder |
| `scripts/batch.sh` | Apply or undo a commented package batch file, with verification |
