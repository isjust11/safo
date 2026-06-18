import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/vault/cubit/vault_state.dart';

class VaultCubit extends Cubit<VaultState> {
  VaultCubit(this._repository) : super(const VaultLoading());

  final DocumentRepository _repository;
  StreamSubscription<dynamic>? _docSubscription;
  final Map<String, Uint8List> _thumbCache = {};

  void watchDocuments() {
    emit(const VaultLoading());
    _docSubscription?.cancel();
    _docSubscription = _repository.watchAll().listen(
      (docs) {
        final current = state;
        final query = current is VaultData ? current.query : '';
        emit(VaultData(
          documents: docs,
          thumbCache: Map.unmodifiable(_thumbCache),
          query: query,
        ));
      },
      onError: (Object e) => emit(VaultError(e.toString())),
    );
  }

  Future<void> loadThumb(String uuid) async {
    if (_thumbCache.containsKey(uuid)) return;
    try {
      final bytes = await _repository.decryptThumb(uuid);
      if (bytes != null) {
        _thumbCache[uuid] = bytes;
        _emitWithUpdatedCache();
      }
    } catch (_) {
      // silently ignore — card shows placeholder
    }
  }

  void search(String query) {
    final current = state;
    if (current is VaultData) {
      emit(current.copyWith(query: query));
    }
  }

  Future<void> deleteDocument(String uuid) async {
    _thumbCache.remove(uuid);
    try {
      await _repository.delete(uuid);
    } catch (e) {
      emit(VaultError(e.toString()));
    }
  }

  Future<void> renameDocument(String uuid, String title) async {
    try {
      await _repository.updateTitle(uuid, title);
    } catch (e) {
      emit(VaultError(e.toString()));
    }
  }

  /// Called by AuthCubit when vault is locked — clear all decrypted data.
  void clearCache() {
    for (final key in _thumbCache.keys.toList()) {
      final bytes = _thumbCache[key];
      if (bytes != null) {
        for (var i = 0; i < bytes.length; i++) {
          bytes[i] = 0;
        }
      }
    }
    _thumbCache.clear();
    _docSubscription?.cancel();
    _docSubscription = null;
    emit(const VaultLoading());
  }

  void _emitWithUpdatedCache() {
    final current = state;
    if (current is VaultData) {
      emit(current.copyWith(thumbCache: Map.unmodifiable(_thumbCache)));
    }
  }

  @override
  Future<void> close() {
    _docSubscription?.cancel();
    return super.close();
  }
}
