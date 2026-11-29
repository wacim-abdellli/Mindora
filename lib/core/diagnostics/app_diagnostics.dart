import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Zero-PHI offline diagnostic event recorded when storage, sync, or widget
/// recovery activates. Never stores journal text, notes, names, or secrets.
class DiagnosticEvent {
  const DiagnosticEvent({
    required this.timestamp,
    required this.scope,
    required this.errorType,
    required this.isError,
  });

  final DateTime timestamp;
  final String scope;
  final String errorType;
  final bool isError;
}

/// Bounded in-memory telemetry for reliability checks and storage quarantine
/// observability. Strips message payloads to keep user mental-health text out
/// of logs and crash buffers.
abstract final class AppDiagnostics {
  static const int _maxEvents = 50;
  static final List<DiagnosticEvent> _events = <DiagnosticEvent>[];
  static final List<String> _quarantinedKeys = <String>[];

  static List<DiagnosticEvent> get recentEvents =>
      List<DiagnosticEvent>.unmodifiable(_events);

  static List<String> get storageRecoveryEvents =>
      List<String>.unmodifiable(_quarantinedKeys);

  static void recordWarning(String scope, Object error) {
    _append(scope: scope, error: error, isError: false);
    if (kDebugMode) {
      debugPrint('Mindora[warn][$scope]: ${error.runtimeType}');
    }
  }

  static void recordError(
    String scope,
    Object error, [
    StackTrace? stackTrace,
  ]) {
    _append(scope: scope, error: error, isError: true);
    if (kDebugMode) {
      debugPrint('Mindora[error][$scope]: $error');
    }
  }

  static void recordStorageRecovery(String key, Object reason) {
    if (!_quarantinedKeys.contains(key)) {
      _quarantinedKeys.add(key);
    }
    recordWarning('storage_recovery:$key', reason);
  }

  static void _append({
    required String scope,
    required Object error,
    required bool isError,
  }) {
    if (_events.length >= _maxEvents) {
      _events.removeAt(0);
    }
    _events.add(
      DiagnosticEvent(
        timestamp: DateTime.now(),
        scope: scope,
        errorType: error.runtimeType.toString(),
        isError: isError,
      ),
    );
  }

  static void resetForTesting() {
    _events.clear();
    _quarantinedKeys.clear();
  }
}
