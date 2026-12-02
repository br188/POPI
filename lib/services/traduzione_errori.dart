// Traduzione degli errori tecnici (Firebase, timeout) in [ErroreAccesso].
//
// È l'unico posto dell'app che conosce i codici di errore di Firebase.
// Le schermate ricevono solo [ErroreAccesso] e mostrano il testo di
// autenticazione.md §4 scelto dal designer.

import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';

import '../models/errore_accesso.dart';

/// Tempo massimo di attesa di ogni operazione verso Firebase (spec §4).
const Duration timeoutOperazioni = Duration(seconds: 15);

/// Traduce un codice di errore di Firebase Auth o Firestore in [ErroreAccesso].
///
/// I codici arrivano in forma "kebab-case" (es. `email-already-in-use`).
/// Alcune piattaforme li mandano in maiuscolo con trattini bassi
/// (es. `EMAIL_EXISTS` dall'API REST): li normalizziamo prima del confronto.
ErroreAccesso traduciCodiceErrore(String codice) {
  final normalizzato = codice.trim().toLowerCase().replaceAll('_', '-');
  switch (normalizzato) {
    case 'invalid-email':
      return ErroreAccesso.emailNonValida;
    case 'email-already-in-use':
    case 'email-exists':
      return ErroreAccesso.emailGiaRegistrata;
    case 'weak-password':
      return ErroreAccesso.passwordDebole;
    // Stesso valore per tutti i casi di credenziali sbagliate: non si deve
    // capire se l'email è registrata oppure no (spec §6).
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'wrong-password':
    case 'user-not-found':
    case 'invalid-password':
    case 'email-not-found':
      return ErroreAccesso.credenzialiErrate;
    case 'user-disabled':
      return ErroreAccesso.accountDisattivato;
    case 'too-many-requests':
    case 'too-many-attempts-try-later':
    case 'resource-exhausted':
      return ErroreAccesso.troppiTentativi;
    case 'network-request-failed':
    case 'unavailable':
    case 'deadline-exceeded':
      return ErroreAccesso.nessunaRete;
    default:
      return ErroreAccesso.sconosciuto;
  }
}

/// Traduce qualsiasi oggetto lanciato in [ErroreAccesso].
ErroreAccesso traduciEccezione(Object errore) {
  if (errore is EccezioneAccesso) return errore.errore;
  if (errore is TimeoutException) return ErroreAccesso.nessunaRete;
  if (errore is FirebaseException) return traduciCodiceErrore(errore.code);
  return ErroreAccesso.sconosciuto;
}

/// Esegue [operazione] verso Firebase con le protezioni comuni:
/// - timeout di [timeout] (15 secondi): oltre, l'errore è "nessuna rete";
/// - ogni errore viene registrato nel log con il nome dell'operazione
///   (mai password o altri dati sensibili) e rilanciato come [EccezioneAccesso].
///
/// Così nessuna eccezione resta silenziosa e nessun codice Firebase esce
/// da `lib/services/`.
Future<T> eseguiProtetto<T>(
  String nomeOperazione,
  Future<T> Function() operazione, {
  Duration timeout = timeoutOperazioni,
}) async {
  try {
    return await operazione().timeout(timeout);
  } catch (errore, traccia) {
    final tradotto = traduciEccezione(errore);
    registraErrore(nomeOperazione, errore, traccia, tradotto);
    throw EccezioneAccesso(tradotto);
  }
}

/// Scrive nel log di sviluppo il dettaglio tecnico di un errore.
///
/// Per gli errori di Firebase registriamo solo il codice e il plugin: il
/// messaggio di Firebase a volte contiene l'email, che non vogliamo nei log.
void registraErrore(
  String nomeOperazione,
  Object errore,
  StackTrace? traccia,
  ErroreAccesso tradotto,
) {
  final dettaglio = switch (errore) {
    FirebaseException(:final plugin, :final code) => '$plugin/$code',
    TimeoutException() => 'timeout',
    EccezioneAccesso(:final errore) => errore.name,
    _ => errore.runtimeType.toString(),
  };
  developer.log(
    '$nomeOperazione fallita: $dettaglio -> ${tradotto.name}',
    name: 'popi.accesso',
    error: errore is FirebaseException ? null : errore,
    stackTrace: tradotto == ErroreAccesso.sconosciuto ? traccia : null,
  );
}
