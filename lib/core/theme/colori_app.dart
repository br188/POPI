import 'package:material_ui/material_ui.dart';

/// Colori dell'app (PROVVISORI, in attesa della direzione visiva P0.3/P0.6).
///
/// Cambiare direzione visiva significa cambiare solo i file di questa cartella.
/// Contrasto testo principale su sfondo: chiaro circa 15:1, scuro circa 14:1;
/// testo sui pulsanti principali almeno 7:1.
class ColoriApp {
  const ColoriApp._();

  // Tema chiaro.
  static const Color primario = Color(0xFF1F4E79);
  static const Color suPrimario = Color(0xFFFFFFFF);
  static const Color secondario = Color(0xFF4A5A6A);
  static const Color suSecondario = Color(0xFFFFFFFF);
  static const Color sfondo = Color(0xFFF7F8FA);
  static const Color superficie = Color(0xFFFFFFFF);
  static const Color testo = Color(0xFF1B1F24);
  static const Color testoSecondario = Color(0xFF515C68);
  static const Color bordo = Color(0xFF7A8794);
  static const Color errore = Color(0xFFB3261E);
  static const Color suErrore = Color(0xFFFFFFFF);
  static const Color successo = Color(0xFF1E6B3A);

  // Tema scuro.
  static const Color primarioScuro = Color(0xFF9CC4EB);
  static const Color suPrimarioScuro = Color(0xFF0B2740);
  static const Color secondarioScuro = Color(0xFFB4C0CC);
  static const Color suSecondarioScuro = Color(0xFF16202A);
  static const Color sfondoScuro = Color(0xFF12161B);
  static const Color superficieScuro = Color(0xFF1B2128);
  static const Color testoScuro = Color(0xFFE6EAEE);
  static const Color testoSecondarioScuro = Color(0xFFA9B3BD);
  static const Color bordoScuro = Color(0xFF8995A1);
  static const Color erroreScuro = Color(0xFFFFB4AB);
  static const Color suErroreScuro = Color(0xFF410002);
  static const Color successoScuro = Color(0xFF8FD3A5);
}
