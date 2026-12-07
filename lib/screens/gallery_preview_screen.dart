import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models/camera_models.dart';

class GalleryPreviewScreen extends StatefulWidget {
  final CapturedMediaItem item;
  const GalleryPreviewScreen({super.key, required this.item});

  @override
  State<GalleryPreviewScreen> createState() => _GalleryPreviewScreenState();
}

class _GalleryPreviewScreenState extends State<GalleryPreviewScreen> {
  VideoPlayerController? _videoController;
  bool _playingLive = false;

  @override
  void initState() {
    super.initState();
    final targetVideo = widget.item.isVideo
        ? widget.item.path
        : widget.item.liveVideoPath;
    if (targetVideo != null && File(targetVideo).existsSync()) {
      _videoController = VideoPlayerController.file(File(targetVideo))
        ..initialize().then((_) {
          if (mounted) {
            setState(() {});
            if (widget.item.isVideo) {
              _videoController?.setLooping(true);
              _videoController?.play();
            }
          }
        });
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            if (widget.item.isLivePhoto)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber),
                ),
                child: const Text(
                  'LIVE • Tekan Lama',
                  style: TextStyle(color: Colors.amber, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      ),
      body: Center(
        child: GestureDetector(
          onLongPressStart: (_) {
            if (widget.item.isLivePhoto && _videoController != null) {
              setState(() => _playingLive = true);
              _videoController!.seekTo(Duration.zero);
              _videoController!.play();
            }
          },
          onLongPressEnd: (_) {
            if (widget.item.isLivePhoto && _videoController != null) {
              _videoController!.pause();
              setState(() => _playingLive = false);
            }
          },
          child: (widget.item.isVideo || _playingLive) &&
                  _videoController != null &&
                  _videoController!.value.isInitialized
              ? AspectRatio(
                  aspectRatio: _videoController!.value.aspectRatio,
                  child: VideoPlayer(_videoController!),
                )
              : Image.file(
                  File(widget.item.path),
                  fit: BoxFit.contain,
                ),
        ),
      ),
    );
  }
}
