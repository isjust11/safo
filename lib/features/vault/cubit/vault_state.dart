import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:safo/data/local/schemas/document_entity.dart';

sealed class VaultState extends Equatable {
  const VaultState();

  @override
  List<Object?> get props => [];
}

class VaultLoading extends VaultState {
  const VaultLoading();
}

class VaultData extends VaultState {
  const VaultData({
    required this.documents,
    required this.thumbCache,
    this.query = '',
  });

  final List<DocumentEntity> documents;

  /// uuid → decrypted thumbnail bytes (cleared on lock)
  final Map<String, Uint8List> thumbCache;

  final String query;

  List<DocumentEntity> get filtered {
    if (query.isEmpty) return documents;
    final q = query.toLowerCase();
    return documents.where((d) => d.title.toLowerCase().contains(q)).toList();
  }

  VaultData copyWith({
    List<DocumentEntity>? documents,
    Map<String, Uint8List>? thumbCache,
    String? query,
  }) {
    return VaultData(
      documents: documents ?? this.documents,
      thumbCache: thumbCache ?? this.thumbCache,
      query: query ?? this.query,
    );
  }

  @override
  List<Object?> get props => [documents, thumbCache, query];
}

class VaultError extends VaultState {
  const VaultError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}
