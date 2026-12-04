// SEC-014: la funzione `cellaEventoNellAreaDiRicerca` di firestore.rules
// riscritta in Dart (stessa aritmetica), per controllare che TUTTE le celle
// di 4 caratteri che il telefono chiede (celleEventiEntroRaggio, 25 km) siano
// ammesse dalle regole, qualunque sia il punto di partenza dentro la cella
// dell'area di ricerca, e che una città lontana sia negata.
// Scritto dallo sviluppatore insieme alla regola (branch fix/P5-sicurezza).

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/celle_eventi.dart';
import 'package:popi/core/geo/geohash.dart';

/// Tabella `bitGeohash()` delle regole: [3 bit, 2 bit] per simbolo.
List<int> _bit(String c) {
  const alfabeto = '0123456789bcdefghjkmnpqrstuvwxyz';
  final v = alfabeto.indexOf(c);
  return [
    ((v >> 4) & 1) * 4 + ((v >> 2) & 1) * 2 + (v & 1),
    ((v >> 3) & 1) * 2 + ((v >> 1) & 1),
  ];
}

/// `indiciCella(g)` delle regole (cella di 5 caratteri).
List<int> _indici5(String g) {
  final a = _bit(g[0]), b = _bit(g[1]), c = _bit(g[2]);
  final d = _bit(g[3]), e = _bit(g[4]);
  return [
    a[0] * 1024 + b[1] * 256 + c[0] * 32 + d[1] * 8 + e[0],
    a[1] * 1024 + b[0] * 128 + c[1] * 32 + d[0] * 4 + e[1],
  ];
}

/// `coseno` e `distanzaQuadra` delle regole.
double _coseno(double x) {
  final x2 = x * x;
  return 1 -
      x2 / 2 * (1 - x2 / 12 * (1 - x2 / 30 * (1 - x2 / 56 * (1 - x2 / 90))));
}

double _distanzaQuadra(List<int> i, List<int> j) {
  const passo = 180.0 / 4096;
  const kmPerGrado = 111.19492664455873;
  final dc = (i[0] - j[0]).abs();
  final colonne = dc > 4096 ? 8192 - dc : dc;
  final latMedia =
      ((i[1] + j[1] + 1) / 2.0 * passo - 90) * 0.017453292519943295;
  final dy = (i[1] - j[1]) * passo * kmPerGrado;
  final dx = colonne * passo * kmPerGrado * _coseno(latMedia);
  return dx * dx + dy * dy;
}

/// `cellaEventoNellAreaDiRicerca(g4)` con centro = [area] (5 caratteri).
bool _ammessa(String g4, String area) {
  final a = _bit(g4[0]), b = _bit(g4[1]), c = _bit(g4[2]), d = _bit(g4[3]);
  final col0 = a[0] * 1024 + b[1] * 256 + c[0] * 32 + d[1] * 8;
  final riga0 = a[1] * 1024 + b[0] * 128 + c[1] * 32 + d[0] * 4;
  final centro = _indici5(area);
  final col = centro[0] < col0
      ? col0
      : (centro[0] > col0 + 7 ? col0 + 7 : centro[0]);
  final riga = centro[1] < riga0
      ? riga0
      : (centro[1] > riga0 + 3 ? riga0 + 3 : centro[1]);
  return _distanzaQuadra([col, riga], centro) <= 33 * 33;
}

void main() {
  test('gli indici della tabella coincidono con il geohash di 5 caratteri', () {
    // Il centro della cella ricavato dagli indici è il centro vero.
    for (final g in ['u0nd9', 'sr2yk', 'sqc8x', 'u0m4p']) {
      final i = _indici5(g);
      final centro = centroGeohash(g);
      expect(
        (i[0] + 0.5) * 360 / 8192 - 180,
        closeTo(centro.longitudine, 1e-9),
      );
      expect((i[1] + 0.5) * 180 / 4096 - 90, closeTo(centro.latitudine, 1e-9));
    }
  });

  test('tutte le celle chieste dal telefono sono ammesse dalle regole', () {
    final casuale = math.Random(7);
    // Punti di partenza in tutta Italia (lat 36–47, lng 6–19).
    for (var n = 0; n < 2000; n++) {
      final partenza = Punto(
        36 + casuale.nextDouble() * 11,
        6 + casuale.nextDouble() * 13,
      );
      final area = codificaGeohash(partenza, 5);
      for (final g4 in celleEventiEntroRaggio(partenza, 25)) {
        expect(
          _ammessa(g4, area),
          isTrue,
          reason: 'partenza $partenza, area $area, cella $g4',
        );
      }
    }
  });

  test('una cella lontana è negata (Palermo da Milano, Roma da Milano)', () {
    expect(_ammessa('sqc8', 'u0nd9'), isFalse);
    expect(_ammessa('sr2y', 'u0nd9'), isFalse);
    expect(_ammessa('u0nd', 'u0nd9'), isTrue);
  });

  test('l\'area ammessa resta limitata (nessuna cella oltre 40 km)', () {
    const area = 'u0nd9';
    final centro = centroGeohash(area);
    // Celle di 4 caratteri in un quadrato di circa 300 km intorno a Milano.
    for (var i = -8; i <= 8; i++) {
      for (var j = -8; j <= 8; j++) {
        final p = Punto(
          centro.latitudine + i * 180 / 1024,
          centro.longitudine + j * 360 / 1024,
        );
        final g4 = codificaGeohash(p, 4);
        if (!_ammessa(g4, area)) continue;
        final cella = cellaGeohash(g4);
        final vicino = distanzaDaRettangoloKm(centro, cella);
        expect(vicino, lessThan(40), reason: 'cella $g4 a $vicino km');
      }
    }
  });
}
