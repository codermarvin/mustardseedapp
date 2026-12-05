import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/analytics/analytics_events.dart';
import '../../../core/database/backup_file_service.dart';
import '../../../core/database/hive_models.dart';
import '../../../l10n/l10n_extensions.dart';
import '../../bible/domain/bible_version.dart';
import '../../bible/domain/wol_language.dart';
import '../../bible/presentation/widgets/bible_preference_pickers.dart';
import '../../reading_plan/application/providers/app_providers.dart';
import 'widgets/onboarding_bible_setup_step.dart';
import 'widgets/onboarding_growth_step.dart';
import 'widgets/onboarding_reminder_step.dart';
import 'widgets/onboarding_step_indicator.dart';
import 'widgets/onboarding_welcome_step.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const List<String> _stepNames = [
    'welcome',
    'growth',
    'bible_setup',
    'reminders',
  ];

  final PageController _pageController = PageController();
  final TextEditingController _nameController = TextEditingController();

  int _currentStep = 0;
  BibleVersion _selectedVersion = BibleVersion.defaultVersion;
  WolLanguage _selectedLanguage = WolLanguage.english;
  List<String> _recentLanguageCodes = const [];
  bool _enableReminders = false;
  TimeOfDay _reminderTime = OnboardingReminderPreset.morning.timeOfDay;
  bool _submitting = false;
  bool _restoringBackup = false;

  bool get _isBusy => _submitting || _restoringBackup;

  @override
  void initState() {
    super.initState();
    final initialState = ref.read(mustardSeedProvider);
    _selectedVersion = initialState.settings.bibleVersion;
    _selectedLanguage = initialState.settings.bibleLanguage;
    _recentLanguageCodes = initialState.settings.recentBibleLanguageCodes;
    final existingName = initialState.profile.displayName.trim();
    if (existingName.isNotEmpty && existingName.toLowerCase() != 'reader') {
      _nameController.text = existingName;
    }

    final analytics = ref.read(analyticsServiceProvider);
    unawaited(analytics.logEvent(AnalyticsEventNames.onboardingStarted));
    unawaited(_logStepViewed(0));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _logStepViewed(int stepIndex) {
    return ref
        .read(analyticsServiceProvider)
        .logEvent(
          AnalyticsEventNames.onboardingStepViewed,
          parameters: {
            'step_index': stepIndex,
            'step_name': _stepNames[stepIndex],
          },
        );
  }

  Future<void> _goToStep(int targetStep) async {
    if (_isBusy) return;
    if (targetStep < 0 || targetStep >= _stepNames.length) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _pageController.animateToPage(
      targetStep,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _onPageChanged(int index) {
    if (index == _currentStep) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _currentStep = index);
    unawaited(_logStepViewed(index));
  }

  Future<void> _openBibleVersionPicker() async {
    if (_isBusy) return;
    final selected = await showModalBottomSheet<BibleVersion>(
      context: context,
      useSafeArea: true,
      builder: (_) =>
          BibleVersionPickerSheet(selectedVersion: _selectedVersion),
    );
    if (!mounted || selected == null) return;
    setState(() {
      _selectedVersion = selected;
      if (!selected.supportsMultipleLanguages && !_selectedLanguage.isEnglish) {
        _recentLanguageCodes = UserSettings.recordPreviousLanguage(
          existing: _recentLanguageCodes,
          previousCode: _selectedLanguage.mepsSymbol,
          nextCode: WolLanguage.english.mepsSymbol,
        );
        _selectedLanguage = WolLanguage.english;
      }
    });
  }

  Future<void> _openBibleLanguagePicker() async {
    if (_isBusy) return;
    final selected = await showModalBottomSheet<WolLanguage>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BibleLanguagePickerSheet(
        selectedMepsSymbol: _selectedLanguage.mepsSymbol,
        bibleVersion: _selectedVersion,
        previousMepsSymbols: _recentLanguageCodes,
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (selected.mepsSymbol != _selectedLanguage.mepsSymbol) {
        _recentLanguageCodes = UserSettings.recordPreviousLanguage(
          existing: _recentLanguageCodes,
          previousCode: _selectedLanguage.mepsSymbol,
          nextCode: selected.mepsSymbol,
        );
      }
      _selectedLanguage = selected;
    });
  }

  Future<void> _pickTime() async {
    if (_isBusy) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime,
    );
    if (!mounted || picked == null) return;
    setState(() => _reminderTime = picked);
  }

  Future<void> _restoreBackupFromFile() async {
    if (_isBusy) return;
    setState(() => _restoringBackup = true);
    final analytics = ref.read(analyticsServiceProvider);
    final l10n = context.l10n;
    try {
      final ValidatedBackupSelection selection;
      try {
        selection = await ref
            .read(mustardSeedProvider.notifier)
            .pickAndValidateBackupFile();
      } on BackupValidationException catch (error) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'validation_error'},
          ),
        );
        if (!mounted) return;
        _showSnackBar(_localizedBackupValidationError(l10n, error));
        return;
      } on FormatException catch (error) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'validation_error'},
          ),
        );
        if (!mounted) return;
        _showSnackBar(_localizedBackupValidationError(l10n, error));
        return;
      } on BackupFileException catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'file_error'},
          ),
        );
        _logError(
          'Backup file open error during onboarding',
          error,
          stackTrace,
        );
        if (!mounted) return;
        _showSnackBar(l10n.settingsBackupOpenError);
        return;
      } catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'unexpected_error'},
          ),
        );
        _logError(
          'Unexpected error picking backup during onboarding',
          error,
          stackTrace,
        );
        if (!mounted) return;
        _showSnackBar(l10n.settingsBackupOpenError);
        return;
      }

      if (!mounted) return;
      final payload = selection.payload;
      if (selection.isCancelled || payload == null) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'cancelled_pick'},
          ),
        );
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(l10n.settingsRestoreDialogTitle),
          content: Text(
            l10n.settingsRestoreDialogContent(
              selection.fileName ?? l10n.settingsBackupDefaultFileName,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.settingsRestoreDialogConfirm),
            ),
          ],
        ),
      );

      if (!mounted || confirmed != true) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'cancelled_confirm'},
          ),
        );
        return;
      }

      try {
        final restoreResult = await ref
            .read(mustardSeedProvider.notifier)
            .restoreBackupPayload(payload, ensureOnboardingCompleted: true);
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {
              'outcome': 'restored',
              'schema_version': payload.schemaVersion,
              'goals_count': payload.goals.length,
              'reminders_permission_denied':
                  restoreResult.remindersPermissionDenied,
            },
          ),
        );
        if (!mounted) return;
        ref.read(viewedGoalIdProvider.notifier).state = null;
        if (restoreResult.remindersPermissionDenied) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(l10n.settingsRestoreSuccessPermissionDenied),
              action: SnackBarAction(
                label: l10n.commonOpenSettings,
                onPressed: () {
                  ref
                      .read(mustardSeedProvider.notifier)
                      .openNotificationSettings(source: 'onboarding_restore');
                },
              ),
            ),
          );
        } else {
          _showSnackBar(l10n.settingsRestoreSuccess);
        }
        context.go('/garden');
      } catch (error, stackTrace) {
        unawaited(
          analytics.logEvent(
            AnalyticsEventNames.onboardingBackupRestored,
            parameters: {'outcome': 'unexpected_error'},
          ),
        );
        _logError(
          'Unexpected error restoring backup during onboarding',
          error,
          stackTrace,
        );
        if (!mounted) return;
        _showSnackBar(l10n.settingsRestoreError);
      }
    } finally {
      if (mounted) {
        setState(() => _restoringBackup = false);
      }
    }
  }

  Future<void> _beginJourney({
    String ctaType = 'plant_seed',
    bool forceDisableReminders = false,
  }) async {
    if (_isBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final effectiveReminders = forceDisableReminders ? false : _enableReminders;
    setState(() => _submitting = true);
    try {
      final remindersActive = await ref
          .read(mustardSeedProvider.notifier)
          .completeOnboarding(
            selectedPlanId: 'sbr_one_year',
            enableReminders: effectiveReminders,
            reminderHour: _reminderTime.hour,
            reminderMinute: _reminderTime.minute,
            displayName: _nameController.text,
            bibleVersion: _selectedVersion,
            bibleLanguage: _selectedLanguage,
            recentBibleLanguageCodes: _recentLanguageCodes,
            ctaType: ctaType,
          );
      if (!mounted) return;
      if (effectiveReminders && !remindersActive) {
        final l10n = context.l10n;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.onboardingPermissionDenied),
            action: SnackBarAction(
              label: l10n.commonOpenSettings,
              onPressed: () {
                ref
                    .read(mustardSeedProvider.notifier)
                    .openNotificationSettings(source: 'onboarding');
              },
            ),
          ),
        );
      }
      context.go('/garden');
    } catch (error, stackTrace) {
      _logError('Failed to complete onboarding', error, stackTrace);
      if (!mounted) return;
      _showSnackBar(context.l10n.onboardingSaveError);
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _localizedBackupValidationError(
    AppLocalizations l10n,
    FormatException error,
  ) {
    final msg = error.message;
    if (msg.contains('Backup file is empty')) {
      return l10n.settingsBackupErrorEmpty;
    }
    if (msg.contains('10 MB')) {
      return l10n.settingsBackupErrorTooLarge;
    }
    if (msg.contains('not valid JSON') || msg.contains('not valid UTF-8')) {
      return l10n.settingsBackupErrorInvalidJson;
    }
    if (msg.contains('not a Mustard Seed backup') ||
        msg.contains('bundle identifier')) {
      return l10n.settingsBackupErrorWrongApp;
    }
    return l10n.settingsBackupErrorInvalidFormat;
  }

  static void _logError(String message, Object error, StackTrace stackTrace) {
    developer.log(
      jsonEncode({
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'level': 'error',
        'message': message,
        'errorType': error.runtimeType.toString(),
        'errorMessage': error.toString(),
      }),
      name: 'OnboardingScreen',
      error: error,
      stackTrace: stackTrace,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canGoBack = _currentStep > 0;
    final canSkip = _currentStep == 1 || _currentStep == 2;

    return PopScope(
      canPop: !canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && canGoBack) {
          unawaited(_goToStep(_currentStep - 1));
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: canGoBack
                          ? Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: l10n.onboardingBack,
                                onPressed: _isBusy
                                    ? null
                                    : () => _goToStep(_currentStep - 1),
                                icon: const Icon(Icons.arrow_back_rounded),
                              ),
                            )
                          : null,
                    ),
                    Expanded(
                      child: Center(
                        child: OnboardingStepIndicator(
                          currentStep: _currentStep,
                          totalSteps: _stepNames.length,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 72,
                      child: canSkip
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: _isBusy
                                    ? null
                                    : () => _beginJourney(
                                        ctaType: 'skip_defaults',
                                        forceDisableReminders: true,
                                      ),
                                child: Text(l10n.onboardingSkip),
                              ),
                            )
                          : null,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  children: [
                    OnboardingWelcomeStep(
                      isBusy: _isBusy,
                      onRestoreBackup: _restoreBackupFromFile,
                    ),
                    const OnboardingGrowthStep(),
                    OnboardingBibleSetupStep(
                      selectedVersion: _selectedVersion,
                      selectedLanguage: _selectedLanguage,
                      nameController: _nameController,
                      isBusy: _isBusy,
                      onPickVersion: _openBibleVersionPicker,
                      onPickLanguage: _openBibleLanguagePicker,
                    ),
                    OnboardingReminderStep(
                      enableReminders: _enableReminders,
                      reminderTime: _reminderTime,
                      isBusy: _isBusy,
                      onToggleReminders: (v) =>
                          setState(() => _enableReminders = v),
                      onSelectTime: (t) => setState(() => _reminderTime = t),
                      onPickCustomTime: _pickTime,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: _buildBottomActions(l10n),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions(AppLocalizations l10n) {
    if (_currentStep == 0) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _isBusy ? null : () => _goToStep(1),
          child: Text(l10n.onboardingGetStarted),
        ),
      );
    }

    if (_currentStep < _stepNames.length - 1) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _isBusy ? null : () => _goToStep(_currentStep + 1),
          child: Text(l10n.commonContinue),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton.icon(
          onPressed: _isBusy ? null : _beginJourney,
          icon: const Icon(Icons.eco_rounded),
          label: Text(
            _submitting
                ? l10n.onboardingPlantingButton
                : l10n.onboardingPlantButton,
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: _isBusy
              ? null
              : () {
                  setState(() => _enableReminders = false);
                  _beginJourney(
                    ctaType: 'skip_reminders',
                    forceDisableReminders: true,
                  );
                },
          child: Text(l10n.onboardingSkipReminders),
        ),
      ],
    );
  }
}
