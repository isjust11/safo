import 'dart:typed_data';

enum DocumentContentType {
  image,
  pdf,
}

extension DocumentContentTypeX on DocumentContentType {
  String get name => switch (this) {
        DocumentContentType.image => 'image',
        DocumentContentType.pdf => 'pdf',
      };

  static DocumentContentType fromName(String? value) {
    return value == 'pdf' ? DocumentContentType.pdf : DocumentContentType.image;
  }
}

bool isPdfBytes(Uint8List bytes) {
  return bytes.length >= 4 &&
      bytes[0] == 0x25 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x44 &&
      bytes[3] == 0x46;
}
