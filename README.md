# RunHarvester Node for Android

[![CI](https://github.com/RunHarvester/node-mobile/actions/workflows/ci.yml/badge.svg)](https://github.com/RunHarvester/node-mobile/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/RunHarvester/node-mobile)](https://github.com/RunHarvester/node-mobile/releases/latest)
[![License: GPL-3.0-or-later](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)

Use your Android phone as an exit for your RunHarvester jobs. The app keeps one outbound encrypted tunnel to
RunHarvester open from a foreground service, and your jobs, and the accounts you share the phone with, reach websites
through its connection, within the limits you set.

<p align="center">
  <img src="docs/images/android-home.png" alt="RunHarvester Node on Android: Home while sharing, with speed, traffic and connection tiles" width="280">
</p>

- **Only while you allow it.** By default the node pauses on battery and on metered (mobile data) networks. A
  persistent notification and a Quick Settings tile show and switch the state.
- **Web traffic only.** Other accounts' connections are limited to TCP 80/443 and UDP 443 on public addresses; your
  Wi-Fi network and the phone itself are never reachable for them.
- **Nothing about the sites is kept.** The app does not log or show which hosts it carried, only volumes.
- **Same core as the desktop.** The tunnel, limits and sign-in are the Rust core from
  [node-core](https://github.com/RunHarvester/node-core), called from Flutter.

## Install

Get it on [Google Play](https://play.google.com/store/apps/details?id=com.runharvester.node). Android 8.0 or later.

Open the app, sign in with your RunHarvester account in the browser, approve the device, and start sharing.

**Updates come only through Google Play.** The app asks Play for a newer version at start (Play In-App Updates) and
offers to install it. A copy that was not installed from Google Play (sideloaded or built from source) never updates
itself and shows no update prompt; install the Play version to receive updates. There is no APK download or other
update path, and the app does not request permission to install packages.

## FAQ

**Does it drain the battery or my mobile data?**
Not by default: the node pauses on battery and on metered networks. If you allow it, set a speed limit and a daily cap in
**Limits**.

**Why is there a permanent notification?**
Android requires a foreground service, and its notification, for an app that keeps a network connection open in the
background. The notification also shows the state and lets you pause.

**What does the app send to RunHarvester?**
Its version, platform, a device name and public key at registration, and the tunnel itself. The bytes of proxied
connections pass through; the app does not inspect, store or report which sites they go to.

**Is there an iOS version?**
No. The code compiles for iOS, but there are no iOS builds or releases.

More answers: [docs.runharvester.com/node](https://docs.runharvester.com/node).

## Build from source

Requirements: Flutter (stable), Android SDK with NDK 28.2, JDK 17, Rust stable with the Android targets. The Rust
library is built by Gradle through cargokit, so `flutter` is the only command you run:

```sh
git clone https://github.com/RunHarvester/node-mobile
cd node-mobile
rustup target add aarch64-linux-android armv7-linux-androideabi x86_64-linux-android
flutter pub get
flutter run                          # on a device or an emulator
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64,android-x64
```

A release build is unsigned unless `android/key.properties` (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`)
points at a keystore; the maintainer signs the Google Play bundle with the upload key. An unsigned APK does not install,
so use `flutter run` or a debug build for local testing. Checks, performance notes and how the app fits together are in [docs/MOBILE.md](docs/MOBILE.md).

## Architecture

| Path | What |
| --- | --- |
| `lib/` | Flutter UI; `lib/src/node_api.dart` is the only bridge to the node and to Android, `lib/src/model.dart` the state, `lib/src/config.dart` the site and support address |
| `lib/l10n/` | strings (`app_en.arb`) and the generated localizations |
| `rust/rh-node-mobile/` | the Rust facade over `rh-node-core`: `flutter_rust_bridge` API for Dart, JNI for the Android service |
| `rust_builder/` | cargokit plugin that builds the Rust library during the Gradle build |
| `android/app/src/main/kotlin/` | `NodeService` (foreground service), `PowerMonitor`, `BootReceiver`, `NodeTileService`, `AppUpdater` (Play In-App Updates) |
| `test/` | widget and logic tests with a fake node; `preview_main.dart` renders every screen with demo data |

The tunnel and the update rules are described in node-core's
[architecture document](https://github.com/RunHarvester/node-core/blob/main/docs/ARCHITECTURE.md).

## Related repositories

| Repository | What |
| --- | --- |
| [node-core](https://github.com/RunHarvester/node-core) | shared core: protocol, node runtime, updater |
| [node-desktop](https://github.com/RunHarvester/node-desktop) | desktop app and CLI for Windows, macOS and Linux; release runbook for every platform |
| [node-esp32](https://github.com/RunHarvester/node-esp32) | firmware for ESP32-S3 boards |
| [Documentation](https://docs.runharvester.com/node) | installation, updates, security and privacy, FAQ |

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) (commits need a DCO sign-off) and the [Code of Conduct](CODE_OF_CONDUCT.md).
Rules for working in this codebase, for people and coding agents alike, are in [AGENTS.md](AGENTS.md). Report
security problems privately as described in [SECURITY.md](SECURITY.md).

## License

Copyright (C) 2026 Isentró Kft. Licensed under [GPL-3.0-or-later](LICENSE) with an additional permission to link the
Google Play Core libraries used for in-app updates; see [NOTICE](NOTICE) for that permission and third-party material.

"RunHarvester", the logo and the app icons are trademarks of Isentró Kft. and are not covered by the GPL
([TRADEMARKS.md](TRADEMARKS.md), [assets/LICENSE-BRAND](assets/LICENSE-BRAND)). Forks must use their own name, icons and
application id.
