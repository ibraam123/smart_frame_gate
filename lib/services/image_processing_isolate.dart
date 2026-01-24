import 'dart:typed_data';
import 'package:image/image.dart' as img;
import '../models/document_scan_options.dart';

double _horizontalVariance(img.Image image) {
  final w = image.width;
  final h = image.height;

  final List<int> rows = List.filled(h, 0);

  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final p = image.getPixel(x, y);
      if (p.r > 0) rows[y]++;
    }
  }

  final mean = rows.reduce((a, b) => a + b) / h;

  double variance = 0;
  for (final v in rows) {
    variance += (v - mean) * (v - mean);
  }

  return variance;
}


img.Image deskew(img.Image binary) {
  double bestAngle = 0;
  double bestScore = 0;

  for (double angle = -3; angle <= 3; angle += 0.5) {
    final rotated = img.copyRotate(binary,angle: angle);

    final score = _horizontalVariance(rotated);

    if (score > bestScore) {
      bestScore = score;
      bestAngle = angle;
    }
  }

  return img.copyRotate(binary, angle: bestAngle);
}


img.Image cropToContent(img.Image binary) {
  final w = binary.width;
  final h = binary.height;

  int minX = w, minY = h, maxX = 0, maxY = 0;

  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final p = binary.getPixel(x, y);

      if (p.r > 0) {
        if (x < minX) minX = x;
        if (y < minY) minY = y;
        if (x > maxX) maxX = x;
        if (y > maxY) maxY = y;
      }
    }
  }

  // Safety check
  if (minX >= maxX || minY >= maxY) {
    return binary;
  }

  return img.copyCrop(
    binary,
    x: minX,
    y: minY,
    width: maxX - minX + 1,
    height: maxY - minY + 1,
  );
}


Future<img.Image> processImageIsolate(Map<String, dynamic> params) async {
  try {
    final img.Image image = params['image'] as img.Image;
    final DocumentScanOptions options =
    params['options'] as DocumentScanOptions;

    img.Image processed = image.clone();

    // 1️⃣ Grayscale
    if (options.applyThreshold || options.enhanceContrast) {
      processed = img.grayscale(processed);
    }

    // 2️⃣ Contrast
    if (options.enhanceContrast) {
      processed = img.adjustColor(
        processed,
        contrast: 1.3,
        gamma: 0.9,
      );
    }

    // 3️⃣ Threshold + dilation
    if (options.applyThreshold) {
      final threshold = _otsuThreshold(processed);

      final w = processed.width;
      final h = processed.height;

      final Uint8List lum =
      processed.getBytes(order: img.ChannelOrder.grayAlpha);

      final Uint8List bin = Uint8List(lum.length);
      for (int i = 0; i < lum.length; i++) {
        bin[i] = lum[i] > threshold ? 255 : 0;
      }

      final Uint8List out = Uint8List(bin.length);

      // Dilation
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          bool white = false;
          for (int dy = -1; dy <= 1 && !white; dy++) {
            for (int dx = -1; dx <= 1; dx++) {
              final nx = x + dx;
              final ny = y + dy;
              if (nx < 0 || ny < 0 || nx >= w || ny >= h) continue;
              if (bin[ny * w + nx] == 255) {
                white = true;
                break;
              }
            }
          }
          out[y * w + x] = white ? 255 : 0;
        }
      }

      // Write binary image
      int i = 0;
      for (int y = 0; y < h; y++) {
        for (int x = 0; x < w; x++) {
          final v = out[i++];
          processed.setPixelRgb(x, y, v, v, v);
        }
      }

      // ✅ Crop AFTER threshold
      if (options.cropToContent) {
        processed = cropToContent(processed);
      }

      // ✅ Deskew AFTER crop
      if (options.deskew) {
        processed = deskew(processed);
      }
    }

    return processed;
  } catch (e) {
    print('Image isolate error: $e');
    return params['image'] as img.Image;
  }
}


int _otsuThreshold(img.Image gray) {
  final Uint8List lum =
  gray.getBytes(order: img.ChannelOrder.grayAlpha);

  final hist = List<int>.filled(256, 0);
  for (final v in lum) {
    hist[v]++;
  }

  int sum = 0;
  for (int i = 0; i < 256; i++) {
    sum += i * hist[i];
  }

  int sumB = 0;
  int wB = 0;
  double maxVar = 0;
  int threshold = 128;

  for (int i = 0; i < 256; i++) {
    wB += hist[i];
    if (wB == 0) continue;

    final wF = lum.length - wB;
    if (wF == 0) break;

    sumB += i * hist[i];
    final mB = sumB / wB;
    final mF = (sum - sumB) / wF;

    final variance =
        wB * wF * (mB - mF) * (mB - mF);

    if (variance > maxVar) {
      maxVar = variance;
      threshold = i;
    }
  }

  return threshold;
}
