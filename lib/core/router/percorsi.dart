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
  /// Onboarding in 4 passi (S4, P5.0 senza la zona). I passi sono stati
  /// interni della schermata.
  static const String onboarding = '/onboarding';

  /// Il mio profilo (S5).
  static const String profilo = '/profilo';

  /// Modifica profilo (S5), figlia di [profilo]: con `context.go` o
  /// `context.push` il tasto indietro torna a Il mio profilo.
  static const String profiloModifica = '/profilo/modifica';
  static const String informativa = '/informativa';

  // M2 (papa-vicini.md §2). Le GoRoute e le schermate le aggiunge il
  // designer (P2.3); qui solo i percorsi condivisi.
  /// Scheda di un papà: modello per la GoRoute (`state.pathParameters['uid']`).
  /// Il proprio uid va reindirizzato a [profilo].
  static const String papa = '/papa/:uid';

  /// Percorso concreto della scheda: `context.push(Percorsi.papaDi(uid))`.
  static String papaDi(String uid) => '/papa/${Uri.encodeComponent(uid)}';

  /// "Come funziona l'affidabilità" (da ogni chip e da "Come crescere").
  static const String affidabilita = '/affidabilita';
  static const String termini = '/termini';

  // M3 (contatti.md §2, sicurezza.md §2). Le GoRoute, la barra di
  // navigazione e il reindirizzamento (profilo completo) sono del designer.
  /// Messaggi (voce della barra): richieste ricevute e conversazioni.
  static const String messaggi = '/messaggi';

  /// I miei contatti: richieste ricevute, inviate e contatti.
  static const String contatti = '/contatti';

  /// Papà bloccati (da Il mio profilo, "Privacy e sicurezza").
  static const String bloccati = '/bloccati';

  // M4 (chat.md §2).
  /// Conversazione: per la chat 1:1 `chatId` è l'id della coppia.
  static const String chat = '/chat/:chatId';

  /// Percorso concreto di una conversazione (es. `/chat/uidA_uidB`).
  static String chatDi(String chatId) => '/chat/${Uri.encodeComponent(chatId)}';

  // P5.0 (citta-ricerca.md §3.5). La GoRoute e la schermata sono del designer.
  /// Zona di casa: da Il mio profilo, Modifica profilo e dall'invito in
  /// Papà vicini. Al termine si torna alla schermata di provenienza
  /// (`context.pop()`).
  static const String zonaCasa = '/zona-casa';

  // P5.2 (eventi.md §6). Le GoRoute e le schermate sono del designer.
  /// Sezione "Eventi" della barra in basso (schede Vicino / I miei).
  static const String eventi = '/eventi';

  /// Crea evento in 5 passi.
  static const String eventoNuovo = '/eventi/nuovo';

  /// Dettaglio dell'evento.
  static const String evento = '/evento/:id';

  /// Dettaglio dell'evento [id].
  static String eventoDi(String id) => '/evento/${Uri.encodeComponent(id)}';

  /// Modifica dell'evento (solo l'organizzatore).
  static const String eventoModifica = '/evento/:id/modifica';

  /// Modifica dell'evento [id].
  static String eventoModificaDi(String id) =>
      '/evento/${Uri.encodeComponent(id)}/modifica';

  /// Chat dell'evento [id]: `chatDi('evento_$id')`.
  static String chatEventoDi(String id) => chatDi('evento_$id');
}
