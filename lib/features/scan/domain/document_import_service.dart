import 'dart:typed_data';

class ImportResult {
  const ImportResult({required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;
}

abstract class DocumentImportService {
  /// [allowPdf] — false khi loại giấy tờ cần 2 mặt (chỉ ảnh).
  Future<ImportResult?> pickFile({required bool allowPdf});
}
