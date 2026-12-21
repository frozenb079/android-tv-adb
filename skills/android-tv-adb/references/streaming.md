# YouTube, VPN/proxy, live TV

## YouTube

- **SmartTube** ([yuliskov/SmartTube](https://github.com/yuliskov/SmartTube)) instead of the stock YouTube app: no ads, SponsorBlock, works through a proxy. Most TVs are 32-bit: check `getprop ro.product.cpu.abilist` and take the `armeabi-v7a` build if `arm64-v8a` is missing.
- SponsorBlock: auto-skip every category except "Highlight".
- "Unknown source error" / endless loading in SmartTube almost always means its proxy died — check the proxy app first.

## When YouTube does not load: DPI

Symptom: `ping` to youtube/googlevideo works, but the app hangs and logcat has `SSLHandshakeException: Connection closed by peer`. The ISP is cutting TLS by DPI — a VPN or proxy is needed.

**Before removing any VPN/proxy app the owner has**, check whether YouTube depends on it and warn the owner. Removing one this way broke YouTube on a TV.

## Proxy-only vs full VPN

Some streaming apps (seen with Russian services since 2026) detect a VPN by the presence of `tun0`; excluding them from the tunnel did not hide it on the tested device.

**Proxy-only (no tun0):** a client such as Happ (`su.happ.proxyutility`) in "Proxy only" mode exposes SOCKS5 `127.0.0.1:10808`. Point only SmartTube at it: Settings → General → Network settings → web proxy SOCKS `127.0.0.1:10808`. Everything else goes direct and sees no VPN.

**Full VPN with split tunnelling:** the VPN client's "apps without VPN" list for local streaming and torrent apps. Simpler for the owner, but those apps may still detect `tun0`.

### Keep it alive

```bash
cmd appops set <vpn-pkg> ACTIVATE_VPN allow          # consent dialog ignores adb input
dumpsys deviceidle whitelist +<vpn-pkg>
cmd appops set <vpn-pkg> RUN_IN_BACKGROUND allow
settings put secure always_on_vpn_app <vpn-pkg>       # VPN mode: start after reboot
settings put secure always_on_vpn_lockdown 0          # do not cut the network if VPN is down
```

- A VPN client's own boot receiver often does **not** reconnect after a reboot — system always-on VPN does. Rollback: `settings delete secure always_on_vpn_app`.
- When the device VPN connects, your adb session drops: `adb disconnect; adb connect <ip>:5555`.
- Task killers and `am kill-all` crash the VPN service; after repeated crashes Android may delay its restart for hours (`logcat | grep "crashed too many times"`).
- On a ~1 GB TV the low-memory killer kills the VPN while `dex2oat` runs — never compile apps there; after a reboot wait for dexopt to finish.
- Do not set a launcher "VPN indicator" when using proxy-only mode — it will always show "off".

### Verify

```bash
adb forward tcp:18808 tcp:10808
curl -s -o /dev/null -w '%{http_code} %{time_total}\n' --socks5-hostname 127.0.0.1:18808 https://www.youtube.com/generate_204   # 204 = works
adb forward --remove tcp:18808
adb shell ip addr show tun0                           # full VPN: address present; proxy-only: absent
adb shell dumpsys media_session | grep -m1 state=     # state=3 = playing
```

- Servers labelled like "YouTube without ads" returned HTTP 403 on the video stream (`InvalidResponseCodeException: Response code: 403`, video stuck at 0:00). Pick a normal server ("Auto" or a country).
- Slow video: measure three ways in one go — TV direct, computer direct, TV through the proxy. On one TV Wi‑Fi gave 9 Mbit/s and the VPN 1–4 Mbit/s: the VPN server was the bottleneck, not Wi‑Fi (a cheap 2.4 GHz repeater only made it worse).
- SmartTube home screen without a signed-in account can be empty ("Sign in") — search and playback still work.

## Live TV

- OpenTV (`app.opentv`, open source, no ads) with M3U playlists, e.g. [Free-TV/IPTV](https://github.com/Free-TV/IPTV) country playlists or [iptv-org](https://github.com/iptv-org/iptv) (`https://iptv-org.github.io/iptv/countries/<cc>.m3u`). Free streams can be slow.
- If an app offers a QR/web form to add a playlist: screenshot → `zbarimg -q --raw` → fill the form from the computer. Otherwise type the URL with `input text`.
- Put the TV app first in the launcher dock; the stock "channels" rows on Android TV Home only show apps that publish channels.
