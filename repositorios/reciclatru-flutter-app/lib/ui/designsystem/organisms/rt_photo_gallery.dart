/// Define el componente reutilizable rt photo gallery del sistema visual compartido por las pantallas.
import 'package:flutter/material.dart';
import '../atoms/rt_order_photo.dart';
import 'package:reciclatru/ui/designsystem/atoms/rt_photo_thumb.dart';
import 'package:reciclatru/ui/designsystem/theme/rt_spacing.dart';

/// Fotos de un pedido en su detalle con título y visor a pantalla completa.
class RtPhotoGallery extends StatelessWidget {
  const RtPhotoGallery({super.key, required this.photos});
  final List<String> photos;

  @override
  Widget build(BuildContext context) {
    if (photos.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Fotos (${photos.length})',
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: RtSpacing.s2),
        SizedBox(
          height: RtSize.thumbLg,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: photos.length,
            separatorBuilder: (_, _) => const SizedBox(width: RtSpacing.s2),
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () => _openPhotoViewer(context, index),
                child: RtPhotoThumb(
                  model: photos[index],
                  size: RtSize.thumbLg,
                ),
              );
            },
          ),
        ),
        const SizedBox(height: RtSpacing.s3),
      ],
    );
  }

  void _openPhotoViewer(BuildContext context, int initialIndex) {
    showDialog<void>(
      context: context,
      useSafeArea: false,
      builder: (context) => _PhotoViewerDialog(
        photos: photos,
        initialIndex: initialIndex,
      ),
    );
  }
}

class _PhotoViewerDialog extends StatefulWidget {
  const _PhotoViewerDialog({
    required this.photos,
    required this.initialIndex,
  });

  final List<String> photos;
  final int initialIndex;

  @override
  State<_PhotoViewerDialog> createState() => _PhotoViewerDialogState();
}

class _PhotoViewerDialogState extends State<_PhotoViewerDialog> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.inverseSurface,
      body: SafeArea(
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: widget.photos.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                final url = widget.photos[index];
                return InteractiveViewer(
                  minScale: 1.0,
                  maxScale: 4.0,
                  child: Center(
                    child: RtOrderPhoto(
                      source: url,
                      fit: BoxFit.contain,
                    ),
                  ),
                );
              },
            ),
            Positioned(
              top: RtSpacing.s2,
              left: RtSpacing.s4,
              right: RtSpacing.s4,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${_currentIndex + 1} / ${widget.photos.length}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colors.onInverseSurface,
                        ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close_rounded,
                      color: colors.onInverseSurface,
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
