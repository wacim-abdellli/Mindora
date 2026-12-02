import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/diagnostics/app_diagnostics.dart';
import '../../../core/security/biometric_service.dart';
import '../../../core/security/encrypted_storage_helper.dart';
import '../../../core/security/secure_key_manager.dart';
import '../../auth/data/auth_service.dart';
import '../../clinic_sync/domain/clinic_account_models.dart';

/// Local PBKDF2-SHA256 authentication & session-lock gate for the Doctor Edition.
///
/// Protects patient records in `main_clinician.dart` behind a clinic PIN (and
/// optional device biometrics) during Spark/offline development, designed to
/// swap cleanly to Firebase Auth custom claims (`role: 'clinician'`) in Phase 7.
class ClinicianAuthService {
  ClinicianAuthService({SecureKeyManager? keyManager})
      : _keyManager = keyManager ?? SecureKeyManager();

  final SecureKeyManager _keyManager;

  static const String _pinHashKey = 'mf_clinician_pin_hash_v1';
  static const String _throttleKey = 'mf_clinician_pin_throttle_v1';
  static const String _sessionUnlockedKey = 'mf_clinician_session_unlocked_v1';
  static bool _sessionUnlocked = false;
  static bool _sessionHydrated = false;
  static Future<void>? _pendingUnlockWrite;

  static Duration? _cooldownForFailures(int failures) {
    if (failures >= 10) return const Duration(minutes: 5);
    if (failures >= 8) return const Duration(minutes: 2);
    if (failures >= 5) return const Duration(seconds: 30);
    return null;
  }

  Future<({int failures, DateTime? lockedUntil})> _readThrottle() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_throttleKey);
    if (raw == null || raw.isEmpty) return (failures: 0, lockedUntil: null);
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final failures = (decoded['failures'] as num?)?.toInt() ?? 0;
      final until = DateTime.tryParse(decoded['lockedUntil'] as String? ?? '');
      return (failures: failures, lockedUntil: until);
    } catch (e) {
      AppDiagnostics.recordWarning('clinician_throttle_decode', e);
      return (failures: 0, lockedUntil: null);
    }
  }

  Future<void> _saveThrottle(int failures, DateTime? lockedUntil) async {
    final prefs = await SharedPreferences.getInstance();
    if (failures == 0 && lockedUntil == null) {
      await prefs.remove(_throttleKey);
      return;
    }
    await prefs.setString(
      _throttleKey,
      jsonEncode({
        'failures': failures,
        'lockedUntil': lockedUntil?.toIso8601String(),
      }),
    );
  }

  Future<Duration?> remainingLockout({DateTime? now}) async {
    final throttle = await _readThrottle();
    final until = throttle.lockedUntil;
    if (until == null) return null;
    final current = now ?? DateTime.now();
    if (!current.isBefore(until)) return null;
    return until.difference(current);
  }

  static bool get isSessionUnlocked => _sessionUnlocked;

  static Future<void> _persistSessionUnlocked(bool unlocked) async {
    final prefs = await SharedPreferences.getInstance();
    if (unlocked) {
      await prefs.setBool(_sessionUnlockedKey, true);
    } else {
      await prefs.remove(_sessionUnlockedKey);
    }
  }

  /// Marks the clinician workspace unlocked in memory and across app restarts.
  static Future<void> _markSessionUnlocked() async {
    _sessionUnlocked = true;
    _sessionHydrated = true;
    final write = _persistSessionUnlocked(true);
    _pendingUnlockWrite = write;
    await write;
  }

  /// Hydrates the persisted unlock state on cold boot if no explicit lock occurred.
  static Future<bool> ensureSessionHydrated() async {
    if (_pendingUnlockWrite != null) {
      await _pendingUnlockWrite;
    }
    if (_sessionHydrated) return _sessionUnlocked;
    final prefs = await SharedPreferences.getInstance();
    final hasPin = (prefs.getString(_pinHashKey) ?? '').isNotEmpty;
    final persisted = prefs.getBool(_sessionUnlockedKey) ?? false;
    _sessionUnlocked = hasPin && persisted;
    _sessionHydrated = true;
    return _sessionUnlocked;
  }

  /// Restores persisted unlock state on startup (before first frame).
  static Future<void> restoreSessionUnlock() async {
    _sessionHydrated = false;
    await ensureSessionHydrated();
  }

  static void lockSession() {
    _sessionUnlocked = false;
    _sessionHydrated = true;
    _pendingUnlockWrite = _persistSessionUnlocked(false);
  }

  @visibleForTesting
  static void setUnlockedForTesting(bool unlocked) {
    _sessionUnlocked = unlocked;
    _sessionHydrated = true;
  }

  @visibleForTesting
  static void resetHydrationForTesting() {
    _sessionUnlocked = false;
    _sessionHydrated = false;
  }

  Future<bool> isPinConfigured() async {
    final hash = await _readPinHash();
    return hash != null && hash.isNotEmpty;
  }

  Future<String?> _readPinHash() async {
    final prefs = await SharedPreferences.getInstance();
    final cipher = await _keyManager.getCipherForUser('clinician_workspace_v1');
    return EncryptedStorageHelper.readAndMigrateRecoverable(
      prefs: prefs,
      key: _pinHashKey,
      cipher: cipher,
    );
  }

  Future<void> setupPin(String pin) async {
    final clean = pin.trim();
    if (clean.length < 4) {
      throw const FormatException('PIN must be at least 4 digits.');
    }
    final hash = await AuthService.hashPasswordAsync(clean);
    final prefs = await SharedPreferences.getInstance();
    final cipher = await _keyManager.getCipherForUser('clinician_workspace_v1');
    await EncryptedStorageHelper.writeEncryptedSafe(
      prefs: prefs,
      key: _pinHashKey,
      plaintext: hash,
      cipher: cipher,
    );
    await _saveThrottle(0, null);
    await _markSessionUnlocked();
  }

  Future<bool> verifyAndUnlock(String pin, {DateTime? now}) async {
    final clean = pin.trim();
    if (clean.isEmpty) return false;
    final current = now ?? DateTime.now();
    final throttle = await _readThrottle();
    if (throttle.lockedUntil != null &&
        current.isBefore(throttle.lockedUntil!)) {
      throw const ClinicAuthException(
        ClinicAuthErrorCode.tooManyAttempts,
        'Too many incorrect attempts. Wait before trying again.',
      );
    }

    final stored = await _readPinHash();
    if (stored == null || stored.isEmpty) return false;

    final result =
        await AuthService.verifyPasswordWithMigrationAsync(clean, stored);
    if (!result.isValid) {
      final nextFailures = throttle.failures + 1;
      final cooldown = _cooldownForFailures(nextFailures);
      await _saveThrottle(
        nextFailures,
        cooldown != null ? current.add(cooldown) : null,
      );
      return false;
    }

    await _saveThrottle(0, null);
    if (result.needsRehash) {
      await setupPin(clean);
    } else {
      await _markSessionUnlocked();
    }
    return true;
  }

  Future<bool> unlockWithBiometrics(
    BiometricSecurityService biometricService, {
    required String localizedReason,
  }) async {
    final hasPin = await isPinConfigured();
    if (!hasPin) return false;
    final ok = await biometricService.authenticate(
      reason: localizedReason,
    );
    if (ok) {
      await _markSessionUnlocked();
    }
    return ok;
  }
}

final clinicianAuthServiceProvider = Provider<ClinicianAuthService>((ref) {
  final keyManager = ref.watch(secureKeyManagerProvider);
  return ClinicianAuthService(keyManager: keyManager);
});
