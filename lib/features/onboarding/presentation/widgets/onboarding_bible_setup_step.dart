import 'package:flutter/material.dart';

import '../../../../core/theme/design_tokens.dart';
import '../../../../l10n/l10n_extensions.dart';
import '../../../bible/domain/bible_version.dart';
import '../../../bible/domain/wol_language.dart';
import '../../../bible/presentation/widgets/bible_preference_pickers.dart';
import '../../../reading_plan/application/providers/app_providers.dart';

/// Step 3 of onboarding: Bible translation, WOL language, and optional local display name.
class OnboardingBibleSetupStep extends StatelessWidget {
  const OnboardingBibleSetupStep({
    super.key,
    required this.selectedVersion,
    required this.selectedLanguage,
    required this.nameController,
    required this.isBusy,
    required this.onPickVersion,
    required this.onPickLanguage,
  });

  final BibleVersion selectedVersion;
  final WolLanguage selectedLanguage;
  final TextEditingController nameController;
  final bool isBusy;
  final VoidCallback onPickVersion;
  final VoidCallback onPickLanguage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.onboardingBibleSetupTitle,
            textAlign: TextAlign.center,
            style: AppTypography.editorialHeading(
              context,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onboardingBibleSetupSubtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Column(
              children: [
                PreferencePickerTile(
                  icon: Icons.menu_book_rounded,
                  title: l10n.settingsBibleVersionTitle,
                  selectedValue: selectedVersion.name,
                  subtitle: l10n.settingsBibleVersionSubtitle,
                  enabled: !isBusy,
                  onTap: onPickVersion,
                ),
                const Divider(height: 1),
                PreferencePickerTile(
                  icon: Icons.translate_rounded,
                  title: l10n.settingsBibleLanguageTitle,
                  selectedValue: selectedLanguage.name,
                  subtitle: selectedVersion.supportsMultipleLanguages
                      ? l10n.settingsBibleLanguageSubtitle
                      : l10n.settingsBibleLanguageEnglishOnlyNotice(
                          selectedVersion.name,
                        ),
                  enabled: !isBusy,
                  onTap: onPickLanguage,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: nameController,
                enabled: !isBusy,
                maxLength: MustardSeedController.maxDisplayNameLength,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.onboardingNameLabel,
                  hintText: l10n.onboardingNameHint,
                  helperText: l10n.onboardingNameHelper,
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
