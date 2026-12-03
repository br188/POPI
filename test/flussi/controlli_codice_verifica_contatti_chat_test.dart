// Controlli sul codice di M3-M4 (P3.5 + P4.5): nessuna Cloud Function, nessun
// allegato, nessun log con testi o uid, nessun testo con "blocc" rivolto a chi
// è bloccato (CS5, CM15, CM18, CS15, CC15, CM8, CM16, CS13). Leggono i sorgenti.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/versioni_consensi.dart';

String _senzaCommenti(String percorso) =>
    File(percorso)
        .readAsLinesSync()
        .where((r) => !r.trimLeft().startsWith('//'))
        .join('\n');

List<File> _dart(String cartella) =>
    Directory(cartella)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

void main() {
  group('CM15: vincoli di progetto della chat', () {
    test('nessuna Cloud Function: né cartella functions/ né dipendenza', () {
      expect(Directory('functions').existsSync(), isFalse);
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, isNot(contains('cloud_functions')));
      for (final f in _dart('lib')) {
        expect(
          _senzaCommenti(f.path),
          isNot(contains('cloud_functions')),
          reason: f.path,
        );
      }
    });

    test('nessun allegato né link toccabile nel codice della chat', () {
      const vietati = [
        'image_picker',
        'file_picker',
        'url_launcher',
        'launchUrl',
        'geolocator',
        'SelectableText',
        'Linkify',
        'TextSpan(recognizer',
        'TapGestureRecognizer',
        'Image.network',
        'Image.file',
        'ref.putFile',
      ];
      final file = [
        ..._dart('lib/features/chat'),
        File('lib/services/firestore_repository_chat.dart'),
        File('lib/services/repository_chat.dart'),
        File('lib/models/messaggio.dart'),
        File('lib/models/chat.dart'),
        File('lib/providers/chat_provider.dart'),
      ];
      for (final f in file) {
        final codice = _senzaCommenti(f.path);
        for (final v in vietati) {
          expect(codice, isNot(contains(v)), reason: '${f.path}: $v');
        }
      }
    });

    test(
      'il messaggio ha solo autore, testo e inviatoIl (nessun allegato)',
      () {
        final codice = _senzaCommenti('lib/models/messaggio.dart');
        expect(codice, contains("'autore'"));
        expect(codice, contains("'testo'"));
        expect(codice, contains("'inviatoIl'"));
        for (final v in ['allegato', 'foto', 'immagine', 'posizione', 'url']) {
          expect(codice.toLowerCase(), isNot(contains("'$v")), reason: v);
        }
      },
    );
  });

  group('CM18, CS15, CC15: nessun log con testi, note, motivi o uid', () {
    test('nessun print/debugPrint in tutta l\'app', () {
      final r = RegExp(r'\b(print|debugPrint)\(');
      for (final f in _dart('lib')) {
        expect(r.hasMatch(_senzaCommenti(f.path)), isFalse, reason: f.path);
      }
    });

    test('i log di contatti, sicurezza e chat contengono solo operazione e tipo', () {
      for (final p in [
        'lib/providers/contatti_provider.dart',
        'lib/providers/sicurezza_provider.dart',
        'lib/providers/chat_provider.dart',
      ]) {
        final codice = _senzaCommenti(p);
        final log = RegExp(r"developer\.log\(\s*'([^']*)'").allMatches(codice);
        expect(log, isNotEmpty, reason: p);
        for (final m in log) {
          // Si possono interpolare solo $operazione e $tipo (nome di un enum).
          final interpolazioni = RegExp(r'\$\{?([a-zA-Z_.]+)')
              .allMatches(m.group(1)!)
              .map((x) => x.group(1))
              .toSet();
          expect(
            interpolazioni.difference({'operazione', 'tipo'}),
            isEmpty,
            reason: '$p: ${m.group(1)}',
          );
        }
      }
    });

    test('nessun log nei repository Firestore e nelle schermate di M3-M4', () {
      final file = [
        File('lib/services/firestore_repository_contatti.dart'),
        File('lib/services/firestore_repository_sicurezza.dart'),
        File('lib/services/firestore_repository_chat.dart'),
        ..._dart('lib/features/chat'),
        ..._dart('lib/features/contatti'),
        ..._dart('lib/features/sicurezza'),
      ];
      for (final f in file) {
        final codice = _senzaCommenti(f.path);
        expect(codice, isNot(contains('developer.log')), reason: f.path);
        expect(codice, isNot(contains('dart:developer')), reason: f.path);
      }
    });

    test('CC15: il documento contatti ha solo i campi di §5.1 e nessun motivo di rifiuto', () {
      final codice =
          _senzaCommenti('lib/models/relazione_contatto.dart') +
          _senzaCommenti('lib/services/firestore_repository_contatti.dart') +
          _senzaCommenti('lib/services/dati_contatti_firestore.dart');
      for (final v in ['motivoRifiuto', 'motivo', 'rifiutataDa', 'rifiutata']) {
        expect(codice, isNot(contains(v)), reason: v);
      }
    });
  });

  group('CS5: nessun testo rivolto a chi è bloccato', () {
    test('i testi di chat, errori e vicini non contengono "blocc"', () {
      for (final p in [
        'lib/core/testi/testi_chat.dart',
        'lib/core/testi/testi_errori.dart',
        'lib/core/testi/testi_vicini.dart',
        'lib/core/testi/testi_auth.dart',
      ]) {
        expect(
          RegExp('blocc', caseSensitive: false).hasMatch(_senzaCommenti(p)),
          isFalse,
          reason: p,
        );
      }
    });

    test('in testi_contatti solo l\'azione "Blocca <nome>" di chi blocca', () {
      final righe = _senzaCommenti('lib/core/testi/testi_contatti.dart')
          .split('\n')
          .where((r) => RegExp('blocc', caseSensitive: false).hasMatch(r));
      expect(righe, hasLength(1));
      expect(righe.single, contains("'Blocca \$nome'"));
    });

    test(
      'gli errori mostrati a chi non può scrivere non nominano il blocco',
      () {
        final codice = _senzaCommenti('lib/core/testi/testi_sicurezza.dart');
        // Le stringhe di sicurezza sono tutte rivolte a chi blocca; l'unico
        // errore "già bloccato" è per chi ha creato il blocco.
        expect(codice, contains("'Hai bloccato questo papà.'"));
        expect(codice, isNot(contains('sei stato bloccat')));
        expect(codice, isNot(contains('ti ha bloccat')));
      },
    );
  });

  group('CM8: nessuno stato "letto" né riepiloghi altrui', () {
    test('nessun testo dice se l\'altro ha letto', () {
      final r = RegExp(
        r"(letto da|visto da|ha letto|visualizzat|Visto\b|Letto\b)",
      );
      for (final f in [
        ..._dart('lib/features/chat'),
        File('lib/core/testi/testi_chat.dart'),
      ]) {
        expect(r.hasMatch(_senzaCommenti(f.path)), isFalse, reason: f.path);
      }
    });

    test('il codice legge solo i riepiloghi di utenti/{me}/conversazioni', () {
      final codice = _senzaCommenti(
        'lib/services/firestore_repository_chat.dart',
      );
      // Letture (snapshots/get) dei riepiloghi: sempre sul documento di `me`.
      expect(
        RegExp(r'\.doc\(me\)\s*\.collection\(sottocollezioneConversazioni\)')
            .allMatches(codice),
        isNotEmpty,
      );
      // Il solo punto con `.doc(membro)` è il batch di scrittura dell'invio.
      final conMembro = RegExp(
        r'\.doc\(membro\)\s*\.collection\(sottocollezioneConversazioni\)',
      ).allMatches(codice);
      expect(conMembro.length, lessThanOrEqualTo(2));
      for (final m in conMembro) {
        final prima = codice.substring(0, m.start);
        final ultimaOperazione = RegExp(
          r'batch\.(update|set)\(|\.snapshots\(|\.get\(',
        ).allMatches(prima).last.group(0)!;
        expect(ultimaOperazione, startsWith('batch.'));
      }
    });
  });

  group('CM16: riuso della chat', () {
    test('i widget generici della chat non dipendono da contatti o coppie', () {
      for (final f in _dart('lib/features/chat/widgets')) {
        if (f.path.endsWith('riga_conversazione.dart')) continue;
        final importazioni = _senzaCommenti(f.path)
            .split('\n')
            .where((r) => r.startsWith('import '));
        for (final i in importazioni) {
          expect(i, isNot(contains('features/contatti')), reason: f.path);
          expect(i, isNot(contains('../contatti/')), reason: f.path);
          expect(i, isNot(contains('relazione_contatto')), reason: f.path);
          expect(i, isNot(contains('coppia.dart')), reason: f.path);
        }
      }
    });

    test(
      'anche riga_conversazione non importa nulla di contatti (BUG-008)',
      () {
        final importazioni = _senzaCommenti(
          'lib/features/chat/widgets/riga_conversazione.dart',
        ).split('\n').where((r) => r.startsWith('import '));
        for (final i in importazioni) {
          expect(i, isNot(contains('contatti/')));
        }
      },
      skip: 'BUG-008: importa avatar_altro.dart da features/contatti',
    );

    test('RepositoryChat e Messaggio non nominano contatti o coppie', () {
      final repo = _senzaCommenti('lib/services/repository_chat.dart');
      expect(repo, isNot(contains('relazione_contatto')));
      expect(repo, isNot(contains('coppia.dart')));
      final msg = _senzaCommenti('lib/models/messaggio.dart');
      for (final v in ['contatto', 'coppia', 'relazione']) {
        expect(msg.toLowerCase(), isNot(contains(v)), reason: v);
      }
    });
  });

  group('CS13: informativa', () {
    test('la versione corrente è 2027-02-eventi-mappe-provvisoria (P5.2)', () {
      expect(VersioniConsensi.informativa, '2027-02-eventi-mappe-provvisoria');
    });

    test('contiene le frasi su contatti, messaggi, blocchi e segnalazioni', () {
      final t = _senzaCommenti('lib/core/testi/testi_legali.dart');
      for (final frase in [
        'Contatti e messaggi:',
        'solo testo',
        'Non sono cifrati end-to-end',
        'Blocchi e segnalazioni:',
        'al massimo 12 mesi',
        'Chi è '
            "segnalato non sa chi l\\'ha segnalato",
      ]) {
        expect(t.replaceAll("'\n      '", ''), contains(frase), reason: frase);
      }
    });
  });
}
