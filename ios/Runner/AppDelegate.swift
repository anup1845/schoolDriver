import Flutter
import GoogleMaps
import UIKit

/// Owns the app's single Flutter engine and starts it at launch, also when
/// iOS launches the app in the background without any screen: after the
/// driver swiped the app away mid-trip, iOS relaunches it for a significant
/// location change (see TripKeepAlive). Dart then resumes the saved trip.
///
/// With the default storyboard setup the engine only started together with
/// the first screen, which never appears on a background relaunch.
@main
@objc class AppDelegate: FlutterAppDelegate {
  lazy var flutterEngine = FlutterEngine(name: "main")
  private let keepAlive = TripKeepAlive()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Key comes from ios/Flutter/Secrets.xcconfig via Info.plist (GoogleMapsApiKey).
    if let key = Bundle.main.object(forInfoDictionaryKey: "GoogleMapsApiKey") as? String,
      !key.isEmpty
    {
      GMSServices.provideAPIKey(key)
    }
    flutterEngine.run()
    GeneratedPluginRegistrant.register(with: flutterEngine)
    keepAlive.attach(to: flutterEngine.binaryMessenger)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
