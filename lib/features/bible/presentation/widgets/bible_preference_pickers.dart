import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../l10n/l10n_extensions.dart';
import '../../../reading_plan/application/providers/app_providers.dart';
import '../../domain/bible_version.dart';
import '../../domain/wol_language.dart';

/// Bottom sheet listing all supported [BibleVersion] translations.
class BibleVersionPickerSheet extends StatelessWidget {
  const BibleVersionPickerSheet({super.key, required this.selectedVersion});

  final BibleVersion selectedVersion;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l10n.settingsBibleVersionPickerTitle,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.commonCancel,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: BibleVersion.values.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final version = BibleVersion.values[index];
              final isSelected = version == selectedVersion;
              return ListTile(
                title: Text(
                  version.name,
                  style: TextStyle(
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected ? theme.colorScheme.primary : null,
                  ),
                ),
                subtitle: Text(
                  version.supportsMultipleLanguages
                      ? l10n.settingsBibleVersionAllLanguages
                      : l10n.settingsBibleVersionEnglishOnly,
                ),
                trailing: isSelected
                    ? Icon(
                        Icons.check_rounded,
                        color: theme.colorScheme.primary,
                      )
                    : null,
                onTap: () => Navigator.of(context).pop(version),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Searchable bottom sheet for selecting a [WolLanguage] compatible with
/// [bibleVersion].
class BibleLanguagePickerSheet extends ConsumerStatefulWidget {
  const BibleLanguagePickerSheet({
    super.key,
    required this.selectedMepsSymbol,
    required this.bibleVersion,
    this.previousMepsSymbols = const [],
  });

  final String selectedMepsSymbol;
  final BibleVersion bibleVersion;
  final List<String> previousMepsSymbols;

  /// Orders [languages] with the currently selected language first, followed by
  /// previously selected languages in most-recent-first order, then all others
  /// in their existing order.
  static List<WolLanguage> orderLanguages(
    List<WolLanguage> languages, {
    required String selectedMepsSymbol,
    List<String> previousMepsSymbols = const [],
  }) {
    if (languages.length <= 1) return languages;
    WolLanguage? current;
    final bySymbol = <String, WolLanguage>{};
    for (final lang in languages) {
      bySymbol[lang.mepsSymbol] = lang;
      if (lang.mepsSymbol == selectedMepsSymbol) {
        current = lang;
      }
    }

    final placed = <String>{};
    final ordered = <WolLanguage>[];

    if (current != null && placed.add(current.mepsSymbol)) {
      ordered.add(current);
    }

    for (final symbol in previousMepsSymbols) {
      if (placed.contains(symbol)) continue;
      final prev = bySymbol[symbol];
      if (prev != null && placed.add(symbol)) {
        ordered.add(prev);
      }
    }

    for (final lang in languages) {
      if (placed.add(lang.mepsSymbol)) {
        ordered.add(lang);
      }
    }

    return ordered;
  }

  @override
  ConsumerState<BibleLanguagePickerSheet> createState() =>
      _BibleLanguagePickerSheetState();
}

class _BibleLanguagePickerSheetState
    extends ConsumerState<BibleLanguagePickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final supportsMultipleLanguages =
        widget.bibleVersion.supportsMultipleLanguages;
    final languagesAsync = supportsMultipleLanguages
        ? ref.watch(wolLanguagesProvider)
        : const AsyncValue<List<WolLanguage>>.data([WolLanguage.english]);

    final availableLanguages = languagesAsync.when<List<WolLanguage>?>(
      data: (languages) => languages,
      error: (_, _) => const [WolLanguage.english],
      loading: () => null,
    );
    final String? languageCountLabel;
    if (availableLanguages == null) {
      languageCountLabel = null;
    } else {
      final trimmedQuery = _query.trim();
      if (trimmedQuery.isEmpty) {
        languageCountLabel = l10n.settingsBibleLanguageCount(
          availableLanguages.length,
        );
      } else {
        final filteredCount = availableLanguages
            .where((lang) => lang.matchesQuery(trimmedQuery))
            .length;
        languageCountLabel = l10n.settingsBibleLanguageFilteredCount(
          filteredCount,
          availableLanguages.length,
        );
      }
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: supportsMultipleLanguages ? 0.85 : 0.45,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.settingsBibleLanguagePickerTitle,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (languageCountLabel != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            languageCountLabel,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.commonCancel,
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (supportsMultipleLanguages)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: l10n.settingsBibleLanguageSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    isDense: true,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                ),
              )
            else
              Material(
                color: theme.colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.6,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.settingsBibleLanguageEnglishOnlyNotice(
                            widget.bibleVersion.name,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: languagesAsync.when(
                loading: () => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 12),
                      Text(l10n.settingsBibleLanguageLoading),
                    ],
                  ),
                ),
                error: (_, _) => Column(
                  children: [
                    Material(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 18,
                              color: theme.colorScheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.settingsBibleLanguageLoadError,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(wolLanguagesProvider),
                              child: Text(l10n.commonRetry),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildLanguageList(
                        context,
                        const [WolLanguage.english],
                        theme,
                        l10n,
                      ),
                    ),
                  ],
                ),
                data: (languages) =>
                    _buildLanguageList(context, languages, theme, l10n),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageList(
    BuildContext context,
    List<WolLanguage> languages,
    ThemeData theme,
    AppLocalizations l10n,
  ) {
    final filtered = _query.trim().isEmpty
        ? languages
        : languages.where((lang) => lang.matchesQuery(_query)).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.settingsBibleLanguageEmpty,
            style: theme.textTheme.bodyMedium,
          ),
        ),
      );
    }

    final ordered = BibleLanguagePickerSheet.orderLanguages(
      filtered,
      selectedMepsSymbol: widget.selectedMepsSymbol,
      previousMepsSymbols: widget.previousMepsSymbols,
    );
    final previousSet = widget.previousMepsSymbols.toSet();

    return ListView.separated(
      itemCount: ordered.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final lang = ordered[index];
        final isSelected = lang.mepsSymbol == widget.selectedMepsSymbol;
        final isPrevious = !isSelected && previousSet.contains(lang.mepsSymbol);
        final hasDistinctVernacular =
            lang.vernacularName.trim().isNotEmpty &&
            lang.vernacularName.trim().toLowerCase() !=
                lang.name.trim().toLowerCase();

        return ListTile(
          title: Text(
            lang.name,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? theme.colorScheme.primary : null,
            ),
          ),
          subtitle: hasDistinctVernacular ? Text(lang.vernacularName) : null,
          trailing: isSelected
              ? Icon(
                  Icons.check_rounded,
                  size: 24,
                  color: theme.colorScheme.primary,
                )
              : isPrevious
              ? Icon(
                  Icons.history_rounded,
                  size: 24,
                  color: theme.colorScheme.onSurfaceVariant,
                )
              : null,
          onTap: () => Navigator.of(context).pop(lang),
        );
      },
    );
  }
}

/// Reusable preference row showing the current selection value and chevron.
class PreferencePickerTile extends StatelessWidget {
  const PreferencePickerTile({
    super.key,
    required this.icon,
    required this.title,
    required this.selectedValue,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String selectedValue;
  final String subtitle;
  final VoidCallback? onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      enabled: enabled,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 4),
          Text(
            selectedValue,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(subtitle),
        ],
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: enabled ? onTap : null,
    );
  }
}
