import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:safo/data/local/schemas/document_entity.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/features/vault/widgets/cccd_card.dart';
import 'package:safo/features/vault/widgets/driving_license_card.dart';
import 'package:safo/features/vault/widgets/generic_document_card.dart';

class DocumentCardFactory extends StatelessWidget {
  const DocumentCardFactory({
    super.key,
    required this.document,
    this.thumbBytes,
    this.onTap,
    this.onLongPress,
  });

  final DocumentEntity document;
  final Uint8List? thumbBytes;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: 'doc_${document.uuid}',
      child: Stack(
        children: [
          _buildCard(),
          if (document.encryptedBackFilePath != null)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  '2 mặt',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard() {
    switch (document.type) {
      case DocumentType.cccd:
        return CccdCard(
          title: document.title,
          thumbBytes: thumbBytes,
          onTap: onTap,
          onLongPress: onLongPress,
        );
      case DocumentType.drivingLicense:
        return DrivingLicenseCard(
          title: document.title,
          thumbBytes: thumbBytes,
          onTap: onTap,
          onLongPress: onLongPress,
        );
      case DocumentType.passport:
        return GenericDocumentCard(
          title: document.title,
          createdAt: document.createdAt,
          thumbBytes: thumbBytes,
          typeLabel: 'Hộ chiếu',
          onTap: onTap,
          onLongPress: onLongPress,
        );
      case DocumentType.other:
        return GenericDocumentCard(
          title: document.title,
          createdAt: document.createdAt,
          thumbBytes: thumbBytes,
          onTap: onTap,
          onLongPress: onLongPress,
        );
    }
  }
}
