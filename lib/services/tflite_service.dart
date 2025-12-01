import 'dart:typed_data';
import 'package:image/image.dart' as img;

Future<Map<String, dynamic>?> predictWeb(Uint8List bytes) async {
  if (_interpreter == null) return null;

  // Decode image
  img.Image? image = img.decodeImage(bytes);
  if (image == null) return null;

  // Resize
  img.Image resized = img.copyResize(image, width: 224, height: 224);

  // Convert to normalized float array
  var input = List.generate(1, (_) => List.generate(224, (y) => List.generate(224, (x) {
        var pixel = resized.getPixel(x, y); // Pixel object
        double r = pixel.r / 255.0;
        double g = pixel.g / 255.0;
        double b = pixel.b / 255.0;
        return [r, g, b];
      })),
  );

  // Prepare output buffer (example: 1x5 classes)
  var output = List.filled(1 * 5, 0.0).reshape([1, 5]); // 5 classes: Anthrax, CCPP, CLA, Footroot, Ringworm

  // Run inference
  _interpreter.run(input, output);

  // Find max confidence
  int maxIndex = 0;
  double maxValue = output[0][0];
  for (int i = 1; i < output[0].length; i++) {
    if (output[0][i] > maxValue) {
      maxValue = output[0][i];
      maxIndex = i;
    }
  }

  // Labels
  List<String> labels = ['Anthrax', 'CCPP', 'CLA', 'Footroot', 'Ringworm'];

  return {
    "label": labels[maxIndex],
    "confidence": (maxValue * 100).toStringAsFixed(2),
  };
}
