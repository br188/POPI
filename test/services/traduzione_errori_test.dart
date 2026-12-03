import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/services/traduzione_errori.dart';

void main() {
  group('traduciCodiceErrore (autenticazione.md §4)', () {
    const casi = {
      'invalid-email': ErroreAccesso.emailNonValida,
      'email-already-in-use': ErroreAccesso.emailGiaRegistrata,
      'EMAIL_EXISTS': ErroreAccesso.emailGiaRegistrata,
      'weak-password': ErroreAccesso.passwordDebole,
      'invalid-credential': ErroreAccesso.credenzialiErrate,
      'wrong-password': ErroreAccesso.credenzialiErrate,
      'user-not-found': ErroreAccesso.credenzialiErrate,
      'INVALID_LOGIN_CREDENTIALS': ErroreAccesso.credenzialiErrate,
      'user-disabled': ErroreAccesso.accountDisattivato,
      'too-many-requests': ErroreAccesso.troppiTentativi,
      'network-request-failed': ErroreAccesso.nessunaRete,
      'unavailable': ErroreAccesso.nessunaRete,
      'deadline-exceeded': ErroreAccesso.nessunaRete,
      'permission-denied': ErroreAccesso.sconosciuto,
      'internal-error': ErroreAccesso.sconosciuto,
      '': ErroreAccesso.sconosciuto,
    };
    casi.forEach((codice, atteso) {
      test('"$codice" -> ${atteso.name}', () {
        expect(traduciCodiceErrore(codice), atteso);
      });
    });

    test(
      'password sbagliata ed email inesistente danno lo stesso errore (CA12)',
      () {
        expect(
          traduciCodiceErrore('wrong-password'),
          traduciCodiceErrore('user-not-found'),
        );
      },
    );
  });

  group('traduciEccezione', () {
    test('FirebaseException usa il codice', () {
      expect(
        traduciEccezione(
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
        ErroreAccesso.nessunaRete,
      );
    });

    test('TimeoutException -> nessunaRete', () {
      expect(
        traduciEccezione(TimeoutException('x')),
        ErroreAccesso.nessunaRete,
      );
    });

    test('EccezioneAccesso resta com\'è', () {
      expect(
        traduciEccezione(const EccezioneAccesso(ErroreAccesso.troppiTentativi)),
        ErroreAccesso.troppiTentativi,
      );
    });

    test('qualsiasi altro errore -> sconosciuto', () {
      expect(traduciEccezione(StateError('bug')), ErroreAccesso.sconosciuto);
    });
  });

  group('eseguiProtetto', () {
    test('restituisce il risultato se va tutto bene', () async {
      expect(await eseguiProtetto('prova', () async => 42), 42);
    });

    test('rilancia gli errori Firebase come EccezioneAccesso', () async {
      await expectLater(
        eseguiProtetto(
          'prova',
          () => Future<void>.error(
            FirebaseException(plugin: 'firebase_auth', code: 'user-disabled'),
          ),
        ),
        throwsA(
          isA<EccezioneAccesso>().having(
            (e) => e.errore,
            'errore',
            ErroreAccesso.accountDisattivato,
          ),
        ),
      );
    });

    test('oltre il timeout fallisce con nessunaRete', () async {
      await expectLater(
        eseguiProtetto(
          'prova',
          () => Completer<void>().future, // non finisce mai
          timeout: const Duration(milliseconds: 20),
        ),
        throwsA(
          isA<EccezioneAccesso>().having(
            (e) => e.errore,
            'errore',
            ErroreAccesso.nessunaRete,
          ),
        ),
      );
    });

    test('il timeout predefinito è di 15 secondi', () {
      expect(timeoutOperazioni, const Duration(seconds: 15));
    });
  });
}
