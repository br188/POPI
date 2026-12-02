// Test delle funzioni pure del repository profili (le mappe scritte su
// Firestore) e della traduzione degli errori. Le regole vere si provano
// sull'emulatore (test/regole/).

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geocoding/geocoding.dart' as geo;
import 'package:popi/models/bozza_profilo.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/services/firebase_repository_profili.dart';
import 'package:popi/services/piattaforma_servizio_geocodifica.dart';
import 'package:popi/services/repository_profili.dart';

import '../providers/finti_profilo.dart';

DatiProfilo dati({
  String nome = 'Luca',
  String presentazione = '',
  String citta = 'Milano',
  String? quartiere = 'Brera',
  String geohash = 'u0nd9',
  bool visibile = true,
  List<String> interessi = const ['calcio', 'bici'],
}) =>
    DatiProfilo(
      nomeVisualizzato: nome,
      presentazione: presentazione,
      interessi: interessi,
      figliNumero: 2,
      figliFasce: const ['3-5', '6-10'],
      citta: citta,
      quartiere: quartiere,
      paese: 'IT',
      geohash: geohash,
      visibile: visibile,
    );

void main() {
  group('datiCreazioneProfilo (§3.6, §5.5)', () {
    test('tutti e soli i 16 campi, completo, non sospeso, date = ora server', () {
      final m = datiCreazioneProfilo(dati(), 'ORA', conFoto: false);
      expect(m.keys.toSet(), Profilo.campi.toSet());
      expect(m['completo'], isTrue);
      expect(m['sospeso'], isFalse);
      expect(m['visibile'], isTrue);
      expect(m['fotoAggiornataIl'], isNull);
      expect(m['creatoIl'], 'ORA');
      expect(m['aggiornatoIl'], 'ORA');
      expect(m['identitaCambiataIl'], 'ORA');
    });

    test('con foto: fotoAggiornataIl = ora server', () {
      expect(datiCreazioneProfilo(dati(), 'ORA', conFoto: true)['fotoAggiornataIl'],
          'ORA');
    });

    test('CP25: figli non detti -> figliNumero null e figliFasce []', () {
      final d = const BozzaProfilo(nome: 'Luca', interessi: ['bici'])
          .copia(zona: null)
          .saltaFigli();
      expect(d.figliNumero, isNull);
      expect(d.figliFasce, isEmpty);
    });
  });

  group('datiAggiornamentoProfilo (§3.8, §7.8)', () {
    final originale = profiloCompleto();

    test('solo la presentazione: campo cambiato + aggiornatoIl, niente identità', () {
      final m = datiAggiornamentoProfilo(
          originale, dati(presentazione: 'Ciao'), 'ORA');
      expect(m, {'presentazione': 'Ciao', 'aggiornatoIl': 'ORA'});
    });

    test('nome cambiato: anche identitaCambiataIl', () {
      final m = datiAggiornamentoProfilo(originale, dati(nome: 'Marco'), 'ORA');
      expect(m['nomeVisualizzato'], 'Marco');
      expect(m['identitaCambiataIl'], 'ORA');
    });

    test('quartiere da solo NON è un cambio di identità (RP39)', () {
      final m = datiAggiornamentoProfilo(originale, dati(quartiere: null), 'ORA');
      expect(m.containsKey('identitaCambiataIl'), isFalse);
      expect(m.containsKey('quartiere'), isTrue);
      expect(m['quartiere'], isNull);
    });

    test('geohash cambiato: identità; visibile: no', () {
      expect(
          datiAggiornamentoProfilo(originale, dati(geohash: 'u0nd8'), 'ORA')
              .containsKey('identitaCambiataIl'),
          isTrue);
      final v = datiAggiornamentoProfilo(originale, dati(visibile: false), 'ORA');
      expect(v, {'visibile': false, 'aggiornatoIl': 'ORA'});
    });

    test('foto nuova -> ora server; rimossa -> null solo se c\'era', () {
      expect(
          datiAggiornamentoProfilo(originale, dati(), 'ORA',
              foto: CambioFoto.nuova)['fotoAggiornataIl'],
          'ORA');
      expect(
          modificheProfilo(originale, dati(), foto: CambioFoto.rimossa), isEmpty);
      final conFoto =
          profiloCompleto(fotoAggiornataIl: DateTime.utc(2026, 12, 1));
      final m = datiAggiornamentoProfilo(conFoto, dati(), 'ORA',
          foto: CambioFoto.rimossa);
      expect(m.containsKey('fotoAggiornataIl'), isTrue);
      expect(m['fotoAggiornataIl'], isNull);
    });

    test('nessun cambiamento -> modificheProfilo vuota', () {
      expect(modificheProfilo(originale, dati()), isEmpty);
    });

    test('mai creatoIl, sospeso o completo in un aggiornamento', () {
      final m = datiAggiornamentoProfilo(originale,
          dati(nome: 'Marco', citta: 'Roma', geohash: 'sr2yk'), 'ORA');
      expect(m.keys, isNot(contains('creatoIl')));
      expect(m.keys, isNot(contains('sospeso')));
      expect(m.keys, isNot(contains('completo')));
    });
  });

  test('datiCittaManuale: solo cittaManuale e aggiornatoIl', () {
    expect(datiCittaManuale(true, 'ORA'),
        {'cittaManuale': true, 'aggiornatoIl': 'ORA'});
  });

  group('traduciErroreProfilo', () {
    test('rete e timeout -> nessunaRete; permission-denied -> sconosciuto', () {
      expect(
          traduciErroreProfilo(
              'x', FirebaseException(plugin: 'cloud_firestore', code: 'unavailable')),
          ErroreProfilo.nessunaRete);
      expect(
          traduciErroreProfilo('x',
              FirebaseException(plugin: 'firebase_storage', code: 'retry-limit-exceeded')),
          ErroreProfilo.nessunaRete);
      expect(traduciErroreProfilo('x', TimeoutException('t')),
          ErroreProfilo.nessunaRete);
      expect(
          traduciErroreProfilo('x',
              FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied')),
          ErroreProfilo.sconosciuto);
      expect(traduciErroreProfilo('x', StateError('?')), ErroreProfilo.sconosciuto);
    });

    test('eseguiProtettoProfilo: timeout -> EccezioneProfilo(nessunaRete)', () async {
      await expectLater(
        eseguiProtettoProfilo('lenta', () => Completer<void>().future,
            timeout: const Duration(milliseconds: 10)),
        throwsA(isA<EccezioneProfilo>()
            .having((e) => e.errore, 'e', ErroreProfilo.nessunaRete)),
      );
    });
  });

  test('percorso della foto fisso', () {
    expect(percorsoFoto('abc'), 'profili/abc/foto.jpg');
  });

  group('luogoDaPlacemark (§4.3)', () {
    test('locality, in mancanza subAdministrativeArea; paese maiuscolo; vuoti -> null', () {
      final a = luogoDaPlacemark(geo.Placemark(
          locality: 'Milano',
          subLocality: 'Brera',
          subAdministrativeArea: 'Città Metropolitana di Milano',
          isoCountryCode: 'it'));
      expect(a.citta, 'Milano');
      expect(a.quartiere, 'Brera');
      expect(a.paese, 'IT');
      final b = luogoDaPlacemark(geo.Placemark(
          locality: ' ', subLocality: '', subAdministrativeArea: 'Sondrio'));
      expect(b.citta, 'Sondrio');
      expect(b.quartiere, isNull);
      expect(b.paese, isNull);
    });
  });
}
