import 'dart:convert';
import 'dart:io';

import '../../../core/security/daily_usage_limiter.dart';
import '../../journal/domain/journal_memory_model.dart';
import '../../journey/domain/journey_state_model.dart';
import '../../mind_trace/domain/mind_trace_model.dart';
import '../../profile/domain/condition_type.dart';
import '../../profile/domain/psychological_profile_model.dart';
import '../domain/ai_companion_context_selector.dart';
import '../domain/ai_companion_system_prompt.dart';
import '../domain/case_model.dart';
import '../domain/companion_turn_response.dart';
import '../domain/conversational_pacing_enforcer.dart';
import '../domain/conversation_mode.dart';
import '../domain/hypothesis.dart';
import '../domain/investigator_service.dart';
import '../domain/statement.dart';
import '../domain/warm_investigator_prompt.dart';
import 'mock_investigator_service.dart';

/// Direct Google Gemini API implementation of [InvestigatorService].
///
/// Enables users to connect their free Google AI Studio developer API key directly
/// without requiring cloud consoles or Firebase setup.
///
/// Strictly enforces:
/// - "The Warm Investigator" persona (warm, curious, question-first, hypotheses-only).
/// - 50 queries/day rate limit to protect cognitive boundaries and API quotas.
/// - Full trilingual support (authentic Tunisian Arabic, French, English).
/// - Automatic fallback to [MockInvestigatorService] on network failure or rate limits,
///   reported via [onFallback] so the UI can inform the user without failing silently.
class DirectGeminiInvestigatorService implements InvestigatorService {
  DirectGeminiInvestigatorService({
    required this.apiKey,
    this.modelName = defaultModel,
    this.proxyUrl = '',
    this.clientFactory,
    this.onRequestAttempted,
    this.onFallback,
  });

  static const String defaultModel = 'gemini-2.5-flash';

  final String apiKey;
  final String modelName;
  final String proxyUrl;
  final HttpClient Function()? clientFactory;
  final void Function(Uri url, Map<String, dynamic> payload)? onRequestAttempted;
  final void Function(AiFallbackReason reason)? onFallback;
  final MockInvestigatorService _fallback = MockInvestigatorService();

  bool get _hasProxy => proxyUrl.trim().isNotEmpty;

  /// Counter tracking external network requests attempted.
  int networkRequestsAttempted = 0;

  /// Centralized Privacy & Consent Gate for AI operations.
  ///
  /// Enforces:
  /// 1. Private case isolation: If [currentCase.isPrivate == true], external AI calls are strictly forbidden.
  /// 2. Dual-consent requirement: If [checkProfileConsent == true], [profile] must be non-null and
  ///    both [shareWithAiCompanion] and [allowAiPersonalization] must be true.
  static bool canTransmitCaseData({
    required CaseModel currentCase,
    PsychologicalProfileModel? profile,
    bool checkProfileConsent = true,
  }) {
    if (currentCase.isPrivate) {
      return false;
    }
    if (checkProfileConsent) {
      if (profile == null) return false;
      if (!profile.shareWithAiCompanion || !profile.allowAiPersonalization) {
        return false;
      }
    }
    return true;
  }

  static const String kDevMockKey = 'DEV_MOCK_GEMINI_KEY';

  /// Returns true if [key] is empty or corresponds to the offline development mock key.
  static bool isMockKey(String key) =>
      key.trim().isEmpty || key.trim() == kDevMockKey;

  static const List<String> fallbackModels = [
    'gemini-2.5-flash',
    'gemini-2.5-flash-lite',
    'gemini-2.5-pro',
    'gemini-flash-latest',
  ];

