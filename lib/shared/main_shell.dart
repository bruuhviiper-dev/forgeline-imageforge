import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class MainShell extends StatelessWidget {
  final Widget child;
  const MainShell({super.key, required this.child});

  int _locationToIndex(String location) {
    if (location.startsWith('/settings')) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final idx = _locationToIndex(location);

    return Scaffold(
      body: child,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF059669),
        foregroundColor: Colors.white,
        onPressed: () => _pickImage(context),
        child: const Icon(Icons.add_photo_alternate_rounded),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: idx,
        onDestinationSelected: (i) {
          if (i == 0) context.go('/');
          if (i == 1) context.go('/settings');
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.photo_library_outlined),
            selectedIcon: Icon(Icons.photo_library_rounded),
            label: 'History',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
      ),
    );
  }

  Future<void> _pickImage(BuildContext context) async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null || !context.mounted) return;

    // Copy to temp file — image_picker may return a content:// URI on Android
    // which File() cannot read directly. XFile.readAsBytes() handles both schemes.
    final bytes = await file.readAsBytes();
    final tmpDir = await getTemporaryDirectory();
    final ext = p.extension(file.path).isNotEmpty ? p.extension(file.path) : '.jpg';
    final tmpFile = File('${tmpDir.path}/if_input_${DateTime.now().millisecondsSinceEpoch}$ext');
    await tmpFile.writeAsBytes(bytes);

    if (context.mounted) {
      context.push('/editor', extra: tmpFile.path);
    }
  }
}
