/*sealed class CameraServiceError implements Exception {
  final String message;
  final StackTrace stackTrace;
  final DateTime timestamp;

  CameraServiceError({
    required this.message,
    StackTrace? stackTrace,
  })  : stackTrace = stackTrace ?? StackTrace.current,
        timestamp = DateTime.now();

  @override
  String toString() => '$runtimeType: $message';
}

class CameraInitializationError extends CameraServiceError {
   CameraInitializationError(String message, {super.stackTrace})
      : super(message: message);
}

class CameraStreamError extends CameraServiceError {
  CameraStreamError(String message, {super.stackTrace})
      : super(message: message);
}

class BufferOverloadError extends CameraServiceError {
  final int bufferSize;

  BufferOverloadError(this.bufferSize, {super.stackTrace})
      : super(
    message: 'Buffer overload with size $bufferSize',
  );
}

class ImageProcessingError extends CameraServiceError {
  ImageProcessingError(String message, {StackTrace? stackTrace})
      : super(message: message, stackTrace: stackTrace);
}*/