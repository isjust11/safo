import 'package:equatable/equatable.dart';

class BackupMetadata extends Equatable {
  const BackupMetadata({
    required this.name,
    required this.size,
    required this.createdAt,
    this.remoteId,
  });

  final String name;
  final int size;
  final DateTime createdAt;
  final String? remoteId;

  @override
  List<Object?> get props => [name, size, createdAt, remoteId];
}
