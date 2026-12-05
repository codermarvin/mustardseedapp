import 'package:flutter/material.dart';

import 'book_group_colors.dart';

/// Curated botanical accent color option for a [ReadingGoal].
@immutable
class GoalColorOption {
  const GoalColorOption({
    required this.id,
    required this.label,
    required this.pair,
  });

  final String id;
  final String label;
  final BookGroupPalettePair pair;

  BookGroupPalette resolved(Brightness brightness) => pair.resolved(brightness);
}

/// Light- and dark-mode-safe botanical color palette for multi-goal identity.
abstract final class GoalColors {
  static const String defaultColorId = 'forest_sage';

  static const List<GoalColorOption> options = [
    GoalColorOption(
      id: 'forest_sage',
      label: 'Forest Sage',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFDDE9D8),
          accent: Color(0xFF3E663C),
          border: Color(0xFFA7C29E),
          onSurface: Color(0xFF1F351E),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF213022),
          accent: Color(0xFF9AC595),
          border: Color(0xFF426243),
          onSurface: Color(0xFFE3F0E1),
        ),
      ),
    ),
    GoalColorOption(
      id: 'olive_gold',
      label: 'Olive Gold',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFEDE6C3),
          accent: Color(0xFF8A6F1C),
          border: Color(0xFFD0BE76),
          onSurface: Color(0xFF3A2F0D),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF322C19),
          accent: Color(0xFFDFC46F),
          border: Color(0xFF5D5029),
          onSurface: Color(0xFFF4ECCD),
        ),
      ),
    ),
    GoalColorOption(
      id: 'terracotta',
      label: 'Terracotta',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFF3DDD4),
          accent: Color(0xFFA8543B),
          border: Color(0xFFDBA490),
          onSurface: Color(0xFF462016),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF36221D),
          accent: Color(0xFFE59A82),
          border: Color(0xFF683E33),
          onSurface: Color(0xFFF8E5DF),
        ),
      ),
    ),
    GoalColorOption(
      id: 'dusk_indigo',
      label: 'Dusk Indigo',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFDCE3F1),
          accent: Color(0xFF3D5A8A),
          border: Color(0xFF9FB4D6),
          onSurface: Color(0xFF1A2A44),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF1F2736),
          accent: Color(0xFF94B2E3),
          border: Color(0xFF3D4F70),
          onSurface: Color(0xFFE1E9F8),
        ),
      ),
    ),
    GoalColorOption(
      id: 'plum_berry',
      label: 'Plum Berry',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFECDFEC),
          accent: Color(0xFF7D487B),
          border: Color(0xFFC8A3C7),
          onSurface: Color(0xFF371C36),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF302231),
          accent: Color(0xFFD19DCF),
          border: Color(0xFF5D3F5E),
          onSurface: Color(0xFFF3E4F3),
        ),
      ),
    ),
    GoalColorOption(
      id: 'cedar_teal',
      label: 'Cedar Teal',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFD7EAE8),
          accent: Color(0xFF2E6F6C),
          border: Color(0xFF96C4BF),
          onSurface: Color(0xFF143634),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF1C2F2E),
          accent: Color(0xFF83C7C2),
          border: Color(0xFF385E5C),
          onSurface: Color(0xFFDDF1EF),
        ),
      ),
    ),
    GoalColorOption(
      id: 'warm_ochre',
      label: 'Warm Ochre',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFF4E4CC),
          accent: Color(0xFFA66B24),
          border: Color(0xFFDBB47E),
          onSurface: Color(0xFF42290B),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF352818),
          accent: Color(0xFFE5B16E),
          border: Color(0xFF664B28),
          onSurface: Color(0xFFF8EAD5),
        ),
      ),
    ),
    GoalColorOption(
      id: 'moss_slate',
      label: 'Moss Slate',
      pair: BookGroupPalettePair(
        light: BookGroupPalette(
          surface: Color(0xFFE0E5E1),
          accent: Color(0xFF4F645B),
          border: Color(0xFFAAB8B0),
          onSurface: Color(0xFF222D28),
        ),
        dark: BookGroupPalette(
          surface: Color(0xFF232B27),
          accent: Color(0xFFA4BCB1),
          border: Color(0xFF45574F),
          onSurface: Color(0xFFE4ECE8),
        ),
      ),
    ),
  ];

  static final Map<String, GoalColorOption> _byId = {
    for (final option in options) option.id: option,
  };

  static GoalColorOption byId(String? id) =>
      _byId[id] ?? _byId[defaultColorId]!;

  static bool isValidId(String id) => _byId.containsKey(id);

  static BookGroupPalette resolve(String? colorId, Brightness brightness) =>
      byId(colorId).resolved(brightness);
}
