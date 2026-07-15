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
}

class ScannerController extends Notifier<ScannerState> {
  ScannerController()
    : _cameraService = CameraService(),
      _ocrService = OcrService(),
      _normalizer = const TextNormalizer();

  final CameraService _cameraService;
  final OcrService _ocrService;
  final TextNormalizer _normalizer;

  CameraService get cameraService => _cameraService;

  @override
  ScannerState build() => const ScannerState(status: 'Esperando carta');

  Future<void> initialize() async {
    state = const ScannerState(status: 'Inicializando cámara');
    await _cameraService.initialize();
    state = const ScannerState(status: 'Esperando carta');
  }

  Future<void> captureAndRecognize() async {
    if (!_cameraService.isInitialized) return;

    state = const ScannerState(status: 'Procesando OCR');
    final imagePath = await _cameraService.takePicture();
    if (imagePath == null || imagePath.isEmpty) {
      state = const ScannerState(
        status: 'Esperando carta',
        error: 'No se pudo capturar la imagen',
      );
      return;
    }

    try {
      final result = await _ocrService.processInput(imagePath);
      final normalized = _normalizer.normalize(result.text);
      final reading = ScanReading(
        originalText: result.text,
        normalizedText: normalized,
        timestamp: DateTime.now(),
      );

      final newHistory = [reading, ...state.history].take(20).toList();
      state = ScannerState(
        status: 'OCR completado',
        originalText: result.text,
        normalizedText: normalized,
        history: newHistory,
      );
    } catch (e) {
      state = ScannerState(
        status: 'Error',
        error: e.toString(),
        history: state.history,
      );
    }
  }

  Future<void> disposeResources() async {
    await _ocrService.dispose();
    await _cameraService.dispose();
  }
}

final scannerControllerProvider =
    NotifierProvider<ScannerController, ScannerState>(ScannerController.new);
