/// Gestiona selección de pestaña, actualización, paginación y respaldo sin conexión.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/remote/network_exception.dart';
import '../../di/explore_module.dart';
import '../../model/explore/my_acceptance.dart';
import 'my_acceptances_ui_state.dart';

final myAcceptancesProvider = NotifierProvider.autoDispose<MyAcceptancesViewModel, MyAcceptancesUiState>(MyAcceptancesViewModel.new);

class MyAcceptancesViewModel extends Notifier<MyAcceptancesUiState> {
  @override
  MyAcceptancesUiState build() {
    Future<void>.microtask(() => _load(AcceptancesTab.active));
    return const MyAcceptancesUiState();
  }

  void onTabSelected(AcceptancesTab tab) {
    state = state.copyWith(selectedTab: tab);
    if (state.tab(tab).loaded) {
      _refreshSilently(tab);
    } else {
      _load(tab);
    }
  }

  void onRetry() => _load(state.selectedTab);
  void onResume() => _refreshSilently(state.selectedTab);
  void onMessageShown() => state = state.copyWith(clearMessage: true);

  Future<void> onRefresh() async {
    final tab = state.selectedTab;
    final current = state.tab(tab);
    if (current.loading || current.refreshing) return;
    _updateTab(tab, (value) => value.copyWith(refreshing: true));
    try {
      final page = await ref.read(getMyAcceptancesUseCaseProvider).call(tab);
      _setPage(tab, page, refreshing: false);
      if (page.savedAt != null) state = state.copyWith(message: _offlineNotice(page.savedAt!));
    } catch (error) {
      _updateTab(tab, (value) => value.copyWith(refreshing: false));
      state = state.copyWith(message: toUserMessage(error));
    }
  }

  Future<void> onLoadMore() async {
    final tab = state.selectedTab;
    final current = state.tab(tab);
    final cursor = current.nextCursor;
    if (cursor == null || current.loading || current.refreshing || current.loadingMore) return;
    _updateTab(tab, (value) => value.copyWith(loadingMore: true));
    try {
      final page = await ref.read(getMyAcceptancesUseCaseProvider).call(tab, cursor: cursor);
      _updateTab(tab, (value) => value.copyWith(loadingMore: false, acceptances: [...value.acceptances, ...page.items], nextCursor: page.nextCursor, clearNextCursor: page.nextCursor == null));
    } catch (error) {
      _updateTab(tab, (value) => value.copyWith(loadingMore: false));
      state = state.copyWith(message: toUserMessage(error));
    }
  }

  Future<void> _load(AcceptancesTab tab) async {
    if (state.tab(tab).loading) return;
    _updateTab(tab, (value) => value.copyWith(loading: true, clearError: true));
    try {
      final page = await ref.read(getMyAcceptancesUseCaseProvider).call(tab);
      _setPage(tab, page, loading: false);
      if (page.savedAt != null) state = state.copyWith(message: _offlineNotice(page.savedAt!));
    } catch (error) {
      _updateTab(tab, (value) => value.copyWith(loading: false, error: toUserMessage(error)));
    }
  }

  Future<void> _refreshSilently(AcceptancesTab tab) async {
    final current = state.tab(tab);
    if (!current.loaded || current.loading || current.refreshing) return;
    try {
      final page = await ref.read(getMyAcceptancesUseCaseProvider).call(tab);
      _setPage(tab, page);
      if (page.savedAt != null) state = state.copyWith(message: _offlineNotice(page.savedAt!));
    } catch (_) {
      // La actualización automática no interrumpe el uso de la pantalla.
    }
  }

  void _setPage(AcceptancesTab tab, MyAcceptancesPage page, {bool loading = false, bool refreshing = false}) =>
      _updateTab(tab, (value) => value.copyWith(loaded: true, loading: loading, refreshing: refreshing, acceptances: page.items, nextCursor: page.nextCursor, clearNextCursor: page.nextCursor == null, clearError: true));

  void _updateTab(AcceptancesTab tab, AcceptancesTabState Function(AcceptancesTabState) transform) {
    state = tab == AcceptancesTab.active
        ? state.copyWith(active: transform(state.active))
        : state.copyWith(history: transform(state.history));
  }

  String _offlineNotice(DateTime savedAt) {
    final local = savedAt.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return 'Sin conexión. Te mostramos tus aceptaciones guardadas el $day/$month a las $hour:$minute.';
  }
}
