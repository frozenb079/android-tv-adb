# Connecting, driving the screen, closing

## Enable debugging

- **Android TV / Google TV:** Settings → Device Preferences → About → click "Build" 7 times → Developer options → USB debugging (and "Network debugging" if listed).
- **Yandex TV / YaOS (CVTE boards):** Settings → About → "Build" 7 times. If there is no Developer options entry: hold **Menu** ~1 s, then ← ↑ ← ↑, **Back** → service menu. Turn on ADB only; touch nothing else there.
- **Phone, Android 11+:** Developer options → Wireless debugging → "Pair device with pairing code". The owner sends `IP:port` and 6 digits.

## Find and connect

```bash
adb mdns services                        # phones with wireless debugging, many TVs
nmap -p 5555 --open 192.168.0.0/24       # TVs with network debugging (adjust subnet)
adb connect <ip>:5555                    # TV: "Allow USB debugging?" on screen → "Always allow"
adb pair <ip>:<port> <code>              # phone; then the serial looks like adb-XXXX._adb-tls-connect._tcp
```

- While the owner has not pressed "Allow", the state is `unauthorized`: reconnect every ~5 s in a loop until it is `device`.
- Phone: after a reboot the port changes and wireless debugging often turns itself off — ask to turn it on again; pairing is kept and mDNS reconnects.
- A VPN on the computer can hide the LAN. Turn it off while working.
- When a VPN **on the device** connects, the current adb session drops (`device offline`): `adb disconnect; adb connect <ip>:5555`.

### Claude Code sandbox and WSL traps

- Inside the Claude Code sandbox, network `adb`/`nmap` can see every port as closed. Exclude adb from the sandbox in `.claude/settings.json`: `"sandbox": {"excludedCommands": ["adb"]}`; run `nmap`/`curl` to the LAN outside the sandbox.
- On Windows + WSL (WSL behind NAT, or a VPN adapter on Windows) a TCP scan can show **every** port of **every** address as open. Find devices from Windows (`Get-NetNeighbor`, ping) and confirm by protocol: `curl -s http://<ip>:8008/setup/eureka_info` answers on Cast devices; `adb connect` must end in `device`/`unauthorized`, not just a TCP connect.
- WSL has no adb by default: download Google platform-tools into a temp folder and call it by path.

## Every command

```bash
export ANDROID_SERIAL=<ip:5555 | mdns-serial>   # in each Bash call; zsh will not split "adb -s X shell" stored in a variable
adb shell svc power stayon true                  # screen stays on while working; false at the end
adb shell 'sleep 10'                             # wait without blocking the local shell; or an until-loop
```

## Screenshots

```bash
adb exec-out screencap -p > shot.png && file shot.png    # must say "PNG image data"
```

- Some firmwares (seen on Xiaomi MSSP1) print text before the PNG in `exec-out`. Then: `adb shell screencap -p /sdcard/s.png && adb pull /sdcard/s.png shot.png`.
- Black/empty shot = screen dimmed or timing — take it again.
- Look at every screenshot yourself before saying a UI step worked.

## Input

```bash
adb shell input keyevent KEYCODE_HOME | KEYCODE_BACK | KEYCODE_DPAD_UP | KEYCODE_DPAD_CENTER
adb shell input text 'hello%sworld'       # %s = space
adb shell cmd statusbar collapse
adb shell dumpsys activity activities | grep -m1 mFocusedApp      # what is on screen
adb shell uiautomator dump /sdcard/ui.xml && adb exec-out cat /sdcard/ui.xml
```

- **TV:** `input tap` only moves focus; send `KEYCODE_DPAD_CENTER` after it. The uiautomator dump on TVs is often stale — decide by screenshot, navigate with DPAD.
- **Phone:** the dump is reliable — tap the centre of `bounds` from the dump, never guessed coordinates.
- System dialogs (VPN consent, some permission prompts) ignore injected input. Pre-grant instead: `cmd appops set <pkg> ACTIVATE_VPN allow`.
- QR codes on screen (pairing, playlist forms): screenshot → `zbarimg -q --raw shot.png`.

## Closing ADB

**TV:**

```bash
adb shell svc power stayon false
adb shell settings put global adb_enabled 0 && adb reboot
sleep 60; nc -z -w3 <ip> 5555 && echo "STILL OPEN" || echo closed
```

**Phone:** wireless debugging cannot be turned off over adb — ask the owner to turn off "Wireless debugging" and "USB debugging" in the last message.

If ADB is left open on purpose, write that down as an open item.
