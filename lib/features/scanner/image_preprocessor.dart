import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

class ImagePreprocessor {
  const ImagePreprocessor();

  Future<String?> enhanceForOcr(String sourcePath) async {
    try {
      final sourceFile = File(sourcePath);
      final bytes = await sourceFile.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      var enhanced = decoded;
      enhanced = _resizeForSmallText(enhanced);
      enhanced = img.grayscale(enhanced);
      enhanced = img.adjustColor(enhanced, contrast: 1.28, brightness: 1.04);

      final targetPath =
          '${Directory.systemTemp.path}/pokemon_ocr_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final targetFile = File(targetPath);
      await targetFile.writeAsBytes(img.encodeJpg(enhanced, quality: 96));
      return targetPath;
    } catch (e) {
      debugPrint('Image preprocessing skipped: $e');
      return null;
    }
  }

  img.Image _resizeForSmallText(img.Image image) {
    final shortestSide = math.min(image.width, image.height);
    if (shortestSide >= 1800) return image;

    final scale = 1800 / shortestSide;
    return img.copyResize(
      image,
      width: (image.width * scale).round(),
      height: (image.height * scale).round(),
      interpolation: img.Interpolation.cubic,
    );
  }
}
