/// Testi delle schermate di accesso e della Home segnaposto.
///
/// Centralizzati qui, pronti per la localizzazione (solo italiano nell'MVP).
class TestiAuth {
  const TestiAuth._();

  // Comuni
  static const String nomeApp = 'POPI';
  static const String campoEmail = 'Email';
  static const String campoPassword = 'Password';
  static const String campoConferma = 'Conferma password';
  static const String mostraPassword = 'Mostra password';
  static const String nascondiPassword = 'Nascondi password';
  static const String indietro = 'Indietro';
  static const String annulla = 'Annulla';

  // Avvio
  static const String avvioCaricamento = 'Caricamento…';
  static const String avvioNonConnesso =
      'Non riusciamo a collegarci. Controlla la rete.';
  static const String riprova = 'Riprova';

  // Benvenuto
  static const String benvenutoFrase =
      'Il posto dove i papà della tua città si trovano, si scrivono e si incontrano.';
  static const String creaUnAccount = 'Crea un account';
  static const String accedi = 'Accedi';

  // Registrati
  static const String registratiTitolo = 'Crea il tuo account';
  static const String creaAccount = 'Crea account';
  static const String haiGiaUnAccount = 'Hai già un account? Accedi';
  static const String suggerimentoPassword =
      'Almeno 8 caratteri, con una lettera e un numero.';

  // Caselle comuni a Registrati e Consensi
  static const String dichiaroMaggiorenne = 'Dichiaro di avere almeno 18 anni';
  static const String accettoPrefisso = 'Ho letto e accetto ';
  static const String informativaPrivacy = "l'informativa privacy";
  static const String accettoCongiunzione = ' e ';
  static const String terminiUso = 'i termini d\'uso';

  // Accedi
  static const String accediTitolo = 'Bentornato';
  static const String passwordDimenticata = 'Password dimenticata?';
  static const String nonHaiUnAccount = 'Non hai un account? Registrati';

  // Recupero password
  static const String recuperoTitolo = 'Recupera la password';
  static const String recuperoIntro =
      'Scrivi la tua email: ti mandiamo un link per scegliere una nuova password.';
  static const String inviaLink = 'Invia link';
  static const String recuperoEsito =
      'Se c\'è un account con questa email, ti abbiamo inviato un link per scegliere una nuova password.';
  static const String tornaAllAccesso = "Torna all'accesso";

  // Verifica email
  static const String verificaTitolo = 'Conferma la tua email';
  static String verificaTesto(String email) =>
      'Ti abbiamo inviato un link a $email. Aprilo per confermare il tuo indirizzo.';
  static const String verificaTestoSenzaEmail =
      'Ti abbiamo inviato un link. Aprilo per confermare il tuo indirizzo.';
  static const String hoConfermato = 'Ho confermato';
  static const String emailNonConfermata =
      "L'email non risulta ancora confermata.";
  static const String inviaDiNuovo = "Invia di nuovo l'email";
  static String inviaDiNuovoConto(int secondi) =>
      'Puoi inviarla di nuovo tra $secondi s';
  static const String emailReinviata = 'Email inviata di nuovo.';
  static const String esci = 'Esci';
  static const String usaAltraEmail = 'Esci per usare un\'altra email';

  // Consensi
  static const String consensiTitolo = 'Ancora un passaggio';
  static const String consensiIntro =
      'Per usare POPI ci servono questi due consensi.';
  static const String continua = 'Continua';

  // Testi legali
  static const String informativaTitolo = 'Informativa privacy';
  static const String terminiTitolo = "Termini d'uso";

  // Home segnaposto
  static const String homeSaluto = 'Ciao, papà!';
  static const String homeTesto =
      'Il tuo account è pronto. Qui arriveranno profilo, papà vicini ed eventi.';
  static const String esciTitolo = 'Vuoi uscire da POPI?';
  static const String esciConferma = 'Esci';
  static const String esciVerificaTitolo = 'Vuoi usare un\'altra email?';
  static const String esciVerificaTesto =
      'Uscirai da questo account e tornerai alla schermata iniziale.';
}
