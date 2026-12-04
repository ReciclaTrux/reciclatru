/// Mapeador de respuestas de la API de pedidos a los modelos de dominio.
library;

import '../../../../model/orders/order.dart';
import '../../api_urls.dart';
import '../../dto/orders/order_dtos.dart';

/// Convierte DTOs de pedidos a modelos usados por la capa de presentación.
Order mapOrder(ServicingOrderOutputDto dto) =>
    Order.fromRecord(withAbsoluteApiImageUrls(dto.record));
OrdersPage mapOrderPage(ServicingOrderListOutputDto dto) =>
    OrdersPage(items: dto.items, nextCursor: dto.nextCursor, savedAt: dto.savedAt);
