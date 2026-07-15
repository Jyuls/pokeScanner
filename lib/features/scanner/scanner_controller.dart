import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/text_normalizer.dart';
import 'camera_service.dart';
import 'ocr_service.dart';

class ScanReading {
  const ScanReading({
    required this.originalText,
    required this.normalizedText,
    required this.timestamp,
  });

  final String originalText;
  final String normalizedText;
  final DateTime timestamp;
}

class ScannerState {
  const ScannerState({
    required this.status,
    this.originalText = '',
    this.normalizedText = '',
    this.error,
    this.history = const [],
  });

  final String status;
  final String originalText;
  final String normalizedText;
  final String? error;
  final List<ScanReading> history;

  ScannerState copyWith({
    String? status,
    String? originalText,
    String? normalizedText,
    String? error,
    List<ScanReading>? history,
    bool clearError = false,
  }) {
    return ScannerState(
      status: status ?? this.status,
      originalText: originalText ?? this.originalText,
      normalizedText: normalizedText ?? this.normalizedText,
      error: clearError ? null : error ?? this.error,
      history: history ?? this.history,
    );
  }
}

class ScannerController extends Notifier<ScannerState> {
  ScannerController()
      : _cameraService = CameraService(),
        _ocrService = OcrService(),
        _normalizer = const TextNormalizer();

  final CameraService _cameraService;
  final OcrService _ocrService;
  final TextNormalizer _normalizer;
  bool _processing = false;
  bool _disposed = false;

  CameraService get cameraService => _cameraService;

  @override
  ScannerState build() {
    ref.onDispose(() {
      disposeResources();
    });
    return const ScannerState(status: 'Esperando carta');
  }

  Future<void> initialize() async {
    state = const ScannerState(status: 'Inicializando camara');
    await _cameraService.initialize();
    state = const ScannerState(status: 'Esperando carta');
    await _cameraService.startFrameAnalysis(_handleFrameMetrics);
  }

  void _handleFrameMetrics(CameraFrameMetrics metrics) {
    if (_processing) return;

    if (!metrics.cardDetected) {
      if (state.status != 'Esperando carta') {
        state = state.copyWith(status: 'Esperando carta', clearError: true);
      }
      return;
    }

    if (!metrics.stable || !metrics.focused) {
      if (state.status != 'Carta detectada') {
        state = state.copyWith(status: 'Carta detectada', clearError: true);
      }
      return;
    }

    captureAndRecognize();
  }

  Future<void> captureAndRecognize() async {
    if (!_cameraService.isInitialized || _processing) return;

    _processing = true;
    state = state.copyWith(status: 'Procesando OCR', clearError: true);
    final imagePath = await _cameraService.takePicture();
    if (imagePath == null || imagePath.isEmpty) {
      state = state.copyWith(
        status: 'Esperando carta',
        error: 'No se pudo capturar la imagen',
      );
      _processing = false;
      await _cameraService.startFrameAnalysis(_handleFrameMetrics);
      return;
    }

    try {
      final result = await _ocrService.processInput(imagePath);
      final normalized = _normalizer.normalize(result.text);
      _printOcrResultToConsole(
        originalText: result.text,
        normalizedText: normalized,
        blocks: result.blocks,
        source: result.source,
      );

      final reading = ScanReading(
        originalText: result.text,
        normalizedText: normalized,
        timestamp: DateTime.now(),
      );

      final newHistory = [reading, ...state.history].take(20).toList();
      state = state.copyWith(
        status: 'OCR completado',
        originalText: result.text,
        normalizedText: normalized,
        history: newHistory,
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(status: 'Error', error: e.toString());
    } finally {
      _processing = false;
      await _cameraService.startFrameAnalysis(_handleFrameMetrics);
    }
  }

  void _printOcrResultToConsole({
    required String originalText,
    required String normalizedText,
    required List<String> blocks,
    required String source,
  }) {
    debugPrint('----- Pokemon OCR result -----');
    debugPrint('Fuente OCR: $source');
    debugPrint('');
    debugPrint('Texto normalizado:');
    debugPrint(normalizedText.isEmpty ? '(sin texto)' : normalizedText);
    debugPrint('');
    debugPrint('Texto original:');
    debugPrint(originalText.isEmpty ? '(sin texto)' : originalText);
    debugPrint('');
    debugPrint('Bloques OCR:');
    if (blocks.isEmpty) {
      debugPrint('(sin bloques)');
    } else {
      for (var index = 0; index < blocks.length; index++) {
        debugPrint('${index + 1}. ${blocks[index]}');
      }
    }
    debugPrint('------------------------------');
  }

  Future<void> disposeResources() async {
    if (_disposed) return;
    _disposed = true;
    await _ocrService.dispose();
    await _cameraService.dispose();
  }
}

final scannerControllerProvider =
    NotifierProvider<ScannerController, ScannerState>(ScannerController.new);
