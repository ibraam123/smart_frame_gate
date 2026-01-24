/*
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:image/image.dart' as img;

import 'camera_errors.dart';

abstract class ImageConverter {
  Future<img.Image?> convert(CameraImage image);
}

class PlatformImageConverter implements ImageConverter {
  static const int _frameSkipRate = 2; // Process every 2nd frame

  @override
  Future<img.Image?> convert(CameraImage image) async {
    try {
      // Rate limiting
      if (DateTime.now().millisecondsSinceEpoch % _frameSkipRate != 0) {
        return null;
      }

      if (Platform.isAndroid && image.format.group == ImageFormatGroup.yuv420) {
        return _convertYUV420(image);
      } else if (Platform.isIOS &&
          image.format.group == ImageFormatGroup.bgra8888) {
        return _convertBGRA8888(image);
      }

      return null;
    } catch (e, stackTrace) {
      throw ImageProcessingError(
        'Failed to convert image: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }

  img.Image _convertYUV420(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final yPlane = image.planes[0].bytes;
    final uPlane = image.planes[1].bytes;
    final vPlane = image.planes[2].bytes;

    final converted = img.Image(width: width, height: height);

    for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
        final yValue = yPlane[y * width + x];
        final uvIndex = (y ~/ 2) * (width ~/ 2) + (x ~/ 2);
        final uValue = uPlane[uvIndex];
        final vValue = vPlane[uvIndex];

        final r = (yValue + 1.402 * (vValue - 128)).clamp(0, 255).toInt();
        final g = (yValue - 0.344136 * (uValue - 128) -
            0.714136 * (vValue - 128)).clamp(0, 255).toInt();
        final b = (yValue + 1.772 * (uValue - 128)).clamp(0, 255).toInt();

        converted.setPixel(x, y, img.ColorRgb8(r, g, b));
      }
    }

    return converted;
  }

  img.Image _convertBGRA8888(CameraImage image) {
    final width = image.width;
    final height = image.height;
    final bytes = image.planes[0].bytes;

    final converted = img.Image(width: width, height: height);

    for (int i = 0; i < bytes.length; i += 4) {
      final idx = i ~/ 4;
      final x = idx % width;
      final y = idx ~/ width;

      final b = bytes[i];
      final g = bytes[i + 1];
      final r = bytes[i + 2];

      converted.setPixel(x, y, img.ColorRgb8(r, g, b));
    }

    return converted;
  }
}

*/