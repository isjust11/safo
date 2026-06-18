import 'package:image_picker/image_picker.dart';
import 'package:safo/features/scan/domain/document_scanner_service.dart';

/// iOS / emulator fallback: opens camera (or gallery on simulator).
/// No automatic edge detection — user frames manually.
class ImagePickerScanner implements DocumentScannerService {
  ImagePickerScanner({this.preferCamera = true});

  final bool preferCamera;
  final _picker = ImagePicker();

  @override
  Future<ScanResult?> scan() async {
    final image = await _picker.pickImage(
      source: preferCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 95,
      preferredCameraDevice: CameraDevice.rear,
    );

    if (image == null) return null;

    final bytes = await image.readAsBytes();
    return ScanResult(imageBytes: bytes);
  }
}
