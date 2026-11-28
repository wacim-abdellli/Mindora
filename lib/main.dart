import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/config/app_edition.dart';
import 'app/localization/app_strings.dart';
import 'app/localization/locale_controller.dart';
import 'app/router/app_router.dart';
import 'app/theme/display_comfort_controller.dart';
import 'app/theme/lab_theme.dart';
import 'app/theme/mind_tokens.dart';
import 'app/theme/theme_controller.dart';
import 'core/notifications/gentle_reminder_service.dart';
import 'core/security/lock_overlay.dart';
import 'features/mind_trace/controllers/mind_trace_controller.dart';
import 'features/mind_trace/domain/mind_trace_model.dart';

Future<void> main() async {
  await bootstrapMindoraApp();
}

Future<void> bootstrapMindoraApp({MindoraEdition? edition}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (edition != null) {
    AppEditionConfig.setMainEdition(edition);
  }
  final initialThemeMode = await ThemeController.loadInitialThemeMode();
  final initialComfortMode = await DisplayComfortController.loadInitial();
  final initialLocale = await LocaleController.loadInitialLocale();
  runApp(
    ProviderScope(
      overrides: [
        initialThemeModeProvider.overrideWithValue(initialThemeMode),
        initialComfortModeProvider.overrideWithValue(initialComfortMode),
        initialLocaleProvider.overrideWithValue(initialLocale),
      ],
      child: const MindForensicsApp(),
    ),
  );
}

class MindForensicsApp extends ConsumerWidget {
  const MindForensicsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeControllerProvider);
    final locale = ref.watch(localeControllerProvider);
    final activeMood = ref.watch(activeMoodProvider);
    final comfortMode = ref.watch(displayComfortProvider);
    final isArabic = locale.languageCode == 'ar';

    ref.listen<MindTraceModel?>(todayTraceProvider, (_, next) {
      if (next != null && next.hasExplicitMood) {
        ref.read(activeMoodProvider.notifier).setMoodByKey(next.overallMood);
      }
    });

    ref.listen<Locale>(localeControllerProvider, (prev, next) {
      if (prev != null && prev.languageCode != next.languageCode) {
        _resyncGentleRemindersForLocale(ref, next.languageCode);
      }
    });

    final isClinician = AppEditionConfig.isClinicianApp;
    final lightBase = isClinician
        ? MindTokens.light
        : MindTokens.light.withMood(activeMood);
    final darkBase = isClinician
        ? MindTokens.dark
        : MindTokens.dark.withMood(activeMood);
    final lightTokens = lightBase.withComfortBoost(comfortMode);
    final darkTokens = darkBase.withComfortBoost(comfortMode);

    return MaterialApp.router(
      title: 'Mindora',
      debugShowCheckedModeBanner: false,
      theme: buildMindTheme(
        Brightness.light,
        tokensOverride: lightTokens,
        isArabic: isArabic,
      ),
      darkTheme: buildMindTheme(
        Brightness.dark,
        tokensOverride: darkTokens,
        isArabic: isArabic,
      ),
      themeMode: themeMode,
      themeAnimationDuration: Duration.zero,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: AppRouter.router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final baseScale = mq.textScaler.scale(10.0) / 10.0;
        final targetScale = comfortMode
            ? (baseScale * 1.15).clamp(1.12, 2.0)
            : baseScale.clamp(0.85, 2.0);

        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(targetScale)),
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            child: _DynamicMindThemeHost(
              activeMood: activeMood,
              isArabic: isArabic,
              comfortMode: comfortMode,
              child: LockOverlay(child: child ?? const SizedBox.shrink()),
            ),
          ),
        );
      },
    );
  }
  Future<void> _resyncGentleRemindersForLocale(
    WidgetRef ref,
    String languageCode,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('mf_gentle_notifications') ?? false;
    if (!enabled) return;
    final frequency = prefs.getString('mf_notification_freq') ?? 'daily';
    await ref.read(gentleReminderServiceProvider).syncSchedule(
          enabled: true,
          frequency: frequency,
          strings: AppStrings(languageCode),
        );
  }
}

/// Applies the required 200ms theme cross-fade and ~700ms dynamic mood accent
/// transition, collapsing cleanly to [Duration.zero] under reduced motion.
class _DynamicMindThemeHost extends StatefulWidget {
  const _DynamicMindThemeHost({
    required this.activeMood,
    required this.isArabic,
    required this.comfortMode,
    required this.child,
  });

  final AppMood activeMood;
  final bool isArabic;
  final bool comfortMode;
  final Widget child;

  @override
  State<_DynamicMindThemeHost> createState() => _DynamicMindThemeHostState();
}

class _DynamicMindThemeHostState extends State<_DynamicMindThemeHost> {
  Brightness? _lastBrightness;
  AppMood? _lastMood;
  Duration _currentDuration = const Duration(milliseconds: 200);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDuration();
  }

  @override
  void didUpdateWidget(covariant _DynamicMindThemeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncDuration();
  }

  SystemUiOverlayStyle _overlayStyleFor(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    return isDark
        ? const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.light,
          )
        : const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
          );
  }

  void _syncDuration() {
    final brightness = Theme.of(context).brightness;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    if (reduceMotion) {
      _currentDuration = Duration.zero;
    } else if (_lastBrightness != null && _lastBrightness != brightness) {
      _currentDuration = const Duration(milliseconds: 200);
    } else if (_lastMood != null && _lastMood != widget.activeMood) {
      _currentDuration = const Duration(milliseconds: 700);
    } else if (_lastBrightness == null) {
      _currentDuration = const Duration(milliseconds: 200);
    }

    if (_lastBrightness != brightness) {
      SystemChrome.setSystemUIOverlayStyle(_overlayStyleFor(brightness));
    }

    _lastBrightness = brightness;
    _lastMood = widget.activeMood;
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final baseTokens = MindTokens.forBrightness(brightness);
    final moodTokens = AppEditionConfig.isClinicianApp
        ? baseTokens
        : baseTokens.withMood(widget.activeMood);
    final tokens = moodTokens.withComfortBoost(widget.comfortMode);
    final themeData = buildMindTheme(
      brightness,
      tokensOverride: tokens,
      isArabic: widget.isArabic,
    );
    final overlayStyle = _overlayStyleFor(brightness);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      sized: false,
      value: overlayStyle,
      child: AnimatedTheme(
        key: const ValueKey('mind_animated_theme'),
        data: themeData,
        duration: reduceMotion ? Duration.zero : _currentDuration,
        curve: Curves.easeInOut,
        child: widget.child,
      ),
    );
  }
}
