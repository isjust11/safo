import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/core/constants/app_constants.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/scan/cubit/scan_state.dart';
import 'package:safo/features/scan/domain/capture_mode.dart';
import 'package:safo/features/scan/domain/document_import_service.dart';
import 'package:safo/features/scan/domain/document_scanner_service.dart';
import 'package:safo/features/scan/services/file_picker_import_service.dart';
import 'package:safo/domain/exceptions/document_limit_exception.dart';

class ScanCubit extends Cubit<ScanState> {
  ScanCubit(
    this._scanner,
    this._importService,
    this._repository,
  ) : super(const ScanState());

  final DocumentScannerService _scanner;
  final DocumentImportService _importService;
  final DocumentRepository _repository;

  void selectType(DocumentType type, {CaptureMode mode = CaptureMode.scan}) {
    emit(ScanState(documentType: type, captureMode: mode));
  }

  Future<void> startCaptureFront() async {
    if (state.captureMode == CaptureMode.import) {
      await _importSide(DocumentSide.front);
    } else {
      await _scanSide(DocumentSide.front);
    }
  }

  Future<void> startCaptureBack() async {
    if (state.captureMode == CaptureMode.import) {
      await _importSide(DocumentSide.back);
    } else {
      await _scanSide(DocumentSide.back);
    }
  }

  Future<void> _scanSide(DocumentSide side) async {
    final scanningStep = side == DocumentSide.front
        ? ScanStep.scanning
        : ScanStep.scanningBack;

    emit(state.copyWith(
      step: scanningStep,
      activeSide: side,
      clearError: true,
    ));

    try {
      final result = await _scanner.scan();
      if (result == null) {
        _handleCaptureCancelled(side);
        return;
      }

      _applyCapturedBytes(side, result.imageBytes);
    } catch (e) {
      emit(state.copyWith(
        step: ScanStep.error,
        activeSide: null,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _importSide(DocumentSide side) async {
    final scanningStep = side == DocumentSide.front
        ? ScanStep.scanning
        : ScanStep.scanningBack;

    emit(state.copyWith(
      step: scanningStep,
      activeSide: side,
      clearError: true,
    ));

    try {
      final allowPdf = !state.requiresTwoSides && side == DocumentSide.front;
      final result = await _importService.pickFile(allowPdf: allowPdf);
      if (result == null) {
        _handleCaptureCancelled(side);
        return;
      }

      final titleHint = side == DocumentSide.front
          ? _fileNameWithoutExtension(result.fileName)
          : state.suggestedTitle;

      _applyCapturedBytes(side, result.bytes, suggestedTitle: titleHint);
    } on ImportFileTooLargeException {
      emit(state.copyWith(
        step: ScanStep.error,
        activeSide: null,
        errorMessage:
            'File quá lớn. Giới hạn ${AppConstants.maxImportFileBytes ~/ (1024 * 1024)} MB.',
      ));
    } on ImportUnsupportedFormatException {
      emit(state.copyWith(
        step: ScanStep.error,
        activeSide: null,
        errorMessage: state.requiresTwoSides
            ? 'CCCD/GPLX cần import ảnh JPG/PNG cho từng mặt.'
            : 'Chỉ hỗ trợ JPG, PNG hoặc PDF.',
      ));
    } catch (e) {
      emit(state.copyWith(
        step: ScanStep.error,
        activeSide: null,
        errorMessage: e.toString(),
      ));
    }
  }

  void _applyCapturedBytes(
    DocumentSide side,
    Uint8List bytes, {
    String? suggestedTitle,
  }) {
    if (side == DocumentSide.front) {
      emit(state.copyWith(
        step: ScanStep.previewFront,
        frontBytes: bytes,
        activeSide: null,
        suggestedTitle: suggestedTitle,
      ));
    } else {
      emit(state.copyWith(
        step: ScanStep.previewBoth,
        backBytes: bytes,
        activeSide: null,
      ));
    }
  }

  void _handleCaptureCancelled(DocumentSide side) {
    if (side == DocumentSide.front && state.frontBytes == null) {
      emit(ScanState(
        step: ScanStep.idle,
        captureMode: state.captureMode,
        documentType: state.documentType,
      ));
      return;
    }
    if (side == DocumentSide.back) {
      emit(state.copyWith(step: ScanStep.previewFront, activeSide: null));
      return;
    }
    emit(state.copyWith(step: ScanStep.previewFront, activeSide: null));
  }

  Future<void> retakeSide(DocumentSide side) async {
    if (side == DocumentSide.front) {
      emit(state.copyWith(clearFront: true, clearBack: true));
    } else {
      emit(state.copyWith(clearBack: true));
    }
    if (state.captureMode == CaptureMode.import) {
      await _importSide(side);
    } else {
      await _scanSide(side);
    }
  }

  Future<void> saveDocument({required String title}) async {
    final type = state.documentType;
    final front = state.frontBytes;
    if (type == null || front == null) return;

    if (type.requiresTwoSides && state.backBytes == null) {
      emit(state.copyWith(
        step: ScanStep.error,
        errorMessage: state.captureMode == CaptureMode.import
            ? 'Vui lòng import cả mặt trước và mặt sau'
            : 'Vui lòng quét cả mặt trước và mặt sau',
      ));
      return;
    }

    emit(state.copyWith(step: ScanStep.saving, clearError: true));
    try {
      await _repository.create(
        title: title,
        type: type,
        frontBytes: front,
        backBytes: state.backBytes,
      );
      HapticFeedback.lightImpact();
      emit(state.copyWith(step: ScanStep.done));
    } on DocumentLimitException {
      emit(state.copyWith(step: ScanStep.paywallRequired));
    } catch (e) {
      emit(state.copyWith(
        step: ScanStep.error,
        errorMessage: e.toString(),
      ));
    }
  }

  void reset() {
    emit(const ScanState());
  }

  void resetPaywallGate() {
    final step = state.requiresTwoSides && state.backBytes != null
        ? ScanStep.previewBoth
        : ScanStep.previewFront;
    emit(state.copyWith(step: step));
  }

  String _fileNameWithoutExtension(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0) return name;
    return name.substring(0, dot);
  }
}
