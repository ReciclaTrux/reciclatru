/// Implementación del repositorio de exploración de pedidos y aceptaciones.
library;

import 'package:dio/dio.dart';

import '../../../data/local/database/my_acceptance_dao.dart';
import '../../../data/local/database/reciclatru_database.dart';
import '../../../data/local/preferences/user_preferences_store.dart';
import '../../../data/local/session/session_store.dart';
import '../../../domain/repository/explore/my_acceptances_repository.dart';
import '../../../model/explore/my_acceptance.dart';
import '../../remote/mapper/explore/my_acceptance_mapper.dart';
import '../saved_data_fallback.dart';

import '../../../domain/repository/explore/explore_repository.dart';
import '../../../model/explore/available_order.dart';
import '../../../model/explore/available_order_detail.dart';
import '../../remote/network_exception.dart';
import '../../remote/api/explore/explore_api.dart';
import '../../remote/mapper/explore/explore_mapper.dart';
import '../../remote/mapper/explore/available_order_detail_mapper.dart';

/// Implementación REST de la exploración que corresponde al rol reciclador.
class ExploreRepositoryImpl implements ExploreRepository, MyAcceptancesRepository {
  ExploreRepositoryImpl(Dio dio, {required SessionStore sessionStore, required ReciclaTruDatabase database, required UserPreferencesStore preferences}) : _api = ExploreApi(dio), _sessionStore = sessionStore, _acceptanceDao = MyAcceptanceDao(database), _preferences = preferences;
  final ExploreApi _api;
  final SessionStore _sessionStore;
  final MyAcceptanceDao _acceptanceDao;
  final UserPreferencesStore _preferences;

  @override
  Future<AvailableOrdersPage> getAvailableOrders(
    GeoPoint? location, {
    String? cursor,
  }) async {
    final dto = await apiCall(
      () => _api.getAvailableOrders(
        latitude: location?.latitude,
        longitude: location?.longitude,
        cursor: cursor,
      ),
    );
    return mapAvailableOrders(dto);
  }

  @override
  Future<AvailableOrderDetail> getOrderDetail(
    String id,
    GeoPoint? location,
  ) async => mapAvailableOrderDetail(
    await apiCall(
      () => _api.getOrderDetail(
        id,
        latitude: location?.latitude,
        longitude: location?.longitude,
      ),
    ),
  );

  @override
  Future<AvailableOrderDetail> acceptOrder(String id) async =>
      mapAvailableOrderDetail(await apiCall(() => _api.acceptOrder(id)));

  /// Carga la primera página desde el servidor y permite respaldo solo ante fallas temporales.
  @override
  Future<MyAcceptancesPage> getMyAcceptances(AcceptancesTab tab, {String? cursor}) async {
    final userId = _sessionStore.currentSession?.userId;
    late final MyAcceptancesPage page;
    try {
      final dto = await apiCall(() => _api.getMyAcceptances(tab: acceptancesTabQuery(tab), cursor: cursor));
      page = mapMyAcceptances(dto);
    } catch (error, stackTrace) {
      if (cursor != null || userId == null || !allowsSavedData(error)) rethrow;
      try {
        final saved = await _acceptanceDao.getAll(userId, tab);
        final savedAt = await _preferences.getLastSync('acceptances_${tab.name}_$userId');
        if (savedAt == null) Error.throwWithStackTrace(error, stackTrace);
        return MyAcceptancesPage(items: saved, savedAt: savedAt);
      } catch (_) {
        Error.throwWithStackTrace(error, stackTrace);
      }
    }
    if (page.savedAt == null && cursor == null && userId != null) {
      try {
        await _acceptanceDao.replaceAll(userId, tab, page.items);
        await _preferences.saveLastSync('acceptances_${tab.name}_$userId', DateTime.now());
      } catch (_) {
        // La consulta se considera válida aunque el guardado local falle.
      }
    }
    return page;
  }

}
