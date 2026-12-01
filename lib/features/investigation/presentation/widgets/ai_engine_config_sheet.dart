import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/localization/app_strings.dart';
import '../../../../app/theme/mind_tokens.dart';
import '../../../../core/widgets/mind_button.dart';
import '../../../../core/widgets/mind_segmented.dart';
import '../../../../core/widgets/mind_sheet.dart';
import '../../../../core/widgets/mind_switch.dart';
import '../../../../core/widgets/mind_toast.dart';
import '../../controllers/investigation_providers.dart';
import '../../data/direct_gemini_investigator_service.dart';
import '../../data/direct_groq_investigator_service.dart';

/// Modal bottom sheet allowing users and developers to inspect AI status,
/// test Google Gemini connectivity, switch between Live and Test Mode,
/// and securely manage their Gemini developer key.
class AiEngineConfigSheet extends ConsumerStatefulWidget {
  const AiEngineConfigSheet({super.key});

  static Future<void> show(BuildContext context) {
    final strings = AppStrings.of(context);
    return showMindSheet(
      context: context,
      title: strings.aiEngineSheetTitle,
      subtitle: strings.aiEngineSheetSubtitle,
      headerIcon: CupertinoIcons.sparkles,
      showCloseButton: true,
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
      builder: (_) => const AiEngineConfigSheet(),
    );
  }

  @override
  ConsumerState<AiEngineConfigSheet> createState() => _AiEngineConfigSheetState();
}

class _AiEngineConfigSheetState extends ConsumerState<AiEngineConfigSheet> {
  late final TextEditingController _keyController;
  late final TextEditingController _proxyController;
  bool _obscureKey = true;
  bool _isTesting = false;
  String? _testResult;
  bool? _testSuccess;

  late AiEngineProvider _selectedProvider;

  @override
  void initState() {
    super.initState();
    final config = ref.read(aiConfigProvider);
    _selectedProvider = config.provider;
    final keyToDisplay = config.isMockKey ? '' : config.activeApiKey;
    _keyController = TextEditingController(text: keyToDisplay);
    _proxyController = TextEditingController(text: config.proxyUrl);
  }

  void _switchProvider(AiEngineProvider provider) {
    HapticFeedback.selectionClick();
    final config = ref.read(aiConfigProvider);
    final nextKey = provider == AiEngineProvider.groq
        ? config.groqApiKey
        : (config.apiKey == kDevMockGeminiKey ? '' : config.apiKey);
    setState(() {
      _selectedProvider = provider;
      _keyController.text = nextKey;
      _testResult = null;
      _testSuccess = null;
    });
  }

  @override
  void dispose() {
    _keyController.dispose();
    _proxyController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    final strings = ref.read(appStringsProvider);
    final key = _keyController.text.trim();
    final proxy = _proxyController.text.trim();
    if (key.isEmpty && !(_selectedProvider == AiEngineProvider.groq && proxy.isNotEmpty)) {
      setState(() {
        _testResult = strings.aiEngineEmptyKeyPrompt;
        _testSuccess = false;
      });
      return;
    }

    setState(() {
      _isTesting = true;
      _testResult = null;
    });
    HapticFeedback.lightImpact();

    try {
      final ({bool success, String message}) result;
      if (_selectedProvider == AiEngineProvider.groq) {
        final service = DirectGroqInvestigatorService(
          apiKey: key,
          proxyUrl: proxy,
        );
        result = await service.testConnection();
      } else {
        final service = DirectGeminiInvestigatorService(apiKey: key);
        result = await service.testConnection();
      }
      if (mounted) {
        setState(() {
          _isTesting = false;
          _testSuccess = result.success;
          _testResult = result.message;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isTesting = false;
          _testSuccess = false;
          _testResult = 'Connection check failed: $e';
        });
      }
    }
  }

