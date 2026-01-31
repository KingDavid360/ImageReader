import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';

class _PreprocessRequest {
  final Uint8List imageBytes;
  const _PreprocessRequest(this.imageBytes);
}

class _PreprocessResponse {
  final List<List<List<List<double>>>> input;
  const _PreprocessResponse(this.input);
}

_PreprocessResponse _decodeAndPreprocess(_PreprocessRequest req) {
  final decoded = img.decodeImage(req.imageBytes);
  if (decoded == null) {
    throw StateError('Could not decode image');
  }
  return _PreprocessResponse(TFLiteHelper._preprocessImage(decoded));
}

class TFLiteHelper {
  static Interpreter? _interpreter;
  static List<String>? _labels;
  static bool _initialized = false;

  static const String modelPath = 'assets/models/waste_classifier.tflite';
  static const String labelsPath = 'assets/models/labels.txt';
  static const int inputSize = 224; // Teachable Machine default

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      // Load the TFLite model
      _interpreter = await Interpreter.fromAsset(modelPath);

      // Load labels
      final labelsData = await rootBundle.loadString(labelsPath);
      _labels = labelsData
          .split('\n')
          .where((label) => label.trim().isNotEmpty)
          .map((label) {
            // Remove numbers if Teachable Machine added them (e.g., "0 Plastic" → "Plastic")
            return label.replaceFirst(RegExp(r'^\d+\s+'), '').trim();
          })
          .toList();

      _initialized = true;
    } catch (e) {
      rethrow;
    }
  }

  static Future<String> classifyImage(File imageFile) async {
    if (!_initialized) {
      await initialize();
    }

    try {
      // Read + preprocess off the UI isolate to avoid "app hangs"
      final imageBytes = await imageFile.readAsBytes();
      final preprocessResult = await compute(
        _decodeAndPreprocess,
        _PreprocessRequest(imageBytes),
      );
      final input = preprocessResult.input;

      // Prepare output buffer
      final output = List.filled(
        1 * _labels!.length,
        0.0,
      ).reshape([1, _labels!.length]);

      // Run inference
      _interpreter!.run(input, output);

      // Get results
      final probabilities = output[0] as List<double>;

      // Find top prediction
      double maxProb = 0;
      int maxIndex = 0;
      for (int i = 0; i < probabilities.length; i++) {
        if (probabilities[i] > maxProb) {
          maxProb = probabilities[i];
          maxIndex = i;
        }
      }

      // Format result
      final confidence = (maxProb * 100).toStringAsFixed(1);
      final label = _labels![maxIndex];

      return '$label\n$confidence% confidence';
    } catch (e) {
      return 'Error: $e';
    }
  }

  static List<List<List<List<double>>>> _preprocessImage(img.Image image) {
    // Resize image to 224x224 (Teachable Machine standard)
    img.Image resizedImage = img.copyResize(
      image,
      width: inputSize,
      height: inputSize,
    );

    // Normalize to [0, 1] for Teachable Machine floating point models
    var input = List.generate(
      1,
      (b) => List.generate(
        inputSize,
        (y) => List.generate(inputSize, (x) {
          final pixel = resizedImage.getPixel(x, y);
          return [pixel.r / 255.0, pixel.g / 255.0, pixel.b / 255.0];
        }),
      ),
    );

    return input;
  }

  static void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _labels = null;
    _initialized = false;
  }
}
