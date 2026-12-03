// Barra della città e zona di casa (citta-ricerca.md §3–§4, §8): luogo
// attivo, recenti, preferenze per uid, "Usa la mia posizione" senza
// geocodifica, zona di casa con il limite di 24 ore, Papà vicini dal luogo
// attivo. Unitari dello sviluppatore (P5.0a).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/core/geo/vicinanza.dart';
import 'package:popi/models/costanti_citta.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/zona.dart';
import 'package:popi/providers/citta_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';
import 'package:popi/providers/vicini_provider.dart';
import 'package:popi/providers/zona_provider.dart';
import 'package:popi/services/elenco_comuni.dart';
import 'package:popi/services/servizio_posizione.dart';
import 'package:popi/services/servizio_posizione_barra.dart';

import 'finti_accesso.dart' show documentoCorrente;
import 'finti_m3_m4.dart';
import 'finti_profilo.dart';
import 'finti_vicini.dart';

const _io = 'IO';

/// Stato di accesso modificabile dal test (cambio di account, CR8).
class _AccessoProva extends Notifier<StatoAccesso> {
  @override
  StatoAccesso build() =>
      const StatoAccesso(fase: FaseAccesso.attivo, uid: _io);

  void cambia(String uid) =>
      state = StatoAccesso(fase: FaseAccesso.attivo, uid: uid);
}

final _accessoProva = NotifierProvider<_AccessoProva, StatoAccesso>(
  _AccessoProva.new,
);

