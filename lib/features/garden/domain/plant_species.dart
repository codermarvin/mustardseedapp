/// Extensible catalog of botanical plant species that can be assigned to a goal.
///
/// Currently ships with [mustardSeed] as the default species; adding new
/// species later requires only adding an enum entry and painter without
/// changing stored goal schemas.
enum PlantSpecies {
  mustardSeed(
    id: 'mustard_seed',
    displayName: 'Mustard Seed',
    subtitle: 'Grows from a tiny seed into a flourishing golden tree.',
  );

  const PlantSpecies({
    required this.id,
    required this.displayName,
    required this.subtitle,
  });

  static const PlantSpecies defaultSpecies = PlantSpecies.mustardSeed;

  final String id;
  final String displayName;
  final String subtitle;

  static PlantSpecies fromId(String? id) {
    for (final species in PlantSpecies.values) {
      if (species.id == id) return species;
    }
    return defaultSpecies;
  }

  static bool isValidId(String id) =>
      PlantSpecies.values.any((species) => species.id == id);
}
