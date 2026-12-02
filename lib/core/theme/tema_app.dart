import 'package:material_ui/material_ui.dart';

import 'colori_app.dart';
import 'spaziature_app.dart';
import 'tipografia_app.dart';

/// Tema chiaro dell'app (PROVVISORIO, vedi docs/design/DESIGN-SYSTEM.md).
ThemeData temaChiaro() => _costruisci(
      const ColorScheme(
        brightness: Brightness.light,
        primary: ColoriApp.primario,
        onPrimary: ColoriApp.suPrimario,
        secondary: ColoriApp.secondario,
        onSecondary: ColoriApp.suSecondario,
        error: ColoriApp.errore,
        onError: ColoriApp.suErrore,
        surface: ColoriApp.superficie,
        onSurface: ColoriApp.testo,
        onSurfaceVariant: ColoriApp.testoSecondario,
        outline: ColoriApp.bordo,
      ),
      sfondo: ColoriApp.sfondo,
    );

/// Tema scuro dell'app (PROVVISORIO).
ThemeData temaScuro() => _costruisci(
      const ColorScheme(
        brightness: Brightness.dark,
        primary: ColoriApp.primarioScuro,
        onPrimary: ColoriApp.suPrimarioScuro,
        secondary: ColoriApp.secondarioScuro,
        onSecondary: ColoriApp.suSecondarioScuro,
        error: ColoriApp.erroreScuro,
        onError: ColoriApp.suErroreScuro,
        surface: ColoriApp.superficieScuro,
        onSurface: ColoriApp.testoScuro,
        onSurfaceVariant: ColoriApp.testoSecondarioScuro,
        outline: ColoriApp.bordoScuro,
      ),
      sfondo: ColoriApp.sfondoScuro,
    );

ThemeData _costruisci(ColorScheme colori, {required Color sfondo}) {
  final forma = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colori);
  OutlineInputBorder bordo(Color colore, [double spessore = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        borderSide: BorderSide(color: colore, width: spessore),
      );
  const minimo = Size(SpaziatureApp.areaMinima, SpaziatureApp.altezzaPulsante);

  return base.copyWith(
    scaffoldBackgroundColor: sfondo,
    textTheme: TipografiaApp.applica(base.textTheme),
    appBarTheme: AppBarTheme(
      backgroundColor: sfondo,
      foregroundColor: colori.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: minimo, shape: forma),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: minimo,
        shape: forma,
        side: BorderSide(color: colori.primary, width: 1.5),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(
          SpaziatureApp.areaMinima,
          SpaziatureApp.areaMinima,
        ),
        shape: forma,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colori.surface,
      border: bordo(colori.outline),
      enabledBorder: bordo(colori.outline),
      focusedBorder: bordo(colori.primary, 2),
      errorBorder: bordo(colori.error),
      focusedErrorBorder: bordo(colori.error, 2),
      errorMaxLines: 3,
    ),
    checkboxTheme: CheckboxThemeData(
      materialTapTargetSize: MaterialTapTargetSize.padded,
      side: BorderSide(color: colori.outline, width: 2),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: forma,
    ),
    dialogTheme: DialogThemeData(shape: forma),
  );
}
