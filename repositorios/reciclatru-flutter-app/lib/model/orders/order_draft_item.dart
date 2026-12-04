/// Representa una fila escrita en el formulario de publicación.
/// El peso se guarda como texto para restaurar exactamente lo que escribió la persona.
class OrderDraftItem {
  const OrderDraftItem({required this.description, required this.weight});

  final String description;
  final String weight;
}
