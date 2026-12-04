import '../../../core/database/hive_models.dart';

/// Pure, deterministic policy that decides when Mustard Seed may request
/// an automatic OS-native in-app review prompt.
class InAppReviewPolicy {
  const InAppReviewPolicy({
    this.minLifetimeSessions = 7,
    this.minAccountAgeDays = 5,
    this.cooldownDays = 90,
    this.maxAutomaticPrompts = 3,
  });

  /// Aligns with the `Sprout` stage / `First Leaves` milestone.
  final int minLifetimeSessions;

  /// Prevents prompting on day 1 if a user bulk-completes prior assignments.
  final int minAccountAgeDays;

  /// Minimum days between automatic prompt attempts.
  final int cooldownDays;

  /// Lifetime cap on automatic prompt attempts (respects iOS 3/year quota).
  final int maxAutomaticPrompts;

  bool shouldPrompt({
    required bool newlyCompleted,
    required bool wasRestored,
    required UserProfile profile,
    required UserGrowthState growthState,
    required UserSettings settings,
    DateTime? now,
  }) {
    if (!newlyCompleted || wasRestored) {
      return false;
    }
    if (settings.hasTappedStoreReview) {
      return false;
    }
    if (settings.reviewPromptCount >= maxAutomaticPrompts) {
      return false;
    }
    if (growthState.lifetimeSessions < minLifetimeSessions) {
      return false;
    }

    final effectiveNow = (now ?? DateTime.now()).toUtc();
    final accountAge = effectiveNow.difference(profile.createdAt.toUtc());
    if (accountAge.inDays < minAccountAgeDays) {
      return false;
    }

    final lastPromptAt = settings.lastReviewPromptAt;
    if (lastPromptAt != null) {
      final elapsed = effectiveNow.difference(lastPromptAt.toUtc());
      if (elapsed.inDays < cooldownDays) {
        return false;
      }
    }

    return true;
  }
}
