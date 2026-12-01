import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../../core/widgets/mind_toast.dart';
import '../../controllers/clinician_providers.dart';
import '../../data/clinician_sync_service.dart';
import '../../domain/clinician_models.dart';

/// Modal sheet in the Psychiatrist Workspace to decrypt and import a patient's
/// `MF-CLINIC-V1:...` encrypted handoff packet.
class ImportPatientPacketSheet extends ConsumerStatefulWidget {
  const ImportPatientPacketSheet({super.key, this.showHeader = true});

  final bool showHeader;

  static Future<ClinicianPatientRecord?> show(BuildContext context) {
    final strings = AppStrings.of(context);
    return showMindSheet<ClinicianPatientRecord?>(
      context: context,
      title: strings.importPacketTitle,
      subtitle: strings.importPacketSubtitle,
      headerIcon: CupertinoIcons.checkmark_shield,
      showCloseButton: true,
      scrollable: true,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      builder: (_) => const ImportPatientPacketSheet(showHeader: false),
    );
  }

  @override
  ConsumerState<ImportPatientPacketSheet> createState() =>
      _ImportPatientPacketSheetState();
}

class _ImportPatientPacketSheetState
    extends ConsumerState<ImportPatientPacketSheet> {
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _passphraseController = TextEditingController();
  bool _isDecrypting = false;
  bool _obscurePassphrase = true;
  String? _errorText;

  @override
  void dispose() {
    _codeController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  Future<void> _decryptAndImport(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
  ) async {
    final code = _codeController.text.trim();
    final pass = _passphraseController.text.trim();

    if (!code.replaceAll(RegExp(r'\s+'), '').startsWith(ClinicianSyncService.codePrefix)) {
      setState(() => _errorText = strings.importInvalidCodeError);
      return;
    }
    if (pass.length < 6) {
      setState(() => _errorText = strings.handoffPassphraseMinError);
      return;
    }

    setState(() {
      _isDecrypting = true;
      _errorText = null;
    });

    final navigator = Navigator.of(context);
    final rootNav = Navigator.of(context, rootNavigator: true);

    try {
      final syncService = ref.read(clinicianSyncServiceProvider);
      final packet = await syncService.decryptShareCode(code, pass);
      final record = await ref
          .read(clinicianRosterProvider.notifier)
          .importPacket(packet);

      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop(record);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(
            rootNav.context,
            strings.importSuccessSnackbar,
            variant: MindToastVariant.success,
          );
        }
      });
    } on ClinicianSyncException catch (e) {
      if (!mounted) return;
      setState(() {
        _isDecrypting = false;
        _errorText = switch (e.code) {
          ClinicianSyncErrorCode.invalidFormat ||
          ClinicianSyncErrorCode.unsupportedVersion =>
            strings.importInvalidCodeError,
          ClinicianSyncErrorCode.decryptionFailed ||
          ClinicianSyncErrorCode.integrityMismatch =>
            strings.importWrongPassphraseError,
        };
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isDecrypting = false;
        _errorText = strings.importWrongPassphraseError;
      });
    }
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text != null && text.isNotEmpty && mounted) {
      setState(() {
        _codeController.text = text;
        _errorText = null;
      });
    }
  }

  Future<void> _scanQrCode(AppStrings strings) async {
    final scanned = await ref.read(clinicHandoffBridgeProvider).scanQrCode(
          context,
          expectedPrefix: ClinicianSyncService.codePrefix,
          title: strings.qrScannerTitle,
          subtitle: strings.qrScannerSubtitle,
        );
    if (scanned != null && scanned.isNotEmpty && mounted) {
      setState(() {
        _codeController.text = scanned;
        _errorText = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showHeader) ...[
            Row(
              children: [
                Icon(
                  CupertinoIcons.checkmark_shield,
                  size: 20,
                  color: tokens.accentInk,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    strings.importPacketTitle,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip:
                      MaterialLocalizations.of(context).closeButtonTooltip,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(CupertinoIcons.xmark, color: tokens.ink2),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              strings.importPacketSubtitle,
              style: TextStyle(
                fontSize: 12.5,
                color: tokens.ink2,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            strings.syncCodeFieldLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.ink2,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _codeController,
            maxLines: 3,
            style: TextStyle(fontSize: 12.5, color: tokens.ink),
            decoration: _fieldDecoration(
              tokens,
              strings.syncCodeFieldHint,
            ),
          ),
          const SizedBox(height: 8),
          MindButton(
            text: strings.scanInRoomQrBtn,
            variant: MindButtonVariant.secondary,
            leadingIcon: CupertinoIcons.qrcode_viewfinder,
            isFullWidth: true,
            onPressed: () => _scanQrCode(strings),
          ),
          const SizedBox(height: 8),
          MindButton(
            text: strings.pasteFromClipboardBtn,
            variant: MindButtonVariant.soft,
            leadingIcon: CupertinoIcons.doc_on_clipboard,
            isFullWidth: true,
            onPressed: _pasteFromClipboard,
          ),
          const SizedBox(height: 12),
          Text(
            strings.handoffPassphraseLabel,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: tokens.ink2,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _passphraseController,
            obscureText: _obscurePassphrase,
            style: TextStyle(fontSize: 14, color: tokens.ink),
            decoration: _fieldDecoration(
              tokens,
              strings.handoffPassphraseHint,
              suffixIcon: IconButton(
                tooltip: strings.toggleVisibilityTooltip,
                constraints: const BoxConstraints(
                  minWidth: 48,
                  minHeight: 48,
                ),
                icon: Icon(
                  _obscurePassphrase
                      ? CupertinoIcons.eye
                      : CupertinoIcons.eye_slash,
                  size: 18,
                  color: tokens.ink2,
                ),
                onPressed: () =>
                    setState(() => _obscurePassphrase = !_obscurePassphrase),
              ),
            ),
          ),
          if (_errorText != null) ...[
            const SizedBox(height: 10),
            Text(
              _errorText!,
              style: TextStyle(
                fontSize: 12.5,
                color: tokens.safety,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          MindButton(
            text: strings.decryptAndImportBtn,
            variant: MindButtonVariant.primary,
            leadingIcon: CupertinoIcons.lock_open,
            isFullWidth: true,
            isLoading: _isDecrypting,
            onPressed: () => _decryptAndImport(context, strings, tokens),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(
    MindTokens tokens,
    String hint, {
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(fontSize: 12.5, color: tokens.ink3),
      filled: true,
      fillColor: tokens.surface2,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      suffixIcon: suffixIcon,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.buttonRadius),
        borderSide: BorderSide(color: tokens.ink, width: 1.2),
      ),
    );
  }
}
