import '../../../domain/repository/explore/my_acceptances_repository.dart';
import '../../../model/explore/my_acceptance.dart';

/// Solicita la página de aceptaciones de la pestaña elegida.
class GetMyAcceptancesUseCase {
  const GetMyAcceptancesUseCase(this._repository);
  final MyAcceptancesRepository _repository;

  Future<MyAcceptancesPage> call(AcceptancesTab tab, {String? cursor}) =>
      _repository.getMyAcceptances(tab, cursor: cursor);
}
