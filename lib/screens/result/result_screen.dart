import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';

class ResultScreen extends StatefulWidget {
  final String outputPath;
  final String operation;
  const ResultScreen({super.key, required this.outputPath, required this.operation});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  int? _newSize;

  @override
  void initState() {
    super.initState();
    _loadSizes();
  }

  Future<void> _loadSizes() async {
    try {
      final newFile = File(widget.outputPath);
      if (await newFile.exists()) {
        setState(() { _newSize = newFile.lengthSync(); });
      }
    } catch (_) {}
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)}KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)}MB';
  }

  Future<void> _share() async {
    await Share.shareXFiles([XFile(widget.outputPath)]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isPdf = widget.outputPath.endsWith('.pdf');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => context.go('/'),
        ),
        title: Row(children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.forgeGreen, size: 20),
          const SizedBox(width: 6),
          const Text('Done!'),
        ]),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Container(
                    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.4),
                    color: scheme.surfaceContainerHighest,
                    width: double.infinity,
                    child: isPdf
                        ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.picture_as_pdf_rounded, size: 72, color: AppColors.forgeGreen),
                            const SizedBox(height: 8),
                            Text('PDF Created', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                          ])
                        : Image.file(
                            File(widget.outputPath),
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stack) => const Icon(Icons.broken_image_rounded, size: 48),
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_newSize != null) ...[
                          _InfoRow(label: 'File size', value: _formatSize(_newSize!)),
                          _InfoRow(label: 'Operation', value: _opLabel(widget.operation)),
                          _InfoRow(label: 'Format', value: widget.outputPath.split('.').last.toUpperCase()),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _share,
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('Share'),
                    style: FilledButton.styleFrom(backgroundColor: AppColors.forgeGreen),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.go('/'),
                    icon: const Icon(Icons.home_rounded),
                    label: const Text('Back to Home'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _opLabel(String op) {
    switch (op) {
      case 'resize': return 'Resize';
      case 'compress': return 'Compress';
      case 'rotate': return 'Rotate';
      case 'flip': return 'Flip';
      case 'convert': return 'Format Convert';
      case 'to_pdf': return 'Image to PDF';
      default: return op;
    }
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: GoogleFonts.inter(fontSize: 14, color: Theme.of(context).colorScheme.secondary)),
          Text(value, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