void main() {
  final elenco = ElencoComuni(comuniDiProva);
  Comune comune(String codice) => elenco.perCodice(codice)!;

  group('funzioni pure', () {
    const casa = LuogoCasa(
      citta: 'Milano',
      quartiere: 'Brera',
      geohash5: 'u0nd9',
    );

    test('CR9: niente salvato -> casa; casa senza zona o codice sconosciuto -> null', () {
      expect(risolviLuogo(null, casa: casa, elenco: elenco), casa);
      expect(risolviLuogo(null, casa: null, elenco: elenco), isNull);
      expect(
        risolviLuogo(const LuogoSalvato.casa(), casa: null, elenco: elenco),
        isNull,
      );
      expect(
        risolviLuogo(
          const LuogoSalvato.comune('999999'),
          casa: casa,
          elenco: elenco,
        ),
        isNull,
      );
      final roma =
          risolviLuogo(
                const LuogoSalvato.comune('058091'),
                casa: casa,
                elenco: elenco,
              )!
              as LuogoComune;
      expect(roma.etichetta, 'Roma');
      final calliano =
          risolviLuogo(
                const LuogoSalvato.comune('022035'),
                casa: casa,
                elenco: elenco,
              )!
              as LuogoComune;
      expect(calliano.etichetta, 'Calliano (TN)');
    });

    test('CR9: testo salvato rotto -> null', () {
      for (final t in [
        '',
        '{',
        '[]',
        '{"tipo":"comune","codice":"12"}',
        '{"tipo":"posizione","codice":"015146","geohash5":"u0nd"}',
        '{"tipo":"altro"}',
      ]) {
        expect(LuogoSalvato.daJson(t), isNull, reason: t);
      }
      const p = LuogoSalvato.posizione(geohash5: 'u0nd9', codice: '015146');
      expect(LuogoSalvato.daJson(p.inJson()), p);
    });

    test('CR11: il luogo salvato contiene solo tipo, codice e geohash 5', () {
      const p = LuogoSalvato.posizione(geohash5: 'u0nd9', codice: '015146');
      expect(
        p.inJson(),
        '{"tipo":"posizione","codice":"015146","geohash5":"u0nd9"}',
      );
    });

    test(
      'CR6: recenti al massimo 5, senza doppioni, il più recente in testa',
      () {
        var r = <String>[];
        for (final c in ['1', '2', '3', '4', '5', '6']) {
          r = aggiungiRecente(r, c);
        }
        expect(r, ['6', '5', '4', '3', '2']);
        expect(aggiungiRecente(r, '3'), ['3', '6', '5', '4', '2']);
      },
    );

    test('punto di partenza: centro della cella o del comune, mai altro', () {
      final c = centroGeohash('u0nd9');
      expect(casa.puntoDiPartenza.latitudine, c.latitudine);
      final roma = LuogoComune(comune: comune('058091'), omonimo: false);
      expect(roma.puntoDiPartenza.latitudine, 41.893);
    });
  });

  group('ServizioPosizioneBarra (§4.2)', () {
    late ServizioPosizioneFinto posizione;
    late ServizioPosizioneBarra servizio;
    setUp(() {
      posizione = ServizioPosizioneFinto();
      servizio = ServizioPosizioneBarra(
        posizione,
        elenco: RepositoryComuniFinto().carica,
      );
    });

    Matcher errore(ErroreLuogo e) =>
        throwsA(isA<EccezioneLuogo>().having((x) => x.errore, 'errore', e));

    test(
      'CR10: posizione di riferimento -> u0nd9 e Milano, nessuna coordinata',
      () async {
        final l = await servizio.luogoDallaPosizione();
        expect(l.geohash5, 'u0nd9');
        expect(l.comune.nome, 'Milano');
        expect(l.salvato.inJson(), isNot(contains('45.')));
        expect(l.toString(), isNot(contains('u0nd9')));
      },
    );

    test('CR12: negato, per sempre, servizi spenti, tempo scaduto', () async {
      posizione
        ..permesso = PermessoPosizione.daChiedere
        ..dopoRichiesta = PermessoPosizione.daChiedere;
      await expectLater(
        servizio.luogoDallaPosizione(),
        errore(ErroreLuogo.permessoNegato),
      );
      posizione.permesso = PermessoPosizione.negatoPerSempre;
      await expectLater(
        servizio.luogoDallaPosizione(),
        errore(ErroreLuogo.permessoNegatoPerSempre),
      );
      posizione
        ..permesso = PermessoPosizione.concesso
        ..attivi = false;
      await expectLater(
        servizio.luogoDallaPosizione(),
        errore(ErroreLuogo.localizzazioneSpenta),
      );
      posizione
        ..attivi = true
        ..scadeIlTempo = true;
      await expectLater(
        servizio.luogoDallaPosizione(),
        errore(ErroreLuogo.posizioneNonTrovata),
      );
    });

    test('CR13: a più di 30 km da ogni comune -> fuoriItalia', () async {
      posizione.punto = const Punto(48.8566, 2.3522); // Parigi
      await expectLater(
        servizio.luogoDallaPosizione(),
        errore(ErroreLuogo.fuoriItalia),
      );
    });
  });

  group('provider', () {
    late RepositoryProfiliFinto profili;
    late PreferenzeLocaliFinte preferenze;
    late RepositoryComuniFinto comuni;
    late ServizioPosizioneFinto posizione;
    late ServizioGeocodificaFinto geocodifica;
    late RepositoryViciniFinto vicini;
    late FintiM3M4 finti;
    late DateTime adesso;
    late ProviderContainer c;

    ProviderContainer crea() {
      final container = ProviderContainer.test(
        overrides: [
          statoAccessoProvider.overrideWith((ref) => ref.watch(_accessoProva)),
          repositoryProfiliProvider.overrideWithValue(profili),
          documentoUtenteProvider.overrideWith(
            (ref) => Stream.value(
              DocumentoUtente.fromMap({
                ...documentoCorrente().toMap(),
                if (profili.cittaManuale[_io] != null)
                  'cittaManuale': profili.cittaManuale[_io],
              }),
            ),
          ),
          servizioPosizioneProvider.overrideWithValue(posizione),
          servizioGeocodificaProvider.overrideWithValue(geocodifica),
          repositoryViciniProvider.overrideWithValue(vicini),
          orologioProvider.overrideWithValue(() => adesso),
          ...finti.override,
        ],
      );
      container.listen(luogoAttivoProvider, (_, _) {});
      return container;
    }

    /// Lascia girare gli stream finti finché [condizione] è vera.
    Future<void> aspetta(bool Function() condizione) async {
      for (var i = 0; i < 100 && !condizione(); i++) {
        await Future<void>.delayed(Duration.zero);
      }
    }

    Future<StatoLuogoAttivo> luogo() => c.read(luogoAttivoProvider.future);

    setUp(() {
      adesso = DateTime.utc(2026, 12, 3, 12);
      profili = RepositoryProfiliFinto()
        ..imposta(_io, profiloCompleto(adesso: DateTime.utc(2026, 11, 1)));
      finti = FintiM3M4();
      preferenze = finti.preferenze;
      comuni = finti.comuni;
      posizione = ServizioPosizioneFinto();
      geocodifica = ServizioGeocodificaFinto();
      vicini = RepositoryViciniFinto();
      c = crea();
    });

    tearDown(() => c.dispose());

    test(
      '§3.3: con la zona di casa il primo luogo è casa; senza, nessun luogo',
      () async {
        final s = await luogo();
        expect(s.luogo, isA<LuogoCasa>());
        expect(s.casa!.citta, 'Milano');
        profili.imposta(_io, profiloCompleto(senzaZona: true));
        c.dispose();
        c = crea();
        expect((await luogo()).senzaLuogo, isTrue);
      },
    );

    test('CR5, CR6, CR26: scegliere Roma salva solo sul telefono, recenti in testa', () async {
      await luogo();
      final n = c.read(luogoAttivoProvider.notifier);
      await n.scegliComune(comune('058091'));
      await n.scegliComune(comune('015146'));
      await n.scegliComune(comune('058091'));
      final s = c.read(luogoAttivoProvider).value!;
      expect((s.luogo! as LuogoComune).comune.nome, 'Roma');
      expect([for (final r in s.recenti) r.nome], ['Roma', 'Milano']);
      expect(
        preferenze.valori[CostantiCitta.chiaveLuogoAttivo(_io)],
        '{"tipo":"comune","codice":"058091"}',
      );
      expect(preferenze.valori[CostantiCitta.chiaveComuniRecenti(_io)], [
        '058091',
        '015146',
      ]);
      // CR26: nessuna scrittura su Firestore.
      expect(profili.chiamate, isEmpty);
      await n.togliRecente('015146');
      expect(c.read(luogoAttivoProvider).value!.recenti, hasLength(1));
      await n.cancellaRecenti();
      expect(c.read(luogoAttivoProvider).value!.recenti, isEmpty);
    });

    test('CR8: riavvio -> luogo e recenti restano; recenti soppressi tolti in silenzio', () async {
      preferenze.valori[CostantiCitta.chiaveLuogoAttivo(_io)] =
          '{"tipo":"comune","codice":"022035"}';
      preferenze.valori[CostantiCitta.chiaveComuniRecenti(_io)] = [
        '022035',
        '999999',
      ];
      final s = await luogo();
      expect((s.luogo! as LuogoComune).etichetta, 'Calliano (TN)');
      expect([for (final r in s.recenti) r.codice], ['022035']);
    });

    test('CR8: un altro account non vede luogo e recenti del primo', () async {
      await luogo();
      await c.read(luogoAttivoProvider.notifier).scegliComune(comune('058091'));
      c.read(_accessoProva.notifier).cambia('ALTRO');
      await Future<void>.delayed(Duration.zero);
      final s = await luogo();
      expect(s.recenti, isEmpty);
      expect(s.luogo, isNot(isA<LuogoComune>()));
    });

    test(
      'preferenze rotte: la barra funziona lo stesso (nessuna eccezione)',
      () async {
        preferenze.rotte = true;
        final s = await luogo();
        expect(s.luogo, isA<LuogoCasa>());
        await c
            .read(luogoAttivoProvider.notifier)
            .scegliComune(comune('058091'));
        expect(c.read(luogoAttivoProvider).value!.luogo, isA<LuogoComune>());
      },
    );

    test('CR10: "Usa la mia posizione" -> posizione Milano, non nei recenti, nessuna geocodifica', () async {
      await luogo();
      c.listen(posizioneBarraProvider, (_, _) {});
      expect(await c.read(posizioneBarraProvider.notifier).usa(), isTrue);
      final s = c.read(luogoAttivoProvider).value!;
      expect(s.luogo, isA<LuogoPosizione>());
      expect((s.luogo! as LuogoPosizione).comune.nome, 'Milano');
      expect(s.recenti, isEmpty);
      expect(geocodifica.puntiRicevuti, isEmpty);
      expect(
        preferenze.valori[CostantiCitta.chiaveLuogoAttivo(_io)],
        '{"tipo":"posizione","codice":"015146","geohash5":"u0nd9"}',
      );
    });

    test('CR13: fuori dall\'Italia il luogo attivo non cambia', () async {
      await luogo();
      posizione.punto = const Punto(48.8566, 2.3522);
      c.listen(posizioneBarraProvider, (_, _) {});
      expect(await c.read(posizioneBarraProvider.notifier).usa(), isFalse);
      expect(c.read(posizioneBarraProvider).errore, ErroreLuogo.fuoriItalia);
      expect(c.read(luogoAttivoProvider).value!.luogo, isA<LuogoCasa>());
    });

    test('§8: vale l\'ultima scelta (posizione arrivata dopo un comune è scartata)', () async {
      await luogo();
      c.listen(posizioneBarraProvider, (_, _) {});
      final lenta = Completer<void>();
      comuni.attesa = lenta; // l'elenco della posizione arriva tardi
      final usa = c.read(posizioneBarraProvider.notifier).usa();
      await c.read(luogoAttivoProvider.notifier).scegliComune(comune('058091'));
      lenta.complete();
      await usa;
      expect(c.read(luogoAttivoProvider).value!.luogo, isA<LuogoComune>());
    });

    test(
      'ricercaComuniProvider: 2 caratteri, risultati e "nessun comune"',
      () async {
        c.listen(ricercaComuniProvider, (_, _) {});
        final n = c.read(ricercaComuniProvider.notifier);
        await n.aggiornaTesto('r');
        expect(c.read(ricercaComuniProvider).cercato, isFalse);
        await n.aggiornaTesto('rom');
        expect(c.read(ricercaComuniProvider).risultati.first.nome, 'Roma');
        await n.aggiornaTesto('zzz');
        expect(c.read(ricercaComuniProvider).nessunRisultato, isTrue);
      },
    );

    test('CR5, CR24: con Roma l\'elenco interroga le celle attorno al centro di Roma', () async {
      vicini.profili['R1'] = profiloVicino(nome: 'Romano', geohash: 'sr2yk');
      c.listen(elencoViciniProvider, (_, _) {});
      await luogo();
      await c.read(luogoAttivoProvider.notifier).scegliComune(comune('058091'));
      StatoElencoVicini s = c.read(elencoViciniProvider);
      for (
        var i = 0;
        i < 100 && (s.caricamentoIniziale || s.caricandoAltri);
        i++
      ) {
        await Future<void>.delayed(Duration.zero);
        s = c.read(elencoViciniProvider);
      }
      final cellaRoma = codificaGeohash(const Punto(41.893, 12.4835), 5);
      expect(vicini.query.first.celle, contains(cellaRoma));
      expect(s.luogo, isA<LuogoComune>());
      expect([for (final p in s.papa) p.uid], ['R1']);
      expect(s.papa.single.fascia, FasciaDistanza.entro5);
    });

    test(
      '§3.3: senza luogo l\'elenco non interroga e dice senzaLuogo',
      () async {
        profili.imposta(_io, profiloCompleto(senzaZona: true));
        c.dispose();
        c = crea();
        c.listen(elencoViciniProvider, (_, _) {});
        await luogo();
        await aspetta(() => c.read(elencoViciniProvider).senzaLuogo);
        final s = c.read(elencoViciniProvider);
        expect(s.senzaLuogo, isTrue);
        expect(s.vuoto, isFalse);
        expect(vicini.query, isEmpty);
      },
    );

    group('zona di casa', () {
      const roma = Zona(
        citta: 'Roma',
        paese: 'IT',
        geohash: 'sr2yk',
        origine: OrigineZona.manuale,
      );

      test(
        'CR18: imposta -> zonaCambiataIl ora del server, cittaManuale true',
        () async {
          profili.imposta(
            _io,
            profiloCompleto(senzaZona: true, adesso: DateTime.utc(2026, 11, 1)),
          );
          c.listen(zonaCasaProvider, (_, _) {});
          await aspetta(() => c.read(zonaCasaProvider).caricato);
          expect(c.read(zonaCasaProvider).attuale, isNull);
          expect(await c.read(zonaCasaProvider.notifier).imposta(roma), isTrue);
          expect(profili.ultimoAggiornamento!['zonaCambiataIl'], 'ORA');
          expect(
            profili.ultimoAggiornamento!.containsKey('identitaCambiataIl'),
            isFalse,
          );
          expect(profili.ultimaCittaManuale, isTrue);
        },
      );

      test(
        'CR21: entro 24 ore impostare è bloccato con la data; togliere no',
        () async {
          profili.imposta(
            _io,
            profiloCompleto(
              adesso: DateTime.utc(2026, 11, 1),
              zonaCambiataIl: adesso.subtract(const Duration(hours: 2)),
            ),
          );
          c.listen(zonaCasaProvider, (_, _) {});
          await aspetta(() => c.read(zonaCasaProvider).caricato);
          final s = c.read(zonaCasaProvider);
          expect(s.bloccataFinoA, adesso.add(const Duration(hours: 22)));
          expect(s.puoImpostare, isFalse);
          expect(s.puoTogliere, isTrue);
          expect(
            await c.read(zonaCasaProvider.notifier).imposta(roma),
            isFalse,
          );
          expect(
            c.read(zonaCasaProvider).operazione.errore,
            ErroreProfilo.limiteCambioIdentita,
          );
          expect(profili.chiamate, isNot(contains('impostaZona')));
        },
      );

      test('CR20 e §8: togli -> zona null, cittaManuale cancellato, luogo casa -> comune', () async {
        profili.cittaManuale[_io] = false;
        await luogo();
        c.listen(zonaCasaProvider, (_, _) {});
        await aspetta(() => c.read(zonaCasaProvider).caricato);
        expect(await c.read(zonaCasaProvider.notifier).togli(), isTrue);
        expect(
          profili.ultimoAggiornamento!.containsKey('zonaCambiataIl'),
          isFalse,
        );
        expect(profili.ultimoAggiornamento!['geohash'], isNull);
        expect(profili.cittaManuale.containsKey(_io), isFalse);
        await Future<void>.delayed(Duration.zero);
        final s = await luogo();
        expect(s.luogo, isA<LuogoComune>());
        expect((s.luogo! as LuogoComune).comune.nome, 'Milano');
        expect(s.casa, isNull);
      });
    });
  });
}
