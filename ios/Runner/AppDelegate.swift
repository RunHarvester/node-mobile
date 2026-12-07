import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // The iOS side of `lib/src/native.dart`. The node itself runs inside the app while it is on screen, so
    // only the data folder, the one-time mode step and the version come from here.
    let channel = FlutterMethodChannel(
      name: "com.runharvester.node/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger())

    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "dataDir":
        // Application Support is not exposed in Files and the node's key stays out of iCloud backups.
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        var dir = base.appendingPathComponent("node", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? dir.setResourceValues(values)
        result(dir.path)
      case "modeSeen":
        result(UserDefaults.standard.bool(forKey: "mode_seen"))
      case "setModeSeen":
        UserDefaults.standard.set(true, forKey: "mode_seen")
        result(nil)
      case "version":
        result(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
