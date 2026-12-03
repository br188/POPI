/// Errori delle operazioni sugli eventi (eventi.md §9). Il designer
/// sceglie il testo; tra parentesi quello della specifica.
enum ErroreEventi {
  /// Nessuna rete o tempo scaduto: "Serve la connessione per pubblicare
  /// l'evento." / "Serve la connessione per partecipare." / in elenco
  /// "Nessuna connessione. Controlla la rete e riprova.".
  nessunaRete,

  /// L'evento non è leggibile (blocco, rimosso, inesistente): "Questo
  /// evento non è disponibile.".
  nonDisponibile,

  /// L'ultimo posto è stato preso: "Ci dispiace, l'ultimo posto è appena
  /// stato preso.".
  completo,

  /// L'evento è iniziato, annullato o finito: l'azione non è più possibile
  /// (il dettaglio in ascolto si aggiorna da solo).
  nonPiuPossibile,

  /// "Hai già creato 3 eventi oggi. Riprova domani.".
  limiteGiornaliero,

  /// Profilo nascosto, sospeso o incompleto: "Per creare un evento il tuo
  /// profilo deve essere visibile: gli altri devono sapere chi organizza.".
  profiloNonVisibile,

  /// Orario rifiutato dal server (orologio del telefono sbagliato): "Scegli
  /// un orario tra un'ora e 90 giorni da adesso.".
  orarioNonValido,

  /// Il massimo scende sotto i partecipanti attuali (§3.6).
  massimoSottoPartecipanti,

  /// "Per ora gli eventi si possono creare solo in Italia.".
  fuoriItalia,

  /// Le regole hanno negato per un altro motivo.
  nonPermesso,

  /// Qualsiasi altro errore: "Qualcosa è andato storto. Riprova.".
  sconosciuto,
}

/// Eccezione dei servizi degli eventi: contiene solo un [ErroreEventi].
class EccezioneEventi implements Exception {
  const EccezioneEventi(this.errore);

  final ErroreEventi errore;

  @override
  String toString() => 'EccezioneEventi(${errore.name})';
}
