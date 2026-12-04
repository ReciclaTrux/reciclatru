/// Estado visual separado por pestaña para la pantalla de pedidos aceptados.
import '../../model/explore/my_acceptance.dart';

class AcceptancesTabState {
  const AcceptancesTabState({this.loaded = false, this.loading = false, this.refreshing = false, this.loadingMore = false, this.acceptances = const [], this.nextCursor, this.error});
  final bool loaded;
  final bool loading;
  final bool refreshing;
  final bool loadingMore;
  final List<MyAcceptance> acceptances;
  final String? nextCursor;
  final String? error;

  AcceptancesTabState copyWith({bool? loaded, bool? loading, bool? refreshing, bool? loadingMore, List<MyAcceptance>? acceptances, String? nextCursor, bool clearNextCursor = false, String? error, bool clearError = false}) => AcceptancesTabState(
    loaded: loaded ?? this.loaded,
    loading: loading ?? this.loading,
    refreshing: refreshing ?? this.refreshing,
    loadingMore: loadingMore ?? this.loadingMore,
    acceptances: acceptances ?? this.acceptances,
    nextCursor: clearNextCursor ? null : nextCursor ?? this.nextCursor,
    error: clearError ? null : error ?? this.error,
  );
}

class MyAcceptancesUiState {
  const MyAcceptancesUiState({this.selectedTab = AcceptancesTab.active, this.active = const AcceptancesTabState(), this.history = const AcceptancesTabState(), this.message});
  final AcceptancesTab selectedTab;
  final AcceptancesTabState active;
  final AcceptancesTabState history;
  final String? message;
  AcceptancesTabState tab(AcceptancesTab tab) => tab == AcceptancesTab.active ? active : history;

  MyAcceptancesUiState copyWith({AcceptancesTab? selectedTab, AcceptancesTabState? active, AcceptancesTabState? history, String? message, bool clearMessage = false}) => MyAcceptancesUiState(
    selectedTab: selectedTab ?? this.selectedTab,
    active: active ?? this.active,
    history: history ?? this.history,
    message: clearMessage ? null : message ?? this.message,
  );
}