  /// Tests the validity of the provided API key with a minimal query.
  Future<({bool success, String message})> testConnection() async {
    final cleanKey = apiKey.trim();
    if (cleanKey.isEmpty) {
      return (success: false, message: 'API key cannot be empty');
    }
    if (cleanKey == kDevMockKey) {
      return (
        success: false,
        message: 'Mock API key configured (zero network mode)',
      );
    }

    final modelsToTry = [
      modelName,
      ...fallbackModels.where((m) => m != modelName),
    ];

    String lastError = 'No models available';

    for (final currentModel in modelsToTry) {
      HttpClient? client;
      try {
        final url = Uri.parse(
          'https://generativelanguage.googleapis.com/v1beta/models/$currentModel:generateContent',
        );
        final payload = {
          'contents': [
            {
              'parts': [
                {'text': 'Ping'}
              ]
            }
          ],
          'generationConfig': {
            'maxOutputTokens': 5,
          },
        };

        networkRequestsAttempted++;
        onRequestAttempted?.call(url, payload);

        client = clientFactory != null
            ? clientFactory!()
            : (HttpClient()..connectionTimeout = const Duration(seconds: 4));
        final request = await client.postUrl(url);
        request.headers.contentType = ContentType.json;
        request.headers.set('x-goog-api-key', cleanKey);
        request.write(jsonEncode(payload));

        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();

        if (response.statusCode == 200) {
          return (
            success: true,
            message: 'Connected to Gemini ($currentModel) successfully'
          );
        } else {
          lastError = 'Status ${response.statusCode}: $body';
        }
      } on SocketException catch (e) {
        lastError = 'Network unavailable: ${e.message}';
        break;
      } on HandshakeException catch (e) {
        lastError = 'Handshake failed: ${e.message}';
        break;
      } catch (e) {
        lastError = 'Connection failed: $e';
      } finally {
        client?.close();
      }
    }

    return (success: false, message: lastError);
  }

  Future<String?> _callGemini({
    required String prompt,
    required String systemInstruction,
    bool isJson = false,
  }) async {
    return _callGeminiContents(
      contents: [
        {
          'role': 'user',
          'parts': [
            {'text': prompt}
          ],
        }
      ],
      systemInstruction: systemInstruction,
      isJson: isJson,
    );
  }

  Future<String?> _callGeminiContents({
    required List<Map<String, dynamic>> contents,
    required String systemInstruction,
    bool isJson = false,
    Map<String, dynamic>? responseSchema,
  }) async {
    final cleanKey = apiKey.trim();
    if (!_hasProxy && isMockKey(cleanKey)) return null;

    final canProceed = await DailyUsageLimiter.canMakeRequest();
    if (!canProceed) {
      onFallback?.call(AiFallbackReason.dailyLimitReached);
      return null;
    }

    final modelsToTry = [
      modelName,
      ...fallbackModels.where((m) => m != modelName),
    ];

    var networkUnavailable = false;
    for (final currentModel in modelsToTry) {
      final url = _hasProxy
          ? Uri.parse(proxyUrl.trim())
          : Uri.parse(
              'https://generativelanguage.googleapis.com/v1beta/models/$currentModel:generateContent',
            );

      final payload = {
        if (_hasProxy) 'provider': 'gemini',
        if (_hasProxy) 'model': currentModel,
        'system_instruction': {
          'parts': [
            {'text': systemInstruction}
          ]
        },
        'contents': contents,
        'generationConfig': {
          'temperature': 0.7,
          if (isJson) 'response_mime_type': 'application/json',
          if (isJson && responseSchema != null)
            'response_schema': responseSchema,
        },
      };

      HttpClient? client;
      try {
        networkRequestsAttempted++;
        onRequestAttempted?.call(url, payload);

        client = clientFactory != null
            ? clientFactory!()
            : (HttpClient()..connectionTimeout = const Duration(seconds: 6));
        final request = await client.postUrl(url);
        request.headers.contentType = ContentType.json;
        if (cleanKey.isNotEmpty && !isMockKey(cleanKey)) {
          request.headers.set('x-goog-api-key', cleanKey);
        }
        request.write(jsonEncode(payload));

        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();

        if (response.statusCode == 200) {
          await DailyUsageLimiter.recordRequest();
          final Map<String, dynamic> decoded =
              jsonDecode(body) as Map<String, dynamic>;
          final candidates = decoded['candidates'] as List<dynamic>?;
          if (candidates != null && candidates.isNotEmpty) {
            final content =
                candidates.first['content'] as Map<String, dynamic>?;
            final parts = content?['parts'] as List<dynamic>?;
            if (parts != null && parts.isNotEmpty) {
              return parts.first['text'] as String?;
            }
          }
        }
      } on SocketException {
        networkUnavailable = true;
        break;
      } on HandshakeException {
        networkUnavailable = true;
        break;
      } catch (_) {
        // Model-specific error (404/429), try next fallback model
      } finally {
        client?.close();
      }
    }

    onFallback?.call(
      networkUnavailable
          ? AiFallbackReason.offlineOrNetwork
          : AiFallbackReason.apiError,
    );
    return null;
  }

