# Diagnose, debloat, autostart, launcher

## Diagnose (read-only)

Run `scripts/snapshot.sh backup/before` first. Then look, in order of usual impact:

1. **Memory:** `dumpsys meminfo` → "Total PSS by process". On a 1–2 GB TV every 30–100 MB background process matters. If the TV is already starving, skip `dumpsys meminfo` and read `/proc/*/status` (VmRSS).
2. **Autostart:** `cmd package query-receivers --brief -a android.intent.action.BOOT_COMPLETED`. Reboot, wait one minute, then `dumpsys meminfo` + `top -n 1`. Streaming apps and their `:Metrica`/`:AppMetrica` processes started on boot took idle CPU to 28–100% on one TV.
3. **Duplicates:** two launchers in memory, several keyboards/stores/browsers/search apps.
4. **Vendor telemetry and ads:** analytics/statistics packages, recommendation feeds, ad IDs, bug-report senders, partner auto-installers.
5. **Storage:** `df /data`, `dumpsys diskstats`; app caches (`pm trim-caches 999G` is safe; `pm clear <pkg>` only with consent).
6. **Settings:** animation scales 1.0, background Wi‑Fi/BT scanning on.

Show the owner a short table (process → MB / CPU → proposal) and ask which apps they actually use.

## Batch files

```
# Batch 1 — telemetry and recommendation feeds (date, who agreed)
com.vendor.analytics        # vendor telemetry, 40 MB in background
com.vendor.feed             # recommendations row on stock Home
```

`scripts/batch.sh apply batch1.txt` → screenshot → Home works → next batch. Rollback: `scripts/batch.sh undo batch1.txt`. Before checking the vendor list against a new model, drop lines for packages that are not installed (`pm list packages`).

## Never disable

- The **only** keyboard, the **only** app store, the system Settings app, WebView, the setup wizard when it hosts Wi‑Fi settings.
- TV input / tuner / HDMI stack: `com.mediatek.*`, `com.cvte.*`, `com.mstar.*`, `*.tvinput*`, `dtv*`, `*.tvcenter`.
- Factory/test packages — do not disable and **never launch** them.
- **Yandex TV (YaOS):** `com.yandex.tv.services*` (black screen / recovery without them), `com.yandex.io.sdk`, `com.yandex.tv.setupwizard`, `com.yandex.tv.settings`, `com.yandex.tv.vendor.config`, `com.yandex.tv.live`, `com.yandex.webview`, `ru.yandex.androidkeyboard.tv`, `com.yandex_uni.rro.*`, `com.yandex.devices.appstore`, `com.yandex.launcher.updaterapp` (updates YouTube/Kinopoisk; was disabled once and had to be restored), `com.cultraview.osupdate`.
- Firmware updaters only with a note: re-enable before a manual firmware update.

## Verified safe to disable

Disabled on real devices and checked after reboot. Still confirm with the owner — some are features someone uses.

**Yandex TV / YaOS (CVTE, MediaTek, Android 9):** `com.yandex.android.advid`, `com.yandex.tv.bugreportsender`, `com.yandex.prebuiltstub`, `com.yandex.tv.daydream` (replace the screensaver first), `com.yandex.tv.webplayer`, `com.mediatek.TimeMeasurementAgent`, `com.cvte.dssshare.dlna`, preinstalled operator TV apps. Owner's choice: `com.yandex.tv.alice`, `com.yandex.browser.tv`, `com.yandex.tv.music`, `com.yandex.tv.input.efir`. Yandex Metrica runs as `:Metrica` inside `tv.services` — it cannot be disabled separately; block it with Private DNS (below).

**Xiaomi Mi TV / PatchWall (Android TV 9):** first `settings put global patchwall_enable false` (MI button → Live TV). Then `com.miui.tv.analytics`, `com.xiaomi.statistic`, `com.mitv.tvhome.atv`, `com.mitv.tvhome.michannel`, `com.xm.webcontent`, `com.xiaomi.floatingframe`, `com.xiaomi.mitv.tvmanager`, `android.autoinstalls.config.xiaomi.*`, `com.xiaomi.mimusic2`, `com.mitv.dream` (screensaver, replace first), `com.mitv.gallery`, `com.xiaomo.tv.milegal`.

