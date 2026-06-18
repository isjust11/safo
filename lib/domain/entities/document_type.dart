enum DocumentType {
  cccd,
  drivingLicense,
  passport,
  other,
}

extension DocumentTypeX on DocumentType {
  /// CCCD và GPLX cần quét cả mặt trước lẫn mặt sau.
  bool get requiresTwoSides =>
      this == DocumentType.cccd || this == DocumentType.drivingLicense;

  String get labelVi => switch (this) {
        DocumentType.cccd => 'CCCD / CMND',
        DocumentType.drivingLicense => 'Bằng lái xe',
        DocumentType.passport => 'Hộ chiếu',
        DocumentType.other => 'Khác',
      };
}
