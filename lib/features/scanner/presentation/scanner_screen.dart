import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../scanner_controller.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(scannerControllerProvider.notifier).initialize(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scannerControllerProvider);
    final controller = ref.read(scannerControllerProvider.notifier);
    final cameraService = controller.cameraService;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokémon OCR Scanner'),
        actions: [
          IconButton(
            onPressed: () => controller.captureAndRecognize(),
            icon: const Icon(Icons.camera_alt),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 2,
            child: Stack(
              children: [
                if (cameraService.isInitialized)
                  CameraPreview(cameraService.controller!)
                else
                  const Center(child: CircularProgressIndicator()),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.black87,
            child: Row(
              children: [
                Chip(label: Text(state.status)),
                const SizedBox(width: 8),
                if (state.error != null)
                  Expanded(
                    child: Text(
                      state.error!,
                      style: const TextStyle(color: Colors.redAccent),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Texto original:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.originalText.isEmpty
                        ? 'Sin lectura aún'
                        : state.originalText,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Texto normalizado:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    state.normalizedText.isEmpty
                        ? 'Sin lectura aún'
                        : state.normalizedText,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Historial:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  ...state.history
                      .take(10)
                      .map(
                        (entry) => ListTile(
                          dense: true,
                          title: Text(entry.normalizedText),
                          subtitle: Text(entry.timestamp.toString()),
                        ),
                      ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
