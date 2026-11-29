import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_diagnostics.dart';
import '../../../core/security/encrypted_storage_helper.dart';
import '../../../core/security/secure_key_manager.dart';
import '../domain/mind_trace_model.dart';

abstract class MindTraceRepository {
  Future<List<MindTraceModel>> getAllTraces();
  Future<MindTraceModel?> getTodayTrace();
  Future<List<MindTraceModel>> getTracesForDate(String dateKey);
  Future<void> saveTrace(MindTraceModel trace);
  Future<void> deleteTrace(String id);
  Future<void> clearAllTraces();
}

class LocalMindTraceRepository implements MindTraceRepository {
  LocalMindTraceRepository({this.userId, SecureKeyManager? keyManager})
      : _keyManager = keyManager ?? SecureKeyManager();

  final String? userId;
  final SecureKeyManager _keyManager;
  Future<void> _writeQueue = Future<void>.value();

  static const String _legacyStorageKey = 'mf_mind_traces_v1';

  Future<T> _enqueueWrite<T>(Future<T> Function() op) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.catchError((_) {}).then((_) async {
      try {
        completer.complete(await op());
      } catch (e, s) {
        completer.completeError(e, s);
      }
    });
    return completer.future;
  }

  String get _storageKey {
    if (userId != null && userId!.trim().isNotEmpty && userId != 'local_user') {
      return 'mf_mind_traces_${userId!.trim()}';
    }
    return _legacyStorageKey;
  }

  @override
  Future<List<MindTraceModel>> getAllTraces() async {
    final prefs = await SharedPreferences.getInstance();
    final cipher = await _keyManager.getCipherForUser(userId);

    var raw = await EncryptedStorageHelper.readAndMigrateRecoverable(
      prefs: prefs,
      key: _storageKey,
      cipher: cipher,
    );

    // Fallback check to legacy key ONLY if user is anonymous or local default
    if ((raw == null || raw.isEmpty) &&
        _storageKey != _legacyStorageKey &&
        (userId == null || userId == 'local_user')) {
      final legacyCipher = await _keyManager.getCipherForUser(null);
      raw = await EncryptedStorageHelper.readAndMigrateRecoverable(
        prefs: prefs,
        key: _legacyStorageKey,
        cipher: legacyCipher,
      );
    }

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        await EncryptedStorageHelper.snapshotCorruptRaw(
          prefs: prefs,
          key: _storageKey,
          rawJson: raw,
        );
        return [];
      }
      final list = <MindTraceModel>[];
      var skippedBad = false;
      for (final item in decoded) {
        try {
          if (item is Map<String, dynamic>) {
            list.add(MindTraceModel.fromJson(item));
          } else if (item is Map) {
            list.add(MindTraceModel.fromJson(Map<String, dynamic>.from(item)));
          } else {
            skippedBad = true;
          }
        } catch (e) {
          skippedBad = true;
          AppDiagnostics.recordWarning('mind_trace_item_parse', e);
        }
      }
      if (skippedBad) {
        await EncryptedStorageHelper.snapshotCorruptRaw(
          prefs: prefs,
          key: _storageKey,
          rawJson: raw,
        );
      }
      // Sort newest first (tie-breaking intra-day moments by createdAt, then updatedAt)
      list.sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        if (byDate != 0) return byDate;
        final byCreated = b.createdAt.compareTo(a.createdAt);
        if (byCreated != 0) return byCreated;
        return b.updatedAt.compareTo(a.updatedAt);
      });
      return list;
    } catch (e) {
      await EncryptedStorageHelper.snapshotCorruptRaw(
        prefs: prefs,
        key: _storageKey,
        rawJson: raw,
        reason: e,
      );
      return [];
    }
  }

  @override
  Future<MindTraceModel?> getTodayTrace() async {
    final all = await getAllTraces();
    if (all.isEmpty) return null;

    final now = DateTime.now();
    final todayKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    for (final trace in all) {
      if (trace.dateKey == todayKey) {
        return trace;
      }
    }
    return null;
  }

  @override
  Future<List<MindTraceModel>> getTracesForDate(String dateKey) async {
    final all = await getAllTraces();
    final dayTraces = all.where((t) => t.dateKey == dateKey).toList()
      ..sort((a, b) => a.effectiveTimestamp.compareTo(b.effectiveTimestamp));
    return dayTraces;
  }

  @override
  Future<void> saveTrace(MindTraceModel trace) => _enqueueWrite(() async {
    final prefs = await SharedPreferences.getInstance();
    final cipher = await _keyManager.getCipherForUser(userId);
    final effectiveUser = userId ?? trace.userId;
    final updatedTrace = trace.copyWith(userId: effectiveUser);
    final all = await getAllTraces();

    // Update existing moment by ID, otherwise preserve distinct intra-day moments
    final index = all.indexWhere((t) => t.id == updatedTrace.id);
    if (index != -1) {
      all[index] = updatedTrace;
    } else {
      all.insert(0, updatedTrace);
    }

    final raw = jsonEncode(all.map((t) => t.toJson()).toList());
    await EncryptedStorageHelper.writeEncryptedSafe(
      prefs: prefs,
      key: _storageKey,
      plaintext: raw,
      cipher: cipher,
    );
  });

  @override
  Future<void> deleteTrace(String id) => _enqueueWrite(() async {
    final prefs = await SharedPreferences.getInstance();
    final cipher = await _keyManager.getCipherForUser(userId);
    final all = await getAllTraces();
    all.removeWhere((t) => t.id == id);

    final raw = jsonEncode(all.map((t) => t.toJson()).toList());
    await EncryptedStorageHelper.writeEncryptedSafe(
      prefs: prefs,
      key: _storageKey,
      plaintext: raw,
      cipher: cipher,
    );
  });

  @override
  Future<void> clearAllTraces() => _enqueueWrite(() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove('${_storageKey}_bak_v1');
  });
}
