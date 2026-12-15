import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/common/app_state.dart';
import '../../core/billing/purchase_service.dart';
import '../../core/theme/app_colors.dart';
import '../../data/image_item.dart';
import '../../data/image_repository.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<ImageItem> _items = [];
  bool _loading = true;
  RouterDelegate<Object>? _delegate;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Listen on routerDelegate (ChangeNotifier) so we reload when route changes.
    // GoRouter itself is a RouterConfig, not a ChangeNotifier — use the delegate.
    final newDelegate = GoRouter.of(context).routerDelegate;
    if (newDelegate != _delegate) {
      _delegate?.removeListener(_onRouteChanged);
      _delegate = newDelegate;
      newDelegate.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    _delegate?.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted && !_loading) _load();
  }

  Future<void> _load() async {
    final repo = context.read<ImageRepository>();
    final items = await repo.getAll();
    if (mounted) setState(() { _items = items; _loading = false; });
  }

  Future<void> _delete(String id) async {
    final repo = context.read<ImageRepository>();
    await repo.deleteItem(id);
    setState(() => _items.removeWhere((i) => i.id == id));
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final isPro = context.watch<PurchaseService>().isPro;
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('ImageForge'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _showInfo(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          slivers: [
            if (!isPro) SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _UsageBar(used: appState.dailyOps, total: AppState.freeDailyLimit),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
            else if (_items.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(scheme: scheme),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _ItemCard(
                      item: _items[i],
                      onDelete: () => _delete(_items[i].id),
                      onTap: () => context.push('/result', extra: {
                        'outputPath': _items[i].outputPath,
                        'operation': _items[i].operation,
                      }),
                    ),
                    childCount: _items.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showInfo(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('ImageForge'),
        content: const Text(
          'All image processing happens 100% on-device. No files are ever uploaded or shared without your action.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

class _UsageBar extends StatelessWidget {
  final int used;
  final int total;
  const _UsageBar({required this.used, required this.total});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$used / $total operations today',
                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: used / total,
                  backgroundColor: Theme.of(context).colorScheme.outlineVariant,
                  valueColor: const AlwaysStoppedAnimation(AppColors.forgeGreen),
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          TextButton(
            onPressed: () => context.push('/paywall'),
            child: Text('Upgrade', style: GoogleFonts.inter(color: AppColors.forgeGreen, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ColorScheme scheme;
  const _EmptyState({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.photo_library_outlined, size: 72, color: scheme.outlineVariant),
        const SizedBox(height: 16),
        Text(
          'No images processed yet',
          style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.w600, color: scheme.onSurface),
        ),
        const SizedBox(height: 8),
        Text(
          'Tap + to process your first image',
          style: GoogleFonts.inter(fontSize: 14, color: scheme.secondary),
        ),
      ],
    );
  }
}

class _ItemCard extends StatelessWidget {
  final ImageItem item;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  const _ItemCard({required this.item, required this.onDelete, required this.onTap});

  String _opLabel(String op) {
    switch (op) {
      case 'resize': return 'Resize';
      case 'compress': return 'Compress';
      case 'rotate': return 'Rotate';
      case 'flip': return 'Flip';
      case 'convert': return 'Convert';
      case 'to_pdf': return 'PDF';
      default: return op;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Dismissible(
      key: Key(item.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: item.outputPath.endsWith('.pdf')
                      ? Container(
                          width: 56, height: 56,
                          color: scheme.primaryContainer,
                          child: const Icon(Icons.picture_as_pdf_rounded, size: 32),
                        )
                      : Image.file(
                          File(item.outputPath),
                          width: 56, height: 56,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stack) => Container(
                            width: 56, height: 56,
                            color: scheme.surfaceContainerHighest,
                            child: Icon(Icons.broken_image_rounded, color: scheme.secondary),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.forgeGreenLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _opLabel(item.operation),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.forgeGreenDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.outputPath.split('/').last,
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        _formatDate(item.createdAt),
                        style: GoogleFonts.inter(fontSize: 12, color: scheme.secondary),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: scheme.secondary),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
