import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:life_tracker/core/l10n.dart';
import 'package:life_tracker/features/media/media_client.dart';

/// Фото заметки, которое лежит на сервере в папке media.
class NotePhoto extends ConsumerWidget {
  const NotePhoto({
    super.key,
    required this.photoId,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 14,
  });

  final String photoId;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final media = ref.watch(mediaClientProvider);
    final radiusValue = BorderRadius.circular(radius);

    Widget placeholder(IconData icon) {
      return ClipRRect(
        borderRadius: radiusValue,
        child: Container(
          width: width,
          height: height,
          color: scheme.surfaceContainerHighest,
          alignment: Alignment.center,
          child: Icon(icon, color: scheme.onSurfaceVariant),
        ),
      );
    }

    if (media.baseUrl.isEmpty || media.token.isEmpty) {
      return placeholder(Icons.image_outlined);
    }

    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width ?? 0) > 0
        ? ((width! * devicePixelRatio).round())
        : null;

    return ClipRRect(
      borderRadius: radiusValue,
      child: Image.network(
        media.urlFor(photoId),
        headers: media.headers,
        width: width,
        height: height,
        fit: fit,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: width,
            height: height,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
        errorBuilder: (context, error, stack) => Tooltip(
          message: l10n.notePhotoUnavailable,
          child: Container(
            width: width,
            height: height,
            color: scheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: Icon(
              Icons.broken_image_outlined,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}
