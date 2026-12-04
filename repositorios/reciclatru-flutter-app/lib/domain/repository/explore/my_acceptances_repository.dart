import '../../../model/explore/my_acceptance.dart';

/// Contrato de consulta de pedidos que el reciclador ya aceptó.
abstract interface class MyAcceptancesRepository {
  Future<MyAcceptancesPage> getMyAcceptances(AcceptancesTab tab, {String? cursor});
}
