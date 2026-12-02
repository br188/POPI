import 'package:material_ui/material_ui.dart';

/// Colori dell'app, direzione visiva A "Focolare" (terracotta e crema).
///
/// Cambiare direzione visiva significa cambiare solo i file di questa cartella.
/// Contrasti AA (docs/design/DIREZIONI.md): testo 14,8:1 chiaro / 15,2:1 scuro;
/// testo secondario 6,1 / 9,3; testo su primario 6,1 / 7,8; bordo campi 3,7 / 5,9.
class ColoriApp {
  const ColoriApp._();

  // Tema chiaro.
  static const Color primario = Color(0xFFA8421F);
  static const Color suPrimario = Color(0xFFFFFFFF);
  static const Color secondario = Color(0xFF6B5A4F);
  static const Color suSecondario = Color(0xFFFFFFFF);
  static const Color sfondo = Color(0xFFFBF5EC);
  static const Color superficie = Color(0xFFFFFFFF);
  static const Color testo = Color(0xFF2A1F1A);
  static const Color testoSecondario = Color(0xFF6B5A4F);
  static const Color bordo = Color(0xFF8C7B6E);
  static const Color errore = Color(0xFFB3261E);
  static const Color suErrore = Color(0xFFFFFFFF);
  static const Color successo = Color(0xFF1E6B3A);

  /// Accento ocra (decorazioni, mai testo su sfondo chiaro).
  static const Color accento = Color(0xFFE0A458);

  // Tema scuro.
  static const Color primarioScuro = Color(0xFFF0A07C);
  static const Color suPrimarioScuro = Color(0xFF3A1405);
  static const Color secondarioScuro = Color(0xFFC9B8A8);
  static const Color suSecondarioScuro = Color(0xFF2A1F1A);
  static const Color sfondoScuro = Color(0xFF1C1613);
  static const Color superficieScuro = Color(0xFF2A211C);
  static const Color testoScuro = Color(0xFFF5EBDD);
  static const Color testoSecondarioScuro = Color(0xFFC9B8A8);
  static const Color bordoScuro = Color(0xFFA3917F);
  static const Color erroreScuro = Color(0xFFFFB4AB);
  static const Color suErroreScuro = Color(0xFF410002);
  static const Color successoScuro = Color(0xFF8FD3A5);
}
