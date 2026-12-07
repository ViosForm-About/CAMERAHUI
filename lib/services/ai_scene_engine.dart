import 'dart:io';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import '../models/camera_models.dart';

class AISceneEngine {
  static AISceneSuggestion analyzeCameraImage(CameraImage image) {
    if (image.planes.isEmpty) {
      return _defaultBalanced();
    }

    final Uint8List yBytes = image.planes[0].bytes;
    if (yBytes.isEmpty) return _defaultBalanced();

    int sum = 0;
    int darkPixels = 0;
    int brightPixels = 0;
    const int step = 32;
    int count = 0;

    for (int i = 0; i < yBytes.length; i += step) {
      final luma = yBytes[i];
      sum += luma;
      if (luma < 45) darkPixels++;
      if (luma > 215) brightPixels++;
      count++;
    }

    if (count == 0) return _defaultBalanced();
    final double avgLuma = sum / count;
    final double darkRatio = darkPixels / count;
    final double brightRatio = brightPixels / count;

    if (avgLuma < 65 || darkRatio > 0.55) {
      return const AISceneSuggestion(
        sceneName: 'AI Night / Low Light',
        tip: 'Cahaya redup terdeteksi — EV dinaikkan & noise dikurangi',
        recommendedEv: 0.7,
        contrastBoost: 1.08,
        saturationBoost: 1.05,
        icon: Icons.nightlight_round,
      );
    }

    if (brightRatio > 0.35 && darkRatio > 0.15) {
      return const AISceneSuggestion(
        sceneName: 'AI HDR Backlight',
        tip: 'Kontras tinggi — bayangan diangkat & highlight dijaga',
        recommendedEv: -0.3,
        contrastBoost: 1.06,
        saturationBoost: 1.12,
        icon: Icons.hdr_on,
      );
    }

    if (avgLuma > 165) {
      return const AISceneSuggestion(
        sceneName: 'AI Bright Outdoor',
        tip: 'Cahaya terang — warna vivid & highlight seimbang',
        recommendedEv: -0.4,
        contrastBoost: 1.10,
        saturationBoost: 1.15,
        icon: Icons.wb_sunny_rounded,
      );
    }

    return _defaultBalanced();
  }

  static AISceneSuggestion _defaultBalanced() {
    return const AISceneSuggestion(
      sceneName: 'AI Smart Balanced',
      tip: 'Pencahayaan ideal — detail tajam & warna natural',
      recommendedEv: 0.0,
      contrastBoost: 1.05,
      saturationBoost: 1.08,
      icon: Icons.auto_awesome,
    );
  }

  static Future<String> processCapturedPhoto({
    required String inputPath,
    required bool applyAiEnhance,
    required CinemaLut lut,
    required AspectRatioMode aspectRatio,
    double contrastCustom = 1.0,
    double saturationCustom = 1.0,
  }) async {
    final file = File(inputPath);
    final bytes = await file.readAsBytes();
    img.Image? decoded = img.decodeImage(bytes);
    if (decoded == null) return inputPath;

    decoded = _cropToAspect(decoded, aspectRatio);

    if (applyAiEnhance || contrastCustom != 1.0 || saturationCustom != 1.0) {
      final c = applyAiEnhance ? contrastCustom * 1.08 : contrastCustom;
      final s = applyAiEnhance ? saturationCustom * 1.12 : saturationCustom;
      decoded = img.adjustColor(
        decoded,
        contrast: c,
        saturation: s,
      );
    }

    if (lut != CinemaLut.natural) {
      decoded = _applyColorMatrix(decoded, lut.matrix);
    }

    final encoded = img.encodeJpg(decoded, quality: 96);
    await file.writeAsBytes(encoded);
    return inputPath;
  }

  static img.Image _cropToAspect(img.Image src, AspectRatioMode mode) {
    final w = src.width;
    final h = src.height;
    double targetRatio;
    switch (mode) {
      case AspectRatioMode.ratio1x1:
        targetRatio = 1.0;
        break;
      case AspectRatioMode.ratio16x9:
        targetRatio = w >= h ? 16 / 9 : 9 / 16;
        break;
      case AspectRatioMode.cinema239:
        targetRatio = w >= h ? 2.39 : 1 / 2.39;
        break;
      case AspectRatioMode.ratio4x3:
        return src;
    }

    final currentRatio = w / h;
    int cropW = w;
    int cropH = h;
    if (currentRatio > targetRatio) {
      cropW = (h * targetRatio).round();
    } else {
      cropH = (w / targetRatio).round();
    }

    final x = ((w - cropW) / 2).round();
    final y = ((h - cropH) / 2).round();
    return img.copyCrop(src, x: x, y: y, width: cropW, height: cropH);
  }

  static img.Image _applyColorMatrix(img.Image src, List<double> m) {
    for (final pixel in src) {
      final r = pixel.r.toDouble();
      final g = pixel.g.toDouble();
      final b = pixel.b.toDouble();

      final nr = (m[0] * r + m[1] * g + m[2] * b + m[4]).clamp(0, 255).toInt();
      final ng = (m[5] * r + m[6] * g + m[7] * b + m[9]).clamp(0, 255).toInt();
      final nb = (m[10] * r + m[11] * g + m[12] * b + m[14]).clamp(0, 255).toInt();

      pixel.r = nr;
      pixel.g = ng;
      pixel.b = nb;
    }
    return src;
  }
}
