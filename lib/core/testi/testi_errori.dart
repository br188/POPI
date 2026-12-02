import '../../models/errore_accesso.dart';
import '../../models/errore_campo.dart';

/// Messaggi di errore di autenticazione.md §4 (contenuto vincolante).
class TestiErrori {
  const TestiErrori._();

  static const String emailVuota = 'Inserisci la tua email.';
  static const String emailNonValida = 'Indirizzo email non valido.';
  static const String passwordVuota = 'Inserisci la password.';
  static const String passwordNonConforme =
      'La password deve avere almeno 8 caratteri, con almeno una lettera e un numero.';
  static const String passwordTroppoLunga =
      'La password può avere al massimo 128 caratteri.';
  static const String passwordDiverse = 'Le due password non coincidono.';
  static const String maggiorenneMancante =
      'Per usare POPI devi essere maggiorenne.';
  static const String consensiMancanti =
      'Per continuare devi accettare informativa e termini.';

  static const String emailGiaRegistrata =
      'Esiste già un account con questa email. Prova ad accedere.';
  static const String credenzialiErrate = 'Email o password non corretti.';
  static const String accountDisattivato = 'Questo account è stato disattivato.';
  static const String troppiTentativi =
      'Troppi tentativi. Riprova tra qualche minuto.';
  static const String nessunaRete =
      'Nessuna connessione. Controlla la rete e riprova.';
  static const String sconosciuto = 'Qualcosa è andato storto. Riprova.';

  /// Testo di un errore di validazione di un campo.
  static String perCampo(ErroreCampo errore) => switch (errore) {
        ErroreCampo.emailVuota => emailVuota,
        ErroreCampo.emailNonValida => emailNonValida,
        ErroreCampo.passwordVuota => passwordVuota,
        ErroreCampo.passwordNonConforme => passwordNonConforme,
        ErroreCampo.passwordTroppoLunga => passwordTroppoLunga,
        ErroreCampo.passwordDiverse => passwordDiverse,
        ErroreCampo.maggiorenneMancante => maggiorenneMancante,
        ErroreCampo.consensiMancanti => consensiMancanti,
      };

  /// Testo di un errore restituito dalle azioni di accesso.
  static String perAccesso(ErroreAccesso errore) => switch (errore) {
        ErroreAccesso.emailNonValida => emailNonValida,
        ErroreAccesso.emailGiaRegistrata => emailGiaRegistrata,
        ErroreAccesso.passwordDebole => passwordNonConforme,
        ErroreAccesso.credenzialiErrate => credenzialiErrate,
        ErroreAccesso.accountDisattivato => accountDisattivato,
        ErroreAccesso.troppiTentativi => troppiTentativi,
        ErroreAccesso.nessunaRete => nessunaRete,
        ErroreAccesso.sconosciuto => sconosciuto,
      };
}
