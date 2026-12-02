// Classificazione degli errori di Firestore usata dai repository di contatti,
// sicurezza e chat (P3.3 + P4.3): rete, permesso negato, altro. Da qui i
// repository ricavano i codici d'errore mostrati all'utente (nessuna rete,
// non disponibile, sconosciuto).

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/services/errori_firestore.dart';

FirebaseException _errore(String codice) =>
    FirebaseException(plugin: 'cloud_firestore', code: codice);

void main() {
  group('classificaErrore', () {
    for (final codice in [
      'unavailable',
      'network-request-failed',
      'deadline-exceeded',
      'retry-limit-exceeded',
    ]) {
      test('il codice $codice è un errore di rete', () {
        expect(classificaErrore(_errore(codice)), CategoriaErrore.rete);
      });
    }

    test('permission-denied è un permesso negato dalle regole', () {
      expect(
        classificaErrore(_errore('permission-denied')),
        CategoriaErrore.permesso,
      );
    });

    for (final codice in ['not-found', 'aborted', 'failed-precondition']) {
      test('il codice $codice è un errore generico', () {
        expect(classificaErrore(_errore(codice)), CategoriaErrore.altro);
      });
    }

    test('il tempo scaduto (attesa massima di 10 secondi) vale come rete', () {
      expect(
        classificaErrore(TimeoutException('scaduto')),
        CategoriaErrore.rete,
      );
    });

    test('un errore qualsiasi non di Firebase è generico', () {
      expect(classificaErrore(StateError('x')), CategoriaErrore.altro);
      expect(classificaErrore(ArgumentError('x')), CategoriaErrore.altro);
    });
  });
}
