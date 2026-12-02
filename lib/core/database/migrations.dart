import 'package:hive_ce/hive.dart';

/// Handles versioned Hive schema migrations safely without data loss.
class HiveMigrationRunner {
  static const int currentSchemaVersion = 1;
  static const String versionKey = 'schema_version';
  static const String migratedAtKey = 'last_migrated_at';

  /// Runs any pending schema migrations from [storedVersion] to [currentSchemaVersion].
  Future<int> run(Box<dynamic> metaBox) async {
    final storedVersion = metaBox.get(versionKey) as int? ?? 0;

    if (storedVersion == currentSchemaVersion) {
      return storedVersion;
    }

    if (storedVersion > currentSchemaVersion) {
      // Never downgrade or wipe newer user data; preserve as-is.
      return storedVersion;
    }

    var version = storedVersion;
    if (version < 1) {
      // Version 0 -> 1: Initial schema baseline.
      version = 1;
    }

    await metaBox.put(versionKey, version);
    await metaBox.put(migratedAtKey, DateTime.now().toUtc().toIso8601String());
    return version;
  }
}
