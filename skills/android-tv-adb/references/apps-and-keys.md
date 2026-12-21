# Apps, remote buttons, keyboards, widgets

## Installing APKs

- Take APKs from the project's official releases (GitHub, F-Droid, vendor site); note version and sha256 in the device notes.
- Match ABI: `getprop ro.product.cpu.abilist`. 32-bit TVs need `armeabi-v7a` or universal builds.
- `INSTALL_FAILED_UPDATE_INCOMPATIBLE` = different signing key. `pm uninstall -k` does not help; a full uninstall loses the app's data and logins. Do it only after warning the owner and an explicit "yes". Re-grant permissions and settings afterwards (accessibility, Home, special access).
- Your own APKs: keep the signing keystore in a durable folder, never in `/tmp` — a lost key turns every update into uninstall + reinstall.

## Remapping a remote button

Pattern: a tiny app with an `AccessibilityService` that sets `flagRequestFilterKeyEvents` and handles `onKeyEvent` (e.g. "MI button = close the current app and go Home").

1. **First prove the key reaches a service.** Press the physical button and read `logcat | grep "interceptKeyTq keycode="`, then log in your own `onKeyEvent`. Seen on Xiaomi: MI (191), arrows, OK, Home are delivered; the BLE voice/microphone key (219) is not passed to key filters at all.
2. `input keyevent` is **not** seen by accessibility key filters — only a physical press is a valid test.
3. Enable: `settings put secure enabled_accessibility_services <pkg>/<Service>` — this **replaces** the list; read the current value first and append with `:` if others must stay (e.g. a launcher's own key service).
4. Vendor key actions may need switching off (Xiaomi: `patchwall_enable false` for MI).
5. Rollback: put back the previous value of `enabled_accessibility_services`.

## Keyboards

Switch safely: `ime enable <new>` → test typing in a real field → `ime set <new>` → only then disable the old ones. Never leave the device without a working keyboard (on Yandex TV the stock one is the only one).

## Widgets (phones)

- Launcher3 Go cannot host widgets — install Lawnchair (`app.lawnchair.play`): open its Play page with `am start -a android.intent.action.VIEW -d market://details?id=app.lawnchair.play`, the owner taps Install, then `cmd package set-home-activity`.
- A widget cannot be placed on the home screen over adb. Use `AppWidgetManager.requestPinAppWidget` from your own app, or let the owner add it.
- Your own `AppWidgetHost` can be pre-authorised with `appwidget grantbind --package <pkg> --user 0`.
- Check widget layouts with the longest real values (e.g. "−25°", "25 000 steps"), not only today's.

## Debugging your own app on a TV

- On some firmwares your app's `Log` lines never appear in logcat — show debug info on screen instead.
- Activities with `exported=false` cannot be started with `am start`; reach them through the UI.
- `cmd jobscheduler run -f <pkg> <jobId>` runs a WorkManager/JobScheduler job now.
