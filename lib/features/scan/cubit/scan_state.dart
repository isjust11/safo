import 'dart:typed_data';

import 'package:equatable/equatable.dart';

enum ScanStep { idle, scanning, preview, saving, done, error }

class ScanState extends Equatable {
  const ScanState({
    this.step = ScanStep.idle,
    this.imageBytes,
    this.errorMessage,
  });

  final ScanStep step;
  final Uint8List? imageBytes;
  final String? errorMessage;

  ScanState copyWith({
    ScanStep? step,
    Uint8List? imageBytes,
    String? errorMessage,
  }) {
    return ScanState(
      step: step ?? this.step,
      imageBytes: imageBytes ?? this.imageBytes,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [step, imageBytes, errorMessage];
}
