// Contrasti WCAG AA dichiarati in docs/design/DESIGN-SYSTEM.md, calcolati
// dai colori reali del codice (tema A Focolare).

import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/theme/colori_app.dart';

double _lin(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _lum(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double contrasto(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  final temi = {
    'chiaro': (
      sfondo: ColoriApp.sfondo,
      superficie: ColoriApp.superficie,
      testo: ColoriApp.testo,
      testo2: ColoriApp.testoSecondario,
      primario: ColoriApp.primario,
      suPrimario: ColoriApp.suPrimario,
      bordo: ColoriApp.bordo,
      errore: ColoriApp.errore,
      successo: ColoriApp.successo,
      // valori dichiarati: testo, testo2, su primario, primario, bordo, errore
      doc: [14.8, 6.1, 6.1, 5.6, 3.7, 6.0],
    ),
    'scuro': (
      sfondo: ColoriApp.sfondoScuro,
      superficie: ColoriApp.superficieScuro,
      testo: ColoriApp.testoScuro,
      testo2: ColoriApp.testoSecondarioScuro,
      primario: ColoriApp.primarioScuro,
      suPrimario: ColoriApp.suPrimarioScuro,
      bordo: ColoriApp.bordoScuro,
      errore: ColoriApp.erroreScuro,
      successo: ColoriApp.successoScuro,
      doc: [15.2, 9.3, 7.8, 8.5, 5.9, 10.5],
    ),
  };

  for (final e in temi.entries) {
    final t = e.value;
    test(
      'Contrasti AA tema ${e.key}: testi >= 4,5 e bordi >= 3 sullo sfondo',
      () {
        expect(contrasto(t.testo, t.sfondo), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.testo2, t.sfondo), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.suPrimario, t.primario), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.primario, t.sfondo), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.bordo, t.sfondo), greaterThanOrEqualTo(3.0));
        expect(contrasto(t.errore, t.sfondo), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.successo, t.sfondo), greaterThanOrEqualTo(4.5));
      },
    );

    test(
      'Contrasti tema ${e.key}: coincidono con la tabella del design system',
      () {
        final calc = [
          contrasto(t.testo, t.sfondo),
          contrasto(t.testo2, t.sfondo),
          contrasto(t.suPrimario, t.primario),
          contrasto(t.primario, t.sfondo),
          contrasto(t.bordo, t.sfondo),
          contrasto(t.errore, t.sfondo),
        ];
        for (var i = 0; i < calc.length; i++) {
          expect(
            calc[i],
            closeTo(t.doc[i], 0.1),
            reason: 'colonna $i: ${calc[i]}',
          );
        }
      },
    );

    test(
      'Contrasti tema ${e.key}: testo e secondario leggibili su superficie',
      () {
        expect(contrasto(t.testo, t.superficie), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.testo2, t.superficie), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.errore, t.superficie), greaterThanOrEqualTo(4.5));
        expect(contrasto(t.bordo, t.superficie), greaterThanOrEqualTo(3.0));
      },
    );
  }
}
