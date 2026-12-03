// Test dei provider di "Papà vicini" con il repository finto
// (papa-vicini.md §4, §6, §9; CV3, CV5–CV7, CV15, CV16, CV18, CV20, CV22).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/vicinanza.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';
import 'package:popi/providers/vicini_provider.dart';

import 'finti_accesso.dart' show documentoCorrente;
import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

const _io = 'IO';

void main() {
  late RepositoryViciniFinto repo;
  late StreamController<Profilo?> mioProfilo;
  late DocumentoUtente documento;
  late ProviderContainer c;
  late FintiM3M4 finti;

  ProviderContainer crea({Set<String>? esclusi}) {
    final container = ProviderContainer.test(
      overrides: [
        statoAccessoProvider.overrideWithValue(
          const StatoAccesso(fase: FaseAccesso.attivo, uid: _io),
        ),
        profiloUtenteProvider.overrideWith((ref) => mioProfilo.stream),
        documentoUtenteProvider.overrideWith((ref) => Stream.value(documento)),
        repositoryViciniProvider.overrideWithValue(repo),
        if (esclusi != null) uidEsclusiProvider.overrideWithValue(esclusi),
        // M3: blocchi e contatti dal finto (vuoti salvo diverso).
        ...finti.override,
      ],
    );
    container.listen(elencoViciniProvider, (_, _) {});
    return container;
  }

  /// Aspetta che l'elenco non stia più caricando.
  Future<StatoElencoVicini> fine() async {
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(Duration.zero);
      final s = c.read(elencoViciniProvider);
      if (!s.caricamentoIniziale && !s.caricandoAltri) return s;
    }
    fail('l\'elenco non ha finito di caricare');
  }

  List<String> uid(StatoElencoVicini s) => [for (final p in s.papa) p.uid];

  setUp(() {
    finti = FintiM3M4();
    repo = RepositoryViciniFinto()..aggiungiDatiDiProva();
    repo.profili.removeWhere((k, _) => k.startsWith('F'));
    // Il proprio profilo è nella stessa cella dei dati di prova (CV18).
    repo.profili[_io] = profiloVicino(
      nome: 'Io',
      interessi: ['calcio', 'lettura'],
    );
    mioProfilo = StreamController<Profilo?>();
    mioProfilo.add(repo.profili[_io]);
    documento = documentoCorrente();
  });

  tearDown(() => mioProfilo.close());

  group('CV3, CV18: raggio, fasce ed esclusioni', () {
    for (final (raggio, attesi) in [
      (5, ['P0', 'P1', 'P2']),
      (10, ['P0', 'P1', 'P2', 'P3', 'P4']),
      (25, ['P0', 'P1', 'P2', 'P3', 'P4', 'P5', 'P6']),
    ]) {
      test('$raggio km → $attesi (mai P7, PN, PS né sé stesso)', () async {
        documento = DocumentoUtente.fromMap({
          ...documentoCorrente().toMap(),
          'raggioKm': raggio,
        });
        c = crea();
        final s = await fine();
        expect(s.raggioKm, raggio);
        expect(uid(s), attesi);
        expect(s.finito, isTrue);
        expect(s.vuoto, isFalse);
      });
    }

    test(
      'CV4: sezioni in ordine, senza sezioni vuote, fasce di §12.1',
      () async {
        documento = DocumentoUtente.fromMap({
          ...documentoCorrente().toMap(),
          'raggioKm': 25,
        });
        c = crea();
        final s = await fine();
        expect(s.sezioni.keys, FasciaDistanza.values);
        final fasce = {for (final p in s.papa) p.uid: p.fascia};
        expect(fasce['P0'], FasciaDistanza.entro5);
        expect(fasce['P1'], FasciaDistanza.entro5);
        expect(fasce['P3'], FasciaDistanza.da5a10);
        expect(fasce['P5'], FasciaDistanza.da10a25);
        expect(s.papa.every((p) => p.profilo.geohash == null), isTrue);
      },
    );

    test(
      'BUG-014: prima della query dichiara l\'area di ricerca, una volta sola',
      () async {
        c = crea();
        await fine();
        expect(repo.areeDichiarate, hasLength(1));
        final (chi, cella) = repo.areeDichiarate.single;
        expect(chi, _io);
        expect(cella, hasLength(5));
        c.read(elencoViciniProvider.notifier).ricomincia();
        await fine();
        expect(repo.areeDichiarate, hasLength(1)); // area invariata
      },
    );

    test('CV20: un uid in uidEsclusi non compare', () async {
      c = crea(esclusi: {_io, 'P1'});
      expect(uid(await fine()), ['P0', 'P2', 'P3', 'P4']);
    });

    test('profilo proprio nascosto: banner, ma l\'elenco funziona', () async {
      mioProfilo = StreamController<Profilo?>()
        ..add(profiloVicino(nome: 'Io', visibile: false));
      c = crea();
      final s = await fine();
      expect(s.profiloNascosto, isTrue);
      expect(uid(s), contains('P0'));
    });
  });

  group('CV5: forma delle query', () {
    test(
      'a 25 km: ≤ 24 celle, una fascia per query, limit 20, fasce in ordine',
      () async {
        documento = DocumentoUtente.fromMap({
          ...documentoCorrente().toMap(),
          'raggioKm': 25,
        });
        c = crea();
        await fine();
        expect(repo.query, hasLength(7));
        final fasceQuery = <FasciaDistanza>[];
        for (final q in repo.query) {
          expect(q.celle.length, lessThanOrEqualTo(24));
          expect(q.limite, 20);
          final fasce = {
            for (final cella in q.celle) fasciaTraCelle('u0nd9', cella),
          };
          expect(fasce, hasLength(1));
          fasceQuery.add(fasce.single!);
        }
        expect(fasceQuery, [...fasceQuery]..sort((a, b) => a.index - b.index));
      },
    );
  });

  group('CV6: paginazione', () {
    test('45 profili nella stessa cella: tutti una volta sola', () async {
      repo.profili.removeWhere((k, _) => k != _io);
      for (var i = 0; i < 45; i++) {
        final u = 'A${i.toString().padLeft(2, '0')}';
        repo.profili[u] = profiloVicino(nome: u);
      }
      documento = DocumentoUtente.fromMap({
        ...documentoCorrente().toMap(),
        'raggioKm': 5,
      });
      c = crea();
      var s = await fine();
      expect(s.papa, hasLength(20));
      expect(s.finito, isFalse);
      expect(s.serveCaricaAltri, isFalse);
      while (!s.finito) {
        await c.read(elencoViciniProvider.notifier).caricaAltri();
        s = c.read(elencoViciniProvider);
      }
      expect(uid(s), hasLength(45));
      expect(uid(s).toSet(), hasLength(45));
      expect(repo.query.map((q) => q.dopoUid), [null, 'A19', 'A39']);
    });
  });

  group('CV7: raggio salvato', () {
    test('senza campo vale 10; il cambio scrive e rilancia da capo', () async {
      c = crea();
      var s = await fine();
      expect(s.raggioKm, 10);
      final primeQuery = repo.query.length;
      await c.read(raggioViciniProvider.notifier).imposta(25);
      s = await fine();
      expect(repo.raggiSalvati, [(_io, 25)]);
      expect(s.raggioKm, 25);
      expect(repo.query.length, primeQuery + 7);
      expect(uid(s), contains('P6'));
    });

    test(
      'stesso valore: nessuna scrittura; valore non ammesso: errore',
      () async {
        c = crea();
        await fine();
        await c.read(raggioViciniProvider.notifier).imposta(10);
        expect(repo.raggiSalvati, isEmpty);
        expect(
          () => c.read(raggioViciniProvider.notifier).imposta(7),
          throwsArgumentError,
        );
      },
    );

    test(
      'salvataggio fallito: la ricerca usa comunque il nuovo raggio',
      () async {
        repo.erroreSalvaRaggio = ErroreProfilo.nessunaRete;
        c = crea();
        await fine();
        await c.read(raggioViciniProvider.notifier).imposta(5);
        final s = await fine();
        expect(s.raggioKm, 5);
        expect(s.errore, isNull);
        expect(uid(s), ['P0', 'P1', 'P2']);
      },
    );
  });

  group('Filtri (CV15, CV16)', () {
    test('CV15: cambiare i filtri non rilancia le query già fatte', () async {
      c = crea();
      await fine();
      final n = repo.query.length;
      c.read(filtriViciniProvider.notifier).invertiInteresse('lettura');
      await Future<void>.delayed(Duration.zero);
      var s = c.read(elencoViciniProvider);
      expect(s.papa, isEmpty);
      expect(s.vuotoConFiltri, isTrue);
      c.read(filtriViciniProvider.notifier).azzera();
      s = c.read(elencoViciniProvider);
      expect(uid(s), ['P0', 'P1', 'P2', 'P3', 'P4']);
      expect(repo.query.length, n);
    });

    test(
      '"I miei interessi" seleziona gli interessi del proprio profilo',
      () async {
        c = crea();
        await fine();
        c.read(filtriViciniProvider.notifier).selezionaMieiInteressi();
        expect(c.read(filtriViciniProvider).interessi, {'calcio', 'lettura'});
      },
    );

    test('CV16: con filtri restrittivi ci si ferma a 100 letture', () async {
      repo.profili.removeWhere((k, _) => k != _io);
      for (var i = 0; i < 150; i++) {
        final u = 'B${i.toString().padLeft(3, '0')}';
        repo.profili[u] = profiloVicino(nome: u, interessi: ['calcio']);
      }
      c = crea();
      c.read(filtriViciniProvider.notifier).invertiInteresse('lettura');
      final s = await fine();
      expect(s.letti, 100);
      expect(repo.query, hasLength(5));
      expect(s.serveCaricaAltri, isTrue);
      expect(s.papa, isEmpty);
      expect(s.vuoto, isFalse); // non è finito: "Carica altri"
      await c.read(elencoViciniProvider.notifier).caricaAltri();
      expect(c.read(elencoViciniProvider).letti, 151); // 150 + il proprio
    });
  });

  group('Errori e casi limite (§9)', () {
    test('nessuna rete al primo caricamento, poi Riprova', () async {
      repo.prossimoErrore = ErroreProfilo.nessunaRete;
      c = crea();
      var s = await fine();
      expect(s.erroreSchermoIntero, isTrue);
      expect(s.errore, ErroreProfilo.nessunaRete);
      await c.read(elencoViciniProvider.notifier).riprova();
      s = await fine();
      expect(s.errore, isNull);
      expect(uid(s), ['P0', 'P1', 'P2', 'P3', 'P4']);
    });

    test(
      'errore su una pagina successiva: in coda, le schede restano',
      () async {
        repo.profili.removeWhere((k, _) => k != _io);
        for (var i = 0; i < 30; i++) {
          repo.profili['C${i.toString().padLeft(2, '0')}'] = profiloVicino(
            nome: 'C$i',
          );
        }
        documento = DocumentoUtente.fromMap({
          ...documentoCorrente().toMap(),
          'raggioKm': 5,
        });
        c = crea();
        await fine();
        repo.prossimoErrore = ErroreProfilo.sconosciuto;
        await c.read(elencoViciniProvider.notifier).caricaAltri();
        var s = c.read(elencoViciniProvider);
        expect(s.erroreInCoda, isTrue);
        expect(s.papa, hasLength(20));
        await c.read(elencoViciniProvider.notifier).riprova();
        s = c.read(elencoViciniProvider);
        expect(s.errore, isNull);
        expect(s.papa, hasLength(30));
      },
    );

    test(
      'offline senza nulla in cache → nessunaRete; con dati → banner',
      () async {
        repo.daCache = true;
        repo.profili.removeWhere((k, _) => k != _io);
        c = crea();
        var s = await fine();
        expect(s.errore, ErroreProfilo.nessunaRete);
        expect(s.erroreSchermoIntero, isTrue);
        c.dispose();

        mioProfilo = StreamController<Profilo?>()..add(repo.profili[_io]);
        repo.profili['P0'] = profiloVicino(nome: 'P0');
        c = crea();
        s = await fine();
        expect(s.errore, isNull);
        expect(s.daCache, isTrue);
        expect(uid(s), ['P0']);
      },
    );

    test('le risposte di una ricerca superata si scartano', () async {
      repo.attesa = Completer<void>();
      c = crea();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      // Cambio di raggio mentre la prima query (10 km) è in attesa.
      unawaited(c.read(raggioViciniProvider.notifier).imposta(5));
      await Future<void>.delayed(Duration.zero);
      repo.attesa!.complete();
      repo.attesa = null;
      final s = await fine();
      expect(s.raggioKm, 5);
      expect(uid(s), ['P0', 'P1', 'P2']);
    });

    test(
      'il cambio di zona fa ripartire la ricerca dalla nuova cella',
      () async {
        c = crea();
        await fine();
        mioProfilo.add(profiloVicino(nome: 'Io', geohash: 'u0nf8'));
        await Future<void>.delayed(Duration.zero);
        final s = await fine();
        expect(repo.query.any((q) => q.celle.contains('u0nf8')), isTrue);
        expect(uid(s), contains('P6'));
        expect(uid(s), contains('P7'));
      },
    );

    test('ricomincia rilegge da capo', () async {
      c = crea();
      await fine();
      final n = repo.query.length;
      c.read(elencoViciniProvider.notifier).ricomincia();
      await fine();
      expect(repo.query.length, n * 2);
    });
  });

  group('Scheda di un papà (§3.2, CV22, CV23)', () {
    test('profilo visibile: fascia, nessun geohash', () async {
      c = crea();
      await fine();
      final p = await c.read(schedaPapaProvider('P3').future);
      expect(p!.fascia, FasciaDistanza.da5a10);
      expect(p.profilo.geohash, isNull);
      expect(repo.letture, ['P3']);
    });

    test('profilo diventato nascosto: null e tolto dall\'elenco', () async {
      c = crea();
      await fine();
      repo.profili['P1'] = profiloVicino(
        nome: 'P1',
        geohash: 'u0ndd',
        visibile: false,
      );
      expect(await c.read(schedaPapaProvider('P1').future), isNull);
      expect(uid(c.read(elencoViciniProvider)), isNot(contains('P1')));
    });

    test(
      'uid inesistente o escluso: null; errore di rete: AsyncError',
      () async {
        c = crea();
        await fine();
        expect(await c.read(schedaPapaProvider('nessuno').future), isNull);
        expect(await c.read(schedaPapaProvider(_io).future), isNull);
        repo.prossimoErrore = ErroreProfilo.nessunaRete;
        c.listen(schedaPapaProvider('P0'), (_, _) {});
        await expectLater(
          c.read(schedaPapaProvider('P0').future),
          throwsA(isA<EccezioneProfilo>()),
        );
      },
    );
  });
}
