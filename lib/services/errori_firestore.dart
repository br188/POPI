// Classificazione comune degli errori tecnici di Firestore per i servizi di
// M3–M4 (contatti, sicurezza, chat). Ogni repository traduce poi la
// categoria nel proprio codice (`ErroreContatti`, `ErroreSicurezza`,
// `ErroreChat`): nessun codice di Firebase esce da `lib/services/`.

import 'dart:async';
import 'dart:developer' as developer;

import 'package:firebase_core/firebase_core.dart';

/// Categoria di un errore tecnico.
enum CategoriaErrore {
  /// Nessuna rete, server non raggiungibile o tempo scaduto.
  rete,

  /// Le regole di sicurezza hanno negato l'operazione.
  permesso,

  /// Qualsiasi altro errore.
  altro,
}

/// Classifica [errore] (eccezione di Firebase, timeout o altro).
CategoriaErrore classificaErrore(Object errore) {
  if (errore is TimeoutException) return CategoriaErrore.rete;
  if (errore is FirebaseException) {
    return switch (errore.code) {
      'unavailable' ||
      'network-request-failed' ||
      'deadline-exceeded' ||
      'retry-limit-exceeded' => CategoriaErrore.rete,
      'permission-denied' => CategoriaErrore.permesso,
      _ => CategoriaErrore.altro,
    };
  }
  return CategoriaErrore.altro;
}

/// Scrive nel log SOLO il nome dell'operazione, il tipo tecnico dell'errore
/// e il codice tradotto: mai uid, saluti, testi dei messaggi, motivi o note
/// (contatti §9, sicurezza §8.4, chat §9).
void registraErroreServizio(
  String canale,
  String operazione,
  Object errore,
  String tradotto,
) {
  final dettaglio = switch (errore) {
    FirebaseException(:final plugin, :final code) => '$plugin/$code',
    TimeoutException() => 'timeout',
    _ => errore.runtimeType.toString(),
  };
  developer.log('$operazione fallita: $dettaglio -> $tradotto', name: canale);
}
