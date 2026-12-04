import 'package:flutter/material.dart';

/// Actualización por deslizamiento con los colores de ReciclaTru.
class RtRefreshIndicator extends StatelessWidget {
  const RtRefreshIndicator({super.key, required this.onRefresh, required this.child});

  final RefreshCallback onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return RefreshIndicator(
      color: colors.primary,
      backgroundColor: colors.surface,
      onRefresh: onRefresh,
      child: child,
    );
  }
}
