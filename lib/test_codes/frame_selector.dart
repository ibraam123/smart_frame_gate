
/*

import '../models/best_frame.dart';

class FrameSelector {
  final int maxFrames;
  final List<BestFrame> _frames = [];
  final List<BestFrame> _acceptedFrames = [];

  FrameSelector({required this.maxFrames});

  void addFrame(BestFrame frame, bool isAccepted) {
    _addToCollection(_frames, frame);

    if (isAccepted) {
      _addToCollection(_acceptedFrames, frame);
    }
  }

  void _addToCollection(List<BestFrame> collection, BestFrame frame) {
    if (collection.length < maxFrames) {
      collection.add(frame);
    } else {
      final worstIndex = _findWorstFrameIndex(collection);
      if (collection[worstIndex].metrics.overallScore < frame.metrics.overallScore) {
        collection[worstIndex] = frame;
      }
    }

    _sortCollection(collection);
  }

  int _findWorstFrameIndex(List<BestFrame> frames) {
    if (frames.isEmpty) return 0;

    int worstIndex = 0;
    double worstScore = frames[0].metrics.overallScore;

    for (int i = 1; i < frames.length; i++) {
      if (frames[i].metrics.overallScore < worstScore) {
        worstScore = frames[i].metrics.overallScore;
        worstIndex = i;
      }
    }

    return worstIndex;
  }

  void _sortCollection(List<BestFrame> collection) {
    collection.sort((a, b) =>
        b.metrics.overallScore.compareTo(a.metrics.overallScore));
  }

  List<BestFrame> get bestFrames => List.unmodifiable(_frames);
  List<BestFrame> get acceptedFrames => List.unmodifiable(_acceptedFrames);

  void clear() {
    _frames.clear();
    _acceptedFrames.clear();
  }
}

*/