  List<Map<String, dynamic>> _buildGeminiContents(
    CaseModel currentCase,
    List<Statement> conversationHistory,
  ) {
    final contents = <Map<String, dynamic>>[];
    final incident = currentCase.incidentDescription.trim();

    for (final s in conversationHistory) {
      final text = s.text.trim();
      if (text.isEmpty) continue;
      final role = s.speaker == StatementSpeaker.user ? 'user' : 'model';

      if (contents.isNotEmpty && contents.last['role'] == role) {
        final parts = contents.last['parts'] as List<dynamic>;
        parts.add({'text': text});
      } else {
        if (contents.isEmpty && role == 'model') {
          contents.add({
            'role': 'user',
            'parts': [
              {
                'text': incident.isNotEmpty
                    ? 'Initial situation: $incident'
                    : 'Hello. I need a calm space to talk.',
              },
            ],
          });
        }
        contents.add({
          'role': role,
          'parts': [
            {'text': text},
          ],
        });
      }
    }

    if (contents.isEmpty) {
      contents.add({
        'role': 'user',
        'parts': [
          {
            'text': incident.isNotEmpty
                ? incident
                : 'I am carrying heavy feelings right now and want to talk calmly.',
          },
        ],
      });
    }

    if (contents.last['role'] != 'user') {
      contents.add({
        'role': 'user',
        'parts': [
          {
            'text':
                'What feels most helpful to reflect on or ask next without overwhelming me?',
          },
        ],
      });
    }
    return contents;
  }

  @override
  Future<CompanionTurnResponse> getAdaptiveTurn({
    required CaseModel currentCase,
    required List<Statement> conversationHistory,
    bool includePastCaseSummaries = true,
    String? languageCode,
    PsychologicalProfileModel? profile,
    JourneyStateModel? journey,
    MindTraceModel? latestTrace,
    List<MindTraceModel>? historicalTraces,
    List<JournalMemoryModel>? compressedMemories,
    String? sessionSummary,
  }) async {
    if (!canTransmitCaseData(
      currentCase: currentCase,
      profile: profile,
      checkProfileConsent: true,
    )) {
      return _fallback.getAdaptiveTurn(
        currentCase: currentCase,
        conversationHistory: conversationHistory,
        includePastCaseSummaries: includePastCaseSummaries,
        languageCode: languageCode,
        profile: profile,
        journey: journey,
        latestTrace: latestTrace,
        historicalTraces: historicalTraces,
        compressedMemories: compressedMemories,
        sessionSummary: sessionSummary,
      );
    }

    final lang = languageCode ?? 'en';
    final contents = _buildGeminiContents(currentCase, conversationHistory);
    final contextualPrompt = AiCompanionContextSelector.buildContext(
      profile: profile,
      latestTrace: latestTrace,
      historicalTraces: historicalTraces,
      journey: journey,
      compressedMemories: compressedMemories,
    );
    final hasConsent = profile != null &&
        profile.shareWithAiCompanion &&
        profile.allowAiPersonalization;
    final conditions = hasConsent
        ? profile.conditions.map((c) => c.condition).toList()
        : <ConditionType>[];

    final systemInstruction = AiCompanionSystemPrompt.buildAdaptivePrompt(
      languageCode: lang,
      conditions: conditions,
      contextualUserPrompt: contextualPrompt,
      sessionSummary: sessionSummary ?? currentCase.sessionSummary,
      customDirectives: profile?.customAiDirectives,
    );

    final raw = await _callGeminiContents(
      contents: contents,
      systemInstruction: systemInstruction,
      isJson: true,
      responseSchema: CompanionTurnResponse.geminiResponseSchema,
    );

    if (raw != null && raw.trim().isNotEmpty) {
      final parsed = CompanionTurnResponse.tryParseJson(raw);
      if (parsed != null) {
        return parsed;
      }
    }

    return _fallback.getAdaptiveTurn(
      currentCase: currentCase,
      conversationHistory: conversationHistory,
      includePastCaseSummaries: includePastCaseSummaries,
      languageCode: languageCode,
      profile: profile,
      journey: journey,
      latestTrace: latestTrace,
      historicalTraces: historicalTraces,
      compressedMemories: compressedMemories,
      sessionSummary: sessionSummary,
    );
  }

