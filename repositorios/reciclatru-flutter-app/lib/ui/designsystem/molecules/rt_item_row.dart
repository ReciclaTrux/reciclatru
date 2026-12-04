/// Define el componente reutilizable rt item row del sistema visual compartido por las pantallas.
import 'package:flutter/material.dart';
import '../atoms/rt_text_field.dart';

/// Fila editable de material y peso con controladores de texto sincronizados para evitar pérdida de foco o cursor.
class RtItemRow extends StatelessWidget {
  const RtItemRow({
    required this.description,
    required this.onDescriptionChange,
    required this.weight,
    required this.onWeightChange,
    required this.onRemove,
    this.error,
    this.descriptionInvalid = false,
    this.weightInvalid = false,
    super.key,
  });

  final String description;
  final ValueChanged<String> onDescriptionChange;
  final String weight;
  final ValueChanged<String> onWeightChange;
  final VoidCallback onRemove;
  final String? error;
  final bool descriptionInvalid;
  final bool weightInvalid;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              flex: 3,
              child: RtTextField(
                label: 'Material', placeholder: 'Botellas de plástico',
                value: description, onValueChange: onDescriptionChange,
                error: descriptionInvalid ? 'Revisa el material' : null,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: RtTextField(
                label: 'Peso', placeholder: '0', suffix: 'kg',
                value: weight, onValueChange: onWeightChange,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                error: weightInvalid ? 'Revisa el peso' : null,
              ),
            ),
            IconButton(
              tooltip: 'Quitar ítem',
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
        if (error != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(error!, style: TextStyle(color: colors.error)),
          ),
        ],
      ],
    );
  }
}
