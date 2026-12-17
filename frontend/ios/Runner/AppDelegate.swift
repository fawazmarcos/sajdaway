import Flutter
import UIKit
import UserNotifications

/// Keep Flutter's tap and cold-launch handling. Intercept only foreground full-adhan alerts.
private final class PrayerPresentationDelegate: NSObject, UNUserNotificationCenterDelegate {
  weak var downstream: UNUserNotificationCenterDelegate?
  var playerChannel: FlutterMethodChannel?

  override func responds(to selector: Selector!) -> Bool {
    super.responds(to: selector) || downstream?.responds(to: selector) == true
  }

  override func forwardingTarget(for selector: Selector!) -> Any? {
    downstream?.responds(to: selector) == true ? downstream : super.forwardingTarget(for: selector)
  }

  func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                              withCompletionHandler completion: @escaping (UNNotificationPresentationOptions) -> Void) {
    let payload = notification.request.content.userInfo["payload"] as? String
    guard UIApplication.shared.applicationState == .active, payload?.hasSuffix(":tone=full") == true,
          let playerChannel else {
      downstream?.userNotificationCenter?(center, willPresent: notification, withCompletionHandler: completion)
      return
    }
    playerChannel.invokeMethod("playFull", arguments: payload) { result in
      // The reader provides the audio. Fall back to the scheduled excerpt if Flutter is not ready.
      var options: UNNotificationPresentationOptions
      if #available(iOS 14, *) { options = [.banner, .list] } else { options = [.alert] }
      if (result as? Bool) != true { options.insert(.sound) }
      completion(options)
    }
  }
}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let presentation = PrayerPresentationDelegate()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    for sound in ["adhan_intro", "adhan_aaqib", "adhan_azan", "adhan_casablanca", "adhan_jarih"] { installAlertSound(sound) }
    presentation.downstream = self
    UNUserNotificationCenter.current().delegate = presentation
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // The system resolves this file while the phone is locked, outside the app process.
  // Only this non-private audio resource gets this protection class.
  private func installAlertSound(_ sound: String) {
    let files = FileManager.default
    guard let source = Bundle.main.url(forResource: sound, withExtension: "caf"),
          let library = files.urls(for: .libraryDirectory, in: .userDomainMask).first else { return }
    let directory = library.appendingPathComponent("Sounds", isDirectory: true)
    let target = directory.appendingPathComponent(source.lastPathComponent)
    do {
      try files.createDirectory(at: directory, withIntermediateDirectories: true)
      if !files.fileExists(atPath: target.path) {
        try Data(contentsOf: source).write(to: target, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      }
    } catch {
      // The same sound is also bundled for the system's main-bundle lookup.
      NSLog("SajdaWay: installation du son de rappel indisponible (%ld)", (error as NSError).code)
    }
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    PrayerAlarmTrial.register(engineBridge.applicationRegistrar.messenger())
    presentation.playerChannel = FlutterMethodChannel(
      name: "sajdaway/foreground_adhan", binaryMessenger: engineBridge.applicationRegistrar.messenger())
  }
}
