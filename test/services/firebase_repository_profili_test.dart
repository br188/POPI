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
import 'package:popi/models/zona.dart';
import 'package:popi/services/firebase_repository_profili.dart';
import 'package:popi/services/piattaforma_servizio_geocodifica.dart';
import 'package:popi/services/repository_profili.dart';

import '../providers/finti_profilo.dart';

DatiProfilo dati({
  String nome = 'Luca',
  String presentazione = '',
  bool visibile = true,
  List<String> interessi = const ['calcio', 'bici'],
}) => DatiProfilo(
  nomeVisualizzato: nome,
  presentazione: presentazione,
  interessi: interessi,
  figliNumero: 2,
  figliFasce: const ['3-5', '6-10'],
  visibile: visibile,
);

void main() {
  group('datiCreazioneProfilo (§3.6, §5.5)', () {
    test(
      'tutti e soli i 17 campi, completo, non sospeso, date = ora server',
      () {
        final m = datiCreazioneProfilo(dati(), 'ORA', conFoto: false);
        expect(m.keys.toSet(), Profilo.campi.toSet());
        // P5.0 (RR1, CR15): il profilo nasce senza zona di casa.
        for (final campo in [
          'citta',
          'paese',
          'geohash',
          'quartiere',
          'zonaCambiataIl',
        ]) {
          expect(m[campo], isNull, reason: campo);
        }
        expect(m['completo'], isTrue);
        expect(m['sospeso'], isFalse);
        expect(m['visibile'], isTrue);
        expect(m['fotoAggiornataIl'], isNull);
        expect(m['creatoIl'], 'ORA');
        expect(m['aggiornatoIl'], 'ORA');
        expect(m['identitaCambiataIl'], 'ORA');
      },
    );

    test('con foto: fotoAggiornataIl = ora server', () {
      expect(
        datiCreazioneProfilo(dati(), 'ORA', conFoto: true)['fotoAggiornataIl'],
        'ORA',
      );
    });

    test('CP25: figli non detti -> figliNumero null e figliFasce []', () {
      final d = const BozzaProfilo(
        nome: 'Luca',
        interessi: ['bici'],
      ).saltaFigli();
      expect(d.figliNumero, isNull);
      expect(d.figliFasce, isEmpty);
    });
  });

  group('datiAggiornamentoProfilo (§3.8, §7.8)', () {
    final originale = profiloCompleto();

    test(
      'solo la presentazione: campo cambiato + aggiornatoIl, niente identità',
      () {
        final m = datiAggiornamentoProfilo(
          originale,
          dati(presentazione: 'Ciao'),
          'ORA',
        );
        expect(m, {'presentazione': 'Ciao', 'aggiornatoIl': 'ORA'});
      },
    );

    test('nome cambiato: anche identitaCambiataIl', () {
      final m = datiAggiornamentoProfilo(originale, dati(nome: 'Marco'), 'ORA');
      expect(m['nomeVisualizzato'], 'Marco');
      expect(m['identitaCambiataIl'], 'ORA');
    });

    test('P5.0: la zona non passa dall\'aggiornamento del profilo', () {
      final m = datiAggiornamentoProfilo(originale, dati(nome: 'Marco'), 'ORA');
      for (final campo in [
        'citta',
        'paese',
        'geohash',
        'quartiere',
        'zonaCambiataIl',
      ]) {
        expect(m.containsKey(campo), isFalse, reason: campo);
      }
      final v = datiAggiornamentoProfilo(
        originale,
        dati(visibile: false),
        'ORA',
      );
      expect(v, {'visibile': false, 'aggiornatoIl': 'ORA'});
    });

    test('foto nuova -> ora server; rimossa -> null solo se c\'era', () {
      expect(
        datiAggiornamentoProfilo(
          originale,
          dati(),
          'ORA',
          foto: CambioFoto.nuova,
        )['fotoAggiornataIl'],
        'ORA',
      );
      expect(
        modificheProfilo(originale, dati(), foto: CambioFoto.rimossa),
        isEmpty,
      );
      final conFoto = profiloCompleto(
        fotoAggiornataIl: DateTime.utc(2026, 12, 1),
      );
      final m = datiAggiornamentoProfilo(
        conFoto,
        dati(),
        'ORA',
        foto: CambioFoto.rimossa,
      );
      expect(m.containsKey('fotoAggiornataIl'), isTrue);
      expect(m['fotoAggiornataIl'], isNull);
    });

    test('nessun cambiamento -> modificheProfilo vuota', () {
      expect(modificheProfilo(originale, dati()), isEmpty);
    });

    test('mai creatoIl, sospeso o completo in un aggiornamento', () {
      final m = datiAggiornamentoProfilo(originale, dati(nome: 'Marco'), 'ORA');
      expect(m.keys, isNot(contains('creatoIl')));
      expect(m.keys, isNot(contains('sospeso')));
      expect(m.keys, isNot(contains('completo')));
    });
  });

  group('zona di casa (P5.0, citta-ricerca.md §6.1)', () {
    const posizione = Zona(
      citta: 'Milano',
      quartiere: 'Brera',
      paese: 'IT',
      geohash: 'u0nd9',
      origine: OrigineZona.posizione,
    );
    const manuale = Zona(
      citta: 'Milano',
      paese: 'IT',
      geohash: 'u0nd9',
      origine: OrigineZona.manuale,
    );

    test('datiImpostaZona: zona, zonaCambiataIl e aggiornatoIl, mai identitaCambiataIl (RR4, RR9)', () {
      expect(datiImpostaZona(posizione, 'ORA', mostraQuartiere: true), {
        'citta': 'Milano',
        'paese': 'IT',
        'geohash': 'u0nd9',
        'quartiere': 'Brera',
        'zonaCambiataIl': 'ORA',
        'aggiornatoIl': 'ORA',
      });
    });

    test('quartiere solo dalla posizione e con l\'interruttore acceso', () {
      expect(
        datiImpostaZona(posizione, 'ORA', mostraQuartiere: false)['quartiere'],
        isNull,
      );
      expect(
        datiImpostaZona(manuale, 'ORA', mostraQuartiere: true)['quartiere'],
        isNull,
      );
    });

    test('datiTogliZona: tutto a null, zonaCambiataIl invariato (RR6)', () {
      expect(datiTogliZona('ORA'), {
        'citta': null,
        'paese': null,
        'geohash': null,
        'quartiere': null,
        'aggiornatoIl': 'ORA',
      });
    });
  });

  test('datiCittaManuale: solo cittaManuale e aggiornatoIl', () {
    expect(datiCittaManuale(true, 'ORA'), {
      'cittaManuale': true,
      'aggiornatoIl': 'ORA',
    });
  });

  group('traduciErroreProfilo', () {
    test('rete e timeout -> nessunaRete; permission-denied -> sconosciuto', () {
      expect(
        traduciErroreProfilo(
          'x',
          FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
        ),
        ErroreProfilo.nessunaRete,
      );
      expect(
        traduciErroreProfilo(
          'x',
          FirebaseException(
            plugin: 'firebase_storage',
            code: 'retry-limit-exceeded',
          ),
        ),
        ErroreProfilo.nessunaRete,
      );
      expect(
        traduciErroreProfilo('x', TimeoutException('t')),
        ErroreProfilo.nessunaRete,
      );
      expect(
        traduciErroreProfilo(
          'x',
          FirebaseException(
            plugin: 'cloud_firestore',
            code: 'permission-denied',
          ),
        ),
        ErroreProfilo.sconosciuto,
      );
      expect(
        traduciErroreProfilo('x', StateError('?')),
        ErroreProfilo.sconosciuto,
      );
    });

    test(
      'eseguiProtettoProfilo: timeout -> EccezioneProfilo(nessunaRete)',
      () async {
        await expectLater(
          eseguiProtettoProfilo(
            'lenta',
            () => Completer<void>().future,
            timeout: const Duration(milliseconds: 10),
          ),
          throwsA(
            isA<EccezioneProfilo>().having(
              (e) => e.errore,
              'e',
              ErroreProfilo.nessunaRete,
            ),
          ),
        );
      },
    );
  });

  test('percorso della foto fisso', () {
    expect(percorsoFoto('abc'), 'profili/abc/foto.jpg');
  });

  group('luogoDaPlacemark (§4.3)', () {
    test('locality, in mancanza subAdministrativeArea; paese maiuscolo; vuoti -> null', () {
      final a = luogoDaPlacemark(
        geo.Placemark(
          locality: 'Milano',
          subLocality: 'Brera',
          subAdministrativeArea: 'Città Metropolitana di Milano',
          isoCountryCode: 'it',
        ),
      );
      expect(a.citta, 'Milano');
      expect(a.quartiere, 'Brera');
      expect(a.paese, 'IT');
      final b = luogoDaPlacemark(
        geo.Placemark(
          locality: ' ',
          subLocality: '',
          subAdministrativeArea: 'Sondrio',
        ),
      );
      expect(b.citta, 'Sondrio');
      expect(b.quartiere, isNull);
      expect(b.paese, isNull);
    });
  });
}
