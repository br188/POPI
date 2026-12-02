import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/bozza_profilo.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/zona.dart';
import 'package:popi/services/firebase_repository_profili.dart';
import 'package:popi/services/servizio_geocodifica.dart';
import 'package:popi/services/servizio_posizione.dart';
import 'package:popi/services/servizio_zona.dart';

import '../providers/finti_profilo.dart';

void main() {
  late ServizioPosizioneFinto posizione;
  late ServizioGeocodificaFinto geocodifica;
  late ServizioZona zona;

  setUp(() {
    posizione = ServizioPosizioneFinto();
    geocodifica = ServizioGeocodificaFinto();
    zona = ServizioZona(posizione, geocodifica);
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

    test('CP14: negato, negato per sempre, servizi spenti, tempo scaduto', () async {
      posizione
        ..permesso = PermessoPosizione.daChiedere
        ..dopoRichiesta = PermessoPosizione.daChiedere;
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.permessoPosizioneNegato));

      posizione.permesso = PermessoPosizione.negatoPerSempre;
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.permessoPosizioneNegatoPerSempre));

      posizione
        ..permesso = PermessoPosizione.concesso
        ..attivi = false;
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.localizzazioneSpenta));

      posizione
        ..attivi = true
        ..scadeIlTempo = true;
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.posizioneNonTrovata));
      expect(geocodifica.puntiRicevuti, isEmpty);
    });

    test('geocodifica senza risultato o senza città -> cittaNonRiconosciuta', () async {
      geocodifica.luogoInverso = null;
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.cittaNonRiconosciuta));
      geocodifica.luogoInverso = const LuogoGeocodificato(paese: 'IT');
      await expectLater(zona.zonaDallaPosizione(),
          erroreProfilo(ErroreProfilo.cittaNonRiconosciuta));
    });

    test('rete assente nella geocodifica -> nessunaRete', () async {
      geocodifica.prossimoErrore = ErroreProfilo.nessunaRete;
      await expectLater(
          zona.zonaDallaPosizione(), erroreProfilo(ErroreProfilo.nessunaRete));
    });

    test('posizione fuori Italia accettata con il suo paese', () async {
      posizione.punto = const Punto(43.7102, 7.2620); // Nizza
      geocodifica.luogoInverso =
          const LuogoGeocodificato(citta: 'Nice', paese: 'fr');
      final z = await zona.zonaDallaPosizione();
      expect(z.paese, 'FR');
      expect(z.quartiere, isNull);
    });

    test('CP12: 20 posizioni casuali, nessuna coordinata nella mappa scritta', () async {
      final r = Random(42);
      for (var i = 0; i < 20; i++) {
        final letto =
            Punto(r.nextDouble() * 160 - 80, r.nextDouble() * 340 - 170);
        posizione.punto = letto;
        final z = await zona.zonaDallaPosizione();
        final dati = BozzaProfilo(nome: 'Luca', zona: z, interessi: const ['bici'])
            .dati()!;
        final mappa = datiCreazioneProfilo(dati, 'ORA', conFoto: false);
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
        expect(c.latitudine == letto.latitudine &&
            c.longitudine == letto.longitudine, isFalse);
      }
    });
  });

  group('ricerca a mano (§3.3, §4.4)', () {
    test('CP36: solo risultati italiani, senza doppioni, al massimo 5', () async {
      geocodifica.risultatiDiretti = [
        const LuogoGeocodificato(
            citta: 'Nizza', paese: 'FR', punto: Punto(43.71, 7.26)),
        for (var i = 0; i < 7; i++)
          LuogoGeocodificato(
              citta: 'Comune $i',
              provincia: 'XX',
              paese: 'IT',
              quartiere: 'Centro',
              punto: Punto(45.0 + i / 10, 9.0)),
        const LuogoGeocodificato(
            citta: 'Comune 0', provincia: 'XX', paese: 'IT', punto: Punto(45, 9)),
      ];
      final risultati = await zona.cercaCitta('Com');
      expect(risultati, hasLength(5));
      expect(risultati.every((z) => z.paese == 'IT'), isTrue);
      expect(risultati.map((z) => z.citta).toSet(), hasLength(5));
      expect(risultati.every((z) => z.quartiere == null), isTrue);
      expect(risultati.every((z) => z.origine == OrigineZona.manuale), isTrue);
      expect(risultati.first.geohash, codificaGeohash(const Punto(45, 9), 5));
    });

    test('il filtro è la costante: con un altro elenco passa anche la Francia', () async {
      geocodifica.risultatiDiretti = [
        const LuogoGeocodificato(
            citta: 'Nizza', paese: 'FR', punto: Punto(43.71, 7.26)),
      ];
      expect(await zona.cercaCitta('Nizza'), isEmpty);
      final senzaLimite = ServizioZona(posizione, geocodifica,
          paesiRicerca: const ['IT', 'FR']);
      expect(await senzaLimite.cercaCitta('Nizza'), hasLength(1));
    });

    test('meno di 2 caratteri: nessuna chiamata al geocoder', () async {
      expect(await zona.cercaCitta(' M '), isEmpty);
      expect(geocodifica.testiCercati, isEmpty);
    });

    test('nessuna rete -> nessunaRete', () async {
      geocodifica.prossimoErrore = ErroreProfilo.nessunaRete;
      await expectLater(
          zona.cercaCitta('Milano'), erroreProfilo(ErroreProfilo.nessunaRete));
    });
  });

  test('arrotonda: restituisce solo geohash 5 e centro della cella 6', () {
    final a = arrotonda(const Punto(45.4642035, 9.189982));
    expect(a.geohash5, 'u0nd9');
    expect(codificaGeohash(a.centroCella6, 6), 'u0nd9h');
  });
}