  @override
  Future<String> getNextQuestion({
    required CaseModel currentCase,
    required List<Statement> conversationHistory,
    bool includePastCaseSummaries = true,
    String? languageCode,
    PsychologicalProfileModel? profile,
    JourneyStateModel? journey,
    ConversationMode? conversationMode,
    MindTraceModel? latestTrace,
    List<MindTraceModel>? historicalTraces,
    List<JournalMemoryModel>? compressedMemories,
    String? sessionSummary,
  }) async {
    // Privacy and cloud-consent gate:
    // If case is private OR cloud consent is missing/revoked, route strictly to local fallback.
    if (!canTransmitCaseData(
      currentCase: currentCase,
      profile: profile,
      checkProfileConsent: true,
    )) {
      return _fallback.getNextQuestion(
        currentCase: currentCase,
        conversationHistory: conversationHistory,
        includePastCaseSummaries: includePastCaseSummaries,
        languageCode: languageCode,
        profile: profile,
        journey: journey,
        conversationMode: conversationMode,
        latestTrace: latestTrace,
        historicalTraces: historicalTraces,
        compressedMemories: compressedMemories,
        sessionSummary: sessionSummary,
      );
    }

    final lang = languageCode ?? 'en';

    // Format full multi-turn conversational dialogue for Gemini
    final contents = <Map<String, dynamic>>[];
    final incident = currentCase.incidentDescription.trim();

    // Iterate through conversation history
    for (final s in conversationHistory) {
      final text = s.text.trim();
      if (text.isEmpty) continue;
      final role = s.speaker == StatementSpeaker.user ? 'user' : 'model';

      if (contents.isNotEmpty && contents.last['role'] == role) {
        final parts = contents.last['parts'] as List<dynamic>;
        parts.add({'text': text});
      } else {
        // Gemini strictly requires the first content turn to have role 'user'
        if (contents.isEmpty && role == 'model') {
          contents.add({
            'role': 'user',
            'parts': [
              {
                'text': incident.isNotEmpty
                    ? 'Initial situation: $incident'
                    : 'Hello. I need help deconstructing my thoughts.'
              }
            ],
          });
        }
        contents.add({
          'role': role,
          'parts': [
            {'text': text}
          ],
        });
      }
    }

    // If contents is empty, populate initial turn with case context
    if (contents.isEmpty) {
      contents.add({
        'role': 'user',
        'parts': [
          {
            'text': incident.isNotEmpty
                ? incident
                : 'I am experiencing distressing thoughts right now.'
          }
        ],
      });
    }

    // Ensure the last turn is from user so Gemini generates model reply
    if (contents.last['role'] != 'user') {
      contents.add({
        'role': 'user',
        'parts': [
          {'text': 'What do you notice about that, and what should we explore next?'}
        ],
      });
    }

    final contextualPrompt = AiCompanionContextSelector.buildContext(
      profile: profile,
      latestTrace: latestTrace,
      historicalTraces: historicalTraces,
      journey: journey,
      compressedMemories: compressedMemories,
    );

    final hasConsent = profile != null &&
        profile.shareWithAiCompanion &&
        profile.allowAiPersonalization;

    final conditions = hasConsent
        ? profile.conditions.map((c) => c.condition).toList()
        : <ConditionType>[];

    final activeSummary = sessionSummary ?? currentCase.sessionSummary;

    final systemInstruction = AiCompanionSystemPrompt.buildFullPrompt(
      mode: conversationMode ?? ConversationMode.exploreThought,
      languageCode: lang,
      conditions: conditions,
      contextualUserPrompt: contextualPrompt,
      sessionSummary: activeSummary,
      customDirectives: profile?.customAiDirectives,
    );

    final result = await _callGeminiContents(
      contents: contents,
      systemInstruction: systemInstruction,
    );

    if (result != null && result.trim().isNotEmpty) {
      final text = result.trim();
      // Safety exemption check: crisis hotlines, distress phrases, and grounding cues are 100% immune
      if (ConversationalPacingEnforcer.hasSafetyExemption(text)) {
        return text;
      }

      // Check pacing: if within tolerance margin, return complete response without altering
      final mode = conversationMode ?? ConversationMode.exploreThought;
      final validation = ConversationalPacingEnforcer.validateResponse(text, mode);
      if (validation.isValid) {
        return text;
      }

      // If response is excessively long (> +2 sentences above target) and has no safety content,
      // attempt one controlled retry with an explicit brevity prompt.
      final targetMax = ConversationalPacingEnforcer.targetMaxSentences(mode);
      if (validation.sentenceCount > targetMax + 2) {
        final concisePrompt = '$systemInstruction\nIMPORTANT: Keep your response strictly concise ($targetMax sentences max).';
        final retryResult = await _callGeminiContents(
          contents: contents,
          systemInstruction: concisePrompt,
        );
        if (retryResult != null && retryResult.trim().isNotEmpty) {
          return retryResult.trim();
        }
      }

      // Non-destructive preservation: Return original complete response rather than discarding it
      return text;
    }

    return _fallback.getNextQuestion(
      currentCase: currentCase,
      conversationHistory: conversationHistory,
      includePastCaseSummaries: includePastCaseSummaries,
      languageCode: languageCode,
      profile: profile,
      journey: journey,
      conversationMode: conversationMode,
      latestTrace: latestTrace,
      historicalTraces: historicalTraces,
      compressedMemories: compressedMemories,
      sessionSummary: sessionSummary,
    );
  }

