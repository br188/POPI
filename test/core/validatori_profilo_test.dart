import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/validazione/validatori_profilo.dart';
import 'package:popi/models/costanti_profilo.dart';
import 'package:popi/models/errore_campo_profilo.dart';
import 'package:popi/models/zona.dart';

void main() {
  group('nome (§5.1, CP2, CP41)', () {
    test(
      'pulizia: "  Gian   Luca  " -> "Gian Luca", a capo e controllo tolti',
      () {
        expect(pulisciNome('  Gian   Luca  '), 'Gian Luca');
        expect(pulisciNome('Gian\nLuca\t'), 'Gian Luca');
        expect(pulisciNome('Lu\u0007ca'), 'Luca');
      },
    );

    test('lunghezze 2–30 contate in caratteri Unicode', () {
      expect(validaNome(''), ErroreCampoProfilo.nomeTroppoCorto);
      expect(validaNome(' L '), ErroreCampoProfilo.nomeTroppoCorto);
      expect(validaNome('Lu'), isNull);
      expect(validaNome('a' * 30), isNull);
      expect(validaNome('a' * 31), ErroreCampoProfilo.nomeTroppoLungo);
      expect(validaNome('Nicolò'), isNull);
      expect(validaNome('ò' * 30), isNull); // 30 caratteri, 60 byte
    });

    test('rifiutati: email, link, 6+ cifre, nessuna lettera', () {
      for (final no in [
        'mario.rossi@mail.it',
        'www.sito.it',
        'HTTP sito',
        '3331234567',
        'Luca 123456',
        '---',
        '12 34',
      ]) {
        expect(validaNome(no), ErroreCampoProfilo.nomeNonAmmesso, reason: no);
      }
    });

    test('accettati: lettere di altri alfabeti, 5 cifre, trattini', () {
      for (final si in ['Łukasz', 'José-María', 'Papà 12345', 'Ζήσης', 'Ян']) {
        expect(validaNome(si), isNull, reason: si);
      }
    });
  });

  group('presentazione (§5.1)', () {
    test('vuota va bene, oltre 300 no', () {
      expect(validaPresentazione(''), isNull);
      expect(validaPresentazione('a' * 300), isNull);
      expect(
        validaPresentazione('a' * 301),
        ErroreCampoProfilo.presentazioneTroppoLunga,
      );
    });

    test('stessi divieti del nome, anche dopo un a capo', () {
      for (final no in [
        'scrivimi a mario@mail.it',
        'vedi\nhttps://x.it',
        'chiama 3331234567',
        'WWW.x.it',
      ]) {
        expect(
          validaPresentazione(no),
          ErroreCampoProfilo.presentazioneNonAmmessa,
          reason: no,
        );
      }
      expect(validaPresentazione('Due figli,\nmi piace la bici.'), isNull);
    });
  });

  group('interessi e figli (§5.3, §5.4)', () {
    test('interessi: 1–10, in lista, senza ripetizioni', () {
      expect(validaInteressi([]), ErroreCampoProfilo.interessiNessuno);
      expect(validaInteressi(['calcio']), isNull);
      expect(
        validaInteressi(CostantiProfilo.interessi.take(10).toList()),
        isNull,
      );
      expect(
        validaInteressi(CostantiProfilo.interessi.take(11).toList()),
        ErroreCampoProfilo.interessiTroppi,
      );
      expect(validaInteressi(['golf']), ErroreCampoProfilo.interessiNonValidi);
      expect(
        validaInteressi(['bici', 'bici']),
        ErroreCampoProfilo.interessiNonValidi,
      );
    });

    test('figli: null o 0–10; fasce in lista senza ripetizioni', () {
      expect(validaFigliNumero(null), isNull);
      expect(validaFigliNumero(0), isNull);
      expect(validaFigliNumero(10), isNull);
      expect(validaFigliNumero(11), ErroreCampoProfilo.figliNonValidi);
      expect(validaFigliNumero(-1), ErroreCampoProfilo.figliNonValidi);
      expect(validaFasce([]), isNull);
      expect(validaFasce(CostantiProfilo.fasceFigli), isNull);
      expect(validaFasce(['18+']), ErroreCampoProfilo.fasceNonValide);
      expect(validaFasce(['0-2', '0-2']), ErroreCampoProfilo.fasceNonValide);
    });

    test('20 interessi e 6 fasce come da specifica', () {
      expect(CostantiProfilo.interessi.toSet(), hasLength(20));
      expect(CostantiProfilo.fasceFigli, [
        'inArrivo',
        '0-2',
        '3-5',
        '6-10',
        '11-14',
        '15-17',
      ]);
    });
  });

  group('zona e paese (§5.5)', () {
    Zona zona({
      String citta = 'Milano',
      String paese = 'IT',
      String gh = 'u0nd9',
    }) => Zona(
      citta: citta,
      paese: paese,
      geohash: gh,
      origine: OrigineZona.manuale,
    );

    test('paese: due lettere maiuscole, qualsiasi paese', () {
      expect(paeseValido('IT'), isTrue);
      expect(paeseValido('FR'), isTrue);
      for (final no in ['it', 'I', 'ITA', 'I1', '']) {
        expect(paeseValido(no), isFalse, reason: no);
      }
    });

    test('zona valida e non valida', () {
      expect(validaZona(zona()), isNull);
      expect(validaZona(zona(paese: 'FR')), isNull);
      expect(validaZona(null), ErroreCampoProfilo.zonaNonValida);
      expect(validaZona(zona(citta: '')), ErroreCampoProfilo.zonaNonValida);
      expect(
        validaZona(zona(citta: 'a' * 61)),
        ErroreCampoProfilo.zonaNonValida,
      );
      expect(validaZona(zona(gh: 'u0nd9h')), ErroreCampoProfilo.zonaNonValida);
      expect(validaZona(zona(gh: 'u0nda')), ErroreCampoProfilo.zonaNonValida);
      expect(validaZona(zona(paese: 'it')), ErroreCampoProfilo.zonaNonValida);
    });
  });
}
