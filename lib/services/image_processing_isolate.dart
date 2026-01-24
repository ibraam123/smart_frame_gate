
import 'package:image/image.dart' as img;
import '../models/document_scan_options.dart';

Future<img.Image> processImageIsolate(Map<String, dynamic> params) async {
  try {
    final img.Image image = params['image'] as img.Image;
    final DocumentScanOptions options = params['options'] as DocumentScanOptions;

    img.Image processed = image.clone();

    if (options.cropToContent || options.deskew) {
      processed = img.grayscale(processed);
    }

    if (options.cropToContent) {
      final documentMask = _detectDocumentEdges(processed);
      if (documentMask != null) {
        final rect = _findBoundingBox(documentMask);
        if (rect.isValid) {
          processed = img.copyCrop(
            image,
            x: rect.x,
            y: rect.y,
            width: rect.width,
            height: rect.height,
          );
        }
      }
    }


    if (options.enhanceContrast) {
      processed = _enhanceContrast(processed);
    }

    if (options.applyThreshold) {
      processed = _applySmartThreshold(processed);
    }

    if (options.enhanceContrast || options.applyThreshold) {
      processed = _sharpenImage(processed);
    }

    return processed;
  } catch (e) {
    print('Image isolate error: $e');
    return params['image'] as img.Image;
  }
}

// ========== HELPER FUNCTIONS ==========

class _Rect {
  final int x, y, width, height;
  _Rect(this.x, this.y, this.width, this.height);
  bool get isValid => width > 10 && height > 10;
}

_Rect _findBoundingBox(img.Image image) {
  final w = image.width;
  final h = image.height;

  final edges = img.gaussianBlur(image, radius: 2);
  final sobel = img.sobel(edges);

  int minX = w, minY = h, maxX = 0, maxY = 0;
  bool foundEdge = false;

  for (final pixel in sobel) {
    if (pixel.r > 40) {
      foundEdge = true;
      if (pixel.x < minX) minX = pixel.x;
      if (pixel.y < minY) minY = pixel.y;
      if (pixel.x > maxX) maxX = pixel.x;
      if (pixel.y > maxY) maxY = pixel.y;
    }
  }

  if (!foundEdge) return _Rect(0, 0, w, h);

  final paddingX = ((maxX - minX) * 0.1).toInt();
  final paddingY = ((maxY - minY) * 0.1).toInt();

  minX = (minX - paddingX).clamp(0, w - 1);
  minY = (minY - paddingY).clamp(0, h - 1);
  maxX = (maxX + paddingX).clamp(0, w - 1);
  maxY = (maxY + paddingY).clamp(0, h - 1);

  return _Rect(minX, minY, maxX - minX, maxY - minY);
}

img.Image? _detectDocumentEdges(img.Image image) {
  final blurred = img.gaussianBlur(image, radius: 3);
  final edges = img.sobel(blurred);

  final threshold = _otsuThreshold(edges);
  // In v4, use the Image constructor with proper parameters
  final binary = img.Image(width: edges.width, height: edges.height);

  for (final pixel in edges) {
    final value = pixel.r > threshold ? 255 : 0;
    // Use setPixelRgb for simplicity
    binary.setPixelRgb(pixel.x, pixel.y, value, value, value);
  }

  return _morphologicalClose(binary, radius: 3);
}

img.Image _enhanceContrast(img.Image image) {
  img.Image gray = image.numChannels == 1 ? image.clone() : img.grayscale(image);

  gray = img.adjustColor(
    gray,
    contrast: 1.5,
    gamma: 1,
    exposure: 1.1,
  );


  return gray;
}

img.Image _applySmartThreshold(img.Image image) {
  img.Image gray = image.numChannels == 1 ? image.clone() : img.grayscale(image);
  final adaptive = img.Image(width: gray.width, height: gray.height);
  final blockSize = 31;
  final c = 10;

  for (int y = 0; y < gray.height; y++) {
    for (int x = 0; x < gray.width; x++) {
      double sum = 0;
      int count = 0;

      for (int dy = -blockSize ~/ 2; dy <= blockSize ~/ 2; dy++) {
        for (int dx = -blockSize ~/ 2; dx <= blockSize ~/ 2; dx++) {
          final nx = x + dx;
          final ny = y + dy;
          if (nx >= 0 && nx < gray.width && ny >= 0 && ny < gray.height) {
            sum += gray.getPixel(nx, ny).r;
            count++;
          }
        }
      }

      final mean = sum / count;
      final pixelVal = gray.getPixel(x, y).r;
      final value = pixelVal > (mean - c) ? 255 : 0;

      adaptive.setPixelRgb(x, y, value, value, value);
    }
  }

  return _removeNoise(adaptive);
}

