/// Errori che le operazioni di accesso possono restituire alle schermate.
///
/// Il servizio di accesso traduce i codici tecnici di Firebase (es.
/// `email-already-in-use`) in questi valori. Le schermate (designer)
/// associano a ognuno il testo di autenticazione.md §4: qui non ci sono
/// testi, solo codici, così la logica resta testabile e traducibile.
enum ErroreAccesso {
  /// Indirizzo email rifiutato da Firebase (`invalid-email`).
  emailNonValida,

  /// Esiste già un account con questa email (`email-already-in-use`).
  emailGiaRegistrata,

  /// Password rifiutata da Firebase perché troppo debole (`weak-password`).
  /// Non dovrebbe capitare grazie ai validatori, ma va gestita.
  passwordDebole,

  /// Email o password sbagliate, o account inesistente
  /// (`invalid-credential`, `wrong-password`, `user-not-found`):
  /// un solo valore per non rivelare quali email sono registrate.
  credenzialiErrate,

  /// Account disattivato dall'amministratore (`user-disabled`).
  accountDisattivato,

  /// Troppi tentativi ravvicinati (`too-many-requests`).
  troppiTentativi,

  /// Nessuna connessione o nessuna risposta entro 15 secondi
  /// (`network-request-failed`, `unavailable`, timeout).
  nessunaRete,

  /// Qualsiasi altro errore: il dettaglio tecnico va solo nel log.
  sconosciuto,
}

/// Eccezione lanciata dal servizio di accesso e dal repository utenti.
///
/// Contiene sempre un [ErroreAccesso]: chi la riceve non deve mai
/// conoscere i codici di Firebase.
class EccezioneAccesso implements Exception {
  /// Crea l'eccezione con il codice di errore [errore].
  const EccezioneAccesso(this.errore);

  /// Il codice di errore da mostrare all'utente (tramite i testi del designer).
  final ErroreAccesso errore;

  @override
  String toString() => 'EccezioneAccesso(${errore.name})';
}
