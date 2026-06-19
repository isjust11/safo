// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Safe Folio';

  @override
  String get settings => 'Settings';

  @override
  String get security => 'Security';

  @override
  String get changePin => 'Change PIN';

  @override
  String get currentPin => 'Current PIN';

  @override
  String get newPin => 'New PIN (4 digits)';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get autoLock => 'Auto-lock after';

  @override
  String get seconds => 'seconds';

  @override
  String get minutes => 'minutes';

  @override
  String get biometricAuth => 'Biometrics';

  @override
  String get biometricAvailable => 'Quick unlock on this device';

  @override
  String get biometricUnavailable => 'Not supported on this device';

  @override
  String get data => 'Data';

  @override
  String get cloudBackup => 'Cloud Backup';

  @override
  String get premiumRequired => 'Premium required';

  @override
  String get autoBackup => 'Auto Backup';

  @override
  String get autoBackupDesc => 'Every 24 hours on Wi-Fi';

  @override
  String get wipeAllData => 'Wipe all data';

  @override
  String get info => 'Information';

  @override
  String get privacyPolicy => 'Privacy Policy';

  @override
  String get version => 'Version';

  @override
  String get upgradePremium => 'Upgrade Premium';

  @override
  String get premiumDesc => 'Unlimited documents + cloud backup';

  @override
  String get premiumBadge => 'Safe Folio Premium';

  @override
  String get wipeAllConfirmTitle => 'Wipe all?';

  @override
  String get wipeAllConfirmDesc =>
      'All documents and PIN will be permanently deleted.\nCannot be recovered without a backup.';

  @override
  String get wipe => 'Wipe';

  @override
  String get finalConfirm => 'Final Confirmation';

  @override
  String get finalConfirmDesc =>
      'Tap \"Wipe all\" to complete. This action cannot be undone.';

  @override
  String get wipeAll => 'Wipe all';

  @override
  String get pinChangedSuccess => 'PIN changed successfully';

  @override
  String get error => 'Error';

  @override
  String get language => 'Language';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get languageVietnamese => 'Tiếng Việt';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageSystem => 'System';

  @override
  String get documents => 'Documents';

  @override
  String get scan => 'Scan';

  @override
  String get import => 'Import';

  @override
  String get vaultEmpty => 'No documents yet';

  @override
  String get vaultEmptyDesc => 'Tap the + button to add a new document';

  @override
  String get addDocument => 'Add Document';

  @override
  String get appEnvDebug => 'Debug Info (AppEnv)';

  @override
  String get myVault => 'Your Vault';

  @override
  String get scanDocument => 'Scan Document';

  @override
  String get scanDocumentDesc => 'Use camera, auto-crop';

  @override
  String get importFile => 'Import File';

  @override
  String get importFileDesc => 'JPG/PNG or PDF from device';

  @override
  String get searchHint => 'Search documents...';

  @override
  String get noDocumentsFound => 'No documents found';

  @override
  String get tryAnotherKeyword => 'Try another keyword';

  @override
  String get rename => 'Rename';

  @override
  String get delete => 'Delete';

  @override
  String get documentTitle => 'Document Title';

  @override
  String get deleteConfirmTitle => 'Delete Document?';

  @override
  String deleteConfirmDesc(String title) {
    return 'Document \"$title\" will be permanently deleted.';
  }

  @override
  String get pinMismatch => 'PINs do not match. Try again.';

  @override
  String get enableBiometricTitle => 'Enable biometrics?';

  @override
  String get enableBiometricDesc =>
      'Use Face ID or fingerprint for quick unlock. You can still use your PIN on other devices.';

  @override
  String get skip => 'Skip';

  @override
  String get enable => 'Enable';

  @override
  String get confirmPin => 'Confirm your PIN';

  @override
  String get createPin => 'Create a PIN';

  @override
  String get pinDesc =>
      'Your PIN protects cloud backup. Biometrics only unlock on this device.';

  @override
  String get unlockVault => 'Unlock Vault';

  @override
  String get enterPinOrBiometric => 'Enter PIN or use biometrics';

  @override
  String lockoutMessage(String time) {
    return 'Locked out until $time';
  }

  @override
  String get incorrectPin => 'Incorrect PIN';

  @override
  String get onboardingSlide1Title => 'Absolute Security';

  @override
  String get onboardingSlide1Subtitle =>
      'Data is encrypted with AES-256 on your device.\nNo servers, no risk of leaks.';

  @override
  String get onboardingSlide2Title => 'Scan in Seconds';

  @override
  String get onboardingSlide2Subtitle =>
      'Capture ID, driving license, passport using camera.\nML Kit automatically aligns and flattens photos.';

  @override
  String get onboardingSlide3Title => 'Anonymous Backup';

  @override
  String get onboardingSlide3Subtitle =>
      'Backing up to the cloud is just an encrypted blob.\nWe cannot read your data.\n(Feature coming soon)';

  @override
  String get continueText => 'Continue';

  @override
  String get getStarted => 'Get Started';

  @override
  String get premiumWelcome => 'Welcome to Safe Folio Premium!';

  @override
  String get unlockPremiumTitle => 'Unlock Safe Folio Premium';

  @override
  String get unlockPremiumDesc =>
      'Unlimited documents, cloud backup, and multi-device restore.';

  @override
  String get annualPlan => 'Annual Plan';

  @override
  String get lifetimePlan => 'Lifetime Plan';

  @override
  String get bestValue => 'Best Value';

  @override
  String get previewNoStore => 'Preview — not connected to store';

  @override
  String get previewEnablePremium => 'Preview — enable Premium to test';

  @override
  String get loadingPremium => 'Loading Premium packages...';

  @override
  String get disablePremiumDev => 'Disable Premium (dev)';

  @override
  String get restorePurchases => 'Restore Purchases';

  @override
  String get devPreviewBanner =>
      'Dev mode — RevenueCat not configured. Tap package below to test Premium. When ready, add API key via --dart-define.';

  @override
  String get documentsCount => 'Number of documents';

  @override
  String get unlimited => 'Unlimited';

  @override
  String get localEncryption => 'Local encryption';

  @override
  String get multiDeviceRestore => 'Multi-device restore';
}
