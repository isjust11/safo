import 'dart:convert';
import 'dart:typed_data';

import 'package:safo/domain/entities/document_content_type.dart';

class DocumentMetadata {
  const DocumentMetadata({
    this.frontContentType = DocumentContentType.image,
    this.backContentType,
  });

  final DocumentContentType frontContentType;
  final DocumentContentType? backContentType;

  factory DocumentMetadata.detect({
    required Uint8List front,
    Uint8List? back,
  }) {
    return DocumentMetadata(
      frontContentType: isPdfBytes(front)
          ? DocumentContentType.pdf
          : DocumentContentType.image,
      backContentType: back != null ? DocumentContentType.image : null,
    );
  }

  factory DocumentMetadata.fromJsonString(String json) {
    final map = jsonDecode(json) as Map<String, dynamic>;
    return DocumentMetadata(
      frontContentType: DocumentContentTypeX.fromName(
        map['frontContentType'] as String?,
      ),
      backContentType: map['backContentType'] != null
          ? DocumentContentTypeX.fromName(map['backContentType'] as String?)
          : null,
    );
  }

  String toJsonString() {
    return jsonEncode({
      'frontContentType': frontContentType.name,
      if (backContentType != null) 'backContentType': backContentType!.name,
    });
  }
}
