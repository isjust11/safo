import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:safo/domain/entities/document_side.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/features/scan/domain/capture_mode.dart';

enum ScanStep {
  idle,
  scanning,
  previewFront,
  scanningBack,
  previewBoth,
  saving,
  done,
  paywallRequired,
  error,
}

class ScanState extends Equatable {
  const ScanState({
    this.step = ScanStep.idle,
    this.captureMode = CaptureMode.scan,
    this.documentType,
    this.frontBytes,
    this.backBytes,
    this.activeSide,
    this.errorMessage,
    this.suggestedTitle,
  });

  final ScanStep step;
  final CaptureMode captureMode;
  final DocumentType? documentType;
  final Uint8List? frontBytes;
  final Uint8List? backBytes;
  final DocumentSide? activeSide;
  final String? errorMessage;

  /// Gợi ý tên từ tên file import.
  final String? suggestedTitle;

  bool get requiresTwoSides => documentType?.requiresTwoSides ?? false;

  bool get isReadyToSave {
    if (documentType == null || frontBytes == null) return false;
    if (requiresTwoSides) return backBytes != null;
    return true;
  }

  ScanState copyWith({
    ScanStep? step,
    CaptureMode? captureMode,
    DocumentType? documentType,
    Uint8List? frontBytes,
    Uint8List? backBytes,
    DocumentSide? activeSide,
    String? errorMessage,
    String? suggestedTitle,
    bool clearFront = false,
    bool clearBack = false,
    bool clearError = false,
    bool clearSuggestedTitle = false,
  }) {
    return ScanState(
      step: step ?? this.step,
      captureMode: captureMode ?? this.captureMode,
      documentType: documentType ?? this.documentType,
      frontBytes: clearFront ? null : (frontBytes ?? this.frontBytes),
      backBytes: clearBack ? null : (backBytes ?? this.backBytes),
      activeSide: activeSide ?? this.activeSide,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      suggestedTitle: clearSuggestedTitle
          ? null
          : (suggestedTitle ?? this.suggestedTitle),
    );
  }

  @override
  List<Object?> get props => [
        step,
        captureMode,
        documentType,
        frontBytes,
        backBytes,
        activeSide,
        errorMessage,
        suggestedTitle,
      ];
}
