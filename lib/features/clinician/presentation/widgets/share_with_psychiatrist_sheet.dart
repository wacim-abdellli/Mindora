import 'package:flutter/cupertino.dart' show CupertinoIcons;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_badge.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_card.dart';
import '../../../../core/widgets/mind_pill.dart';
import '../../../../core/widgets/mind_pressable.dart';
import '../../../../core/widgets/mind_qr_code.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../../core/widgets/mind_switch.dart';
import '../../../../core/widgets/mind_toast.dart';
import '../../../auth/controllers/auth_controller.dart';
import '../../../case_file/data/clinical_export_log_service.dart';
import '../../../investigation/controllers/investigation_providers.dart';
import '../../../mind_trace/controllers/mind_trace_controller.dart';
import '../../../observatory/controllers/observatory_controllers.dart';
import '../../../profile/controllers/profile_controller.dart';
import '../../controllers/clinician_providers.dart';
import '../../data/clinician_sync_service.dart';
import '../../domain/clinician_models.dart';
import 'clinical_brief_preview_sheet.dart';
import 'pre_visit_brief_sheet.dart';

/// Consent-scoped Care Handoff sheet on the Patient side.
///
/// Builds an encrypted `MF-CLINIC-V1:...` sync packet or delivers directly
/// into the on-device Psychiatrist Workspace while strictly excluding all
/// `isPrivate == true` investigation cases.
class ShareWithPsychiatristSheet extends ConsumerStatefulWidget {
  const ShareWithPsychiatristSheet({
    super.key,
    this.initialTopics = const [],
    this.initialQuestion = '',
    this.initialFocusFeedback = '',
    this.showHeader = true,
  });

  final List<String> initialTopics;
  final String initialQuestion;
  final String initialFocusFeedback;
  final bool showHeader;

  static Future<void> show(
    BuildContext context, {
    List<String> initialTopics = const [],
    String initialQuestion = '',
    String initialFocusFeedback = '',
  }) {
    final strings = AppStrings.of(context);
    return showMindSheet<void>(
      context: context,
      title: strings.shareWithPsychiatristTitle,
      subtitle: strings.careHandoffSubtitle,
      headerIcon: CupertinoIcons.heart_circle,
      showCloseButton: true,
      scrollable: false,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      builder: (_) => ShareWithPsychiatristSheet(
        initialTopics: initialTopics,
        initialQuestion: initialQuestion,
        initialFocusFeedback: initialFocusFeedback,
        showHeader: false,
      ),
    );
  }

  @override
  ConsumerState<ShareWithPsychiatristSheet> createState() =>
      _ShareWithPsychiatristSheetState();
}

