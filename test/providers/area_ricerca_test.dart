// SEC-015: contatore dei cambi di area di ricerca, dichiaratore condiviso e
// comportamento dell'elenco dei vicini quando il limite è raggiunto.
// Scritto dallo sviluppatore insieme al codice (branch fix/P5-sicurezza).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/area_ricerca.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/area_ricerca_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';
import 'package:popi/providers/vicini_provider.dart';
import 'package:popi/services/firestore_repository_vicini.dart';

import 'finti_accesso.dart' show documentoCorrente;
import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

/// Repository finto che può rifiutare il cambio di area come il vero
/// (EccezioneLimiteAreaRicerca) e rallentarlo per provare le richieste
/// contemporanee.
class _RepositoryConLimite extends RepositoryViciniFinto {
  bool limite = false;
  Completer<void>? rallenta;

  @override
  Future<void> impostaAreaRicerca(String uid, String cella) async {
    await rallenta?.future;
    if (limite) throw const EccezioneLimiteAreaRicerca();
    await super.impostaAreaRicerca(uid, cella);
  }
}

void main() {
  group('contatoreDopoCambioArea', () {
    final ora = DateTime.utc(2026, 12, 4, 15);
    final oggi = DateTime.utc(2026, 12, 4);

    test('senza contatore: primo cambio di oggi', () {
      expect(contatoreDopoCambioArea(giorno: null, nelGiorno: null, ora: ora), (
        giorno: oggi,
        numero: 1,
      ));
    });
    test('contatore di ieri: si riparte da 1', () {
      expect(
        contatoreDopoCambioArea(
          giorno: DateTime.utc(2026, 12, 3),
          nelGiorno: 10,
          ora: ora,
        ),
        (giorno: oggi, numero: 1),
      );
    });
    test('nono cambio di oggi → 10, decimo già fatto → null', () {
      expect(contatoreDopoCambioArea(giorno: oggi, nelGiorno: 9, ora: ora), (
        giorno: oggi,
        numero: 10,
      ));
      expect(
        contatoreDopoCambioArea(giorno: oggi, nelGiorno: 10, ora: ora),
        isNull,
      );
    });
    test('il giorno è quello UTC (le 00:30 in Italia sono ancora ieri)', () {
      // 3 dicembre 23:30 UTC = 4 dicembre 00:30 in Italia.
      final tarda = DateTime.utc(2026, 12, 3, 23, 30);
      expect(
        contatoreDopoCambioArea(
          giorno: DateTime.utc(2026, 12, 3),
          nelGiorno: 10,
          ora: tarda,
        ),
        isNull,
      );
    });
    test('il limite coincide con quello delle regole (10)', () {
      expect(CostantiAreaRicerca.cambiMassimiAlGiorno, 10);
      expect(const EccezioneLimiteAreaRicerca().cambiMassimi, 10);
    });
  });

  test('datiAreaRicerca: cella, contatore e aggiornatoIl', () {
    final giorno = DateTime.utc(2026, 12, 4);
    expect(
      datiAreaRicerca(
        cella: 'u0nd9',
        giorno: giorno,
        numero: 3,
        oraServer: 'ORA',
      ),
      {
        'areaRicerca': 'u0nd9',
        'areaGiorno': giorno,
        'areeNelGiorno': 3,
        'aggiornatoIl': 'ORA',
      },
    );
  });

  group('DichiaratoreAreaRicerca', () {
    test('la stessa area si scrive una volta sola', () async {
      final repo = _RepositoryConLimite();
      final d = DichiaratoreAreaRicerca(repo);
      await d.dichiara('IO', 'u0nd9');
      await d.dichiara('IO', 'u0nd9');
      expect(repo.areeDichiarate, [('IO', 'u0nd9')]);
      await d.dichiara('IO', 'sr2yk');
      expect(repo.areeDichiarate, [('IO', 'u0nd9'), ('IO', 'sr2yk')]);
    });

    test(
      'due richieste contemporanee (vicini + eventi): una scrittura',
      () async {
        final repo = _RepositoryConLimite()..rallenta = Completer<void>();
        final d = DichiaratoreAreaRicerca(repo);
        final a = d.dichiara('IO', 'u0nd9');
        final b = d.dichiara('IO', 'u0nd9');
        repo.rallenta!.complete();
        await Future.wait([a, b]);
        expect(repo.areeDichiarate, hasLength(1));
      },
    );

    test(
      'il limite arriva come EccezioneLimiteAreaRicerca e si ritenta',
      () async {
        final repo = _RepositoryConLimite()..limite = true;
        final d = DichiaratoreAreaRicerca(repo);
        await expectLater(
          d.dichiara('IO', 'u0nd9'),
          throwsA(isA<EccezioneLimiteAreaRicerca>()),
        );
        repo.limite = false;
        await d.dichiara('IO', 'u0nd9');
        expect(repo.areeDichiarate, [('IO', 'u0nd9')]);
      },
    );
  });

  group('elenco dei vicini con il limite raggiunto', () {
    test(
      'nessuna query, limiteAreaRicerca = true, errore di ripiego',
      () async {
        final repo = _RepositoryConLimite()
          ..aggiungiDatiDiProva()
          ..limite = true;
        repo.profili['IO'] = profiloVicino(nome: 'Io');
        final mioProfilo = StreamController<Profilo?>()
          ..add(repo.profili['IO']);
        addTearDown(mioProfilo.close);
        final DocumentoUtente documento = documentoCorrente();
        final finti = FintiM3M4();
        final c = ProviderContainer.test(
          overrides: [
            statoAccessoProvider.overrideWithValue(
              const StatoAccesso(fase: FaseAccesso.attivo, uid: 'IO'),
            ),
            profiloUtenteProvider.overrideWith((ref) => mioProfilo.stream),
            documentoUtenteProvider.overrideWith(
              (ref) => Stream.value(documento),
            ),
            repositoryViciniProvider.overrideWithValue(repo),
            ...finti.override,
          ],
        );
        c.listen(elencoViciniProvider, (_, _) {});
        StatoElencoVicini s = c.read(elencoViciniProvider);
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(Duration.zero);
          s = c.read(elencoViciniProvider);
          if (!s.caricamentoIniziale && !s.caricandoAltri) break;
        }
        expect(s.limiteAreaRicerca, isTrue);
        expect(s.errore, ErroreProfilo.sconosciuto);
        expect(s.papa, isEmpty);
        expect(repo.areeDichiarate, isEmpty);
      },
    );
  });
}
