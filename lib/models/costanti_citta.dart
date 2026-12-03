/// Costanti della barra della città e della zona di casa (citta-ricerca.md).
abstract final class CostantiCitta {
  /// Comuni recenti al massimo (§3.2).
  static const int recentiMassimi = 5;

  /// Suggerimenti al massimo nella ricerca (§3.2).
  static const int suggerimentiMassimi = 8;

  /// Caratteri minimi per vedere i suggerimenti (§3.2).
  static const int caratteriMinimiRicerca = 2;

  /// Oltre questa distanza dal comune più vicino la posizione è "fuori
  /// dall'Italia" (§8) e non diventa un luogo attivo.
  static const double distanzaMassimaComuneKm = 30;

  /// Chiavi delle preferenze, sempre seguite dall'uid (§4.3): così un altro
  /// account sullo stesso telefono non vede luogo e recenti del primo.
  static String chiaveLuogoAttivo(String uid) => 'luogoAttivo_$uid';
  static String chiaveComuniRecenti(String uid) => 'comuniRecenti_$uid';
}
