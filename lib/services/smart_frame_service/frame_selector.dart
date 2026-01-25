import '../../models/best_frame.dart';

class FrameSelector {
  final int maxBestFrames; // Rename for clarity
  final List<BestFrame> _bestFrames = [];
  final List<BestFrame> _acceptedFrames = [];

  FrameSelector({this.maxBestFrames = 10}); // Changed parameter name

  List<BestFrame> get bestFrames => List.unmodifiable(_bestFrames);
  List<BestFrame> get acceptedFrames => List.unmodifiable(_acceptedFrames);

  void addFrame(BestFrame frame, bool isAccepted) {
    _addToBestFrames(frame);

    if (isAccepted) {
      if(acceptedFrames.length < maxBestFrames) {
        _acceptedFrames.add(frame);
      }
    }
  }

  void _addToBestFrames(BestFrame frame) {
    if (_bestFrames.length < maxBestFrames) {
      _bestFrames.add(frame);
    } else {
      final worstIndex = _findWorstFrameIndex(_bestFrames);
      if (_bestFrames[worstIndex].metrics.overallScore <
          frame.metrics.overallScore) {
        _bestFrames[worstIndex] = frame;
      }
    }

    _bestFrames.sort(
      (a, b) => b.metrics.overallScore.compareTo(a.metrics.overallScore),
    );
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

  void clear() {
    _bestFrames.clear();
    _acceptedFrames.clear();
  }
}
