import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_settings.dart';
import '../models/camera_models.dart';
import '../services/ai_scene_engine.dart';
import '../services/native_camera_bridge.dart';
import '../services/permission_service.dart';
import '../widgets/grid_overlay_painter.dart';
import '../widgets/right_pro_panel.dart';
import 'gallery_preview_screen.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen> with WidgetsBindingObserver {
  List<CameraDescription> _cameras = [];
  List<NativeLensInfo> _nativeLenses = [];
  CameraController? _controller;

  bool _permissionsGranted = false;
  bool _permanentlyDenied = false;
  List<String> _missingPerms = [];
  bool _isInitializing = true;

  CaptureMode _mode = CaptureMode.ai;
  FlashMode _flashMode = FlashMode.auto;
  GridOverlayType _gridType = GridOverlayType.ruleOfThirds;
  AspectRatioMode _aspectRatio = AspectRatioMode.ratio4x3;
  CinemaLut _selectedLut = CinemaLut.natural;
  WhiteBalancePreset _wbPreset = WhiteBalancePreset.auto;

  double _currentZoom = 1.0;
  double _minZoom = 1.0;
  double _maxZoom = 8.0;
  String _activeZoomLabel = '1x';
  int _selectedCameraIndex = 0;

  bool _showProPanel = false;
  double _exposureValue = 0.0;
  double _minExposure = -2.0;
  double _maxExposure = 2.0;
  double _contrast = 1.0;
  double _saturation = 1.0;
  bool _manualFocus = false;
  int _cinemaFps = 24;
  int _timerSeconds = 0;
  int _countdown = 0;

  bool _isRecording = false;
  bool _isCapturing = false;
  Duration _recordDuration = Duration.zero;
  Timer? _recordTimer;
  CapturedMediaItem? _lastMedia;

  AISceneSuggestion _aiScene = const AISceneSuggestion(
    sceneName: 'AI Smart Balanced',
    tip: 'Siap memotret',
    recommendedEv: 0.0,
    contrastBoost: 1.05,
    saturationBoost: 1.08,
    icon: Icons.auto_awesome,
  );
  DateTime _lastAiAnalysis = DateTime.fromMillisecondsSinceEpoch(0);
  bool _isStreamingAi = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadSavedPreset();
    _bootstrapCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _recordTimer?.cancel();
    _stopAiStream();
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _stopAiStream();
      ctrl.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCameraController(_selectedCameraIndex);
    }
  }

  Future<void> _loadSavedPreset() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _contrast = prefs.getDouble('pro_contrast') ?? 1.0;
      _saturation = prefs.getDouble('pro_saturation') ?? 1.0;
      _cinemaFps = prefs.getInt('cinema_fps') ?? 24;
      final lutIndex = prefs.getInt('cinema_lut') ?? 0;
      if (lutIndex >= 0 && lutIndex < CinemaLut.values.length) {
        _selectedLut = CinemaLut.values[lutIndex];
      }
    });
  }

  Future<void> _savePreset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pro_contrast', _contrast);
    await prefs.setDouble('pro_saturation', _saturation);
    await prefs.setInt('cinema_fps', _cinemaFps);
    await prefs.setInt('cinema_lut', _selectedLut.index);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Preset Pro & Cinematic tersimpan'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _bootstrapCamera() async {
    setState(() => _isInitializing = true);
    final perm = await PermissionService.requestAllRealPermissions();
    if (!perm.granted) {
      setState(() {
        _permissionsGranted = false;
        _permanentlyDenied = perm.permanentlyDenied;
        _missingPerms = perm.missingPermissions;
        _isInitializing = false;
      });
      return;
    }

    _permissionsGranted = true;
    _cameras = await availableCameras();
    _nativeLenses = await NativeCameraBridge.getAvailableLenses();

    if (_cameras.isNotEmpty) {
      final backIdx = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      _selectedCameraIndex = backIdx >= 0 ? backIdx : 0;
      await _initCameraController(_selectedCameraIndex);
    }
    if (mounted) setState(() => _isInitializing = false);
  }

  Future<void> _initCameraController(int index) async {
    if (_cameras.isEmpty) return;
    await _stopAiStream();
    await _controller?.dispose();

    final desc = _cameras[index];
    final controller = CameraController(
      desc,
      ResolutionPreset.max,
      enableAudio: true,
      imageFormatGroup: Platform.isAndroid ? ImageFormatGroup.yuv420 : ImageFormatGroup.bgra8888,
    );

    _controller = controller;
    try {
      await controller.initialize();
      _minZoom = await controller.getMinZoomLevel();
      _maxZoom = await controller.getMaxZoomLevel();
      _minExposure = await controller.getMinExposureOffset();
      _maxExposure = await controller.getMaxExposureOffset();
      _currentZoom = 1.0.clamp(_minZoom, _maxZoom);
      await controller.setZoomLevel(_currentZoom);
      await controller.setFlashMode(_flashMode);

      if (_mode == CaptureMode.ai) {
        _startAiStream();
      }
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
    if (mounted) setState(() {});
  }

  void _startAiStream() {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized || _isStreamingAi) return;
    if (ctrl.value.isRecordingVideo) return;
    try {
      _isStreamingAi = true;
      ctrl.startImageStream((CameraImage img) {
        final now = DateTime.now();
        if (now.difference(_lastAiAnalysis).inMilliseconds < 900) return;
        _lastAiAnalysis = now;
        final suggestion = AISceneEngine.analyzeCameraImage(img);
        if (mounted && suggestion.sceneName != _aiScene.sceneName) {
          setState(() => _aiScene = suggestion);
        }
      });
    } catch (_) {
      _isStreamingAi = false;
    }
  }

  Future<void> _stopAiStream() async {
    final ctrl = _controller;
    if (ctrl != null && _isStreamingAi && ctrl.value.isStreamingImages) {
      try {
        await ctrl.stopImageStream();
      } catch (_) {}
    }
    _isStreamingAi = false;
  }

  Future<void> _switchZoomPreset(String label, double targetZoom) async {
    _activeZoomLabel = label;

    if (label == '0.5x') {
      final ultraWideNative = _nativeLenses.where((l) => l.type == 'ultrawide_0.5x').toList();
      if (ultraWideNative.isNotEmpty) {
        final uwId = ultraWideNative.first.id;
        final camIdx = _cameras.indexWhere((c) => c.name == uwId);
        if (camIdx >= 0 && camIdx != _selectedCameraIndex) {
          _selectedCameraIndex = camIdx;
          await _initCameraController(camIdx);
          return;
        }
      }
      final ctrl = _controller;
      if (ctrl != null && ctrl.value.isInitialized) {
        final z = _minZoom < 1.0 ? _minZoom : 1.0;
        _currentZoom = z;
        await ctrl.setZoomLevel(z);
        setState(() {});
        return;
      }
    } else {
      final mainBack = _cameras.indexWhere((c) => c.lensDirection == CameraLensDirection.back);
      if (mainBack >= 0 && _selectedCameraIndex != mainBack) {
        _selectedCameraIndex = mainBack;
        await _initCameraController(mainBack);
      }
      final ctrl = _controller;
      if (ctrl != null && ctrl.value.isInitialized) {
        final z = targetZoom.clamp(_minZoom, _maxZoom);
        _currentZoom = z;
        await ctrl.setZoomLevel(z);
      }
    }
    setState(() {});
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2) return;
    final currentDir = _cameras[_selectedCameraIndex].lensDirection;
    final nextDir = currentDir == CameraLensDirection.back
        ? CameraLensDirection.front
        : CameraLensDirection.back;
    final nextIdx = _cameras.indexWhere((c) => c.lensDirection == nextDir);
    if (nextIdx >= 0) {
      _selectedCameraIndex = nextIdx;
      _activeZoomLabel = '1x';
      await _initCameraController(nextIdx);
    }
  }

  Future<void> _onShutterPressed() async {
    if (_isCapturing) return;

    if (_mode == CaptureMode.video || _mode == CaptureMode.cinematic) {
      await _toggleVideoRecording();
      return;
    }

    if (_timerSeconds > 0) {
      for (int s = _timerSeconds; s > 0; s--) {
        if (!mounted) return;
        setState(() => _countdown = s);
        await Future.delayed(const Duration(seconds: 1));
      }
      if (mounted) setState(() => _countdown = 0);
    }

    if (_mode == CaptureMode.fotoLive) {
      await _captureFotoLive();
    } else {
      await _captureStillPhoto();
    }
  }

  Future<void> _captureStillPhoto() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    setState(() => _isCapturing = true);
    try {
      await _stopAiStream();
      final xfile = await ctrl.takePicture();
      final processedPath = await AISceneEngine.processCapturedPhoto(
        inputPath: xfile.path,
        applyAiEnhance: _mode == CaptureMode.ai,
        lut: _selectedLut,
        aspectRatio: _aspectRatio,
        contrastCustom: _contrast,
        saturationCustom: _saturation,
      );

      await Gal.putImage(processedPath, album: AppSettings.appName);
      if (mounted) {
        setState(() {
          _lastMedia = CapturedMediaItem(
            path: processedPath,
            isVideo: false,
            createdAt: DateTime.now(),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Foto tersimpan ke Galeri'), duration: Duration(seconds: 1)),
        );
      }
    } catch (e) {
      debugPrint('Capture error: $e');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
      if (_mode == CaptureMode.ai) _startAiStream();
    }
  }

  Future<void> _captureFotoLive() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;
    setState(() => _isCapturing = true);
    try {
      await _stopAiStream();
      await ctrl.startVideoRecording();
      await Future.delayed(const Duration(milliseconds: 1500));
      final liveClip = await ctrl.stopVideoRecording();
      final still = await ctrl.takePicture();

      final processedPath = await AISceneEngine.processCapturedPhoto(
        inputPath: still.path,
        applyAiEnhance: true,
        lut: _selectedLut,
        aspectRatio: _aspectRatio,
        contrastCustom: _contrast,
        saturationCustom: _saturation,
      );

      await Gal.putImage(processedPath, album: AppSettings.appName);
      await Gal.putVideo(liveClip.path, album: AppSettings.appName);

      if (mounted) {
        setState(() {
          _lastMedia = CapturedMediaItem(
            path: processedPath,
            isVideo: false,
            isLivePhoto: true,
            liveVideoPath: liveClip.path,
            createdAt: DateTime.now(),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('FotoLive tersimpan (Foto + Klip Gerak)'), duration: Duration(seconds: 2)),
        );
      }
    } catch (e) {
      debugPrint('FotoLive error: $e');
    } finally {
      if (mounted) setState(() => _isCapturing = false);
    }
  }

  Future<void> _toggleVideoRecording() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) return;

    if (_isRecording) {
      _recordTimer?.cancel();
      final file = await ctrl.stopVideoRecording();
      await Gal.putVideo(file.path, album: AppSettings.appName);
      if (mounted) {
        setState(() {
          _isRecording = false;
          _recordDuration = Duration.zero;
          _lastMedia = CapturedMediaItem(
            path: file.path,
            isVideo: true,
            createdAt: DateTime.now(),
          );
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Video tersimpan ke Galeri'), duration: Duration(seconds: 2)),
        );
      }
    } else {
      await _stopAiStream();
      await ctrl.startVideoRecording();
      setState(() {
        _isRecording = true;
        _recordDuration = Duration.zero;
      });
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordDuration += const Duration(seconds: 1));
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitializing) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF38BDF8))),
      );
    }

    if (!_permissionsGranted) {
      return _buildPermissionGate();
    }

    final ctrl = _controller;
    if (ctrl == null || !ctrl.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Text('Kamera tidak tersedia di perangkat ini', style: TextStyle(color: Colors.white70)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            GestureDetector(
              onTapUp: (details) async {
                final box = context.findRenderObject() as RenderBox?;
                if (box == null) return;
                final offset = Offset(
                  details.localPosition.dx / box.size.width,
                  details.localPosition.dy / box.size.height,
                );
                try {
                  await ctrl.setFocusPoint(offset);
                  await ctrl.setExposurePoint(offset);
                } catch (_) {}
              },
              child: ColorFiltered(
                colorFilter: _selectedLut.colorFilter,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1 / ctrl.value.aspectRatio,
                    child: CameraPreview(ctrl),
                  ),
                ),
              ),
            ),

            if (_aspectRatio == AspectRatioMode.cinema239 || _mode == CaptureMode.cinematic)
              _buildCinemaLetterbox(),

            GridOverlayWidget(type: _gridType),

            Positioned(
              top: 12,
              right: 14,
              left: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (_isRecording)
                        Container(
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.redAccent,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            'REC ${_recordDuration.inMinutes.toString().padLeft(2, '0')}:${(_recordDuration.inSeconds % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                      if (_mode == CaptureMode.ai)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF38BDF8).withOpacity(0.6)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(_aiScene.icon, color: const Color(0xFF38BDF8), size: 14),
                              const SizedBox(width: 6),
                              Text(
                                _aiScene.sceneName,
                                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),

            Positioned(
              right: 12,
              top: 66,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                decoration: BoxDecoration(
                  color: Colors.black45,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _railIcon(
                      icon: _flashMode == FlashMode.off
                          ? Icons.flash_off
                          : _flashMode == FlashMode.auto
                              ? Icons.flash_auto
                              : Icons.flash_on,
                      label: 'Flash',
                      active: _flashMode != FlashMode.off,
                      onTap: () async {
                        final next = _flashMode == FlashMode.auto
                            ? FlashMode.always
                            : _flashMode == FlashMode.always
                                ? FlashMode.off
                                : FlashMode.auto;
                        await ctrl.setFlashMode(next);
                        setState(() => _flashMode = next);
                      },
                    ),
                    _railIcon(
                      icon: Icons.grid_on,
                      label: 'Grid',
                      active: _gridType != GridOverlayType.none,
                      onTap: () {
                        final nextIdx = (_gridType.index + 1) % GridOverlayType.values.length;
                        setState(() => _gridType = GridOverlayType.values[nextIdx]);
                      },
                    ),
                    _railIcon(
                      icon: Icons.aspect_ratio,
                      label: _aspectRatio == AspectRatioMode.cinema239 ? '2.39:1' : 'Rasio',
                      active: _aspectRatio != AspectRatioMode.ratio4x3,
                      onTap: () {
                        final nextIdx = (_aspectRatio.index + 1) % AspectRatioMode.values.length;
                        setState(() => _aspectRatio = AspectRatioMode.values[nextIdx]);
                      },
                    ),
                    _railIcon(
                      icon: Icons.timer,
                      label: _timerSeconds == 0 ? 'Timer' : '${_timerSeconds}s',
                      active: _timerSeconds > 0,
                      onTap: () {
                        setState(() {
                          _timerSeconds = _timerSeconds == 0 ? 3 : (_timerSeconds == 3 ? 5 : 0);
                        });
                      },
                    ),
                    _railIcon(
                      icon: Icons.tune,
                      label: 'Pro',
                      active: _showProPanel,
                      onTap: () => setState(() => _showProPanel = !_showProPanel),
                    ),
                  ],
                ),
              ),
            ),

            if (_showProPanel)
              RightProPanel(
                mode: _mode,
                exposureValue: _exposureValue,
                minExposure: _minExposure,
                maxExposure: _maxExposure,
                onExposureChanged: (v) async {
                  _exposureValue = v;
                  await ctrl.setExposureOffset(v);
                  setState(() {});
                },
                contrast: _contrast,
                onContrastChanged: (v) => setState(() => _contrast = v),
                saturation: _saturation,
                onSaturationChanged: (v) => setState(() => _saturation = v),
                selectedLut: _selectedLut,
                onLutChanged: (lut) => setState(() => _selectedLut = lut),
                wbPreset: _wbPreset,
                onWbChanged: (wb) => setState(() => _wbPreset = wb),
                manualFocus: _manualFocus,
                onManualFocusChanged: (val) async {
                  _manualFocus = val;
                  await ctrl.setFocusMode(val ? FocusMode.locked : FocusMode.auto);
                  setState(() {});
                },
                cinemaFps: _cinemaFps,
                onFpsChanged: (fps) => setState(() => _cinemaFps = fps),
                onSavePreset: _savePreset,
                onClose: () => setState(() => _showProPanel = false),
              ),

            if (_countdown > 0)
              Center(
                child: Text(
                  '$_countdown',
                  style: const TextStyle(color: Colors.white, fontSize: 84, fontWeight: FontWeight.bold),
                ),
              ),

            Positioned(
              left: 0,
              right: 0,
              bottom: 12,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _zoomPill('0.5x', 0.5),
                        const SizedBox(width: 8),
                        _zoomPill('1x', 1.0),
                        const SizedBox(width: 8),
                        _zoomPill('2x', 2.0),
                        const SizedBox(width: 8),
                        _zoomPill('5x', 5.0),
                      ],
                    ),
                  ),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        _modeTab(CaptureMode.ai, 'AI CAM'),
                        _modeTab(CaptureMode.photo, 'FOTO'),
                        _modeTab(CaptureMode.fotoLive, 'FOTOLIVE'),
                        _modeTab(CaptureMode.video, 'VIDEO'),
                        _modeTab(CaptureMode.cinematic, 'CINEMATIC'),
                        _modeTab(CaptureMode.pro, 'PRO'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (_lastMedia != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GalleryPreviewScreen(item: _lastMedia!),
                                ),
                              );
                            }
                          },
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white12,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white38),
                              image: _lastMedia != null && !_lastMedia!.isVideo
                                  ? DecorationImage(
                                      image: FileImage(File(_lastMedia!.path)),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                            child: _lastMedia == null
                                ? const Icon(Icons.photo_library_outlined, color: Colors.white70, size: 22)
                                : (_lastMedia!.isVideo
                                    ? const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 26)
                                    : null),
                          ),
                        ),

                        GestureDetector(
                          onTap: _onShutterPressed,
                          child: Container(
                            width: 74,
                            height: 74,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3.5),
                            ),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              decoration: BoxDecoration(
                                color: (_mode == CaptureMode.video || _mode == CaptureMode.cinematic)
                                    ? (_isRecording ? Colors.red : const Color(0xFFF43F5E))
                                    : (_mode == CaptureMode.fotoLive ? Colors.amber : Colors.white),
                                shape: _isRecording ? BoxShape.rectangle : BoxShape.circle,
                                borderRadius: _isRecording ? BorderRadius.circular(10) : null,
                              ),
                            ),
                          ),
                        ),

                        IconButton(
                          onPressed: _flipCamera,
                          icon: const Icon(Icons.cameraswitch_rounded, color: Colors.white, size: 30),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.white12,
                            padding: const EdgeInsets.all(10),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _railIcon({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            Icon(icon, color: active ? const Color(0xFF38BDF8) : Colors.white, size: 21),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: active ? const Color(0xFF38BDF8) : Colors.white70,
                fontSize: 9,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _zoomPill(String label, double zoom) {
    final active = _activeZoomLabel == label;
    return GestureDetector(
      onTap: () => _switchZoomPreset(label, zoom),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF38BDF8) : Colors.black54,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? const Color(0xFF38BDF8) : Colors.white24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? Colors.black : Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _modeTab(CaptureMode target, String label) {
    final active = _mode == target;
    return GestureDetector(
      onTap: () {
        setState(() {
          _mode = target;
          if (target == CaptureMode.pro || target == CaptureMode.cinematic) {
            _showProPanel = true;
          }
        });
        if (target == CaptureMode.ai) {
          _startAiStream();
        } else {
          _stopAiStream();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(left: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.white.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFF38BDF8) : Colors.white60,
            fontSize: 12,
            fontWeight: active ? FontWeight.bold : FontWeight.w500,
            letterSpacing: 0.6,
          ),
        ),
      ),
    );
  }

  Widget _buildCinemaLetterbox() {
    return IgnorePointer(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(height: 54, color: Colors.black.withOpacity(0.85)),
          Container(height: 78, color: Colors.black.withOpacity(0.85)),
        ],
      ),
    );
  }

  Widget _buildPermissionGate() {
    return Scaffold(
      backgroundColor: const Color(0xFF0C0E12),
      body: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Image.asset(AppSettings.logoAssetPath, width: 72, height: 72),
            const SizedBox(height: 18),
            const Text(
              'Izin Perangkat Diperlukan',
              textAlign: TextAlign.right,
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              '${AppSettings.appName} memerlukan izin nyata untuk: ${_missingPerms.join(', ')}.',
              textAlign: TextAlign.right,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _permanentlyDenied ? openAppSettings : _bootstrapCamera,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF38BDF8),
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: Text(
                _permanentlyDenied ? 'Buka Pengaturan Aplikasi' : 'Izinkan Kamera & Galeri',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
