/// Estado observable de la comprobación del servidor.
class HealthUiState {
  const HealthUiState({this.checking = true, this.connected = false, this.error});
  final bool checking;
  final bool connected;
  final String? error;

  HealthUiState copyWith({bool? checking, bool? connected, String? error, bool clearError = false}) => HealthUiState(
    checking: checking ?? this.checking,
    connected: connected ?? this.connected,
    error: clearError ? null : error ?? this.error,
  );
}