**Google / Android TV common:** `com.google.android.tvrecommendations`, `com.google.android.leanbacklauncher.recommendations`, `com.google.android.feedback`, `com.google.android.tv.bugreportsender`, `com.google.android.partnersetup`, `com.google.android.backdrop` (Ambient mode), `com.android.dreams.basic`, `org.chromium.webview_shell`, `com.android.printspooler`, `com.google.android.videos`, `com.google.android.play.games`, `com.google.android.youtube.tvmusic`. Owner's choice: `com.google.android.katniss` (Assistant / voice search, ~100 MB), `com.google.android.marvin.talkback`, `com.google.android.tts`, calendar sync.

Result on a Xiaomi Mi TV 4S (1.8 GB RAM), 36 packages + background limits: idle CPU 28–100% → 6%, free RAM 632 → 768 MB.

## Autostart and background

Disabling a component (`pm disable <pkg>/<receiver>`) is refused to the shell on Android 9 user builds, and `am set-standby-bucket` does not survive. What works for apps the owner keeps but does not need in the background:

```bash
cmd appops set <pkg> RUN_ANY_IN_BACKGROUND ignore
cmd appops set <pkg> RUN_IN_BACKGROUND ignore
```

They still open and play normally from the launcher; notifications and background downloads stop while closed. Keep a file with these packages for rollback (`allow`). Do **not** restrict: the VPN/proxy client, cast receivers, torrent engines other apps call (Ace Stream), Spotify Connect if used from a phone.

Check: after a reboot those processes are absent from `dumpsys meminfo`.

## Reboot discipline

`pm disable-user` immediately followed by `reboot` once lost the state and the stock Home came back. Always `sync; sleep 20; reboot`, then compare `pm list packages -d` with the batch files.

After a reboot wait until system dexopt is finished (`top -n 1` without `dex2oat`) before measuring or judging "it is slow".

## Settings tweaks

```bash
settings put global window_animation_scale 0.5
settings put global transition_animation_scale 0.5
settings put global animator_duration_scale 0.5
settings put global wifi_scan_always_enabled 0
settings put secure high_text_contrast_enabled 0          # ugly outlined font on some TVs
settings put global private_dns_mode hostname
settings put global private_dns_specifier dns.adguard-dns.com   # ads + telemetry by DNS
pm trim-caches 999G
```

After Private DNS check that the owner's apps still play (and the main sites resolve). Rollback: `private_dns_mode opportunistic`.

## Replacing the launcher

1. Install the new launcher, make it Home: `cmd package set-home-activity <pkg>/<activity>`; set its screensaver if it has one: `settings put secure screensaver_components <pkg>/<DreamService>`.
2. Reboot — Home must still be the new launcher, Home/Input/Settings remote buttons must work.
3. Only then disable the stock Home (`com.google.android.tvlauncher`, `com.yandex.tv.home`, PatchWall). Rollback: `pm enable <stock>`.
4. The owner checks the voice button / assistant themselves — on some boards it is wired to the stock Home.

Option for a ready-made TV launcher and per-model debloat lists: [gathin23/cleanyourtv](https://github.com/gathin23/cleanyourtv).

Before editing a launcher theme or wallpapers, copy the current theme folder aside; do pointwise edits for pointwise requests (one photo removed means one file removed).

## Weak phones (Android Go)

- Same approach: snapshot → numbers → batches. Look for an abandoned second launcher, preinstalled keyboards with dozens of alarms, vendor telemetry (`com.nearme.statistics.rom`, `com.heytap.openid`, `com.heytap.mcs`, Glance, preinstalled Facebook), feed apps with GBs of cache.
- Do not disable Launcher3 Go even when replacing it — "recent apps" lives there.
- After a reboot, give it 15–30 min (dexopt, Play updates) before measuring.
- Example result on a 4 GB Android 11 Go phone: RAM used 2.08 → 1.45 GB, swap 1.12 → 0.75 GB.