class _ShareWithPsychiatristSheetState
    extends ConsumerState<ShareWithPsychiatristSheet> {
  ClinicalConsentScope _scope = const ClinicalConsentScope();
  late final Set<String> _selectedTopics;
  late final TextEditingController _questionController;
  final TextEditingController _helpedController = TextEditingController();
  final TextEditingController _passphraseController = TextEditingController();
  late String _focusPlanFeedback;

  bool _isGeneratingCode = false;
  bool _isDeliveringLocal = false;
  bool _showQr = false;
  bool _obscurePassphrase = true;
  String? _generatedCode;
  String? _errorText;

  void _invalidateGeneratedCode() {
    if (_generatedCode != null || _showQr || _errorText != null) {
      _generatedCode = null;
      _showQr = false;
      _errorText = null;
    }
  }

  Future<void> _openPrintableBrief() async {
    final packet = await _buildCurrentPacket();
    if (!mounted) return;
    final record = ClinicianPatientRecord(
      patientId: packet.patientAnonymousId,
      displayName: packet.patientDisplayName,
      isDemoCase: false,
      importedAt: packet.generatedAt,
      lastSyncedAt: packet.generatedAt,
      latestPacket: packet,
    );
    await ClinicalBriefPreviewSheet.show(
      context,
      record: record,
      encryptedCode: _generatedCode,
    );
  }

  @override
  void initState() {
    super.initState();
    _selectedTopics = Set<String>.from(widget.initialTopics);
    _questionController = TextEditingController(text: widget.initialQuestion);
    _focusPlanFeedback = widget.initialFocusFeedback;
  }

  @override
  void dispose() {
    _questionController.dispose();
    _helpedController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  List<String> _topicOptions(AppStrings strings) => [
        strings.preVisitTopicSleep,
        strings.preVisitTopicEveningDips,
        strings.preVisitTopicWorkStrain,
        strings.preVisitTopicTreatmentQuestions,
        strings.preVisitTopicThoughtLoops,
        strings.preVisitTopicCopingReview,
      ];

  Future<ClinicianSyncPacket> _buildCurrentPacket() async {
    final auth = ref.read(authControllerProvider).user;
    final profile = ref.read(profileControllerProvider).value;
    final traces =
        ref.read(mindTraceControllerProvider).value ?? const [];
    final cases = await ref.read(savedCasesProvider.future);
    final symptoms =
        ref.read(symptomReportsControllerProvider).value ?? const [];

    final displayName = (profile?.preferredName.trim().isNotEmpty ?? false)
        ? profile!.preferredName.trim()
        : ((auth?.codename.trim().isNotEmpty ?? false)
            ? auth!.codename.trim()
            : 'Patient');
    final anonymousId = (auth?.id.trim().isNotEmpty ?? false)
        ? auth!.id.trim()
        : 'local_patient';

    final agenda = _scope.includePreVisitAgenda
        ? PreVisitAgenda(
            selectedTopics: _selectedTopics.toList(growable: false),
            patientQuestion: _questionController.text.trim(),
            whatHelpedRecently: _helpedController.text.trim(),
            focusPlanFeedback: _focusPlanFeedback.trim(),
            updatedAt: DateTime.now(),
          )
        : null;

    final syncService = ref.read(clinicianSyncServiceProvider);
    return syncService.buildPatientPacket(
      patientDisplayName: displayName,
      patientAnonymousId: anonymousId,
      consentScope: _scope,
      traces: traces,
      cases: cases,
      symptomReports: symptoms,
      profile: profile,
      preVisitAgenda: agenda,
    );
  }

  Future<void> _logClinicalHandoff(ClinicianSyncPacket packet) async {
    final sessionNumbers = packet.sharedCases
        .where((c) => !c.isPrivate)
        .map((c) => c.caseNumber)
        .toList(growable: false);
    try {
      await ref.read(clinicalExportLogServiceProvider).logExport(
            sessionNumbers: sessionNumbers,
            recipientOrNote:
                'Care Handoff (${packet.consentScope.windowDays}d, ${packet.traces.length} logs)',
          );
    } catch (_) {
      // Audit logging should not block user handoff if storage fails.
    }
  }

  Future<void> _generateEncryptedCode(AppStrings strings) async {
    final pass = _passphraseController.text.trim();
    if (pass.length < 6) {
      setState(() {
        _errorText = strings.handoffPassphraseMinError;
      });
      return;
    }

    setState(() {
      _isGeneratingCode = true;
      _errorText = null;
    });

    try {
      final packet = await _buildCurrentPacket();
      final syncService = ref.read(clinicianSyncServiceProvider);
      final code = await syncService.encryptPacketToShareCode(packet, pass);
      await _logClinicalHandoff(packet);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _generatedCode = code;
      });
    } on ClinicianSyncException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = strings.localizedClinicianSyncError(e.code);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = strings.genericActionError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isGeneratingCode = false;
        });
      }
    }
  }

  Future<void> _copyGeneratedCode(AppStrings strings, MindTokens tokens) async {
    final code = _generatedCode;
    if (code == null || code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    HapticFeedback.lightImpact();
    if (!mounted) return;
    showMindToast(context, strings.syncCodeCopiedSnackbar);
  }

  Future<void> _sendToLocalWorkspace(
    BuildContext context,
    AppStrings strings,
    MindTokens tokens,
  ) async {
    setState(() {
      _isDeliveringLocal = true;
      _errorText = null;
    });

    final navigator = Navigator.of(context);
    final rootNav = Navigator.of(context, rootNavigator: true);

    try {
      final packet = await _buildCurrentPacket();
      await ref.read(clinicianRosterProvider.notifier).importPacket(packet);
      await _logClinicalHandoff(packet);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      navigator.pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(
            rootNav.context,
            strings.sentToLocalClinicianSnackbar,
            variant: MindToastVariant.success,
          );
        }
      });
    } on ClinicianSyncException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorText = strings.localizedClinicianSyncError(e.code);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = strings.genericActionError;
      });
    } finally {
      if (mounted) {
        setState(() {
          _isDeliveringLocal = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final strings = ref.watch(appStringsProvider);
    final casesAsync = ref.watch(savedCasesProvider);
    final allCases = casesAsync.value ?? const [];
    final privateCount = allCases.where((c) => c.isPrivate).length;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight:
            MediaQuery.sizeOf(context).height *
            (widget.showHeader ? 0.90 : 0.72),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.showHeader) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.heart_circle,
                    size: 20,
                    color: tokens.accentInk,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.shareWithPsychiatristTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          strings.careHandoffSubtitle,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: tokens.ink2,
                            height: 1.35,
                          ),
                        ),
                      ],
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
            ),
          ],
          Divider(height: 1, color: tokens.line),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hard Privacy Exclusion Banner
                  MindCard(
                    variant: MindCardVariant.flat,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          CupertinoIcons.lock,
                          size: 16,
                          color: tokens.safety,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            strings.privateCasesExcludedBanner(privateCount),
                            style: TextStyle(
                              fontSize: 12.5,
                              color: tokens.ink,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Share Window Selector
                  Text(
                    strings.timeWindowLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [7, 14, 30, 90].map((days) {
                      return MindPill(
                        label: strings.daysWindowLabel(days),
                        isSelected: _scope.windowDays == days,
                        onTap: () => setState(() {
                          _scope = _scope.copyWith(windowDays: days);
                          _invalidateGeneratedCode();
                        }),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),

                  // Granular Consent Toggles
                  Text(
                    strings.whatToShareLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  MindCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopeMoodMetricsLabel,
                          value: _scope.includeMoodMetrics,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(includeMoodMetrics: v);
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopeSleepEnergyAnxietyLabel,
                          value: _scope.includeSleepEnergyAnxiety,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(
                              includeSleepEnergyAnxiety: v,
                            );
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopePersonalNotesLabel,
                          value: _scope.includePersonalNotes,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(includePersonalNotes: v);
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopeSharedCasesLabel,
                          value: _scope.includeSharedCases,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(includeSharedCases: v);
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopeSymptomReportsLabel,
                          value: _scope.includeSymptomReports,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(includeSymptomReports: v);
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopeProfileSnapshotLabel,
                          value: _scope.includePsychologicalProfile,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(
                              includePsychologicalProfile: v,
                            );
                            _invalidateGeneratedCode();
                          }),
                        ),
                        Divider(height: 1, color: tokens.line),
                        _consentRow(
                          tokens: tokens,
                          title: strings.scopePreVisitAgendaLabel,
                          value: _scope.includePreVisitAgenda,
                          onChanged: (v) => setState(() {
                            _scope = _scope.copyWith(includePreVisitAgenda: v);
                            _invalidateGeneratedCode();
                          }),
                        ),
                      ],
                    ),
                  ),

                  if (_scope.includePreVisitAgenda) ...[
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            strings.preVisitAgendaSectionTitle,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: tokens.ink2,
                            ),
                          ),
                        ),
                        MindBadge(
                          icon: CupertinoIcons.doc_plaintext,
                          label: strings.prepareForVisitBtn,
                          onTap: () {
                            final nav = Navigator.of(context);
                            final rootCtx = nav.context;
                            nav.pop();
                            PreVisitBriefSheet.show(rootCtx);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (_focusPlanFeedback.isNotEmpty) ...[
                      MindBadge(
                        icon: CupertinoIcons.calendar,
                        label:
                            '${strings.focusFeedbackClinicianLabel}: $_focusPlanFeedback',
                        isSelected: true,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _topicOptions(strings).map((topic) {
                        final selected = _selectedTopics.contains(topic);
                        return MindPill(
                          label: topic,
                          isSelected: selected,
                          onTap: () {
                            setState(() {
                              if (selected) {
                                _selectedTopics.remove(topic);
                              } else {
                                _selectedTopics.add(topic);
                              }
                              _invalidateGeneratedCode();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _questionController,
                      maxLines: 2,
                      onChanged: (_) => setState(_invalidateGeneratedCode),
                      style: TextStyle(fontSize: 13.5, color: tokens.ink),
                      decoration: _fieldDecoration(
                        tokens,
                        strings.preVisitQuestionHint,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _helpedController,
                      maxLines: 2,
                      onChanged: (_) => setState(_invalidateGeneratedCode),
                      style: TextStyle(fontSize: 13.5, color: tokens.ink),
                      decoration: _fieldDecoration(
                        tokens,
                        strings.preVisitHelpedHint,
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),

                  // Channel 1: Encrypted Offline Handoff Code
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
                    onChanged: (_) => setState(_invalidateGeneratedCode),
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
                        onPressed: () => setState(
                          () => _obscurePassphrase = !_obscurePassphrase,
                        ),
                      ),
                    ),
                  ),

                  if (_errorText != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _errorText!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: tokens.safety,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),
                  MindButton(
                    text: strings.generateSyncCodeBtn,
                    variant: MindButtonVariant.soft,
                    leadingIcon: CupertinoIcons.lock_shield,
                    isFullWidth: true,
                    isLoading: _isGeneratingCode,
                    onPressed: () => _generateEncryptedCode(strings),
                  ),

                  if (_generatedCode != null) ...[
                    const SizedBox(height: 10),
                    MindCard(
                      variant: MindCardVariant.flat,
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SelectableText(
                            _generatedCode!,
                            maxLines: 4,
                            style: TextStyle(
                              fontSize: 12.0,
                              color: tokens.ink2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          MindButton(
                            text: strings.copySyncCodeBtn,
                            variant: MindButtonVariant.secondary,
                            leadingIcon: CupertinoIcons.doc_on_clipboard,
                            isFullWidth: true,
                            onPressed: () =>
                                _copyGeneratedCode(strings, tokens),
                          ),
                          const SizedBox(height: 8),
                          MindButton(
                            text: _showQr
                                ? strings.hideInRoomQrBtn
                                : strings.showInRoomQrBtn,
                            variant: MindButtonVariant.soft,
                            leadingIcon: CupertinoIcons.qrcode,
                            isFullWidth: true,
                            onPressed: () =>
                                setState(() => _showQr = !_showQr),
                          ),
                          if (_showQr) ...[
                            const SizedBox(height: 12),
                            MindQrCodeView(
                              data: _generatedCode!,
                              size: 196,
                              semanticLabel: strings.showInRoomQrBtn,
                              overflowNotice: strings.qrCapacityExceededNote,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              strings.inRoomQrPinReminder,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.0,
                                color: tokens.ink2,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 12),

                  // Channel 2: Direct On-Device Clinical Workspace Delivery
                  MindButton(
                    text: strings.sendToLocalClinicianBtn,
                    variant: MindButtonVariant.primary,
                    leadingIcon: CupertinoIcons.person_crop_circle,
                    isFullWidth: true,
                    isLoading: _isDeliveringLocal,
                    onPressed: () =>
                        _sendToLocalWorkspace(context, strings, tokens),
                  ),

                  const SizedBox(height: 10),

                  // Channel 3: Printable 1-Page A4 Clinical Brief (PDF)
                  MindButton(
                    text: strings.previewClinicalBriefBtn,
                    variant: MindButtonVariant.secondary,
                    leadingIcon: CupertinoIcons.doc_text,
                    isFullWidth: true,
                    onPressed: _openPrintableBrief,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _consentRow({
    required MindTokens tokens,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return MindPressable(
      onPressed: () => onChanged(!value),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: tokens.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MindSwitch(
                value: value,
                semanticLabel: title,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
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
      hintStyle: TextStyle(fontSize: 13, color: tokens.ink3),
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
