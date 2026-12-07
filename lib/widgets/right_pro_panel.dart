import 'package:flutter/material.dart';
import '../models/camera_models.dart';

class RightProPanel extends StatelessWidget {
  final CaptureMode mode;
  final double exposureValue;
  final double minExposure;
  final double maxExposure;
  final ValueChanged<double> onExposureChanged;
  final double contrast;
  final ValueChanged<double> onContrastChanged;
  final double saturation;
  final ValueChanged<double> onSaturationChanged;
  final CinemaLut selectedLut;
  final ValueChanged<CinemaLut> onLutChanged;
  final WhiteBalancePreset wbPreset;
  final ValueChanged<WhiteBalancePreset> onWbChanged;
  final bool manualFocus;
  final ValueChanged<bool> onManualFocusChanged;
  final int cinemaFps;
  final ValueChanged<int> onFpsChanged;
  final VoidCallback onSavePreset;
  final VoidCallback onClose;

  const RightProPanel({
    super.key,
    required this.mode,
    required this.exposureValue,
    required this.minExposure,
    required this.maxExposure,
    required this.onExposureChanged,
    required this.contrast,
    required this.onContrastChanged,
    required this.saturation,
    required this.onSaturationChanged,
    required this.selectedLut,
    required this.onLutChanged,
    required this.wbPreset,
    required this.onWbChanged,
    required this.manualFocus,
    required this.onManualFocusChanged,
    required this.cinemaFps,
    required this.onFpsChanged,
    required this.onSavePreset,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        width: 245,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.78),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24, width: 0.8),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white70, size: 18),
                    onPressed: onClose,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                  Text(
                    mode == CaptureMode.cinematic ? 'CINEMATIC STUDIO' : 'PRO CUSTOM',
                    style: const TextStyle(
                      color: Color(0xFF38BDF8),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildSlider(
                label: 'EV (${exposureValue.toStringAsFixed(1)})',
                value: exposureValue.clamp(minExposure, maxExposure),
                min: minExposure,
                max: maxExposure,
                onChanged: onExposureChanged,
              ),
              _buildSlider(
                label: 'Kontras (${contrast.toStringAsFixed(2)})',
                value: contrast,
                min: 0.7,
                max: 1.5,
                onChanged: onContrastChanged,
              ),
              _buildSlider(
                label: 'Saturasi (${saturation.toStringAsFixed(2)})',
                value: saturation,
                min: 0.5,
                max: 1.6,
                onChanged: onSaturationChanged,
              ),
              const SizedBox(height: 8),
              const Text('Color LUT', style: TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                runSpacing: 6,
                children: CinemaLut.values.map((lut) {
                  final active = lut == selectedLut;
                  return GestureDetector(
                    onTap: () => onLutChanged(lut),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFF38BDF8) : Colors.white12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        lut.label,
                        style: TextStyle(
                          color: active ? Colors.black : Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              const Text('White Balance', style: TextStyle(color: Colors.white70, fontSize: 11)),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 6,
                runSpacing: 6,
                children: WhiteBalancePreset.values.map((wb) {
                  final active = wb == wbPreset;
                  return GestureDetector(
                    onTap: () => onWbChanged(wb),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: active ? Colors.amber : Colors.white12,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        wb.label,
                        style: TextStyle(
                          color: active ? Colors.black : Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Text('Fokus Manual (Lock)', style: TextStyle(color: Colors.white70, fontSize: 11)),
                  const SizedBox(width: 8),
                  Switch.adaptive(
                    value: manualFocus,
                    activeColor: const Color(0xFF38BDF8),
                    onChanged: onManualFocusChanged,
                  ),
                ],
              ),
              if (mode == CaptureMode.cinematic || mode == CaptureMode.video) ...[
                const SizedBox(height: 4),
                const Text('FPS Video', style: TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [24, 30, 60].map((fps) {
                    final active = cinemaFps == fps;
                    return GestureDetector(
                      onTap: () => onFpsChanged(fps),
                      child: Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: active ? const Color(0xFFF43F5E) : Colors.white12,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          '${fps}fps',
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w600),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: onSavePreset,
                  icon: const Icon(Icons.bookmark_added_outlined, size: 15),
                  label: const Text('Simpan Preset', style: TextStyle(fontSize: 11)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1E293B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlider({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 2.5,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            activeTrackColor: const Color(0xFF38BDF8),
            inactiveTrackColor: Colors.white24,
            thumbColor: Colors.white,
          ),
          child: Slider(
            value: value,
            min: min < max ? min : 0,
            max: min < max ? max : 1,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
