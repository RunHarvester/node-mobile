# Mobile app

A phone is an exit node like the desktop: it opens an outbound WSS tunnel to the RunHarvester gateway, and the owner's RunHarvester jobs reach websites through it. The core (`rh-node-core`) is shared; the mobile layer only adapts it.

Android is the supported platform. The iOS code exists but is not built or released (no Mac, no iOS CI).

## How it fits together

- `rust/rh-node-mobile` builds one `librh_node_mobile.so`. It holds a process-wide tokio runtime and `Node` and is used two ways: the Flutter UI calls it through `flutter_rust_bridge` (`src/api.rs`), the Kotlin service through JNI (`src/jni_bridge.rs`, class `com.runharvester.node.NodeBridge`).
- On Android the node is started and stopped **only by the foreground service** (`NodeService`, type `specialUse`), so a running node always has its notification and survives the UI. The service also watches charging and the metered state and feeds them to the core (`PowerMonitor`), so "only on charge" and "only on Wi-Fi" work. `BootReceiver` restarts it after a reboot when the owner turned autostart on; `NodeTileService` is the Quick Settings tile.
- The Flutter side talks to the node and to Android only through `lib/src/node_api.dart`; state lives in `lib/src/model.dart`. No state-management package.
- Secrets live in a file under `noBackupFilesDir/node` (Android has no keyring backend). Backups are off, so a restored phone registers as a new node.
- Defaults on a fresh install: pause on battery and on metered networks.
- Sign-in uses the `com.runharvester.node:/callback` deep link when the server accepts it (`POST /api/v1/node-auth/validate`), otherwise the desktop loopback flow.

## Build

On Windows you can keep the toolchain off drive C: by setting `PUB_CACHE`, `ANDROID_HOME`, `ANDROID_SDK_ROOT`, `GRADLE_USER_HOME` and `ANDROID_USER_HOME` to a folder of your choice before running the tools below. NDK 28.2 is required.

```powershell
flutter analyze
flutter test
# 64-bit ABIs only. Gradle rejects abiFilters together with --split-per-abi, so the ABIs are on the command line.
flutter build apk --debug --split-per-abi --target-platform android-arm64,android-x64
flutter build apk --release --split-per-abi --target-platform android-arm64,android-x64   # R8, fat LTO, unsigned without android/key.properties
# After changing rust/rh-node-mobile/src/api.rs:
flutter_rust_bridge_codegen generate
```

Rust checks, from `rust/`: `cargo test`, `cargo ndk -t arm64-v8a -t x86_64 build`.

## Performance

Measured on a Samsung SM-A515F (Exynos 9611, Mali-G72, Android 13), release arm64 APK, 60 Hz. Reproduce with
`flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define=PERF=true` and `adb logcat -s flutter`
(`lib/src/perf.dart` prints frame statistics every 5 s; without the flag it is compiled out).

| | First UI | Now |
|---|---|---|
| Cold start (`am start -W`) | 400 ms | 435 ms (4 runs, 430-439) |
| Idle Home, connected, no traffic | 60 fps, raster 12.7 ms per frame | no frames, 0 % CPU |
| Idle Home with traffic (running light) | 60 fps, raster 12.7 ms | 24 fps, raster 5.1 ms, 0 slow frames, about 40 % of one core |
| Dragging a slider | 124 of 272 frames over 16 ms | 5-7 of 110 (one first-use shader spike of 85-120 ms) |
| Memory while the UI is on screen | 128 MB PSS | 250 MB PSS (Skia keeps more graphics memory) |
| APK arm64 | 22.4 MB | 21.3 MB |

What was done, in the order of the gain:

1. **Ambient motion only while data moves.** The running light and the status ring cost most of the CPU, so they run only when
   there are open sessions or non-zero speed (`RouteStrip.traffic`), at 24 steps a second on a timer, and stop when the app leaves
   the screen. A connected, idle phone draws nothing.
2. **Skia instead of Impeller** (`EnableImpeller=false` in the manifest). On this GPU Impeller spent about twice the CPU and GPU
   time for the same frames (about 100 % of a core against 40 %), at half the memory. If a future Flutter drops the Skia backend
   on Android, remove the flag and re-measure.
3. **Painters listen, widgets do not rebuild.** The wires, the dot, the chart and the hour bars repaint their own layer through a
   `repaint:` listenable; before, the whole route was rebuilt 60 times a second.
4. **One painted schedule grid** instead of 168 animated boxes (the tab opened in 48 ms of build and janked on drags).
5. **Stats updates rebuild only Home and Activity** (`NodeModel.statsFeed`); the other tabs never see them.
6. **Removed `liquid_glass_renderer`** (unused on Android, shipped shaders that did not even compile for Skia).
7. **HTTP timeouts in the core** (`ApiClient`: 10 s connect, 30 s request). Without them one stalled request kept the node on
   *Connecting* for ever; now it shows *Can't reach* with a countdown and retries.

Known limits: the first slider drag after launch compiles a Skia shader (one frame of 85-120 ms); fast tab switching still drops
about one frame in five (the first build of a tab, 18 ms at p95).

## Backend

The node talks to the production RunHarvester API and gateway: the Rust core uses the `DEFAULT_*` addresses of `rh_node_core::config` (environment overrides do not apply on a phone). The website and support address that the app shows come from `lib/src/config.dart`; a fork changes them at build time with `--dart-define=RH_SITE_URL=https://example.org --dart-define=RH_SUPPORT_EMAIL=help@example.org`. `test/preview_main.dart` renders every screen and state with demo data (UI only, no network; `files/scene.txt` selects the scene).

## Updates

The app updates only through Google Play (Play In-App Updates, flexible flow, `AppUpdater.kt`): at start it asks Play whether a newer version exists and shows an "Update available" banner on Home; when the download finishes the banner offers "Restart to update". An install that did not come from Play (`getInstallerPackageName` is not `com.android.vending`) or any Play API error shows nothing. There is no other update path: no APK download, no `REQUEST_INSTALL_PACKAGES`. To see the banner without Play, build `test/preview_main.dart` and select the `app_update` scene.

## Not done on purpose

Release signing in the build (release builds are signed only when `android/key.properties` exists and are unsigned otherwise; the bundle for Google Play is signed with the upload key outside the repository, see the release runbook in node-desktop's `docs/RELEASING.md`), Keystore-encrypted secrets, a home-screen widget, iOS background work and builds, Android builds in CI on every pull request (CI runs `flutter analyze`, `flutter test` and the Rust checks; the app bundle is built on release tags).
