import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

class CameraFrameMetrics {
  const CameraFrameMetrics({
    required this.cardDetected,
    required this.stable,
    required this.focused,
  });

  final bool cardDetected;
  final bool stable;
  final bool focused;
}

class CameraService {
  CameraController? _controller;
  late List<CameraDescription> _cameras;
  bool _isInitialized = false;
  bool _isTakingPicture = false;
  bool _isStreaming = false;
  int? _lastSampleHash;
  DateTime? _stableSince;

  bool get isInitialized => _isInitialized;
  CameraController? get controller => _controller;

  Future<void> initialize() async {
    _cameras = await availableCameras();
    final camera = _cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras.first,
    );

    _controller = CameraController(
      camera,
      ResolutionPreset.veryHigh,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );
    await _controller!.initialize();
    try {
      await _controller!.setFocusPoint(const Offset(0.5, 0.5));
      await _controller!.setFocusMode(FocusMode.auto);
    } catch (e) {
      debugPrint('Camera focus setup skipped: $e');
    }
    try {
      await _controller!.setExposurePoint(const Offset(0.5, 0.5));
      await _controller!.setExposureMode(ExposureMode.auto);
    } catch (e) {
      debugPrint('Camera exposure setup skipped: $e');
    }
    _isInitialized = true;
  }

  Future<void> refocusCenter() async {
    if (_controller == null || !_controller!.value.isInitialized) return;

    try {
      await _controller!.setFocusPoint(const Offset(0.5, 0.5));
      await _controller!.setExposurePoint(const Offset(0.5, 0.5));
      await _controller!.setFocusMode(FocusMode.auto);
      await _controller!.setExposureMode(ExposureMode.auto);
    } catch (e) {
      debugPrint('Camera center refocus skipped: $e');
    }
  }

  Future<void> startFrameAnalysis(
    ValueChanged<CameraFrameMetrics> onMetrics,
  ) async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _controller!.value.isTakingPicture ||
        _controller!.value.isStreamingImages ||
        _isStreaming) {
      return;
    }

    try {
      _isStreaming = true;
      await _controller!.startImageStream((image) {
        final metrics = _analyzeLumaFrame(image);
        onMetrics(metrics);
      });
    } catch (e) {
      _isStreaming = false;
      debugPrint('Camera stream start skipped: $e');
    }
  }

  Future<void> stopFrameAnalysis() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        !_controller!.value.isStreamingImages) {
      _isStreaming = false;
      return;
    }

    try {
      await _controller!.stopImageStream();
    } catch (e) {
      debugPrint('Camera stream stop skipped: $e');
    } finally {
      _isStreaming = false;
    }
  }

  Future<String?> takePicture() async {
    if (_controller == null ||
        !_controller!.value.isInitialized ||
        _isTakingPicture) {
      return null;
    }

    _isTakingPicture = true;
    try {
      await stopFrameAnalysis();
      await refocusCenter();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final file = await _controller!.takePicture();
      return file.path;
    } catch (e) {
      debugPrint('Camera error: $e');
      return null;
    } finally {
      _isTakingPicture = false;
    }
  }

  Future<void> dispose() async {
    await stopFrameAnalysis();
    await _controller?.dispose();
    _controller = null;
    _isInitialized = false;
  }

  CameraFrameMetrics _analyzeLumaFrame(CameraImage image) {
    final plane = image.planes.first;
    final bytes = plane.bytes;
    final width = image.width;
    final height = image.height;
    final rowStride = plane.bytesPerRow;
    final left = (width * 0.25).round();
    final right = (width * 0.75).round();
    final top = (height * 0.18).round();
    final bottom = (height * 0.82).round();
    final step = math.max(6, width ~/ 80);

    var count = 0;
    var sum = 0.0;
    var sumSquares = 0.0;
    var edgeScore = 0.0;
    var sampleHash = 17;

    for (var y = top + step; y < bottom - step; y += step) {
      for (var x = left + step; x < right - step; x += step) {
        final index = y * rowStride + x;
        final value = bytes[index];
        final horizontal = (value - bytes[index + step]).abs();
        final vertical = (value - bytes[index + rowStride * step]).abs();

        count++;
        sum += value;
        sumSquares += value * value;
        edgeScore += horizontal + vertical;
        sampleHash = 31 * sampleHash + value;
      }
    }

    final mean = count == 0 ? 0.0 : sum / count;
    final variance = count == 0 ? 0.0 : (sumSquares / count) - (mean * mean);
    final averageEdge = count == 0 ? 0.0 : edgeScore / count;
    final cardDetected = variance > 250 && averageEdge > 7;
    final focused = averageEdge > 12;

    final diff = _lastSampleHash == null
        ? double.infinity
        : (sampleHash - _lastSampleHash!).abs() / count;
    _lastSampleHash = sampleHash;

    if (cardDetected && focused && diff < 1200) {
      _stableSince ??= DateTime.now();
    } else {
      _stableSince = null;
    }

    final stable = _stableSince != null &&
        DateTime.now().difference(_stableSince!) >=
            const Duration(milliseconds: 500);

    return CameraFrameMetrics(
      cardDetected: cardDetected,
      stable: stable,
      focused: focused,
    );
  }
}
