
class DocumentRect {
  final int left;
  final int top;
  final int width;
  final int height;

  DocumentRect({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  int get area => width * height;
}