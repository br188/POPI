import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/versioni_consensi.dart';

void main() {
  final data = DateTime.utc(2026, 12, 2, 10, 30);

  DocumentoUtente esempio({
    bool maggiorenne = true,
    String informativa = VersioniConsensi.informativa,
    String termini = VersioniConsensi.termini,
  }) =>
      DocumentoUtente(
        maggiorenne: maggiorenne,
        maggiorenneDichiaratoIl: data,
        informativaVersione: informativa,
        informativaAccettataIl: data,
        terminiVersione: termini,
        terminiAccettatiIl: data,
        creatoIl: data,
        aggiornatoIl: data,
      );

  group('DocumentoUtente toMap/fromMap', () {
    test('andata e ritorno conserva tutti i valori', () {
      final originale = esempio();
      expect(DocumentoUtente.fromMap(originale.toMap()), originale);
    });

    test('toMap contiene esattamente gli 8 campi di modello-dati §3 e niente email', () {
      final mappa = esempio().toMap();
      expect(mappa.keys.toSet(), DocumentoUtente.campi.toSet());
      expect(mappa.length, 8);
      expect(mappa.containsKey('email'), isFalse);
    });

    test('date mancanti (scrittura in attesa del server) diventano null', () {
      final mappa = esempio().toMap()
        ..[DocumentoUtente.campoCreatoIl] = null
        ..[DocumentoUtente.campoAggiornatoIl] = 'non una data';
      final doc = DocumentoUtente.fromMap(mappa);
      expect(doc.creatoIl, isNull);
      expect(doc.aggiornatoIl, isNull);
      expect(doc.consensiCorrenti, isTrue);
    });

    test('campi mancanti o di tipo sbagliato danno valori sicuri', () {
      final doc = DocumentoUtente.fromMap({'maggiorenne': 'sì'});
      expect(doc.maggiorenne, isFalse);
      expect(doc.informativaVersione, '');
      expect(doc.terminiVersione, '');
      expect(doc.consensiCorrenti, isFalse);
    });
  });

  group('consensiCorrenti', () {
    test('vero con versioni correnti e maggiorenne', () {
      expect(esempio().consensiCorrenti, isTrue);
    });

    test('falso con informativa di versione diversa', () {
      expect(esempio(informativa: '2025-01').consensiCorrenti, isFalse);
    });

    test('falso con termini di versione diversa', () {
      expect(esempio(termini: '2025-01').consensiCorrenti, isFalse);
    });

    test('falso se maggiorenne è false', () {
      expect(esempio(maggiorenne: false).consensiCorrenti, isFalse);
    });
  });

  test('versioni correnti come da specifica', () {
    // M3-M4 (sicurezza.md §8.3): nuova versione dell'informativa.
    expect(VersioniConsensi.informativa, '2027-02-eventi-mappe-provvisoria');
    expect(VersioniConsensi.termini, '2026-12-provvisori');
  });
}
