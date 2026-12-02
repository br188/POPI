/// Errori di validazione dei campi del profilo (profilo.md §5, §6).
///
/// Restituiti da `lib/core/validazione/validatori_profilo.dart`; il designer
/// associa a ognuno il testo di §6.
enum ErroreCampoProfilo {
  /// "Il nome deve avere almeno 2 caratteri."
  nomeTroppoCorto,

  /// Oltre 30 caratteri (il campo non dovrebbe accettarli: contatore "30/30").
  nomeTroppoLungo,

  /// Senza lettere, o con email, link o 6+ cifre:
  /// "Nel nome usa solo il tuo nome o un soprannome, senza link, email o numeri di telefono."
  nomeNonAmmesso,

  /// Oltre 300 caratteri (contatore "300/300").
  presentazioneTroppoLunga,

  /// Con email, link o 6+ cifre: "Non inserire link, email o numeri di telefono."
  presentazioneNonAmmessa,

  /// "Scegli almeno un interesse."
  interessiNessuno,

  /// "Puoi scegliere al massimo 10 interessi."
  interessiTroppi,

  /// Codice fuori lista o ripetuto (non dovrebbe capitare dall'interfaccia).
  interessiNonValidi,

  /// Numero di figli fuori da 0–10.
  figliNonValidi,

  /// Fascia fuori lista o ripetuta, o più di 6.
  fasceNonValide,

  /// Nessuna zona scelta, o zona con dati non validi (città, paese, geohash).
  zonaNonValida,
}
