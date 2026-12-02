/// Costanti della chat (chat.md §7).
///
/// `firestore.rules` riporta `testoMassimo` (1000) e `limiteQueryRegole`
/// (50): se ne cambi uno, cambialo in entrambi i posti.
abstract final class CostantiChat {
  /// Caratteri massimi di un messaggio (unità UTF-16: più severo delle regole,
  /// che contano i caratteri: nessun falso rifiuto).
  static const int testoMassimo = 1000;

  /// Da quanti caratteri si mostra il contatore "950/1000".
  static const int contatoreDa = 900;

  /// Messaggi per pagina e per l'ascoltatore delle ultime.
  static const int paginaMessaggi = 30;

  /// Riepiloghi per pagina nell'elenco Messaggi.
  static const int paginaConversazioni = 50;

  /// `request.query.limit <= 50` nelle regole dei messaggi (RM9).
  static const int limiteQueryRegole = 50;

  /// Con la conversazione aperta, al più un azzeramento dei non letti in
  /// questo intervallo (§4.3).
  static const Duration intervalloAzzeramento = Duration(seconds: 1);

  /// Messaggi dalla cima a cui si caricano quelli precedenti (§3.3), per il
  /// designer.
  static const int caricaPrecedentiA = 5;
}
