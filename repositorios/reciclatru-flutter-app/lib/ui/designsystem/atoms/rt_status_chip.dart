/// Define el componente reutilizable rt status chip del sistema visual compartido por las pantallas.
import 'package:flutter/material.dart';
import 'rt_badge.dart';

/// Estados que presenta la etiqueta de pedido equivalente a la de Kotlin.
enum RtOrderStatus { pending, confirmed, collected, cancelled }

/// Etiqueta de estado con texto e ícono, sin depender solo del color.
class RtStatusChip extends StatelessWidget {
  const RtStatusChip({required this.status, super.key});
  final RtOrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, icon, variant) = switch (status) {
      RtOrderStatus.pending => ('Pendiente', Icons.schedule, RtBadgeVariant.pending),
      RtOrderStatus.confirmed => ('Confirmado', Icons.how_to_reg, RtBadgeVariant.confirmed),
      RtOrderStatus.collected => ('Recolectado', Icons.recycling, RtBadgeVariant.collected),
      RtOrderStatus.cancelled => ('Cancelado', Icons.block, RtBadgeVariant.cancelled),
    };
    return RtBadge(text: label, icon: icon, variant: variant);
  }
}
