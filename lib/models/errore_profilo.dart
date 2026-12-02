/// Errori delle operazioni del profilo (posizione, ricerca città, foto,
/// salvataggio). Come per `ErroreAccesso`, qui ci sono solo codici: i testi
/// di profilo.md §6 li associa il designer (`lib/core/testi/`).
enum ErroreProfilo {
  /// Permesso posizione negato questa volta.
  /// "Va bene, inserisci la tua città a mano."
  permessoPosizioneNegato,

  /// Permesso posizione negato per sempre (serve "Apri impostazioni").
  permessoPosizioneNegatoPerSempre,

  /// Servizi di localizzazione del telefono spenti (serve "Apri impostazioni").
  localizzazioneSpenta,

  /// Posizione non ottenuta entro 15 secondi.
  posizioneNonTrovata,

  /// Geocodifica senza risultato o senza città.
  /// "Non riusciamo a capire in che città sei. Inserisci la città a mano."
  cittaNonRiconosciuta,

  /// Permesso fotocamera/galleria negato (serve "Apri impostazioni").
  permessoFotoNegato,

  /// File non leggibile o oltre 20 MB.
  immagineNonValida,

  /// Caricamento della foto fallito: "Riprova" / "Continua senza foto".
  caricamentoFotoFallito,

  /// Cambio di nome o zona prima che siano passate 24 ore (§7.8).
  limiteCambioIdentita,

  /// Due scritture a meno di 10 secondi: "Attendi qualche secondo e riprova."
  scrittureRavvicinate,

  /// Nessuna connessione o timeout: "Nessuna connessione. Controlla la rete e riprova."
  nessunaRete,

  /// Qualsiasi altro errore (anche `permission-denied`):
  /// "Qualcosa è andato storto. Riprova." Il dettaglio va solo nel log.
  sconosciuto,
}

/// Eccezione lanciata dai servizi del profilo. Contiene sempre un
/// [ErroreProfilo]: chi la riceve non conosce i codici di Firebase o dei plugin.
class EccezioneProfilo implements Exception {
  const EccezioneProfilo(this.errore);

  final ErroreProfilo errore;

  @override
  String toString() => 'EccezioneProfilo(${errore.name})';
}

/// Stato di un'azione del profilo (come `StatoOperazione` di M0, ma con
/// [ErroreProfilo]).
class StatoOperazioneProfilo {
  const StatoOperazioneProfilo({
    this.inCorso = false,
    this.errore,
    this.riuscita = false,
  });

  static const StatoOperazioneProfilo iniziale = StatoOperazioneProfilo();

  /// `true` mentre l'operazione è in esecuzione (pulsante disattivato).
  final bool inCorso;

  /// Errore dell'ultima esecuzione, oppure `null`.
  final ErroreProfilo? errore;

  /// `true` se l'ultima esecuzione è terminata senza errori.
  final bool riuscita;

  @override
  bool operator ==(Object other) =>
      other is StatoOperazioneProfilo &&
      other.inCorso == inCorso &&
      other.errore == errore &&
      other.riuscita == riuscita;

  @override
  int get hashCode => Object.hash(inCorso, errore, riuscita);

  @override
  String toString() => 'StatoOperazioneProfilo(inCorso: $inCorso, '
      'errore: $errore, riuscita: $riuscita)';
}
