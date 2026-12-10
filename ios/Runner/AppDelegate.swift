import Flutter
import UIKit
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    
    // Flutter MethodChannel 설정
    let controller = window?.rootViewController as! FlutterViewController
    let envChannel = FlutterMethodChannel(
      name: "com.moonspace.pj_trip/env",
      binaryMessenger: controller.binaryMessenger
    )
    
    envChannel.setMethodCallHandler { [weak self] (call, result) in
      switch call.method {
      case "setEnvData":
        if let args = call.arguments as? [String: Any] {
          self?.handleEnvData(args)
          result(true)
        } else {
          result(FlutterError(code: "INVALID_ARGUMENTS", message: "Invalid arguments", details: nil))
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
  
  /// Flutter(main.dart)가 빌드 시 주입된 Google Maps 키를 넘겨준다. 키는 로그에 남기지 않는다.
  private func handleEnvData(_ data: [String: Any]) {
    guard let apiKey = data["googleMapsApiKey"] as? String, !apiKey.isEmpty else {
      NSLog("Google Maps API key was not provided. Build with --dart-define-from-file=.env")
      return
    }
    GMSServices.provideAPIKey(apiKey)
  }
}
