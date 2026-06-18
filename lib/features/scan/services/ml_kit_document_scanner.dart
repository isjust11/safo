import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:safo/features/scan/domain/document_scanner_service.dart';

/// Android-only implementation using Google ML Kit Document Scanner.
class MlKitDocumentScanner implements DocumentScannerService {
  @override
  Future<ScanResult?> scan() async {
    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormat: DocumentFormat.jpeg,
        mode: ScannerMode.full,
        isGalleryImport: false,
        pageLimit: 1,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      if (result.images.isEmpty) return null;

      final bytes = await File(result.images.first).readAsBytes();

      List<Uint8List>? multiPage;
      if (result.images.length > 1) {
        multiPage = await Future.wait(
          result.images.skip(1).map((path) => File(path).readAsBytes()),
        );
      }

      return ScanResult(imageBytes: bytes, multiPage: multiPage);
    } on Exception {
      return null;
    } finally {
      scanner.close();
    }
  }
}
