
/*
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;
import '../camera_errors.dart';
import '../image_coonverter.dart';
import '../models/best_frame.dart';

class FrameSaver {
  static Future<void> saveFrames(
      List<BestFrame> frames,
      ImageConverter converter,
      ) async {
    try {
      if (frames.isEmpty) {
        print('No frames to save');
        return;
      }

      final directory = await getTemporaryDirectory();
      final framesDir = Directory('${directory.path}/best_frames');

      if (await framesDir.exists()) {
        await framesDir.delete(recursive: true);
      }
      await framesDir.create();

      for (int i = 0; i < frames.length; i++) {
        final frame = frames[i];
        final image = await converter.convert(frame.image);

        if (image != null) {
          final pngBytes = img.encodePng(image);
          final score = frame.metrics.overallScore.toStringAsFixed(1);
          final file = File(
            '${framesDir.path}/frame_${i + 1}_score_$score.png',
          );
          await file.writeAsBytes(pngBytes);
        }
      }

      print('Saved ${frames.length} frames to ${framesDir.path}');
    } catch (e, stackTrace) {
      throw ImageProcessingError(
        'Failed to save frames: ${e.toString()}',
        stackTrace: stackTrace,
      );
    }
  }
}*/