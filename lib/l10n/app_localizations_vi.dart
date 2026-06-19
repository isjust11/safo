// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appName => 'Safe Folio';

  @override
  String get settings => 'Cài đặt';

  @override
  String get security => 'Bảo mật';

  @override
  String get changePin => 'Đổi PIN';

  @override
  String get currentPin => 'PIN hiện tại';

  @override
  String get newPin => 'PIN mới (4 chữ số)';

  @override
  String get cancel => 'Hủy';

  @override
  String get save => 'Lưu';

  @override
  String get autoLock => 'Tự khóa sau';

  @override
  String get seconds => 'giây';

  @override
  String get minutes => 'phút';

  @override
  String get biometricAuth => 'Sinh trắc học';

  @override
  String get biometricAvailable => 'Mở khóa nhanh trên thiết bị này';

  @override
  String get biometricUnavailable => 'Thiết bị không hỗ trợ';

  @override
  String get data => 'Dữ liệu';

  @override
  String get cloudBackup => 'Sao lưu đám mây';

  @override
  String get premiumRequired => 'Cần Premium';

  @override
  String get autoBackup => 'Tự động sao lưu';

  @override
  String get autoBackupDesc => 'Mỗi 24 giờ khi có Wi-Fi';

  @override
  String get wipeAllData => 'Xóa toàn bộ dữ liệu';

  @override
  String get info => 'Thông tin';

  @override
  String get privacyPolicy => 'Chính sách quyền riêng tư';

  @override
  String get version => 'Phiên bản';

  @override
  String get upgradePremium => 'Nâng cấp Premium';

  @override
  String get premiumDesc => 'Không giới hạn giấy tờ + sao lưu đám mây';

  @override
  String get premiumBadge => 'Safe Folio Premium';

  @override
  String get wipeAllConfirmTitle => 'Xóa toàn bộ?';

  @override
  String get wipeAllConfirmDesc =>
      'Tất cả tài liệu và PIN sẽ bị xóa vĩnh viễn.\nKhông thể khôi phục nếu không có bản sao lưu.';

  @override
  String get wipe => 'Xóa';

  @override
  String get finalConfirm => 'Xác nhận lần cuối';

  @override
  String get finalConfirmDesc =>
      'Nhấn \"Xóa tất cả\" để hoàn tất. Hành động này không thể hoàn tác.';

  @override
  String get wipeAll => 'Xóa tất cả';

  @override
  String get pinChangedSuccess => 'Đã đổi PIN thành công';

  @override
  String get error => 'Lỗi';

  @override
  String get language => 'Ngôn ngữ';

  @override
  String get theme => 'Giao diện';

  @override
  String get themeLight => 'Sáng';

  @override
  String get themeDark => 'Tối';

  @override
  String get themeSystem => 'Hệ thống';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSystem => 'Hệ thống';

  @override
  String get documents => 'Tài liệu';

  @override
  String get scan => 'Quét';

  @override
  String get import => 'Nhập';

  @override
  String get vaultEmpty => 'Chưa có tài liệu nào';

  @override
  String get vaultEmptyDesc => 'Nhấn nút + để thêm tài liệu mới';

  @override
  String get addDocument => 'Thêm tài liệu';

  @override
  String get appEnvDebug => 'Thông tin Debug (AppEnv)';

  @override
  String get myVault => 'Vault của bạn';

  @override
  String get scanDocument => 'Quét tài liệu';

  @override
  String get scanDocumentDesc => 'Dùng camera, tự căn chỉnh góc';

  @override
  String get importFile => 'Import từ file';

  @override
  String get importFileDesc => 'Ảnh JPG/PNG hoặc PDF từ thiết bị';

  @override
  String get searchHint => 'Tìm tài liệu...';

  @override
  String get noDocumentsFound => 'Không tìm thấy tài liệu';

  @override
  String get tryAnotherKeyword => 'Thử từ khóa khác';

  @override
  String get rename => 'Đổi tên';

  @override
  String get delete => 'Xóa';

  @override
  String get documentTitle => 'Tên tài liệu';

  @override
  String get deleteConfirmTitle => 'Xóa tài liệu?';

  @override
  String deleteConfirmDesc(String title) {
    return 'Tài liệu \"$title\" sẽ bị xóa vĩnh viễn.';
  }

  @override
  String get pinMismatch => 'Mã PIN không khớp. Vui lòng thử lại.';

  @override
  String get enableBiometricTitle => 'Bật sinh trắc học?';

  @override
  String get enableBiometricDesc =>
      'Sử dụng Face ID hoặc vân tay để mở khóa nhanh. Bạn vẫn có thể dùng mã PIN trên các thiết bị khác.';

  @override
  String get skip => 'Bỏ qua';

  @override
  String get enable => 'Bật';

  @override
  String get confirmPin => 'Xác nhận mã PIN';

  @override
  String get createPin => 'Tạo mã PIN';

  @override
  String get pinDesc =>
      'Mã PIN bảo vệ bản sao lưu đám mây. Sinh trắc học chỉ mở khóa trên thiết bị này.';

  @override
  String get unlockVault => 'Mở khóa kho';

  @override
  String get enterPinOrBiometric => 'Nhập PIN hoặc dùng sinh trắc học';

  @override
  String lockoutMessage(String time) {
    return 'Tạm khóa đến $time';
  }

  @override
  String get incorrectPin => 'PIN không đúng';

  @override
  String get onboardingSlide1Title => 'Bảo mật tuyệt đối';

  @override
  String get onboardingSlide1Subtitle =>
      'Dữ liệu được mã hóa AES-256 ngay trên máy bạn.\nKhông có server, không có rủi ro rò rỉ.';

  @override
  String get onboardingSlide2Title => 'Quét trong vài giây';

  @override
  String get onboardingSlide2Subtitle =>
      'Chụp CCCD, bằng lái, hộ chiếu bằng camera.\nML Kit tự động căn chỉnh và làm phẳng ảnh.';

  @override
  String get onboardingSlide3Title => 'Sao lưu ẩn danh';

  @override
  String get onboardingSlide3Subtitle =>
      'Sao lưu lên cloud chỉ là blob mã hóa.\nChúng tôi không thể đọc dữ liệu của bạn.\n(Tính năng sắp ra mắt)';

  @override
  String get continueText => 'Tiếp tục';

  @override
  String get getStarted => 'Bắt đầu ngay';

  @override
  String get premiumWelcome => 'Chào mừng đến Safe Folio Premium!';

  @override
  String get unlockPremiumTitle => 'Mở khóa Safe Folio Premium';

  @override
  String get unlockPremiumDesc =>
      'Lưu trữ không giới hạn, sao lưu đám mây và khôi phục đa thiết bị.';

  @override
  String get annualPlan => 'Gói năm';

  @override
  String get lifetimePlan => 'Trọn đời';

  @override
  String get bestValue => 'Tiết kiệm nhất';

  @override
  String get previewNoStore => 'Preview — chưa kết nối store';

  @override
  String get previewEnablePremium => 'Preview — kích hoạt Premium để test';

  @override
  String get loadingPremium => 'Đang tải gói Premium…';

  @override
  String get disablePremiumDev => 'Tắt Premium (dev)';

  @override
  String get restorePurchases => 'Khôi phục giao dịch';

  @override
  String get devPreviewBanner =>
      'Chế độ dev — RevenueCat chưa cấu hình. Nhấn gói bên dưới để test Premium. Khi sẵn sàng, thêm API key qua --dart-define.';

  @override
  String get documentsCount => 'Số giấy tờ';

  @override
  String get unlimited => 'Không giới hạn';

  @override
  String get localEncryption => 'Mã hóa local';

  @override
  String get multiDeviceRestore => 'Khôi phục đa thiết bị';
}
