/// Define el componente reutilizable rt acceptance chip del sistema visual compartido por las pantallas.
import 'package:flutter/material.dart';
import 'rt_badge.dart';



/// Estado visible de la aceptación de un reciclador.
enum RtAcceptanceState { waiting, chosen }

/// Chip accesible que distingue una aceptación pendiente de la selección final.
class RtAcceptanceChip extends StatelessWidget {
  const RtAcceptanceChip({super.key, required this.state});
  final RtAcceptanceState state;

  @override
  Widget build(BuildContext context) {
    final chosen = state == RtAcceptanceState.chosen;
    return RtBadge(
      text: chosen ? 'Elegido' : 'Esperando confirmación',
      icon: chosen ? Icons.verified : Icons.hourglass_top,
      variant: chosen ? RtBadgeVariant.chosen : RtBadgeVariant.pending,
    );
  }
}
