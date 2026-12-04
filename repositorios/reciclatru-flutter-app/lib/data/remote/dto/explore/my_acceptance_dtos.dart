/// DTOs de la respuesta paginada de pedidos aceptados.
class MyAcceptanceListOutputDto {
  const MyAcceptanceListOutputDto({required this.items, this.nextCursor, this.savedAt});
  final DateTime? savedAt;
  final List<Map<String, dynamic>> items;
  final String? nextCursor;

  factory MyAcceptanceListOutputDto.fromJson(Map<String, dynamic> json, {int? saved}) {
    final rows = json['items'];
    return MyAcceptanceListOutputDto(
      savedAt: saved == null ? null : DateTime.fromMillisecondsSinceEpoch(saved),
      items: rows is List ? rows.whereType<Map>().map((row) => Map<String, dynamic>.from(row)).toList() : const [],
      nextCursor: json['nextCursor']?.toString(),
    );
  }
}
