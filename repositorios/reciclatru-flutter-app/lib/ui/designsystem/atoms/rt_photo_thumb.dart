import 'package:flutter/material.dart';
import 'rt_order_photo.dart';
import 'package:reciclatru/ui/designsystem/theme/rt_spacing.dart';

/// Miniatura cuadrada de una foto; usa un ícono cuando no hay imagen y botón de quitar opcional.
class RtPhotoThumb extends StatelessWidget {
  const RtPhotoThumb({
    super.key,
    this.model,
    this.size = 80,
    this.contentDescription,
    this.onRemove,
    this.local = false,
  });

  final String? model;
  final bool local;
  final double size;
  final String? contentDescription;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final source = model?.trim();

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(RtRadii.sm),
            child: Container(
              width: size,
              height: size,
              color: colors.surfaceContainerHighest,
              child: source == null || source.isEmpty
                  ? Center(child: Icon(Icons.inventory_2_rounded,
                      size: RtSize.iconMd, color: colors.onSurfaceVariant))
                  : RtOrderPhoto(source: source, local: local,
                      fit: BoxFit.cover, label: contentDescription),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: 4,
              right: 4,
              child: Material(
                color: colors.inverseSurface,
                shape: const CircleBorder(),
                child: InkWell(
                  onTap: onRemove,
                  customBorder: const CircleBorder(),
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Icon(
                      Icons.close_rounded,
                      size: RtSize.iconXs,
                      color: colors.onInverseSurface,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
