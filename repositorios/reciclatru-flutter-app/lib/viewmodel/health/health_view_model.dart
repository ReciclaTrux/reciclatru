/// Ejecuta y permite reintentar la comprobación de salud del backend.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/remote/network_exception.dart';
import '../../di/health_module.dart';
import 'health_ui_state.dart';

final healthViewModelProvider = NotifierProvider<HealthViewModel, HealthUiState>(HealthViewModel.new);

class HealthViewModel extends Notifier<HealthUiState> {
  @override
  HealthUiState build() {
    Future<void>.microtask(check);
    return const HealthUiState();
  }

  void onRetry() => check();

  Future<void> check() async {
    state = state.copyWith(checking: true, clearError: true);
    try {
      final connected = await ref.read(checkBackendHealthUseCaseProvider).call();
      state = state.copyWith(checking: false, connected: connected, error: connected ? null : 'Tuvimos un problema en el servidor. Inténtalo de nuevo en un momento.', clearError: connected);
    } catch (error) {
      state = state.copyWith(checking: false, connected: false, error: toUserMessage(error, fallback: 'Tuvimos un problema en el servidor. Inténtalo de nuevo en un momento.'));
    }
  }
}
