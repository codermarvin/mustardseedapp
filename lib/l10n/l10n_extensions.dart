import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../core/database/hive_models.dart';
import '../core/theme/goal_colors.dart';
import '../features/garden/domain/growth_engine.dart';
import '../features/garden/domain/plant_species.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// Convenience accessor for [AppLocalizations] from any widget [BuildContext].
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Resolves [AppLocalizations] without a [BuildContext] (e.g., for local
/// notifications or background handlers), falling back to English.
AppLocalizations resolveAppLocalizations([Locale? locale]) {
  final target = locale ?? PlatformDispatcher.instance.locale;
  try {
    return lookupAppLocalizations(target);
  } catch (_) {
    return lookupAppLocalizations(const Locale('en'));
  }
}

/// Localized labels for [GrowthStage].
extension GrowthStageL10n on GrowthStage {
  String localizedTitle(AppLocalizations l10n) {
    return switch (this) {
      GrowthStage.mustardSeed => l10n.stageMustardSeedTitle,
      GrowthStage.germinatingSeed => l10n.stageGerminatingSeedTitle,
      GrowthStage.sprout => l10n.stageSproutTitle,
      GrowthStage.youngPlant => l10n.stageYoungPlantTitle,
      GrowthStage.growingPlant => l10n.stageGrowingPlantTitle,
      GrowthStage.flourishingPlant => l10n.stageFlourishingPlantTitle,
      GrowthStage.matureTree => l10n.stageMatureTreeTitle,
    };
  }

  String localizedSubtitle(AppLocalizations l10n) {
    return switch (this) {
      GrowthStage.mustardSeed => l10n.stageMustardSeedSubtitle,
      GrowthStage.germinatingSeed => l10n.stageGerminatingSeedSubtitle,
      GrowthStage.sprout => l10n.stageSproutSubtitle,
      GrowthStage.youngPlant => l10n.stageYoungPlantSubtitle,
      GrowthStage.growingPlant => l10n.stageGrowingPlantSubtitle,
      GrowthStage.flourishingPlant => l10n.stageFlourishingPlantSubtitle,
      GrowthStage.matureTree => l10n.stageMatureTreeSubtitle,
    };
  }
}

/// Localized labels for [PlantCondition].
extension PlantConditionL10n on PlantCondition {
  String localizedLabel(AppLocalizations l10n) {
    return switch (this) {
      PlantCondition.healthy => l10n.conditionHealthyLabel,
      PlantCondition.thirsty => l10n.conditionThirstyLabel,
      PlantCondition.drooping => l10n.conditionDroopingLabel,
      PlantCondition.dormant => l10n.conditionDormantLabel,
    };
  }

  String localizedEncouragement(AppLocalizations l10n) {
    return switch (this) {
      PlantCondition.healthy => l10n.conditionHealthyEncouragement,
      PlantCondition.thirsty => l10n.conditionThirstyEncouragement,
      PlantCondition.drooping => l10n.conditionDroopingEncouragement,
      PlantCondition.dormant => l10n.conditionDormantEncouragement,
    };
  }
}

String _localizedMilestoneTitle(
  String id,
  String fallback,
  AppLocalizations l10n,
) {
  return switch (id) {
    'day_1_seed_planted' => l10n.milestoneDay1Title,
    'day_3_germination' => l10n.milestoneDay3Title,
    'day_7_first_leaves' => l10n.milestoneDay7Title,
    'day_14_stronger_sprout' => l10n.milestoneDay14Title,
    'day_30_young_plant' => l10n.milestoneDay30Title,
    'day_60_branches_develop' => l10n.milestoneDay60Title,
    'day_90_flourishing_plant' => l10n.milestoneDay90Title,
    'day_180_mature_plant' => l10n.milestoneDay180Title,
    'day_365_flourishing_tree' => l10n.milestoneDay365Title,
    _ => fallback,
  };
}

String _localizedMilestoneDescription(
  String id,
  String fallback,
  AppLocalizations l10n,
) {
  return switch (id) {
    'day_1_seed_planted' => l10n.milestoneDay1Description,
    'day_3_germination' => l10n.milestoneDay3Description,
    'day_7_first_leaves' => l10n.milestoneDay7Description,
    'day_14_stronger_sprout' => l10n.milestoneDay14Description,
    'day_30_young_plant' => l10n.milestoneDay30Description,
    'day_60_branches_develop' => l10n.milestoneDay60Description,
    'day_90_flourishing_plant' => l10n.milestoneDay90Description,
    'day_180_mature_plant' => l10n.milestoneDay180Description,
    'day_365_flourishing_tree' => l10n.milestoneDay365Description,
    _ => fallback,
  };
}

/// Localized labels for [MilestoneDefinition].
extension MilestoneDefinitionL10n on MilestoneDefinition {
  String localizedTitle(AppLocalizations l10n) =>
      _localizedMilestoneTitle(id, title, l10n);

  String localizedDescription(AppLocalizations l10n) =>
      _localizedMilestoneDescription(id, description, l10n);
}

/// Localized labels for unlocked [GrowthMilestone] records.
extension GrowthMilestoneL10n on GrowthMilestone {
  String localizedTitle(AppLocalizations l10n) =>
      _localizedMilestoneTitle(id, title, l10n);

  String localizedDescription(AppLocalizations l10n) =>
      _localizedMilestoneDescription(id, description, l10n);
}

/// Localized labels for [PlantSpecies].
extension PlantSpeciesL10n on PlantSpecies {
  String localizedName(AppLocalizations l10n) {
    return switch (this) {
      PlantSpecies.mustardSeed => l10n.plantSpeciesMustardSeedName,
    };
  }

  String localizedSubtitle(AppLocalizations l10n) {
    return switch (this) {
      PlantSpecies.mustardSeed => l10n.plantSpeciesMustardSeedSubtitle,
    };
  }
}

/// Localized labels for [GoalColorOption].
extension GoalColorOptionL10n on GoalColorOption {
  String localizedLabel(AppLocalizations l10n) {
    return switch (id) {
      'forest_sage' => l10n.goalColorForestSage,
      'olive_gold' => l10n.goalColorOliveGold,
      'terracotta' => l10n.goalColorTerracotta,
      'dusk_indigo' => l10n.goalColorDuskIndigo,
      'plum_berry' => l10n.goalColorPlumBerry,
      'cedar_teal' => l10n.goalColorCedarTeal,
      'warm_ochre' => l10n.goalColorWarmOchre,
      'moss_slate' => l10n.goalColorMossSlate,
      _ => label,
    };
  }
}
