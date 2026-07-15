import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrResult {
  const OcrResult({required this.text, required this.blocks});

  final String text;
  final List<String> blocks;
}

class OcrService {
  OcrService()
    : _recognizer = TextRecognizer(script: TextRecognitionScript.latin);

  final TextRecognizer _recognizer;

  Future<OcrResult> processInput(String path) async {
    final inputImage = InputImage.fromFilePath(path);
    final recognizedText = await _recognizer.processImage(inputImage);
    final blocks = recognizedText.blocks
        .map((block) => block.text.trim())
        .where((text) => text.isNotEmpty)
        .toList();

    return OcrResult(text: recognizedText.text, blocks: blocks);
  }

  Future<void> dispose() async {
    await _recognizer.close();
  }
}
