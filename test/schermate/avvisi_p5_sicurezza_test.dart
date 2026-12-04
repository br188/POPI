// Test dei testi nuovi P5 (SEC-013, SEC-016, SEC-019, SEC-020).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/testi/testi_eventi.dart';
import 'package:popi/core/testi/testi_legali.dart';
import 'package:popi/core/testi/testi_sicurezza.dart';

void main() {
  test('avvisi di visibilità e luogo pubblico', () {
    expect(
      TestiEventi.avvisoVisibilitaEvento,
      contains('anche a chi hai bloccato'),
    );
    expect(
      TestiEventi.avvisoLuogoPubblico,
      startsWith('Indica un luogo pubblico'),
    );
    expect(TestiEventi.civicoTesto, contains('numero civico'));
  });

  test('il foglio del blocco avvisa dell\'evento in comune', () {
    expect(
      TestiSicurezza.bloccaTesto('Marco'),
      contains('Se partecipate allo stesso evento potreste vedervi'),
    );
  });

  test('informativa: "Apri in Mappe" e cache di 7 giorni', () {
    expect(TestiLegali.informativa, contains('"Apri in Mappe"'));
    expect(TestiLegali.informativa, contains('al massimo 7 giorni'));
  });
}