img.Image _sharpenImage(img.Image image) {
  // Parameter is 'filter' now, not 'kernel'
  return img.convolution(
    image,
    filter: [
      -0.5, -1.0, -0.5,
      -1.0,  7.0, -1.0,
      -0.5, -1.0, -0.5,
    ],
  );
}


img.Image _morphologicalClose(img.Image image, {int radius = 2}) {
  var dilated = _morphologicalDilate(image, radius: radius);
  return _morphologicalErode(dilated, radius: radius);
}

img.Image _morphologicalDilate(img.Image image, {int radius = 2}) {
  final result = img.Image(width: image.width, height: image.height);

  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      num maxValue = 0;
      for (int dy = -radius; dy <= radius; dy++) {
        for (int dx = -radius; dx <= radius; dx++) {
          final nx = (x + dx).clamp(0, image.width - 1);
          final ny = (y + dy).clamp(0, image.height - 1);
          final value = image.getPixel(nx, ny).r;
          if (value > maxValue) maxValue = value;
        }
      }
      result.setPixelRgb(x, y, maxValue, maxValue, maxValue);
    }
  }
  return result;
}

img.Image _morphologicalErode(img.Image image, {int radius = 2}) {
  final result = img.Image(width: image.width, height: image.height);

  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      num minValue = 255;
      for (int dy = -radius; dy <= radius; dy++) {
        for (int dx = -radius; dx <= radius; dx++) {
          final nx = (x + dx).clamp(0, image.width - 1);
          final ny = (y + dy).clamp(0, image.height - 1);
          final value = image.getPixel(nx, ny).r;
          if (value < minValue) minValue = value;
        }
      }
      result.setPixelRgb(x, y, minValue, minValue, minValue);
    }
  }
  return result;
}

img.Image _removeNoise(img.Image image) {
  final result = img.Image(width: image.width, height: image.height);

  for (int y = 0; y < image.height; y++) {
    for (int x = 0; x < image.width; x++) {
      int whiteCount = 0;
      int totalCount = 0;

      for (int dy = -1; dy <= 1; dy++) {
        for (int dx = -1; dx <= 1; dx++) {
          final nx = x + dx;
          final ny = y + dy;
          if (nx >= 0 && nx < image.width && ny >= 0 && ny < image.height) {
            if (image.getPixel(nx, ny).r > 128) whiteCount++;
            totalCount++;
          }
        }
      }

      final original = image.getPixel(x, y).r;
      final shouldBeWhite = whiteCount > totalCount * 0.7;
      final newValue = shouldBeWhite ? 255 : 0;

      if ((original > 200 && !shouldBeWhite) || (original < 50 && shouldBeWhite)) {
        result.setPixelRgb(x, y, original, original, original);
      } else {
        result.setPixelRgb(x, y, newValue, newValue, newValue);
      }
    }
  }
  return result;
}

int _otsuThreshold(img.Image gray) {
  final hist = List<int>.filled(256, 0);
  for (final pixel in gray) {
    hist[pixel.r.toInt()]++;
  }

  int sum = 0;
  for (int i = 0; i < 256; i++) sum += i * hist[i];

  int sumB = 0;
  int wB = 0;
  double maxVar = 0;
  int threshold = 128;
  int total = gray.width * gray.height;

  for (int i = 0; i < 256; i++) {
    wB += hist[i];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;

    sumB += i * hist[i];
    final mB = sumB / wB;
    final mF = (sum - sumB) / wF;
    final variance = wB.toDouble() * wF * (mB - mF) * (mB - mF);

    if (variance > maxVar) {
      maxVar = variance;
      threshold = i;
    }
  }
  return threshold;
}