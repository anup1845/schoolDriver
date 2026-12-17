import CoreLocation
import Flutter

/// Keeps a running trip tracked after the driver swipes the app away.
///
/// iOS stops normal location updates when the user closes an app from the
/// app switcher, but it still relaunches the app in the background for a
/// significant location change (roughly every 500 m) when location is
/// allowed "Always". While a trip runs (Dart calls setTripActive(true)),
/// this monitors those changes. On a relaunch AppDelegate starts the Flutter
/// engine, Dart resumes the saved trip and normal 2-second GPS restarts.
final class TripKeepAlive: NSObject, CLLocationManagerDelegate {
  private static let activeKey = "school_driver.trip_active"
  private let manager = CLLocationManager()
  private var channel: FlutterMethodChannel?

  func attach(to messenger: FlutterBinaryMessenger) {
    manager.delegate = self
    let channel = FlutterMethodChannel(
      name: "school_driver/background", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "setTripActive":
        self?.setTripActive(call.arguments as? Bool ?? false)
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    self.channel = channel
    // Monitoring must be restarted on every launch to keep receiving events.
    if UserDefaults.standard.bool(forKey: Self.activeKey) {
      startMonitoring()
    }
  }

  private func setTripActive(_ active: Bool) {
    UserDefaults.standard.set(active, forKey: Self.activeKey)
    if active {
      startMonitoring()
    } else {
      manager.stopMonitoringSignificantLocationChanges()
    }
  }

  private func startMonitoring() {
    guard CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
    manager.startMonitoringSignificantLocationChanges()
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    // Dart checks the trip is still tracked and restarts GPS if needed.
    channel?.invokeMethod("resumeTracking", arguments: nil)
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    NSLog("TripKeepAlive: \(error.localizedDescription)")
  }
}
