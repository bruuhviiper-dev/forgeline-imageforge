import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:uuid/uuid.dart';
import '../../core/common/app_state.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/image_item.dart';
import '../../data/image_repository.dart';
import '../../services/image_service.dart';

enum _Tab { resize, compress, rotate, convert, toPdf }

class ImageEditorScreen extends StatefulWidget {
  final String inputPath;
  const ImageEditorScreen({super.key, required this.inputPath});

  @override
  State<ImageEditorScreen> createState() => _ImageEditorScreenState();
}

class _ImageEditorScreenState extends State<ImageEditorScreen> with SingleTickerProviderStateMixin {
  late final TabController _tab;
  bool _processing = false;

  // Resize
  double _scalePreset = 0.5;
  final _wCtrl = TextEditingController();
  final _hCtrl = TextEditingController();
  bool _lockAspect = true;
  Size? _origSize;

  // Compress
  int _quality = 80;

  // Rotate: null = rotate selected, true = flip H, false = flip V
  int _rotateDeg = 90;
  bool? _flipAction;

  // Convert
  String _format = 'jpg';
  int _convertQuality = 90;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 5, vsync: this);
    _loadImageSize();
  }

  Future<void> _loadImageSize() async {
    try {
      final bytes = await File(widget.inputPath).readAsBytes();
      final codec = await decodeImageFromList(bytes);
      if (mounted) {
        setState(() {
          _origSize = Size(codec.width.toDouble(), codec.height.toDouble());
          _wCtrl.text = (codec.width * _scalePreset).round().toString();
          _hCtrl.text = (codec.height * _scalePreset).round().toString();
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _tab.dispose();
    _wCtrl.dispose();
    _hCtrl.dispose();
    super.dispose();
  }

  Future<void> _apply() async {
    final appState = context.read<AppState>();
    final isPro = context.read<PurchaseService>().isPro;
    final svc = context.read<ImageService>();
    final repo = context.read<ImageRepository>();
    final canOp = await appState.consumeOp(isPro);
    if (!canOp) {
      if (mounted) context.push('/paywall');
      return;
    }

    setState(() => _processing = true);
    try {
      String outPath;
      String operation;

      final tab = _Tab.values[_tab.index];
      switch (tab) {
        case _Tab.resize:
          final w = int.tryParse(_wCtrl.text) ?? 800;
          final h = int.tryParse(_hCtrl.text) ?? 600;
          outPath = await svc.resize(widget.inputPath, w, h);
          operation = 'resize';
          break;
        case _Tab.compress:
          outPath = await svc.compress(widget.inputPath, _quality);
          operation = 'compress';
          break;
        case _Tab.rotate:
          if (_flipAction != null) {
            outPath = await svc.flip(widget.inputPath, _flipAction!);
            operation = 'flip';
          } else {
            outPath = await svc.rotate(widget.inputPath, _rotateDeg);
            operation = 'rotate';
          }
          break;
        case _Tab.convert:
          outPath = await svc.convertFormat(widget.inputPath, _format, quality: _convertQuality);
          operation = 'convert';
          break;
        case _Tab.toPdf:
          outPath = await svc.toPdf([widget.inputPath]);
          operation = 'to_pdf';
          break;
      }

      await repo.insertItem(ImageItem(
        id: const Uuid().v4(),
        originalPath: widget.inputPath,
        outputPath: outPath,
        operation: operation,
        createdAt: DateTime.now(),
      ));

      if (mounted) {
        context.pushReplacement('/result', extra: {
          'outputPath': outPath,
          'operation': operation,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Image'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton(
              onPressed: _processing ? null : _apply,
              style: FilledButton.styleFrom(
                minimumSize: const Size(80, 36),
                backgroundColor: AppColors.forgeGreen,
              ),
              child: _processing
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Apply'),
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tab,
          isScrollable: true,
          labelStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
          tabs: const [
            Tab(text: 'Resize'),
            Tab(text: 'Compress'),
            Tab(text: 'Rotate'),
            Tab(text: 'Convert'),
            Tab(text: 'To PDF'),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.35),
            color: scheme.surfaceContainerHighest,
            child: Center(
              child: Image.file(
                File(widget.inputPath),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stack) => const Icon(Icons.broken_image_rounded, size: 48),
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tab,
              children: [
                _ResizePanel(
                  wCtrl: _wCtrl,
                  hCtrl: _hCtrl,
                  origSize: _origSize,
                  lockAspect: _lockAspect,
                  onPreset: (scale) {
                    setState(() {
                      _scalePreset = scale;
                      if (_origSize != null) {
                        _wCtrl.text = (_origSize!.width * scale).round().toString();
                        _hCtrl.text = (_origSize!.height * scale).round().toString();
                      }
                    });
                  },
                  onLockToggle: () => setState(() => _lockAspect = !_lockAspect),
                ),
                _CompressPanel(
                  quality: _quality,
                  onChanged: (v) => setState(() => _quality = v),
                ),
                _RotatePanel(
                  rotateDeg: _rotateDeg,
                  flipAction: _flipAction,
                  onRotate: (d) => setState(() { _rotateDeg = d; _flipAction = null; }),
                  onFlip: (h) => setState(() { _flipAction = h; }),
                ),
                _ConvertPanel(
                  format: _format,
                  quality: _convertQuality,
                  onFormat: (f) => setState(() => _format = f),
                  onQuality: (q) => setState(() => _convertQuality = q),
                ),
                _ToPdfPanel(inputPath: widget.inputPath),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ResizePanel extends StatelessWidget {
  final TextEditingController wCtrl;
  final TextEditingController hCtrl;
  final Size? origSize;
  final bool lockAspect;
  final void Function(double) onPreset;
  final VoidCallback onLockToggle;
  const _ResizePanel({
    required this.wCtrl, required this.hCtrl, required this.origSize,
    required this.lockAspect, required this.onPreset, required this.onLockToggle,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Presets', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final p in [0.25, 0.5, 0.75, 1.0])
            ChoiceChip(
              label: Text('${(p * 100).round()}%'),
              selected: false,
              onSelected: (_) => onPreset(p),
            ),
        ],
      ),
      const SizedBox(height: 16),
      Row(children: [
        Expanded(child: TextField(
          controller: wCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Width (px)', border: OutlineInputBorder()),
        )),
        const SizedBox(width: 12),
        Expanded(child: TextField(
          controller: hCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Height (px)', border: OutlineInputBorder()),
        )),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        Switch(value: lockAspect, onChanged: (_) => onLockToggle()),
        Text('Lock aspect ratio', style: GoogleFonts.inter(fontSize: 14)),
      ]),
      if (origSize != null)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            'Original: ${origSize!.width.round()} × ${origSize!.height.round()} px',
            style: GoogleFonts.inter(fontSize: 12, color: Theme.of(context).colorScheme.secondary),
          ),
        ),
    ]);
  }
}

class _CompressPanel extends StatelessWidget {
  final int quality;
  final void Function(int) onChanged;
  const _CompressPanel({required this.quality, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final reduction = ((1 - quality / 100) * 100).round();
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text('Quality', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
        Text('$quality%', style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.forgeGreen)),
      ]),
      Slider(
        value: quality.toDouble(),
        min: 10, max: 100,
        divisions: 18,
        activeColor: AppColors.forgeGreen,
        onChanged: (v) => onChanged(v.round()),
      ),
      const SizedBox(height: 8),
      Text(
        'Estimated file size reduction: ~$reduction%',
        style: GoogleFonts.inter(fontSize: 13, color: Theme.of(context).colorScheme.secondary),
      ),
      const SizedBox(height: 8),
      _QualityHint(quality: quality),
    ]);
  }
}

class _QualityHint extends StatelessWidget {
  final int quality;
  const _QualityHint({required this.quality});

  @override
  Widget build(BuildContext context) {
    final String label;
    if (quality >= 85) {
      label = 'Excellent — near lossless';
    } else if (quality >= 70) {
      label = 'Good — recommended for sharing';
    } else if (quality >= 50) {
      label = 'Fair — small file size';
    } else {
      label = 'Low — maximum compression';
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.forgeGreenLight,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: GoogleFonts.inter(fontSize: 13, color: AppColors.forgeGreenDark)),
    );
  }
}

class _RotatePanel extends StatelessWidget {
  final int rotateDeg;
  final bool? flipAction;
  final void Function(int) onRotate;
  final void Function(bool) onFlip;
  const _RotatePanel({required this.rotateDeg, required this.flipAction, required this.onRotate, required this.onFlip});

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Rotate', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final d in [90, 180, 270])
            ActionChip(
              label: Text('$d°'),
              onPressed: () => onRotate(d),
              backgroundColor: rotateDeg == d && flipAction == null ? AppColors.forgeGreenLight : null,
            ),
        ],
      ),
      const SizedBox(height: 16),
      Text('Flip', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          ActionChip(
            label: const Text('Flip Horizontal'),
            onPressed: () => onFlip(true),
            backgroundColor: flipAction == true ? AppColors.forgeGreenLight : null,
          ),
          ActionChip(
            label: const Text('Flip Vertical'),
            onPressed: () => onFlip(false),
            backgroundColor: flipAction == false ? AppColors.forgeGreenLight : null,
          ),
        ],
      ),
    ]);
  }
}

