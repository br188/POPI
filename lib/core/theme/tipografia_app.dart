import 'package:material_ui/material_ui.dart';

/// Tipografia (PROVVISORIA): carattere di sistema, nessun font da scaricare.
class TipografiaApp {
  const TipografiaApp._();

  /// Applica pesi e altezze di riga alla base Material 3.
  static TextTheme applica(TextTheme base) {
    return base.copyWith(
      headlineMedium: base.headlineMedium
          ?.copyWith(fontWeight: FontWeight.w700, height: 1.2),
      titleLarge:
          base.titleLarge?.copyWith(fontWeight: FontWeight.w600, height: 1.25),
      titleMedium:
          base.titleMedium?.copyWith(fontWeight: FontWeight.w600, height: 1.3),
      bodyLarge: base.bodyLarge?.copyWith(height: 1.45),
      bodyMedium: base.bodyMedium?.copyWith(height: 1.45),
      labelLarge: base.labelLarge
          ?.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
    );
  }
}
