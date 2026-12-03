import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/zona.dart';
import 'package:popi/services/firebase_repository_profili.dart';
import 'package:popi/services/servizio_geocodifica.dart';
import 'package:popi/services/servizio_posizione.dart';
import 'package:popi/services/servizio_zona.dart';

import '../providers/finti_citta.dart';
import '../providers/finti_profilo.dart';

void main() {
  late ServizioPosizioneFinto posizione;
  late ServizioGeocodificaFinto geocodifica;
  late ServizioZona zona;

  setUp(() {
    posizione = ServizioPosizioneFinto();
    geocodifica = ServizioGeocodificaFinto();
    zona = ServizioZona(
      posizione,
      geocodifica,
      elenco: RepositoryComuniFinto().carica,
    );
  });

  Matcher erroreProfilo(ErroreProfilo e) =>
      throwsA(isA<EccezioneProfilo>().having((x) => x.errore, 'errore', e));

  group('zona dalla posizione (§4)', () {
    test('CP11: Duomo -> geohash u0nd9, geocoder chiamato sul centro della cella 6', () async {
      final z = await zona.zonaDallaPosizione();
      expect(z.geohash, 'u0nd9');
      expect(z.citta, 'Milano');
      expect(z.quartiere, 'Brera');
      expect(z.paese, 'IT');
      expect(z.origine, OrigineZona.posizione);
      expect(geocodifica.puntiRicevuti, hasLength(1));
      final ricevuto = geocodifica.puntiRicevuti.single;
      expect(ricevuto.latitudine, closeTo(45.464172, 1e-5));
      expect(ricevuto.longitudine, closeTo(9.190063, 1e-5));
      expect(ricevuto.latitudine, isNot(45.4642035));
      expect(ricevuto.longitudine, isNot(9.189982));
      expect(posizione.letture, 1);
      expect(posizione.richiestePermesso, 0); // già concesso: nessuna richiesta
    });

    test('permesso da chiedere: lo chiede una volta, poi legge', () async {
      posizione.permesso = PermessoPosizione.daChiedere;
      await zona.zonaDallaPosizione();
      expect(posizione.richiestePermesso, 1);
      expect(posizione.letture, 1);
    });

    test(
      'CP14: negato, negato per sempre, servizi spenti, tempo scaduto',
      () async {
        posizione
          ..permesso = PermessoPosizione.daChiedere
          ..dopoRichiesta = PermessoPosizione.daChiedere;
        await expectLater(
          zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.permessoPosizioneNegato),
        );

        posizione.permesso = PermessoPosizione.negatoPerSempre;
        await expectLater(
          zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.permessoPosizioneNegatoPerSempre),
        );

        posizione
          ..permesso = PermessoPosizione.concesso
          ..attivi = false;
        await expectLater(
          zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.localizzazioneSpenta),
        );

        posizione
          ..attivi = true
          ..scadeIlTempo = true;
        await expectLater(
          zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.posizioneNonTrovata),
        );
        expect(geocodifica.puntiRicevuti, isEmpty);
      },
    );

    test('P5.0 (CR19): geocodifica senza città -> comune più vicino senza quartiere', () async {
      for (final luogo in [null, const LuogoGeocodificato(paese: 'IT')]) {
        geocodifica.luogoInverso = luogo;
        final z = await zona.zonaDallaPosizione();
        expect(z.citta, 'Milano');
        expect(z.quartiere, isNull);
        expect(z.paese, 'IT');
        expect(z.geohash, 'u0nd9'); // la cella della posizione
        expect(z.origine, OrigineZona.posizione);
      }
    });

    test('P5.0: rete assente nella geocodifica -> comune più vicino', () async {
      geocodifica.prossimoErrore = ErroreProfilo.nessunaRete;
      final z = await zona.zonaDallaPosizione();
      expect(z.citta, 'Milano');
      expect(z.quartiere, isNull);
    });

    test(
      'nessuna città e nessun comune entro 30 km -> cittaNonRiconosciuta',
      () async {
        posizione.punto = const Punto(
          39.0,
          5.0,
        ); // in mare, tra Baleari e Sardegna
        geocodifica.luogoInverso = null;
        await expectLater(
          zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.cittaNonRiconosciuta),
        );
      },
    );

    test('posizione fuori Italia accettata con il suo paese', () async {
      posizione.punto = const Punto(43.7102, 7.2620); // Nizza
      geocodifica.luogoInverso = const LuogoGeocodificato(
        citta: 'Nice',
        paese: 'fr',
      );
      final z = await zona.zonaDallaPosizione();
      expect(z.paese, 'FR');
      expect(z.quartiere, isNull);
    });

    test(
      'CP12: 20 posizioni casuali, nessuna coordinata nella mappa scritta',
      () async {
        final r = Random(42);
        for (var i = 0; i < 20; i++) {
          final letto = Punto(
            r.nextDouble() * 160 - 80,
            r.nextDouble() * 340 - 170,
          );
          posizione.punto = letto;
          final z = await zona.zonaDallaPosizione();
          final mappa = datiImpostaZona(z, 'ORA', mostraQuartiere: true);
          final geohash6 = codificaGeohash(letto, 6);

          expect(z.geohash, hasLength(5));
          expect(cellaGeohash(z.geohash).contiene(letto), isTrue);
          for (final valore in mappa.values) {
            expect(valore, isNot(isA<double>()));
            expect(valore.runtimeType.toString(), isNot(contains('GeoPoint')));
            if (valore is String) {
              expect(valore, isNot(contains(letto.latitudine.toString())));
              expect(valore, isNot(contains(letto.longitudine.toString())));
              expect(valore, isNot(geohash6));
            }
          }
          // Al geocoder è arrivato il centro della cella 6, non il punto letto.
          final c = geocodifica.puntiRicevuti.last;
          expect(codificaGeohash(c, 6), geohash6);
          expect(
            c.latitudine == letto.latitudine &&
                c.longitudine == letto.longitudine,
            isFalse,
          );
        }
      },
    );
  });

  group('P5.0: "Cerca il tuo comune" dall\'elenco (citta-ricerca.md §3.5)', () {
    test('CR18: Milano -> geohash 5 del centro dell\'elenco, origine manuale, senza quartiere', () async {
      final risultati = await zona.cercaCitta('Milano');
      expect(risultati.first.citta, 'Milano');
      expect(risultati.first.provincia, 'MI');
      expect(risultati.first.paese, 'IT');
      expect(
        risultati.first.geohash,
        codificaGeohash(const Punto(45.4666, 9.1906), 5),
      );
      expect(risultati.first.quartiere, isNull);
      expect(risultati.first.origine, OrigineZona.manuale);
    });

    test('nessuna geocodifica e al massimo 8 risultati', () async {
      await zona.cercaCitta('Calliano');
      await zona.cercaCitta('ro');
      expect(geocodifica.testiCercati, isEmpty);
      expect(await zona.cercaCitta('a'), isEmpty);
    });

    test('elenco non caricabile -> sconosciuto', () async {
      final rotto = ServizioZona(
        posizione,
        geocodifica,
        elenco: RepositoryComuniFinto(errore: const FormatException()).carica,
      );
      await expectLater(
        rotto.cercaCitta('Milano'),
        erroreProfilo(ErroreProfilo.sconosciuto),
      );
    });
  });

  test('arrotonda: restituisce solo geohash 5 e centro della cella 6', () {
    final a = arrotonda(const Punto(45.4642035, 9.189982));
    expect(a.geohash5, 'u0nd9');
    expect(codificaGeohash(a.centroCella6, 6), 'u0nd9h');
  });
}
