
import 'package:image/image.dart' as img_lib;

import 'document_rect.dart';

class ProcessedImage {
  final img_lib.Image original;
  final img_lib.Image processed;
  final DocumentRect? documentRect;

  ProcessedImage({
    required this.original,
    required this.processed,
    this.documentRect,
  });
}
