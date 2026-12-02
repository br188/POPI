// SEGNAPOSTO: da riscrivere dal designer (P0.10)
//
// Tema minimo Material 3 creato dallo sviluppatore solo perché l'app compili.
// Il designer lo sostituisce mantenendo le due funzioni temaChiaro() e temaScuro().

import 'package:material_ui/material_ui.dart';

const Color _coloreBase = Color(0xFF2E5E8C);

/// Tema chiaro dell'app.
ThemeData temaChiaro() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: _coloreBase),
    );

/// Tema scuro dell'app.
ThemeData temaScuro() => ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: _coloreBase,
        brightness: Brightness.dark,
      ),
    );
