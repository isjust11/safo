enum DocumentSide {
  front,
  back,
}

extension DocumentSideX on DocumentSide {
  String get labelVi => switch (this) {
        DocumentSide.front => 'Mặt trước',
        DocumentSide.back => 'Mặt sau',
      };

  String get scanHintVi => switch (this) {
        DocumentSide.front => 'Đặt mặt trước vào khung hình',
        DocumentSide.back => 'Lật giấy tờ và quét mặt sau',
      };
}
