import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:safo/ui/theme/app_colors.dart';

class SecurePdfViewer extends StatefulWidget {
  const SecurePdfViewer({super.key, required this.bytes});

  final Uint8List bytes;

  @override
  State<SecurePdfViewer> createState() => _SecurePdfViewerState();
}

class _SecurePdfViewerState extends State<SecurePdfViewer> {
  PdfControllerPinch? _controller;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      if (!mounted) return;
      setState(() {
        _controller = PdfControllerPinch(
          document: PdfDocument.openData(widget.bytes),
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.accent),
      );
    }
    if (_error != null || _controller == null) {
      return Center(
        child: Text(
          'Không thể mở PDF',
          style: TextStyle(color: AppColors.danger.withValues(alpha: 0.9)),
        ),
      );
    }
    return PdfViewPinch(controller: _controller!);
  }
}
