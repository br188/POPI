import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/bozza_profilo.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_campo_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/zona.dart';

import '../providers/finti_profilo.dart';

void main() {
  group('Profilo', () {
    test('toMap/fromMap: andata e ritorno con i 17 campi (§5.5 + zonaCambiataIl)', () {
      final p = profiloCompleto(fotoAggiornataIl: DateTime.utc(2026, 12, 1));
      expect(p.toMap().keys.toSet(), Profilo.campi.toSet());
      expect(Profilo.campi, hasLength(17));
      expect(Profilo.fromMap(p.toMap()), p);
      expect(p.haFoto, isTrue);
    });

    test('documento rotto: valori sicuri (non completo, non visibile, sospeso)', () {
      final p = Profilo.fromMap({'nomeVisualizzato': 3, 'figliNumero': 'due'});
      expect(p.completo, isFalse);
      expect(p.visibile, isFalse);
      expect(p.sospeso, isTrue);
      expect(p.nomeVisualizzato, '');
      expect(p.figliNumero, isNull);
      expect(p.interessi, isEmpty);
    });

    test('limite di 24 ore su nome e zona (§7.8)', () {
      final ieri = DateTime.utc(2026, 12, 1, 10);
      final p = profiloCompleto(identitaCambiataIl: ieri);
      expect(p.identitaBloccataFinoA(DateTime.utc(2026, 12, 2, 9)),
          DateTime.utc(2026, 12, 2, 10));
      expect(p.identitaBloccataFinoA(DateTime.utc(2026, 12, 2, 10)), isNull);
    });

    test('toString senza geohash (niente posizione nei log)', () {
      expect(profiloCompleto().toString(), isNot(contains('u0nd9')));
    });
  });

  group('DocumentoUtente.cittaManuale (§5.6)', () {
    test('facoltativo: assente nei documenti di M0, letto se bool', () {
      final m0 = DocumentoUtente.fromMap({});
      expect(m0.cittaManuale, isNull);
      expect(m0.toMap().containsKey('cittaManuale'), isFalse);
      final m1 = DocumentoUtente.fromMap({'cittaManuale': true});
      expect(m1.cittaManuale, isTrue);
      expect(DocumentoUtente.fromMap({'cittaManuale': 'sì'}).cittaManuale, isNull);
    });
  });

  group('BozzaProfilo', () {
    const zonaPosizione = Zona(
      citta: 'Milano',
      quartiere: 'Brera',
      paese: 'IT',
      geohash: 'u0nd9',
      origine: OrigineZona.posizione,
    );

    BozzaProfilo valida() => const BozzaProfilo(
          nome: '  Gian   Luca ',
          zona: zonaPosizione,
          interessi: ['bici'],
        );

    test('vuota: il primo errore è il nome', () {
      expect(const BozzaProfilo().primoErrore, ErroreCampoProfilo.nomeTroppoCorto);
      expect(const BozzaProfilo().dati(), isNull);
    });

    test('dati(): valori puliti; P5.0: la zona non serve e non si salva', () {
      final d = valida().dati()!;
      expect(d.nomeVisualizzato, 'Gian Luca');
      expect(d.visibile, isTrue);
      // Senza zona la bozza è comunque valida (citta-ricerca.md §3.6).
      const senzaZona = BozzaProfilo(nome: 'Luca', interessi: ['bici']);
      expect(senzaZona.valida, isTrue);
      expect(senzaZona.dati(), isNotNull);
      // Il quartiere resta calcolato per le schermate di M1, ma non è nei dati.
      expect(valida().quartiereDaSalvare, 'Brera');
      expect(valida().copia(mostraQuartiere: false).quartiereDaSalvare, isNull);
    });

    test('alternaInteresse: l\'undicesimo non si seleziona (CP3)', () {
      var b = const BozzaProfilo();
      for (final c in ['calcio', 'corsa', 'bici', 'escursioni', 'nuoto',
          'palestra', 'parchi', 'natura', 'cucina', 'viaggi']) {
        b = b.alternaInteresse(c)!;
      }
      expect(b.interessi, hasLength(10));
      expect(b.alternaInteresse('lettura'), isNull);
      expect(b.alternaInteresse('calcio')!.interessi, hasLength(9));
    });

    test('figli: salta svuota numero e fasce (CP4)', () {
      final b = const BozzaProfilo(figliNumero: 2).alternaFascia('3-5');
      expect(b.figliFasce, ['3-5']);
      expect(b.alternaFascia('18+').figliFasce, ['3-5']);
      final saltata = b.saltaFigli();
      expect(saltata.figliNumero, isNull);
      expect(saltata.figliFasce, isEmpty);
    });

    test('daProfilo: precompila la Modifica con origine dalla cittaManuale', () {
      final b = BozzaProfilo.daProfilo(profiloCompleto(), cittaManuale: true);
      expect(b.nome, 'Luca');
      expect(b.zona!.manuale, isTrue);
      expect(b.mostraQuartiere, isTrue);
      expect(b.quartiereDaSalvare, isNull); // a mano: niente quartiere
    });
  });
}
