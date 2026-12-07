import 'package:flutter/services.dart';
import '../models/camera_models.dart';

class NativeCameraBridge {
  static const MethodChannel _channel =
      MethodChannel('com.camerahui.app/native_camera');

  static Future<List<NativeLensInfo>> getAvailableLenses() async {
    try {
      final result = await _channel.invokeMethod<List<dynamic>>('getAvailableLenses');
      if (result == null) return [];
      return result
          .whereType<Map<dynamic, dynamic>>()
          .map(NativeLensInfo.fromMap)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<Map<String, dynamic>> getDeviceInfo() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>('getDeviceInfo');
      return Map<String, dynamic>.from(result ?? {});
    } catch (_) {
      return {};
    }
  }
}
