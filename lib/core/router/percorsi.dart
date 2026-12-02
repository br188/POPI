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
  static const String informativa = '/informativa';
  static const String termini = '/termini';
}
