/// Percorsi dell'app (contratto 2.1 di docs/consegne/M0-giro-integrato.md).
///
/// Usarli sempre tramite queste costanti, ad esempio
/// `context.go(Percorsi.accedi)` oppure `context.push(Percorsi.informativa)`.
abstract final class Percorsi {
  static const String avvio = '/avvio';
  static const String benvenuto = '/benvenuto';
  static const String accedi = '/accedi';
  static const String registrati = '/registrati';

  /// Si può passare l'email già scritta come `extra`:
  /// `context.push(Percorsi.recuperoPassword, extra: email)`.
  static const String recuperoPassword = '/recupero-password';
  static const String verificaEmail = '/verifica-email';
  static const String consensi = '/consensi';
  static const String home = '/home';

  // M1 (profilo.md §2).
  /// Onboarding in 5 passi (S4). I passi sono stati interni della schermata.
  static const String onboarding = '/onboarding';

  /// Il mio profilo (S5).
  static const String profilo = '/profilo';

  /// Modifica profilo (S5), figlia di [profilo]: con `context.go` o
  /// `context.push` il tasto indietro torna a Il mio profilo.
  static const String profiloModifica = '/profilo/modifica';
  static const String informativa = '/informativa';
  static const String termini = '/termini';
}
