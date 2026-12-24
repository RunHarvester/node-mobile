# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.1.3] - 2026-12-24

### Fixed

- Turning the node on no longer crashes the app on Android 8 and 9.
- A sign-in link that belongs to another or an earlier sign-in is ignored instead of ending the one in progress.
- Cancelling a sign-in and starting a new one no longer lets the cancelled one stop it minutes later.

### Security

- node-core 0.1.3: stricter address policy (only `2000::/3` is public IPv6; the node refuses its own addresses and its
  own IPv6 network), and stalled or half-closed streams no longer hold a slot. See its
  [changelog](https://github.com/RunHarvester/node-core/blob/v0.1.3/CHANGELOG.md).

## [0.1.2] - 2026-12-07

### Changed

- Updated dependencies: material_ui 1.12.0, flutter_svg 2.5.1, cupertino_icons 2.0.0, Gradle 9.9.3, Android Gradle
  plugin 9.5.3, Kotlin 2.5.0, jni 0.22, url 2.5.9, and node-core's async-tungstenite 0.35 and ed25519-dalek 3.

## [0.1.1] - 2026-12-07

First public release.

### Added

- Android app (8.0 and later): sign-in in the browser with a deep link back into the app, start and stop sharing,
  Home with speed, traffic and connection tiles, activity chart, access list, limits (speed, daily volume, schedule,
  only while charging, only on Wi-Fi, UDP on or off).
- Foreground service that runs the node with a persistent notification, restart after reboot when autostart is on,
  Quick Settings tile.
- Updates through Google Play In-App Updates (flexible flow); copies not installed from Play never update themselves.
- Site and support address configurable at build time with `--dart-define`.

[Unreleased]: https://github.com/RunHarvester/node-mobile/compare/v0.1.3...HEAD
[0.1.3]: https://github.com/RunHarvester/node-mobile/compare/v0.1.2...v0.1.3
[0.1.2]: https://github.com/RunHarvester/node-mobile/compare/v0.1.1...v0.1.2
[0.1.1]: https://github.com/RunHarvester/node-mobile/releases/tag/v0.1.1
