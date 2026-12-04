import 'package:flutter/material.dart';
import '../../../model/explore/my_acceptance.dart';
import '../atoms/rt_badge.dart';
import '../atoms/rt_acceptance_chip.dart';
import '../molecules/rt_meta_row.dart';
import '../theme/rt_spacing.dart';

/// Tarjeta de una aceptación con zona, peso, fecha y estado recibido del servidor.
class RtAcceptedOrderCard extends StatelessWidget {
  const RtAcceptedOrderCard({super.key, required this.acceptance, required this.weight, required this.date, required this.onTap});
  final MyAcceptance acceptance;
  final String weight;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chosen = acceptance.label == AcceptanceLabel.chosen;
    final colors = theme.colorScheme;
    final badge = switch (acceptance.label) {
      AcceptanceLabel.chosen => const RtAcceptanceChip(state: RtAcceptanceState.chosen),
      AcceptanceLabel.awaitingConfirmation => const RtAcceptanceChip(state: RtAcceptanceState.waiting),
      AcceptanceLabel.notChosen => const RtBadge(text: 'No elegido', variant: RtBadgeVariant.cancelled),
      AcceptanceLabel.cancelledByNeighbor => const RtBadge(text: 'Cancelado por el vecino', variant: RtBadgeVariant.cancelled),
      AcceptanceLabel.collected => const RtBadge(text: 'Recolectado', variant: RtBadgeVariant.collected),
    };
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RtRadii.lg),
        side: BorderSide(color: chosen ? colors.secondary : colors.outlineVariant, width: chosen ? 2 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(RtSpacing.s3),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(acceptance.zone.isEmpty ? 'Trujillo' : acceptance.zone, style: theme.textTheme.titleMedium)),
              badge,
            ]),
            const SizedBox(height: RtSpacing.s2),
            RtMetaRow(items: [
              RtMeta(Icons.scale_rounded, weight),
              RtMeta(Icons.schedule, date),
            ]),
            if (chosen) ...[
              const Divider(height: 20),
              Row(children: [
                Icon(Icons.local_shipping, size: 16, color: colors.secondary),
                const SizedBox(width: 8),
                Expanded(child: Text('Te eligieron. Ir a recoger', style: TextStyle(color: colors.secondary))),
                Icon(Icons.chevron_right, size: 20, color: colors.secondary),
              ]),
            ],
          ]),
        ),
      ),
    );
  }
}
