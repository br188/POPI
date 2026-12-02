// Test dei modelli di "Papà vicini": livello di affidabilità (CV25), filtri
// ed esclusioni (CV13, CV20), PapaVicino senza geohash, raggio nel documento
// privato (CV7 lato modello).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/vicinanza.dart';
import 'package:popi/models/affidabilita.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/filtri_vicini.dart';
import 'package:popi/models/papa_vicino.dart';

import '../providers/finti_vicini.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 20, 12);

  group('CV25: livelloAffidabilita', () {
    final creato14 = ora.subtract(const Duration(days: 14));
    final creato13 = ora.subtract(const Duration(days: 13, hours: 23));

    test('14 giorni e 2 su 3 (foto + presentazione) → Attivo', () {
      final p = profiloVicino(
        creatoIl: creato14,
        fotoAggiornataIl: creato14,
        presentazione: 'Ciao',
      );
      expect(livelloAffidabilita(p, ora), LivelloAffidabilita.attivo);
    });

    test('14 giorni e 2 su 3 (presentazione + figli per fasce) → Attivo', () {
      final p = profiloVicino(
        creatoIl: creato14,
        presentazione: 'Ciao',
        figliFasce: ['0-2'],
      );
      expect(livelloAffidabilita(p, ora), LivelloAffidabilita.attivo);
    });

    test('14 giorni e 2 su 3 (foto + numero di figli) → Attivo', () {
      final p = profiloVicino(
        creatoIl: creato14,
        fotoAggiornataIl: creato14,
        figliNumero: 0,
      );
      expect(livelloAffidabilita(p, ora), LivelloAffidabilita.attivo);
    });

    test('13 giorni con 3 su 3 → Nuovo', () {
      final p = profiloVicino(
        creatoIl: creato13,
        fotoAggiornataIl: creato13,
        presentazione: 'Ciao',
        figliNumero: 1,
      );
      expect(livelloAffidabilita(p, ora), LivelloAffidabilita.nuovo);
    });

    test('100 giorni con 1 su 3 → Nuovo', () {
      final p = profiloVicino(
        creatoIl: ora.subtract(const Duration(days: 100)),
        presentazione: 'Ciao',
      );
      expect(livelloAffidabilita(p, ora), LivelloAffidabilita.nuovo);
    });

    test('presentazione di soli spazi non conta; senza creatoIl → Nuovo', () {
      final spazi = profiloVicino(
        creatoIl: creato14,
        presentazione: '   ',
        figliNumero: 1,
      );
      expect(elementiCompletezza(spazi), 1);
      expect(livelloAffidabilita(spazi, ora), LivelloAffidabilita.nuovo);
    });

    test('giorniDiProfilo non è mai negativo (orologio indietro)', () {
      final p = profiloVicino(creatoIl: ora.add(const Duration(days: 3)));
      expect(giorniDiProfilo(p, ora), 0);
    });
  });

  group('CV13: tabella di verità dei filtri (§12.2)', () {
    final repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
    final f = [
      for (final uid in ['F1', 'F2', 'F3', 'F4'])
        PapaVicino(
          uid: uid,
          profilo: repo.profili[uid]!,
          fascia: FasciaDistanza.entro5,
        ),
    ];
    List<String> risultato(Set<String> fasce, Set<String> interessi) => [
      for (final p in filtraPapaVicini(
        f,
        filtri: FiltriVicini(fasceFigli: fasce, interessi: interessi),
        uidEsclusi: const {},
      ))
        p.uid,
    ];

    for (final (fasce, interessi, attesi)
        in <(Set<String>, Set<String>, List<String>)>[
          ({}, {}, ['F1', 'F2', 'F3', 'F4']),
          ({'0-2'}, {}, ['F1', 'F4']),
          ({'3-5', '6-10'}, {}, ['F2', 'F4']),
          ({'15-17'}, {}, []),
          ({}, {'calcio'}, ['F1', 'F3']),
          ({}, {'parchi', 'lettura'}, ['F2', 'F3', 'F4']),
          ({'0-2'}, {'calcio'}, ['F1']),
          ({'3-5'}, {'parchi'}, ['F2']),
          ({'0-2'}, {'parchi'}, []),
        ]) {
      test('fasce $fasce, interessi $interessi → $attesi', () {
        expect(risultato(fasce, interessi), attesi);
      });
    }

    test('CV20: un uid in uidEsclusi sparisce', () {
      final r = filtraPapaVicini(
        f,
        filtri: FiltriVicini.nessuno,
        uidEsclusi: {'F2', 'F4'},
      );
      expect([for (final p in r) p.uid], ['F1', 'F3']);
    });

    test('codici non ammessi ignorati; conteggio, inversione, uguaglianza', () {
      final filtri = FiltriVicini(fasceFigli: {'0-2', 'boh'}, interessi: {'x'});
      expect(filtri.numeroAttivi, 1);
      final due = filtri.conInteresseInvertito('calcio');
      expect(due.numeroAttivi, 2);
      expect(due.conInteresseInvertito('calcio'), filtri);
      expect(due.conFasciaInvertita('0-2').fasceFigli, isEmpty);
      expect(FiltriVicini.nessuno.attivi, isFalse);
      expect(filtri.toString(), isNot(contains('0-2')));
    });
  });

  group('PapaVicino', () {
    test('il profilo esposto non contiene il geohash', () {
      final p = PapaVicino(
        uid: 'x',
        profilo: profiloVicino(geohash: 'u0ndd'),
        fascia: FasciaDistanza.entro5,
      );
      expect(p.profilo.geohash, isEmpty);
      expect(p.toString(), isNot(contains('x')));
      expect(p.toString(), isNot(contains('u0ndd')));
    });

    test('interessi in comune nell\'ordine delle costanti', () {
      final p = PapaVicino(
        uid: 'x',
        profilo: profiloVicino(interessi: ['lettura', 'calcio', 'bici']),
        fascia: FasciaDistanza.entro5,
      );
      expect(p.interessiInComune(['lettura', 'calcio', 'nuoto']), [
        'calcio',
        'lettura',
      ]);
    });
  });

  group('DocumentoUtente.raggioKm', () {
    Map<String, dynamic> base() => {
      'maggiorenne': true,
      'informativaVersione': 'v',
      'terminiVersione': 't',
    };

    test('assente → 10; ammesso → letto; non ammesso → 10', () {
      expect(DocumentoUtente.fromMap(base()).raggioKmEffettivo, 10);
      expect(
        DocumentoUtente.fromMap(base()..['raggioKm'] = 25).raggioKmEffettivo,
        25,
      );
      for (final v in [2, 7, 50, '10', 10.5]) {
        expect(
          DocumentoUtente.fromMap(base()..['raggioKm'] = v).raggioKmEffettivo,
          10,
          reason: '$v',
        );
      }
    });

    test('toMap scrive raggioKm solo se presente', () {
      final senza = DocumentoUtente.fromMap(base());
      expect(senza.toMap().containsKey('raggioKm'), isFalse);
      expect(
        DocumentoUtente.fromMap(base()..['raggioKm'] = 5).toMap()['raggioKm'],
        5,
      );
    });
  });
}
