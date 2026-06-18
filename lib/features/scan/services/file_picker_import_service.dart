import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/domain/entities/document_content_type.dart';
import 'package:safo/features/scan/domain/document_import_service.dart';

class FilePickerImportService implements DocumentImportService {
  static const _imageExtensions = ['jpg', 'jpeg', 'png'];
  static const _allExtensions = ['jpg', 'jpeg', 'png', 'pdf'];

  @override
  Future<ImportResult?> pickFile({required bool allowPdf}) async {
    final extensions = allowPdf ? _allExtensions : _imageExtensions;

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensions,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return null;

    final file = result.files.single;
    final bytes = file.bytes;
    if (bytes == null && file.path != null) {
      final read = await File(file.path!).readAsBytes();
      return _validateAndWrap(read, file.name, allowPdf: allowPdf);
    }
    if (bytes == null) return null;

    return _validateAndWrap(bytes, file.name, allowPdf: allowPdf);
  }

  ImportResult? _validateAndWrap(
    Uint8List bytes,
    String fileName, {
    required bool allowPdf,
  }) {
    if (bytes.length > AppConstants.maxImportFileBytes) {
      throw ImportFileTooLargeException(AppConstants.maxImportFileBytes);
    }

    final ext = fileName.split('.').last.toLowerCase();
    if (!_allExtensions.contains(ext)) {
      throw const ImportUnsupportedFormatException();
    }

    final isPdf = isPdfBytes(bytes);
    if (isPdf && !allowPdf) {
      throw const ImportUnsupportedFormatException();
    }
    if (!isPdf && !_imageExtensions.contains(ext)) {
      throw const ImportUnsupportedFormatException();
    }

    return ImportResult(bytes: bytes, fileName: fileName);
  }
}

class ImportFileTooLargeException implements Exception {
  ImportFileTooLargeException(this.maxBytes);

  final int maxBytes;
}

class ImportUnsupportedFormatException implements Exception {
  const ImportUnsupportedFormatException();
}
