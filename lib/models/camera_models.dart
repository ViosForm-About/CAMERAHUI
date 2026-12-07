import 'package:flutter/material.dart';

enum CaptureMode {
  ai,
  photo,
  fotoLive,
  video,
  cinematic,
  pro,
}

enum GridOverlayType {
  none,
  ruleOfThirds,
  goldenRatio,
  crosshair,
}

enum AspectRatioMode {
  ratio4x3,
  ratio16x9,
  ratio1x1,
  cinema239,
}

enum CinemaLut {
  natural('Natural', [
    1, 0, 0, 0, 0,
    0, 1, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]),
  tealOrange('Teal & Orange', [
    1.15, 0.0, -0.05, 0, 8,
    0.0, 1.02, 0.05, 0, 0,
    -0.08, 0.06, 1.12, 0, -5,
    0, 0, 0, 1, 0,
  ]),
  kodak2383('Kodak 2383', [
    1.12, 0.04, 0.0, 0, 6,
    0.02, 1.05, 0.02, 0, 2,
    0.0, -0.04, 0.96, 0, -4,
    0, 0, 0, 1, 0,
  ]),
  noir('Noir B&W', [
    0.33, 0.59, 0.11, 0, -10,
    0.33, 0.59, 0.11, 0, -10,
    0.33, 0.59, 0.11, 0, -10,
    0, 0, 0, 1, 0,
  ]),
  goldenHour('Golden Hour', [
    1.18, 0.06, 0.0, 0, 12,
    0.02, 1.04, -0.02, 0, 4,
    -0.05, 0.0, 0.88, 0, -6,
    0, 0, 0, 1, 0,
  ]);

  final String label;
  final List<double> matrix;
  const CinemaLut(this.label, this.matrix);

  ColorFilter get colorFilter => ColorFilter.matrix(matrix);
}

enum WhiteBalancePreset {
  auto('Auto', 5500),
  daylight('Daylight', 5200),
  cloudy('Cloudy', 6500),
  tungsten('Tungsten', 3200),
  fluorescent('Fluorescent', 4000);

  final String label;
  final int kelvin;
  const WhiteBalancePreset(this.label, this.kelvin);
}

class NativeLensInfo {
  final String id;
  final String type;
  final double equivFocalMm;
  final bool hasFlash;

  const NativeLensInfo({
    required this.id,
    required this.type,
    this.equivFocalMm = 26.0,
    this.hasFlash = true,
  });

  factory NativeLensInfo.fromMap(Map<dynamic, dynamic> map) {
    return NativeLensInfo(
      id: map['id']?.toString() ?? '0',
      type: map['type']?.toString() ?? 'wide_1x',
      equivFocalMm: (map['equivFocalMm'] as num?)?.toDouble() ?? 26.0,
      hasFlash: map['hasFlash'] as bool? ?? false,
    );
  }
}

class AISceneSuggestion {
  final String sceneName;
  final String tip;
  final double recommendedEv;
  final double contrastBoost;
  final double saturationBoost;
  final IconData icon;

  const AISceneSuggestion({
    required this.sceneName,
    required this.tip,
    required this.recommendedEv,
    required this.contrastBoost,
    required this.saturationBoost,
    required this.icon,
  });
}

class CapturedMediaItem {
  final String path;
  final bool isVideo;
  final bool isLivePhoto;
  final String? liveVideoPath;
  final DateTime createdAt;

  const CapturedMediaItem({
    required this.path,
    required this.isVideo,
    this.isLivePhoto = false,
    this.liveVideoPath,
    required this.createdAt,
  });
}
