/// Implementación del repositorio de pedidos conectando servicios REST y almacenamiento SQLite.
library;

import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';

import '../../local/orders/photo_compressor.dart';
import '../../local/database/order_summary_dao.dart';
import '../../local/database/reciclatru_database.dart';
import '../../local/preferences/user_preferences_store.dart';
import '../../local/session/session_store.dart';
import '../saved_data_fallback.dart';
import '../../../model/orders/order.dart';
import '../../../domain/repository/orders/orders_repository.dart';
import '../../remote/api/orders/orders_api.dart';
import '../../remote/dto/orders/order_dtos.dart';
import '../../remote/mapper/orders/order_mapper.dart';
import '../../remote/network_exception.dart';

/// Traduce las respuestas REST de pedidos a los modelos usados por la app.
class OrdersRepositoryImpl implements OrdersRepository {
  OrdersRepositoryImpl(Dio dio, {required SessionStore sessionStore, required ReciclaTruDatabase database, required UserPreferencesStore preferences, PhotoCompressor? photoCompressor})
    : _api = OrdersApi(dio),
      _photoCompressor = photoCompressor ?? PhotoCompressor(),
      _sessionStore = sessionStore,
      _summaryDao = OrderSummaryDao(database),
      _preferences = preferences;
  final OrdersApi _api;
  final PhotoCompressor _photoCompressor;
  final SessionStore _sessionStore;
  final OrderSummaryDao _summaryDao;
  final UserPreferencesStore _preferences;

  @override
  Future<OrdersPage> getMyOrders({required String tab, String? cursor}) async {
    final parsedTab = OrdersTab.values.byName(tab.toLowerCase());
    final userId = _sessionStore.currentSession?.userId;
    late final OrdersPage page;
    try {
      page = mapOrderPage(await apiCall(() => _api.getMyOrders(tab: tab.toUpperCase(), limit: 20, cursor: cursor)));
    } catch (error, stackTrace) {
      if (cursor != null || userId == null || !allowsSavedData(error)) rethrow;
      try {
        final saved = await _summaryDao.getAll(userId, parsedTab);
        final savedAt = await _preferences.getLastSync('orders_${parsedTab.name}_$userId');
        if (savedAt == null) Error.throwWithStackTrace(error, stackTrace);
        return OrdersPage(items: saved, savedAt: savedAt);
      } catch (_) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    }
    if (page.savedAt == null && cursor == null && userId != null) {
      try {
        await _summaryDao.replaceAll(userId, parsedTab, page.items);
        await _preferences.saveLastSync('orders_${parsedTab.name}_$userId', DateTime.now());
      } catch (_) {
        // La API sigue siendo la fuente principal aunque el guardado local falle.
      }
    }
    return page;
  }

  @override
  Future<Order?> getOrder(String id) async =>
      mapOrder(await apiCall(() => _api.getOrder(id)));

  @override
  Future<Order> createOrder(List<OrderItem> items) async => mapOrder(
    await apiCall(
      () => _api.createOrder(
        ServicingOrderInitiateRequestDto(
          items
              .map(
                (item) => OrderItemDto(
                  description: item.description,
                  weightKg: item.weightKg,
                ),
              )
              .toList(),
        ),
      ),
    ),
  );

  @override
  Future<Order> updateOrder(String id, List<OrderItem> items) async => mapOrder(
    await apiCall(
      () => _api.updateOrder(
        id,
        ServicingOrderUpdateRequestDto(
          items
              .map(
                (item) => OrderItemDto(
                  description: item.description,
                  weightKg: item.weightKg,
                ),
              )
              .toList(),
        ),
      ),
    ),
  );

  @override
  Future<Order> cancelOrder(String id) async =>
      mapOrder(await apiCall(() => _api.cancelOrder(id)));

  @override
  Future<Order> markCollected(String id) async =>
      mapOrder(await apiCall(() => _api.markCollected(id)));

  @override
  Future<List<OrderAcceptance>> getAcceptances(String id) async {
    return (await apiCall(() => _api.getAcceptances(id))).items;
  }

  @override
  Future<Order> chooseRecycler(String id, String acceptanceId) async =>
      mapOrder(
        await apiCall(
          () => _api.chooseRecycler(id, ChooseRecyclerRequestDto(acceptanceId)),
        ),
      );

  /// Elimina una foto existente mediante la operación de terminación de la API.
  @override
  Future<void> removePhoto(String orderId, String photoId) async {
    await apiCall(() => _api.removePhoto(orderId, photoId));
  }

  /// Sube una imagen elegida en cámara o galería al endpoint del pedido.
  @override
  Future<OrderPhoto> uploadPhoto(String orderId, String filePath) async {
    // Reproduce el límite, la calidad JPEG y la rotación de PhotoCompressor.kt.
    final bytes = await _photoCompressor.compress(filePath);
    final file = MultipartFile.fromBytes(
      bytes,
      filename: 'foto.jpg',
      contentType: MediaType('image', 'jpeg'),
    );
    return (await apiCall(() => _api.uploadPhoto(orderId, file))).photo;
  }
}
