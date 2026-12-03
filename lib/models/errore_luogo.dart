/// Errori della barra della città (citta-ricerca.md §8). Solo codici: i
/// testi li associa il designer in `lib/core/testi/`.
enum ErroreLuogo {
  /// Permesso negato questa volta: "Va bene, cerca il comune per nome." e il
  /// campo di ricerca resta aperto.
  permessoNegato,

  /// Permesso negato per sempre: "La posizione è disattivata per POPI. Puoi
  /// attivarla nelle impostazioni o cercare il comune per nome." +
  /// "Apri impostazioni".
  permessoNegatoPerSempre,

  /// Localizzazione del telefono spenta: stesso testo di
  /// [permessoNegatoPerSempre], "Apri impostazioni" della posizione.
  localizzazioneSpenta,

  /// Nessuna posizione entro 15 s: "Non riusciamo a trovare la tua
  /// posizione. Riprova o cerca il comune per nome."
  posizioneNonTrovata,

  /// Posizione a più di 30 km da ogni comune italiano: "Per ora POPI
  /// funziona solo in Italia. Cerca un comune italiano." (il luogo attivo
  /// non cambia).
  fuoriItalia,

  /// L'elenco dei comuni non si è caricato (file rotto: non dovrebbe mai
  /// succedere) o altro errore inatteso: "Qualcosa è andato storto. Riprova."
  sconosciuto,
}

/// Eccezione dei servizi della barra: contiene sempre un [ErroreLuogo].
class EccezioneLuogo implements Exception {
  const EccezioneLuogo(this.errore);

  final ErroreLuogo errore;

  @override
  String toString() => 'EccezioneLuogo(${errore.name})';
}
