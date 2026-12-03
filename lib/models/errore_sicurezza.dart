/// Errori di blocco, sblocco e segnalazioni (sicurezza.md §6, §7).
enum ErroreSicurezza {
  /// Nessuna rete o nessuna conferma entro 10 s: "Nessuna connessione.
  /// Riprova." (il blocco non resta in coda).
  nessunaRete,

  /// Era già bloccato. Il repository NON lo lancia (il blocco è trattato
  /// come riuscito, §7): esiste per completezza del contratto.
  giaBloccato,

  /// Il profilo segnalato non esiste più: "Questo profilo non è più
  /// disponibile." (RG3).
  nonDisponibile,

  /// Qualsiasi altro errore: "Qualcosa è andato storto. Riprova."
  sconosciuto,
}

/// Eccezione dei servizi di sicurezza: contiene solo un [ErroreSicurezza].
class EccezioneSicurezza implements Exception {
  const EccezioneSicurezza(this.errore);

  final ErroreSicurezza errore;

  @override
  String toString() => 'EccezioneSicurezza(${errore.name})';
}
