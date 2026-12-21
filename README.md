# android-tv-adb — Claude Code skill

A [Claude Code](https://docs.claude.com/en/docs/claude-code) skill for cleaning up, speeding up and setting up **Android TV, Google TV, Yandex TV (YaOS), Xiaomi Mi TV, set-top boxes and weak Android phones** over Wi‑Fi ADB.

It is not a debloat script. It is the working method and the list of traps collected while tuning real TVs of family and friends: what to back up, what never to disable, how to verify each step, and how to roll back with one command.

## What it does

- Connects and pairs over the network; knows the Claude Code sandbox and Windows/WSL traps that make every port look open or closed.
- Takes a full read-only snapshot before any change (`scripts/snapshot.sh`).
- Diagnoses with numbers: PSS per process, idle CPU, what starts on boot, duplicates, vendor telemetry.
- Disables bloat in commented, reversible batches with on-device verification (`scripts/batch.sh apply|undo`).
- Stops autostart of apps the owner keeps (`appops RUN_ANY_IN_BACKGROUND`) — this took idle CPU from 28–100% to 6% on a Mi TV.
- Swaps the stock launcher safely (stock Home is disabled last, after a reboot check).
- Gets YouTube working: SmartTube, DPI symptoms, proxy-only mode for apps that detect VPN, system always-on VPN, `adb forward` + `curl` check.
- Remaps remote buttons with an accessibility service — and proves the key actually reaches it first.
- Closes ADB at the end and checks the port.

Tested on: Xiaomi Mi TV 4S (Android TV 9), Novex Yandex TV (YaOS, CVTE/MediaTek, Android 9), realme C11 (Android 11 Go).

## Install

As a plugin (recommended):

```
/plugin marketplace add frozenb079/android-tv-adb
/plugin install android-tv-adb@android-tv-adb
```

Or copy the skill folder by hand:

```bash
git clone https://github.com/frozenb079/android-tv-adb
cp -r android-tv-adb/skills/android-tv-adb ~/.claude/skills/
```

Needs `adb` (Android platform-tools) on the computer. If Claude Code runs sandboxed, let adb reach the LAN — in `.claude/settings.json`:

```json
{ "sandbox": { "excludedCommands": ["adb"] } }
```

## Use

Just describe the task — the skill triggers on it:

> The living-room TV at 192.168.1.50 is slow and YouTube doesn't load. Clean it up.

> Подключись к телику и почисти его, бабушка смотрит только каналы и YouTube.

Claude will connect, back up, show a diagnosis and ask what the owner uses before changing anything.

## Safety

- Only `pm disable-user`, never uninstall without an explicit "yes"; every batch can be undone.
- No root, no firmware changes, no factory menus.
- VPN links, pairing codes and on-screen personal data are never written to files.
- You are responsible for the devices you touch: work only on devices you own or have permission to change.

## Layout

```
skills/android-tv-adb/
  SKILL.md                 workflow and hard rules
  references/              connect, debloat, streaming, apps-and-keys
  scripts/snapshot.sh      read-only backup
  scripts/batch.sh         apply/undo package batches with verification
tests/batch.test.sh        runs the scripts against a fake adb
```

## Contributing

New device? Add its verified safe list and traps to `references/debloat.md` in the same "what broke → what works → how to check" style. Run `bash tests/batch.test.sh` before a PR.

---

**По-русски.** Скилл для Claude Code: чистка, ускорение и настройка Android TV / Яндекс ТВ / Xiaomi / приставок и слабых телефонов по ADB через Wi‑Fi — с бэкапом, откатом одной командой, ограничением автозапуска, заменой лаунчера, YouTube через SmartTube и прокси/VPN. Установка — выше, писать задачу можно по-русски.

License: MIT.
