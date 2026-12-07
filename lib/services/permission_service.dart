import 'dart:io';
import 'package:permission_handler/permission_handler.dart';

class PermissionResult {
  final bool granted;
  final bool permanentlyDenied;
  final List<String> missingPermissions;

  const PermissionResult({
    required this.granted,
    required this.permanentlyDenied,
    required this.missingPermissions,
  });
}

class PermissionService {
  static Future<PermissionResult> requestAllRealPermissions() async {
    final List<Permission> needed = [
      Permission.camera,
      Permission.microphone,
      if (Platform.isIOS) Permission.photos,
      if (Platform.isIOS) Permission.photosAddOnly,
      if (Platform.isAndroid) Permission.photos,
      if (Platform.isAndroid) Permission.videos,
      if (Platform.isAndroid) Permission.storage,
    ];

    final statuses = await needed.request();

    bool cameraOk = statuses[Permission.camera]?.isGranted ?? false;
    bool micOk = statuses[Permission.microphone]?.isGranted ?? false;

    bool mediaOk = false;
    if (Platform.isIOS) {
      mediaOk = (statuses[Permission.photos]?.isGranted ?? false) ||
          (statuses[Permission.photos]?.isLimited ?? false) ||
          (statuses[Permission.photosAddOnly]?.isGranted ?? false);
    } else {
      mediaOk = (statuses[Permission.photos]?.isGranted ?? false) ||
          (statuses[Permission.videos]?.isGranted ?? false) ||
          (statuses[Permission.storage]?.isGranted ?? false);
    }

    final missing = <String>[];
    if (!cameraOk) missing.add('Kamera');
    if (!micOk) missing.add('Mikrofon');
    if (!mediaOk) missing.add('Galeri / Penyimpanan');

    final permDenied = statuses.values.any((s) => s.isPermanentlyDenied);

    return PermissionResult(
      granted: cameraOk && micOk && mediaOk,
      permanentlyDenied: permDenied,
      missingPermissions: missing,
    );
  }
}