  @override
  Future<List<Hypothesis>> generateHypotheses({
    required CaseModel currentCase,
    String? languageCode,
    PsychologicalProfileModel? profile,
  }) async {
    if (!canTransmitCaseData(
      currentCase: currentCase,
      profile: profile,
      checkProfileConsent: true,
    )) {
      return _fallback.generateHypotheses(
        currentCase: currentCase,
        languageCode: languageCode,
        profile: profile,
      );
    }

    final lang = languageCode ?? 'en';
    final chain = currentCase.chain;

    final prompt = '''
Examine this cognitive case file:
• Activating Incident: ${currentCase.incidentDescription}
• Observable Trigger: ${chain?.trigger ?? 'Not provided'}
• Automatic Thought: ${chain?.thought ?? currentCase.incidentDescription}
• Emotion & Intensity: ${chain?.emotion ?? 'Distress'} (${chain?.emotionIntensity ?? 6}/10)
• Behavioral Impulse: ${chain?.behavior ?? 'Avoidance / Tension'}

Language constraint: Formulate all titles and explanations in ${lang == 'ar' ? 'clear, warm Modern Standard Arabic (بالعربية الفصحى الميسّرة والرصينة)' : (lang == 'fr' ? 'French' : 'English')}.

Output strictly a JSON list containing 3 distinct alternative hypotheses formatted exactly as:
[
  {
    "id": "hyp-1",
    "title": "Short Hypothesis Title",
    "explanation": "Gentle, possibility-framed cognitive reframe.",
    "whyItMightFit": "Specific observation supporting this alternative.",
    "whatDoesNotFit": "Counter-evidence or facts that cast doubt on worst-case assumption."
  },
  ...
]
''';

    final rawJson = await _callGemini(
      prompt: prompt,
      systemInstruction: WarmInvestigatorPrompt.systemInstruction,
      isJson: true,
    );

    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        var cleaned = rawJson.trim();
        if (cleaned.startsWith('```json')) cleaned = cleaned.substring(7);
        if (cleaned.startsWith('```')) cleaned = cleaned.substring(3);
        if (cleaned.endsWith('```')) cleaned = cleaned.substring(0, cleaned.length - 3);

        final dynamic decoded = jsonDecode(cleaned.trim());
        List<dynamic> items = [];
        if (decoded is List) {
          items = decoded;
        } else if (decoded is Map<String, dynamic> && decoded['hypotheses'] is List) {
          items = decoded['hypotheses'] as List<dynamic>;
        }

        if (items.isNotEmpty) {
          return items
              .whereType<Map<String, dynamic>>()
              .map((item) => Hypothesis.fromJson(item))
              .toList();
        }
      } catch (_) {
        // Fall back gracefully
      }
    }

    return _fallback.generateHypotheses(
      currentCase: currentCase,
      languageCode: languageCode,
      profile: profile,
    );
  }

  @override
  Future<List<String>> generateCrossExaminationQuestions({
    required CaseModel currentCase,
    required Hypothesis hypothesis,
    String? languageCode,
    PsychologicalProfileModel? profile,
  }) async {
    if (!canTransmitCaseData(
      currentCase: currentCase,
      profile: profile,
      checkProfileConsent: true,
    )) {
      return _fallback.generateCrossExaminationQuestions(
        currentCase: currentCase,
        hypothesis: hypothesis,
        languageCode: languageCode,
        profile: profile,
      );
    }

    final lang = languageCode ?? 'en';
    final prompt = '''
Target Hypothesis: "${hypothesis.title} — ${hypothesis.explanation}"
Original Incident: "${currentCase.incidentDescription}"

Language: ${lang == 'ar' ? 'Tunisian Arabic dialect' : (lang == 'fr' ? 'French' : 'English')}.
Provide 3 concise Socratic cross-examination questions to test the reality and probability of this hypothesis.
Output as a raw JSON list of strings: ["question 1", "question 2", "question 3"]
''';

    final rawJson = await _callGemini(
      prompt: prompt,
      systemInstruction: WarmInvestigatorPrompt.systemInstruction,
      isJson: true,
    );

    if (rawJson != null && rawJson.trim().isNotEmpty) {
      try {
        var cleaned = rawJson.trim();
        if (cleaned.startsWith('```json')) cleaned = cleaned.substring(7);
        if (cleaned.startsWith('```')) cleaned = cleaned.substring(3);
        if (cleaned.endsWith('```')) cleaned = cleaned.substring(0, cleaned.length - 3);

        final decoded = jsonDecode(cleaned.trim());
        if (decoded is List) {
          return decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    return _fallback.generateCrossExaminationQuestions(
      currentCase: currentCase,
      hypothesis: hypothesis,
      languageCode: languageCode,
      profile: profile,
    );
  }

  @override
  Future<String> summarizeFindings({
    required CaseModel currentCase,
    String? languageCode,
    PsychologicalProfileModel? profile,
  }) async {
    if (!canTransmitCaseData(
      currentCase: currentCase,
      profile: profile,
      checkProfileConsent: true,
    )) {
      return _fallback.summarizeFindings(
        currentCase: currentCase,
        languageCode: languageCode,
        profile: profile,
      );
    }

    final lang = languageCode ?? 'en';
    final prompt = '''
Synthesize findings for:
• Incident: ${currentCase.incidentDescription}
• Chain: Trigger: ${currentCase.chain?.trigger}, Thought: ${currentCase.chain?.thought}, Behavior: ${currentCase.chain?.behavior}
• User Reframe Anchor: ${currentCase.userConclusion ?? 'Grounded'}

Language: ${lang == 'ar' ? 'Tunisian Arabic dialect' : (lang == 'fr' ? 'French' : 'English')}.
Write a 3-bullet structured cognitive summary separating observable facts from assumptions. Under 80 words.
''';

    final result = await _callGemini(
      prompt: prompt,
      systemInstruction: WarmInvestigatorPrompt.systemInstruction,
    );

    if (result != null && result.trim().isNotEmpty) {
      return result.trim();
    }

    return _fallback.summarizeFindings(
      currentCase: currentCase,
      languageCode: languageCode,
      profile: profile,
    );
  }
}
