import 'package:flutter/material.dart';

import 'foundation_visual_spec.dart';

/// Reusable presentation skin based on the approved Foundation 0.3.6 UI.
///
/// This skin owns visual styling only. It does not own navigation, feature
/// availability, model selection, state, or business logic. New feature
/// controls inherit the same dark Material 3 colour scheme and input styling.
abstract final class FoundationSkin {
  static ThemeData get darkTheme => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: FoundationVisualSpec.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: FoundationVisualSpec.accent,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: FoundationVisualSpec.inputFill,
          border: OutlineInputBorder(
            borderRadius:
                BorderRadius.circular(FoundationVisualSpec.inputRadius),
            borderSide: BorderSide.none,
          ),
        ),
      );
}
