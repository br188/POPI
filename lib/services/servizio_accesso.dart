import '../models/utente_auth.dart';

/// Contratto del servizio di accesso (autenticazione.md §3).
///
/// È un'interfaccia astratta: l'app usa [FirebaseServizioAccesso], i test
/// possono usare una classe finta sostituendo `servizioAccessoProvider` con
/// `ProviderScope(overrides: [...])`.
///
/// Regole comuni a tutti i metodi:
/// - in caso di errore lanciano SOLO `EccezioneAccesso` (mai eccezioni Firebase);
/// - ogni chiamata ha un timeout di 15 secondi (poi `ErroreAccesso.nessunaRete`);
/// - le email vengono pulite (spazi e maiuscole) dal servizio, non dalle schermate.
abstract interface class ServizioAccesso {
  /// Flusso dell'utente autenticato: emette `null` quando nessuno è dentro.
  /// Emette di nuovo dopo accesso, uscita e [ricaricaUtente].
  Stream<UtenteAuth?> cambiamentiUtente();

  /// L'utente autenticato in questo momento, oppure `null`.
  UtenteAuth? get utenteCorrente;

  /// Crea un account con email e password (l'utente resta autenticato).
  Future<UtenteAuth> registra({required String email, required String password});

  /// Invia (o reinvia) l'email di verifica all'utente corrente.
  Future<void> inviaVerificaEmail();

  /// Ricarica i dati dell'utente da Firebase (serve dopo che ha aperto il link
  /// di verifica). Restituisce l'utente aggiornato, oppure `null` se l'account
  /// nel frattempo è stato eliminato o disattivato (in quel caso fa anche l'uscita).
  Future<UtenteAuth?> ricaricaUtente();

  /// Accede con email e password.
  Future<UtenteAuth> accedi({required String email, required String password});

  /// Esce dall'account.
  Future<void> esci();

  /// Invia l'email per scegliere una nuova password. Non segnala errore se
  /// l'email non è registrata (per non rivelare quali email esistono).
  Future<void> inviaRecuperoPassword(String email);
}
