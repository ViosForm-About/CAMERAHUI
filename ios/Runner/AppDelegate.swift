import UIKit
import Flutter
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "com.camerahui.app/native_camera",
        binaryMessenger: controller.binaryMessenger
      )

      channel.setMethodCallHandler { (call, result) in
        switch call.method {
        case "getAvailableLenses":
          result(self.detectIOSLenses())
        case "getDeviceInfo":
          result([
            "manufacturer": "Apple",
            "model": UIDevice.current.model,
            "systemVersion": UIDevice.current.systemVersion,
            "platform": "ios"
          ])
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func detectIOSLenses() -> [[String: Any]] {
    var lenses: [[String: Any]] = []
    var deviceTypes: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera, .builtInTelephotoCamera]
    if #available(iOS 13.0, *) {
      deviceTypes.append(.builtInUltraWideCamera)
    }

    let discovery = AVCaptureDevice.DiscoverySession(
      deviceTypes: deviceTypes,
      mediaType: .video,
      position: .unspecified
    )

    for device in discovery.devices {
      var typeName = "wide_1x"
      if device.position == .front {
        typeName = "front"
      } else if #available(iOS 13.0, *), device.deviceType == .builtInUltraWideCamera {
        typeName = "ultrawide_0.5x"
      } else if device.deviceType == .builtInTelephotoCamera {
        typeName = "telephoto"
      }

      lenses.append([
        "id": device.uniqueID,
        "facing": device.position == .front ? 0 : 1,
        "type": typeName,
        "hasFlash": device.hasFlash,
        "minZoom": device.minAvailableVideoZoomFactor,
        "maxZoom": device.maxAvailableVideoZoomFactor
      ])
    }
    return lenses
  }
}
