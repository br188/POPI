// Elenco dei comuni (citta-ricerca.md §5.3): ricerca, ordine, omonimi, comune
// più vicino. Unitari dello sviluppatore (P5.0a); i criteri CR3, CR4 li
// riprova il tester in P5.0b.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/comune.dart';
import 'package:popi/services/elenco_comuni.dart';

import '../providers/finti_citta.dart';

void main() {
  group('normalizzaNomeComune', () {
    test('minuscole, senza accenti, apostrofi come spazi', () {
      expect(normalizzaNomeComune("Sant'Agata de' Goti"), 'sant agata de goti');
      expect(normalizzaNomeComune('Forlì'), 'forli');
      expect(normalizzaNomeComune('  Bolzano/Bozen '), 'bolzano bozen');
    });
  });

  group('ricerca sull\'elenco di prova', () {
    final elenco = ElencoComuni(comuniDiProva);

    List<String> nomi(String testo) => [
      for (final c in elenco.cerca(testo)) c.nomeConProvincia,
    ];

    test('CR3: "rom" -> Roma (RM) per primo, poi gli altri', () {
      expect(nomi('rom').first, 'Roma (RM)');
      expect(nomi('rom'), contains('Romano di Lombardia (BG)'));
    });

    test('CR3: "forli" trova Forlì; "sant agata", "santagata" e "sant\'agata" uguali', () {
      expect(nomi('forli'), ['Forlì (FC)']);
      final a = nomi('sant agata');
      expect(a, hasLength(2));
      expect(nomi('santagata'), a);
      expect(nomi("sant'agata"), a);
    });

    test('una parola successiva: "giovanni" trova Sesto San Giovanni; "bozen" Bolzano', () {
      expect(nomi('giovanni'), ['Sesto San Giovanni (MI)']);
      expect(nomi('bozen'), ['Bolzano/Bozen (BZ)']);
    });

    test('prima chi inizia con il testo, poi chi ha una parola che inizia', () {
      // "mi": Milano inizia; "Sant'Agata di Militello" ha una parola.
      expect(nomi('mi'), ['Milano (MI)', "Sant'Agata di Militello (ME)"]);
    });

    test('CR3: 1 carattere -> nessun risultato; al massimo 8', () {
      expect(elenco.cerca('r'), isEmpty);
      expect(elenco.cerca(' '), isEmpty);
      expect(elenco.cerca('a', massimo: 8), isEmpty);
      final tanti = ElencoComuni([
        for (var i = 0; i < 20; i++)
          Comune(
            codice: '$i'.padLeft(6, '0'),
            nome: 'Paese $i',
            provincia: 'XX',
            punto: const Punto(45, 9),
            abitanti: i,
          ),
      ]);
      expect(tanti.cerca('paese'), hasLength(8));
    });

    test('CR4: omonimi con sigle diverse; haOmonimi', () {
      expect(nomi('calliano'), containsAll(['Calliano (TN)', 'Calliano (AT)']));
      final calliano = elenco.perCodice('022035')!;
      expect(elenco.haOmonimi(calliano), isTrue);
      expect(elenco.haOmonimi(elenco.perCodice('058091')!), isFalse);
    });

    test('perCodice e perNome (anche una forma del bilingue)', () {
      expect(elenco.perCodice('015146')!.nome, 'Milano');
      expect(elenco.perCodice('999999'), isNull);
      expect(
        elenco.perNome('Bolzano', vicinoA: const Punto(46.5, 11.3))!.codice,
        '021008',
      );
      expect(
        elenco.perNome('Calliano', vicinoA: const Punto(45.9, 11.1))!.provincia,
        'TN',
      );
    });

    test('piuVicino: dal centro della cella u0nd9 è Milano', () {
      final v = elenco.piuVicino(centroGeohash('u0nd9'))!;
      expect(v.comune.nome, 'Milano');
      expect(v.km, lessThan(3));
    });
  });

  group('asset vero (assets/comuni/comuni_it.json)', () {
    late ElencoComuni elenco;
    setUpAll(() {
      elenco = ElencoComuni.daJson(
        File('assets/comuni/comuni_it.json').readAsStringSync(),
      );
    });

    test('circa 7900 comuni, codici unici di 6 cifre, tutti in Italia', () {
      expect(elenco.lunghezza, greaterThan(7800));
      expect(elenco.perCodice('015146')!.nome, 'Milano');
      expect(elenco.perCodice('058091')!.provincia, 'RM');
    });

    test(
      'CR3 sull\'elenco vero: "rom" -> Roma (RM) primo; "forli" -> Forlì',
      () {
        expect(elenco.cerca('rom').first.nomeConProvincia, 'Roma (RM)');
        expect(elenco.cerca('forli').first.nome, 'Forlì');
        expect(elenco.cerca('sant agata'), isNotEmpty);
        expect(
          elenco
              .cerca('sant agata')
              .every((c) => c.nome.startsWith("Sant'Agata")),
          isTrue,
        );
      },
    );

    test('CR10: la posizione di riferimento cade nella cella u0nd9 e il comune è Milano', () {
      expect(codificaGeohash(const Punto(45.4642035, 9.189982), 5), 'u0nd9');
      expect(elenco.piuVicino(centroGeohash('u0nd9'))!.comune.nome, 'Milano');
    });

    test('CR18: il geohash 5 del centro di Milano dell\'elenco è u0nd9', () {
      expect(codificaGeohash(elenco.perCodice('015146')!.punto, 5), 'u0nd9');
    });
  });
}
