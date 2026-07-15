import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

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
  void dispose() {
    ref.read(scannerControllerProvider.notifier).disposeResources();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(scannerControllerProvider);
    final controller = ref.read(scannerControllerProvider.notifier);
    final cameraService = controller.cameraService;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pokemon OCR Scanner'),
        actions: [
          IconButton(
            tooltip: 'Capturar',
            onPressed: controller.captureAndRecognize,
            icon: const Icon(Icons.camera_alt),
          ),
          IconButton(
            tooltip: 'Copiar texto',
            onPressed: state.originalText.isEmpty && state.normalizedText.isEmpty
                ? null
                : () => _copyReading(context, state),
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 5,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (cameraService.isInitialized)
                  _CameraPreview(controller: cameraService.controller!)
                else
                  const Center(child: CircularProgressIndicator()),
                const _GuideFrame(),
                Align(
                  alignment: Alignment.bottomCenter,
                  child: _StatusBar(status: state.status, error: state.error),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 6,
            child: DefaultTabController(
              length: 3,
              child: Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Normalizado'),
                      Tab(text: 'Original'),
                      Tab(text: 'Historial'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _TextPanel(
                          title: 'Texto normalizado:',
                          text: state.normalizedText,
                        ),
                        _TextPanel(
                          title: 'Texto original:',
                          text: state.originalText,
                        ),
                        _HistoryPanel(history: state.history),
                      ],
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

  Future<void> _copyReading(BuildContext context, ScannerState state) async {
    final text = [
      'Texto original:',
      state.originalText,
      '',
      'Texto normalizado:',
      state.normalizedText,
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Texto copiado')),
    );
  }
}

class _CameraPreview extends StatelessWidget {
  const _CameraPreview({required this.controller});

  final CameraController controller;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final previewSize = controller.value.previewSize;
        if (previewSize == null) {
          return CameraPreview(controller);
        }

        final previewAspectRatio = previewSize.height / previewSize.width;
        final widgetAspectRatio = constraints.maxWidth / constraints.maxHeight;
        final scale = previewAspectRatio / widgetAspectRatio;

        return ClipRect(
          child: Transform.scale(
            scale: scale < 1 ? 1 / scale : scale,
            child: Center(
              child: AspectRatio(
                aspectRatio: previewAspectRatio,
                child: CameraPreview(controller),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GuideFrame extends StatelessWidget {
  const _GuideFrame();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AspectRatio(
        aspectRatio: 2.5 / 3.5,
        child: FractionallySizedBox(
          widthFactor: 0.93,
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white, width: 2),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusBar extends StatelessWidget {
  const _StatusBar({required this.status, this.error});

  final String status;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.black87,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Text(
        error == null ? status : '$status: $error',
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _TextPanel extends StatelessWidget {
  const _TextPanel({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SelectableText(
            text.isEmpty ? 'Sin lectura aun' : text,
            style: const TextStyle(fontFamily: 'monospace', height: 1.35),
          ),
        ],
      ),
    );
  }
}

class _HistoryPanel extends StatelessWidget {
  const _HistoryPanel({required this.history});

  final List<ScanReading> history;

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return const Center(child: Text('Sin lecturas aun'));
    }

    final timeFormat = DateFormat('HH:mm:ss');
    return ListView.separated(
      padding: const EdgeInsets.all(8),
      itemCount: history.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final entry = history[index];
        return ListTile(
          dense: true,
          title: Text(
            entry.normalizedText.isEmpty ? '(sin texto)' : entry.normalizedText,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(timeFormat.format(entry.timestamp)),
        );
      },
    );
  }
}
