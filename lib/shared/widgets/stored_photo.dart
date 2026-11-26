import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../media/photo_storage.dart';

class StoredPhoto extends ConsumerWidget {
  const StoredPhoto({
    super.key,
    required this.relativePath,
    this.icon = Icons.directions_car_filled,
  });

  final String? relativePath;
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    if (relativePath == null || relativePath!.isEmpty) {
      return _placeholder(scheme);
    }

    final file = ref.watch(storedFileProvider(relativePath!));
    return file.when(
      data: (image) {
        if (image == null) return _placeholder(scheme);
        return Image.file(
          image,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        );
      },
      loading: () => _placeholder(scheme),
      error: (_, _) => _placeholder(scheme),
    );
  }

  Widget _placeholder(ColorScheme scheme) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [scheme.primary, scheme.primaryContainer],
        ),
      ),
      child: Center(child: Icon(icon, size: 64, color: scheme.onPrimary)),
    );
  }
}
