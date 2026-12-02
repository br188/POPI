// Controlli sul codice di M3-M4 collegati ai test dei repository (P3.3 + P4.3):
// le azioni su contatti e blocchi non vanno in coda offline (transazione con
// attesa massima di 10 secondi), i messaggi sì (batch senza timeout), e non
// esistono Cloud Function (piano Spark). Leggono i sorgenti.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/costanti_contatti.dart';

String _senzaCommenti(String percorso) =>
    File(percorso)
        .readAsLinesSync()
        .where((r) => !r.trimLeft().startsWith('//'))
        .join('\n');

void main() {
  test(
    'l\'attesa massima delle azioni su contatti e blocchi è di 10 secondi',
    () {
      expect(CostantiContatti.attesaMassimaAzioni, const Duration(seconds: 10));
    },
  );

  for (final percorso in [
    'lib/services/firestore_repository_contatti.dart',
    'lib/services/firestore_repository_sicurezza.dart',
  ]) {
    test(
      '$percorso: transazione con timeout e nessun batch (niente coda offline)',
      () {
        final codice = _senzaCommenti(percorso);
        expect(codice, contains('runTransaction'));
        expect(codice, contains('.timeout(_timeout)'));
        expect(RegExp(r'\.batch\(\)').hasMatch(codice), isFalse);
      },
    );
  }

  test(
    'l\'invio dei messaggi usa un batch senza timeout (coda di Firestore)',
    () {
      final codice = _senzaCommenti(
        'lib/services/firestore_repository_chat.dart',
      );
      expect(codice, contains('_db.batch()'));
      expect(codice, contains('batch.commit()'));
      // Il commit del batch di invio non ha un timeout agganciato.
      expect(
        RegExp(r'batch\.commit\(\)\s*\.timeout').hasMatch(codice),
        isFalse,
      );
    },
  );

  test('nessuna Cloud Function: né cartella functions/ né dipendenza', () {
    expect(Directory('functions').existsSync(), isFalse);
    expect(
      File('pubspec.yaml').readAsStringSync(),
      isNot(contains('cloud_functions')),
    );
  });
}
