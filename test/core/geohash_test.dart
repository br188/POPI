import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';

void main() {
  const duomo = Punto(45.4642035, 9.189982);

  group('codificaGeohash (profilo.md §4.5)', () {
    test('Milano, piazza del Duomo: u0nd9h a 6 caratteri, u0nd9 a 5', () {
      expect(codificaGeohash(duomo, 6), 'u0nd9h');
      expect(codificaGeohash(duomo, 5), 'u0nd9');
    });

    test('il geohash di 5 è il prefisso di quello di 6', () {
      final r = Random(1);
      for (var i = 0; i < 50; i++) {
        final p = Punto(r.nextDouble() * 170 - 85, r.nextDouble() * 350 - 175);
        expect(codificaGeohash(p, 6).substring(0, 5), codificaGeohash(p, 5));
      }
    });

    test('valori noti di riferimento', () {
      expect(
        codificaGeohash(const Punto(57.64911, 10.40744), 11),
        'u4pruydqqvj',
      );
      expect(codificaGeohash(const Punto(0, 0), 5), 's0000');
    });

    test('coordinate o precisione fuori intervallo -> ArgumentError', () {
      expect(() => codificaGeohash(const Punto(91, 0), 5), throwsArgumentError);
      expect(
        () => codificaGeohash(const Punto(0, 181), 5),
        throwsArgumentError,
      );
      expect(() => codificaGeohash(duomo, 0), throwsArgumentError);
    });
  });

  group('cella e centro', () {
    test('centro di u0nd9h = 45.464172, 9.190063 (CP11)', () {
      final c = centroGeohash('u0nd9h');
      expect(c.latitudine, closeTo(45.464172, 1e-5));
      expect(c.longitudine, closeTo(9.190063, 1e-5));
    });

    test('centro di u0nd9 = 45.461426, 9.206543', () {
      final c = centroGeohash('u0nd9');
      expect(c.latitudine, closeTo(45.461426, 1e-5));
      expect(c.longitudine, closeTo(9.206543, 1e-5));
    });

    test('la cella contiene il punto di partenza e il suo centro ha lo stesso geohash', () {
      final r = Random(7);
      for (var i = 0; i < 50; i++) {
        final p = Punto(r.nextDouble() * 170 - 85, r.nextDouble() * 350 - 175);
        final g = codificaGeohash(p, 5);
        expect(cellaGeohash(g).contiene(p), isTrue);
        expect(codificaGeohash(centroGeohash(g), 5), g);
      }
    });

    test('carattere fuori alfabeto -> FormatException', () {
      expect(() => cellaGeohash('u0nda'), throwsFormatException);
    });
  });

  test('formatoGeohash: solo l\'alfabeto e la lunghezza giusta', () {
    final f = formatoGeohash(5);
    expect(f.hasMatch('u0nd9'), isTrue);
    for (final no in [
      'u0nd',
      'u0nd9h',
      'u0nda',
      'u0ndi',
      'u0ndl',
      'u0ndo',
      'U0ND9',
    ]) {
      expect(f.hasMatch(no), isFalse, reason: no);
    }
  });

  test('Punto non stampa le coordinate (niente coordinate nei log, CP19)', () {
    expect(duomo.toString(), isNot(contains('45')));
  });
}
