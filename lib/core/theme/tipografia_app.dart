import 'package:material_ui/material_ui.dart';

/// Tipografia direzione A: Fraunces (titoli) e Inter (testi), inclusi come
/// asset in assets/fonts/ (nessun download a runtime).
class TipografiaApp {
  const TipografiaApp._();

  static const String famigliaTitoli = 'Fraunces';
  static const String famigliaTesti = 'Inter';

  /// Applica famiglie, pesi e altezze di riga alla base Material 3.
  static TextTheme applica(TextTheme base) {
    final testi = base.apply(fontFamily: famigliaTesti);
    TextStyle? titolo(TextStyle? s, FontWeight peso, double altezza) =>
        s?.copyWith(
          fontFamily: famigliaTitoli,
          fontWeight: peso,
          height: altezza,
        );
    return testi.copyWith(
      headlineMedium: titolo(testi.headlineMedium, FontWeight.w700, 1.2),
      titleLarge: titolo(testi.titleLarge, FontWeight.w700, 1.25),
      titleMedium: titolo(testi.titleMedium, FontWeight.w600, 1.3),
      bodyLarge: testi.bodyLarge?.copyWith(height: 1.45),
      bodyMedium: testi.bodyMedium?.copyWith(height: 1.45),
      labelLarge: testi.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        fontSize: 16,
      ),
    );
  }
}
