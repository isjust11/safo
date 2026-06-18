import 'dart:typed_data';

abstract class DocumentScannerService {
  /// Returns null if the user cancelled the scan.
  Future<ScanResult?> scan();
}

class ScanResult {
  const ScanResult({
    required this.imageBytes,
    this.multiPage,
  });

  final Uint8List imageBytes;

  /// Optional additional pages (for multi-page scan).
  final List<Uint8List>? multiPage;
}
