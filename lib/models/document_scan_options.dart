class DocumentScanOptions {
  final bool cropToContent;
  final bool deskew;
  final bool enhanceContrast;
  final bool applyThreshold;
  final bool removeNoise;

  const DocumentScanOptions({
    this.cropToContent = true,
    this.deskew = true,
    this.enhanceContrast = true,
    this.applyThreshold = true,
    this.removeNoise = true,
  });

  static const DocumentScanOptions defaultOptions = DocumentScanOptions();
}
