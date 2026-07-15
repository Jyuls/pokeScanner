import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import 'image_preprocessor.dart';

class OcrResult {
  const OcrResult({
    required this.text,
    required this.blocks,
    required this.source,
  });

  final String text;
  final List<String> blocks;
  final String source;
}

class OcrService {
  OcrService()
      : _recognizer = TextRecognizer(script: TextRecognitionScript.latin),
        _preprocessor = const ImagePreprocessor();

  final TextRecognizer _recognizer;
  final ImagePreprocessor _preprocessor;

  Future<OcrResult> processInput(String path) async {
    final original = await _processPath(path, source: 'original');
    final enhancedPath = await _preprocessor.enhanceForOcr(path);
    if (enhancedPath == null) return original;

    final enhanced = await _processPath(enhancedPath, source: 'enhanced');
    return _scoreResult(enhanced) >= _scoreResult(original)
        ? enhanced
        : original;
  }

  Future<OcrResult> _processPath(String path, {required String source}) async {
    final inputImage = InputImage.fromFilePath(path);
    final recognizedText = await _recognizer.processImage(inputImage);
    final blocks = recognizedText.blocks
        .map((block) => block.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    return OcrResult(text: recognizedText.text, blocks: blocks, source: source);
  }

  int _scoreResult(OcrResult result) {
    var score = result.text.trim().length;
    if (RegExp(r'\b[0-9OoIl|S]{1,3}\s*/\s*[0-9OoIl|S]{1,3}\b')
        .hasMatch(result.text)) {
      score += 80;
    }
    if (RegExp(r'\b[A-Z]{2,4}\s*[A-Z]{0,2}\s+[0-9OoIl|S]{1,3}\s*/')
        .hasMatch(result.text)) {
      score += 50;
    }
    score += result.blocks.length * 8;
    return score;
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
