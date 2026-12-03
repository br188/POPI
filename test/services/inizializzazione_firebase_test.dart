// SEC-007 (docs/SICUREZZA.md): in una build di release l'app non si collega
// mai alla Firebase Emulator Suite, anche se USA_EMULATORI è true.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/services/inizializzazione_firebase.dart';

void main() {
  group('emulatoriDaUsare (SEC-007)', () {
    test('sviluppo + richiesti -> emulatori', () {
      expect(emulatoriDaUsare(richiesti: true, release: false), isTrue);
    });
    test('sviluppo + non richiesti -> progetto reale', () {
      expect(emulatoriDaUsare(richiesti: false, release: false), isFalse);
    });
    test('release + richiesti -> MAI emulatori', () {
      expect(emulatoriDaUsare(richiesti: true, release: true), isFalse);
    });
    test('release + non richiesti -> progetto reale', () {
      expect(emulatoriDaUsare(richiesti: false, release: true), isFalse);
    });
  });

  test(
    'inizializzaFirebase decide con kReleaseMode (controllo del codice)',
    () {
      final codice = File('lib/services/inizializzazione_firebase.dart')
          .readAsStringSync();
      expect(
        codice,
        contains(
          'emulatoriDaUsare(richiesti: usaEmulatori, release: kReleaseMode)',
        ),
      );
    },
  );
}