  Future<void> _saveKey() async {
    final strings = ref.read(appStringsProvider);
    final key = _keyController.text.trim();
    final proxy = _proxyController.text.trim();
    HapticFeedback.mediumImpact();
    await ref.read(aiConfigProvider.notifier).setApiKey(
          key,
          provider: _selectedProvider,
          proxyUrl: _selectedProvider == AiEngineProvider.groq ? proxy : null,
        );
    final hasLive = key.isNotEmpty ||
        (_selectedProvider == AiEngineProvider.groq && proxy.isNotEmpty);
    final providerLabel =
        _selectedProvider == AiEngineProvider.groq ? 'Groq' : 'Gemini';
    if (mounted) {
      final rootNav = Navigator.of(context, rootNavigator: true);
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(
            rootNav.context,
            strings.aiEngineSavedSnackbar(providerLabel, hasLive),
            variant: MindToastVariant.success,
          );
        }
      });
    }
  }

  Future<void> _clearKey() async {
    final strings = ref.read(appStringsProvider);
    HapticFeedback.lightImpact();
    await ref
        .read(aiConfigProvider.notifier)
        .clearApiKey(provider: _selectedProvider);
    if (mounted) {
      _keyController.clear();
      setState(() {
        _testResult = null;
        _testSuccess = null;
      });
      final rootNav = Navigator.of(context, rootNavigator: true);
      Navigator.of(context).pop();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (rootNav.mounted) {
          showMindToast(rootNav.context, strings.aiEngineClearedSnackbar);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final aiConfig = ref.watch(aiConfigProvider);
    final strings = ref.watch(appStringsProvider);

    final border = tokens.line;
    final textPrimary = tokens.ink;
    final textSecondary = tokens.ink2;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: aiConfig.isLiveActive
                  ? tokens.selectedTintFor(tokens.m1)
                  : tokens.surface2,
              borderRadius: BorderRadius.circular(tokens.chipRadius),
              border: Border.all(
                color: aiConfig.isLiveActive ? tokens.m1 : tokens.line,
              ),
            ),
            child: Text(
              aiConfig.isLiveActive
                  ? (aiConfig.provider == AiEngineProvider.groq
                      ? strings.aiEngineLiveGroqBadge
                      : strings.aiEngineLiveGeminiBadge)
                  : strings.aiEngineTestModeBadge,
              style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                color: aiConfig.isLiveActive ? tokens.accentInk : tokens.ink2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Provider Selector (Groq vs Gemini)
        MindSegmented(
          index: _selectedProvider == AiEngineProvider.groq ? 0 : 1,
          labels: [strings.aiEngineGroqOption, strings.aiEngineGeminiOption],
          onChanged: (idx) => _switchProvider(
            idx == 0 ? AiEngineProvider.groq : AiEngineProvider.gemini,
          ),
        ),
        const SizedBox(height: 14),

        // Mode Selector: Test Mode toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: tokens.surface2,
            borderRadius: BorderRadius.circular(tokens.tileRadius),
            border: Border.all(color: border, width: MindTokens.hairline),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.aiEngineDevTestModeTitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.aiEngineDevTestModeSubtitle,
                      style: TextStyle(fontSize: 12.0, color: textSecondary),
                    ),
                  ],
                ),
              ),
              MindSwitch(
                value: !aiConfig.useLiveAi || aiConfig.isMockKey,
                semanticLabel: strings.aiEngineDevTestModeTitle,
                onChanged: (isTestMode) async {
                  HapticFeedback.lightImpact();
                  await ref
                      .read(aiConfigProvider.notifier)
                      .toggleLiveMode(!isTestMode);
                },
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        Text(
          _selectedProvider == AiEngineProvider.groq
              ? strings.aiEngineGroqKeyLabel
              : strings.aiEngineGeminiKeyLabel,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: _keyController,
          obscureText: _obscureKey,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: 13.5, color: textPrimary),
          decoration: InputDecoration(
            hintText: _selectedProvider == AiEngineProvider.groq
                ? 'gsk_...'
                : 'AIza...',
            suffixIcon: IconButton(
              tooltip: strings.toggleVisibilityTooltip,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: Icon(
                _obscureKey ? CupertinoIcons.eye_slash : CupertinoIcons.eye,
                size: 18,
              ),
              onPressed: () => setState(() => _obscureKey = !_obscureKey),
            ),
          ),
        ),

        if (_selectedProvider == AiEngineProvider.groq) ...[
          const SizedBox(height: 12),
          Text(
            strings.aiEngineProxyLabel,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            controller: _proxyController,
            keyboardType: TextInputType.url,
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 13.5, color: textPrimary),
            decoration: InputDecoration(
              hintText: strings.aiEngineProxyHint,
            ),
          ),
        ],

        if (_testResult != null) ...[
          const SizedBox(height: 12),
          Builder(
            builder: (_) {
              final statusColor =
                  _testSuccess == true ? tokens.accentInk : tokens.safety;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(tokens.tileRadius),
                  border: Border.all(color: statusColor, width: 1),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _testSuccess == true
                          ? CupertinoIcons.check_mark_circled
                          : CupertinoIcons.exclamationmark_circle,
                      size: 16,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _testResult!,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: statusColor,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        const SizedBox(height: 16),

        Row(
          children: [
            Expanded(
              child: MindButton(
                text: strings.aiEngineTestConnBtn,
                variant: MindButtonVariant.secondary,
                size: MindButtonSize.md,
                isFullWidth: true,
                isLoading: _isTesting,
                onPressed: _isTesting ? null : _testConnection,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: MindButton(
                text: strings.aiEngineSaveActivateBtn,
                size: MindButtonSize.md,
                isFullWidth: true,
                onPressed: _saveKey,
              ),
            ),
          ],
        ),

        if (_keyController.text.isNotEmpty || !aiConfig.isMockKey) ...[
          const SizedBox(height: 8),
          Center(
            child: MindButton(
              text: strings.aiEngineRevertMockBtn,
              variant: MindButtonVariant.ghost,
              size: MindButtonSize.md,
              onPressed: _clearKey,
            ),
          ),
        ],
      ],
    );
  }
}
