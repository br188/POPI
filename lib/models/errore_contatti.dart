/// Errori delle azioni sui contatti (contatti.md §6, §8). Solo codici: i
/// testi di §8 li associa il designer in `lib/core/testi/`.
enum ErroreContatti {
  /// Nessuna rete o nessuna conferma entro 10 s: "Nessuna connessione.
  /// Riprova." (l'azione non resta in coda).
  nessunaRete,

  /// 21ª richiesta nel giorno: "Hai inviato molte richieste oggi. Potrai
  /// inviarne altre domani."
  limiteGiornaliero,

  /// Il destinatario è nascosto, sospeso, senza profilo o c'è un blocco:
  /// "Non è possibile inviare la richiesta: questo profilo non è più
  /// disponibile." (mai "sei stato bloccato").
  nonDisponibile,

  /// Riapertura prima del tempo: "Potrai inviare una nuova richiesta dal …"
  /// (data da `relazioneProvider`).
  attesaInCorso,

  /// Richiesta incrociata: l'altro mi ha appena chiesto il contatto.
  /// "Luca ti ha appena chiesto il contatto." (la scheda passa a Ricevuta).
  richiestaIncrociata,

  /// La richiesta non è più in attesa (ritirata, già accettata...):
  /// "Questa richiesta non è più valida."
  nonPiuValida,

  /// Qualsiasi altro errore: "Qualcosa è andato storto. Riprova."
  sconosciuto,
}

/// Eccezione dei servizi dei contatti: contiene solo un [ErroreContatti].
class EccezioneContatti implements Exception {
  const EccezioneContatti(this.errore);

  final ErroreContatti errore;

  @override
  String toString() => 'EccezioneContatti(${errore.name})';
}