class _ConvertPanel extends StatelessWidget {
  final String format;
  final int quality;
  final void Function(String) onFormat;
  final void Function(int) onQuality;
  const _ConvertPanel({required this.format, required this.quality, required this.onFormat, required this.onQuality});

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Output Format', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        children: [
          for (final f in ['jpg', 'png', 'webp'])
            ChoiceChip(
              label: Text(f.toUpperCase()),
              selected: format == f,
              selectedColor: AppColors.forgeGreenLight,
              onSelected: (_) => onFormat(f),
            ),
        ],
      ),
      if (format != 'png') ...[
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Quality', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
          Text('$quality%', style: GoogleFonts.inter(fontWeight: FontWeight.w700, color: AppColors.forgeGreen)),
        ]),
        Slider(
          value: quality.toDouble(),
          min: 10, max: 100,
          divisions: 18,
          activeColor: AppColors.forgeGreen,
          onChanged: (v) => onQuality(v.round()),
        ),
      ],
    ]);
  }
}

class _ToPdfPanel extends StatelessWidget {
  final String inputPath;
  const _ToPdfPanel({required this.inputPath});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Convert to PDF', style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14)),
          const SizedBox(height: 8),
          Text(
            'Your selected image will be converted to a single-page PDF.',
            style: GoogleFonts.inter(fontSize: 14, color: Theme.of(context).colorScheme.secondary),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.image_rounded),
              title: Text(
                inputPath.split('/').last,
                style: GoogleFonts.inter(fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
