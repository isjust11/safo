import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:safo/core/security/key_session_manager.dart';
import 'package:safo/di/injection.dart';
import 'package:safo/domain/entities/document_type.dart';
import 'package:safo/domain/repositories/document_repository.dart';
import 'package:safo/features/auth/cubit/auth_cubit.dart';
import 'package:safo/ui/theme/app_colors.dart';

class VaultPlaceholderScreen extends StatelessWidget {
  const VaultPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = getIt<DocumentRepository>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Safe Folio'),
        actions: [
          IconButton(
            icon: const Icon(Icons.backup_outlined),
            tooltip: 'Export backup',
            onPressed: () => _exportBackup(context),
          ),
          IconButton(
            icon: const Icon(Icons.file_upload_outlined),
            tooltip: 'Import backup',
            onPressed: () => _importBackup(context),
          ),
          IconButton(
            icon: const Icon(Icons.lock_outline),
            onPressed: () {
              context.read<AuthCubit>().lock();
              context.go('/unlock');
            },
          ),
        ],
      ),
      body: StreamBuilder(
        stream: repository.watchAll(),
        builder: (context, snapshot) {
          final docs = snapshot.data ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text(
                'No documents yet.\nTap + to add a test image.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.muted),
              ),
            );
          }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              return ListTile(
                title: Text(doc.title),
                subtitle: Text(doc.type.name),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => repository.delete(doc.uuid),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _addDocument(context, repository),
        child: const Icon(Icons.add),
      ),
    );
  }

  Future<void> _addDocument(BuildContext context, DocumentRepository repository) async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final bytes = await image.readAsBytes();
    await repository.create(
      title: image.name,
      type: DocumentType.other,
      frontBytes: bytes,
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final session = getIt<KeySessionManager>();
      // Need PIN unlock for recovery key — prompt user
      final pin = await _promptPin(context, title: 'Enter PIN to export backup');
      if (pin == null) return;

      final unlocked = await session.unlockWithPin(pin);
      if (!unlocked) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Incorrect PIN')),
          );
        }
        return;
      }

      final payload = await session.getRecoveryExportPayload();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/backup_test.enc');
      await file.writeAsBytes(payload);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup saved: ${file.path}')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  Future<void> _importBackup(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles();
      if (result == null || result.files.single.path == null) return;

      final pin = await _promptPin(context, title: 'Enter PIN to restore backup');
      if (pin == null) return;

      final bytes = await File(result.files.single.path!).readAsBytes();
      final session = getIt<KeySessionManager>();
      await session.importRecoveryBackup(bytes, pin);

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored')),
        );
        context.go('/vault');
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Import failed: $e')),
        );
      }
    }
  }

  Future<String?> _promptPin(BuildContext context, {required String title}) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          obscureText: true,
          maxLength: 4,
          decoration: const InputDecoration(counterText: ''),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text), child: const Text('OK')),
        ],
      ),
    );
  }
}
