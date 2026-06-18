import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/scan/cubit/scan_state.dart';
import 'package:safo/features/scan/domain/document_scanner_service.dart';

class ScanCubit extends Cubit<ScanState> {
  ScanCubit(this._scanner, this._repository) : super(const ScanState());

  final DocumentScannerService _scanner;
  final DocumentRepository _repository;

  Future<void> startScan() async {
    emit(state.copyWith(step: ScanStep.scanning));
    try {
      final result = await _scanner.scan();
      if (result == null) {
        // user cancelled
        emit(state.copyWith(step: ScanStep.idle));
        return;
      }
      emit(state.copyWith(step: ScanStep.preview, imageBytes: result.imageBytes));
    } catch (e) {
      emit(state.copyWith(step: ScanStep.error, errorMessage: e.toString()));
    }
  }

  void retakeScan() {
    emit(const ScanState(step: ScanStep.idle));
  }

  Future<void> saveDocument({
    required String title,
    required DocumentType type,
  }) async {
    final bytes = state.imageBytes;
    if (bytes == null) return;

    emit(state.copyWith(step: ScanStep.saving));
    try {
      await _repository.create(title: title, type: type, fileBytes: bytes);
      HapticFeedback.lightImpact();
      emit(state.copyWith(step: ScanStep.done));
    } catch (e) {
      emit(state.copyWith(step: ScanStep.error, errorMessage: e.toString()));
    }
  }

  void reset() {
    emit(const ScanState());
  }
}
