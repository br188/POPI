/// Errori di validazione dei campi dei moduli di accesso.
///
/// Restituiti dai validatori in `lib/core/validazione/validatori_accesso.dart`;
/// il designer associa a ognuno il testo di autenticazione.md §4.
enum ErroreCampo {
  /// "Inserisci la tua email."
  emailVuota,

  /// "Indirizzo email non valido."
  emailNonValida,

  /// "Inserisci la password."
  passwordVuota,

  /// "La password deve avere almeno 8 caratteri, con almeno una lettera e un numero."
  passwordNonConforme,

  /// "La password può avere al massimo 128 caratteri."
  passwordTroppoLunga,

  /// "Le due password non coincidono."
  passwordDiverse,

  /// "Per usare POPI devi essere maggiorenne."
  maggiorenneMancante,

  /// "Per continuare devi accettare informativa e termini."
  consensiMancanti,
}
