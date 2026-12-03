// Test delle funzioni pure di vicinanza (papa-vicini.md §4.2, §5, §12.1):
// CV1 (celle per raggio) e CV2 (distanza tra centri e fascia).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/core/geo/vicinanza.dart';

void main() {
  const mia = 'u0nd9'; // Milano, cella di riferimento di §12.1

  group('CV2: distanza tra centri e fascia (§12.1)', () {
    for (final (cella, km, fascia) in <(String, double, FasciaDistanza?)>[
      ('u0nd9', 0.000, FasciaDistanza.entro5),
      ('u0ndd', 3.427, FasciaDistanza.entro5),
      ('u0ndc', 4.886, FasciaDistanza.entro5),
      ('u0ndf', 5.968, FasciaDistanza.da5a10),
      ('u0ne1', 9.773, FasciaDistanza.da5a10),
      ('u0nds', 10.282, FasciaDistanza.da10a25),
      ('u0nf8', 23.991, FasciaDistanza.da10a25),
      ('u0nf9', 27.419, null),
    ]) {
      test('$cella: d = $km km, fascia ${fascia?.name}', () {
        expect(distanzaTraCelleKm(mia, cella), closeTo(km, 0.01));
        expect(fasciaTraCelle(mia, cella), fascia);
      });
    }

    test('la distanza è simmetrica', () {
      expect(
        distanzaTraCelleKm('u0nf8', mia),
        closeTo(distanzaTraCelleKm(mia, 'u0nf8'), 1e-9),
      );
    });

    test('soglie delle fasce: 5 e 10 esclusi a sinistra, 25 incluso', () {
      expect(fasciaPerDistanza(0), FasciaDistanza.entro5);
      expect(fasciaPerDistanza(4.999), FasciaDistanza.entro5);
      expect(fasciaPerDistanza(5), FasciaDistanza.da5a10);
      expect(fasciaPerDistanza(9.999), FasciaDistanza.da5a10);
      expect(fasciaPerDistanza(10), FasciaDistanza.da10a25);
      expect(fasciaPerDistanza(25), FasciaDistanza.da10a25);
      expect(fasciaPerDistanza(25.001), isNull);
      expect(fasciaPerDistanza(-1), isNull);
      expect(fasciaPerDistanza(double.nan), isNull);
    });

    test('cella non valida: nessuna fascia, nessuna eccezione', () {
      expect(fasciaTraCelle(mia, 'aaaaa'), isNull);
      expect(fasciaTraCelle('', mia), isNull);
    });
  });

  group('CV1: celle entro il raggio', () {
    List<String> tutte(int raggio) =>
        celleEntroRaggio(mia, raggio).values.expand((c) => c).toList();

    for (final (raggio, attese) in [(5, 5), (10, 17), (25, 117)]) {
      test(
        '$raggio km da u0nd9 → $attese celle, 5 caratteri, nessuna ripetizione',
        () {
          final celle = tutte(raggio);
          expect(celle, hasLength(attese));
          expect(celle.toSet(), hasLength(attese));
          expect(celle.every(formatoGeohash(5).hasMatch), isTrue);
          expect(celle, contains(mia));
        },
      );
    }

    test('25 km contiene u0nf8 ma non u0nf9', () {
      expect(tutte(25), contains('u0nf8'));
      expect(tutte(25), isNot(contains('u0nf9')));
    });

    test('ogni cella è nella fascia giusta e nelle fasce del raggio', () {
      for (final raggio in [5, 10, 25]) {
        final perFascia = celleEntroRaggio(mia, raggio);
        expect(
          perFascia.keys.toList(),
          fascePerRaggio(raggio).where(perFascia.containsKey),
        );
        perFascia.forEach((fascia, celle) {
          for (final c in celle) {
            expect(fasciaTraCelle(mia, c), fascia, reason: c);
          }
        });
      }
    });

    test('a 25 km le fasce hanno 5, 12 e 100 celle (§4.3)', () {
      final perFascia = celleEntroRaggio(mia, 25);
      expect(perFascia[FasciaDistanza.entro5], hasLength(5));
      expect(perFascia[FasciaDistanza.da5a10], hasLength(12));
      expect(perFascia[FasciaDistanza.da10a25], hasLength(100));
    });

    test('la stessa cella è la prima (distanza 0)', () {
      expect(celleEntroRaggio(mia, 10)[FasciaDistanza.entro5]!.first, mia);
    });

    test('raggio non ammesso vale 10; cella non valida lancia', () {
      expect(tutte(7), hasLength(17));
      expect(() => celleEntroRaggio('u0nd', 10), throwsFormatException);
      expect(() => celleEntroRaggio('u0nda', 10), throwsFormatException);
    });

    test('a 37,5° e 46,5° N il numero di celle a 25 km varia poco', () {
      final sud = codificaGeohash(const Punto(37.5, 15.0), 5);
      final nord = codificaGeohash(const Punto(46.5, 11.0), 5);
      final nSud = celleEntroRaggio(sud, 25).values.expand((c) => c).length;
      final nNord = celleEntroRaggio(nord, 25).values.expand((c) => c).length;
      expect(nSud, inInclusiveRange(100, 125));
      expect(nNord, inInclusiveRange(100, 125));
    });

    test('vicino all\'antimeridiano le celle passano dall\'altra parte', () {
      final cella = codificaGeohash(const Punto(10, 179.99), 5);
      final celle = celleEntroRaggio(
        cella,
        25,
      ).values.expand((c) => c).toList();
      expect(celle.toSet(), hasLength(celle.length));
      expect(celle.any((c) => centroGeohash(c).longitudine < 0), isTrue);
    });
  });

  group('Piano delle query (§4.3, CV5)', () {
    test(
      '25 km: gruppi da 5, 12, 24, 24, 24, 24, 4 celle, una fascia ciascuno',
      () {
        final piano = pianoQuery(mia, 25);
        expect(
          [for (final g in piano) g.celle.length],
          [5, 12, 24, 24, 24, 24, 4],
        );
        expect(
          [for (final g in piano) g.fascia],
          [
            FasciaDistanza.entro5,
            FasciaDistanza.da5a10,
            FasciaDistanza.da10a25,
            FasciaDistanza.da10a25,
            FasciaDistanza.da10a25,
            FasciaDistanza.da10a25,
            FasciaDistanza.da10a25,
          ],
        );
        for (final g in piano) {
          expect(g.celle.length, lessThanOrEqualTo(24));
          for (final c in g.celle) {
            expect(fasciaTraCelle(mia, c), g.fascia);
          }
        }
      },
    );

    test('5 km: un gruppo; 10 km: due gruppi', () {
      expect(pianoQuery(mia, 5), hasLength(1));
      expect(pianoQuery(mia, 10), hasLength(2));
    });
  });

  test('raggioNormalizzato: solo 5, 10, 25; il resto vale 10', () {
    expect(raggioNormalizzato(5), 5);
    expect(raggioNormalizzato(25), 25);
    for (final v in [null, 2, 7, 50, 0, -5, '10', 10.5, 10.0]) {
      expect(raggioNormalizzato(v), 10, reason: '$v');
    }
  });
}
