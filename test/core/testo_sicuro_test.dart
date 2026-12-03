// Test unitari dei controlli sui testi liberi (BUG-010) e della loro
// coerenza con le regole di Firestore.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/validazione/testo_sicuro.dart';
import 'package:popi/core/validazione/validatori_profilo.dart';
import 'package:popi/models/errore_campo_profilo.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/models/validatori_contatti_chat.dart';

/// Ricava dalle regole il testo dell'espressione costruita dalla funzione
/// [nome] (le parti `'...' + '...'`), già con i `\\` ridotti a `\`.
String _espressioneDelleRegole(String nome) {
  final regole = File('firestore.rules').readAsStringSync();
  final inizio = regole.indexOf('function $nome(');
  final fine = regole.indexOf(');\n    }', inizio);
  final corpo = regole.substring(inizio, fine);
  final parti = RegExp(r"'((?:[^'\\]|\\.)*)'").allMatches(corpo);
  return parti.map((m) => m.group(1)!).join().replaceAll(r'\\', r'\');
}

/// Converte un'espressione RE2 delle regole in una RegExp di Dart:
/// `\x{HHHH}` diventa `\u{HHHH}`, i flag `(?si)` diventano opzioni.
RegExp _comeDart(String re2) {
  var sorgente = re2.replaceAllMapped(
    RegExp(r'\\x\{([0-9A-Fa-f]+)\}'),
    (m) => '\\u{${m.group(1)}}',
  );
  final insensibile = sorgente.startsWith('(?si)');
  sorgente = sorgente.replaceFirst(RegExp(r'^\(\?si?\)'), '');
  return RegExp(
    '^$sorgente\$',
    dotAll: true,
    unicode: true,
    caseSensitive: !insensibile,
  );
}

void main() {
  group('caratteri vietati (controllo, bidi, invisibili)', () {
    const vietati = <String, String>{
      'NUL': 'a\u0000b',
      'BEL': 'a\u0007b',
      'tabulazione': 'a\tb',
      'ritorno carrello': 'a\rb',
      'DEL': 'a\u007Fb',
      'C1': 'a\u0085b',
      'trattino morbido': 'a\u00ADb',
      'ALM': 'a\u061Cb',
      'zero width space': 'a\u200Bb',
      'LRM': 'a\u200Eb',
      'RLM': 'a\u200Fb',
      'LRE': 'a\u202Ab',
      'RLO': 'a\u202Eb',
      'word joiner': 'a\u2060b',
      'LRI': 'a\u2066b',
      'PDI': 'a\u2069b',
      'riempitivo hangul': 'a\u3164b',
      'BOM': 'a\uFEFFb',
      'annotazione': 'a\uFFF9b',
    };
    for (final e in vietati.entries) {
      test('${e.key}: trovato e tolto', () {
        expect(contieneCaratteriVietati(e.value), isTrue);
        expect(togliCaratteriVietati(e.value), 'ab');
      });
    }

    test('ammessi: a capo, accenti, alfabeti, emoji composte con ZWJ', () {
      for (final ok in [
        'riga 1\nriga 2',
        'Nicolò è qui',
        'Ζήσης Ян Łukasz',
        'Papa \u{1F468}\u200D\u{1F469}\u200D\u{1F467}',
        'a\u200Cb', // ZWNJ, usato in persiano
        '\u2764\uFE0F',
      ]) {
        expect(contieneCaratteriVietati(ok), isFalse, reason: ok);
        expect(togliCaratteriVietati(ok), ok);
      }
    });
  });

  group('contatti espliciti e camuffati', () {
    const vietati = [
      'mario@gmail.com',
      'www.sito.it',
      'HTTP://x.it',
      'chiamami 3331234567',
      'mario chiocciola gmail punto com',
      'mario (at) gmail dot com',
      'mario [at] gmail',
      'tre tre tre 1 2 3 4 5 6 7',
      'scrivimi 333 123 45 67',
      'zero tre tre tre uno due tre',
      'h t t p s : / / x . it',
      'sito dot it',
      'mario\uFF20gmail.com',
      'mario\uFE6Bgmail.com',
      '\uFF48\uFF54\uFF54\uFF50://x.it',
      '\uFF37\uFF37\uFF37.x.it',
      '\uFF13\uFF13\uFF13\uFF11\uFF12\uFF13\uFF14\uFF15\uFF16\uFF17',
      '333-123-4567',
      '(333) 123.4567',
      'w w w punto sito punto it',
      'Scrivimi al 333\u00A0123\u00A04567',
    ];
    for (final v in vietati) {
      test('rifiutato: "$v"', () {
        expect(contieneContattoOCamuffato(v), isTrue);
        expect(contieneContenutoVietato(v), isTrue);
      });
    }

    const ammessi = [
      'Papà di 2 bimbi (3 e 5 anni), amo la bici <3',
      'Sei un papà? Treno, trekking e 12345 idee',
      'Abito in via Roma 12, nato nel 1980',
      'Mi piace il punto di vista dei bimbi',
      'Ho tre figli: uno di 2, due di 4',
      'Quattro chiacchiere al parco',
      'Papà 12345',
    ];
    for (final a in ammessi) {
      test('ammesso: "$a"', () {
        expect(contieneContattoOCamuffato(a), isFalse);
      });
    }
  });

  group('HTML e contenuto visibile', () {
    test('tag HTML trovati, "<3" e "a < b" ammessi', () {
      for (final t in ['<script>', '</b>', '<img src=x>', '<!-- x -->']) {
        expect(contieneTagHtml(t), isTrue, reason: t);
      }
      for (final t in ['ti voglio bene <3', 'a < b', '3 > 2']) {
        expect(contieneTagHtml(t), isFalse, reason: t);
      }
    });

    test('contenuto visibile', () {
      expect(haContenutoVisibile('ciao'), isTrue);
      expect(haContenutoVisibile('\u{1F44D}'), isTrue);
      expect(haContenutoVisibile(' \u00A0\u200D\u200C\uFE0F '), isFalse);
      expect(haContenutoVisibile(''), isFalse);
    });
  });

  group('validatori che usano i controlli (BUG-010)', () {
    test('nome: invisibili e bidi tolti, HTML e a capo rifiutati o puliti', () {
      expect(pulisciNome('Ma\u200Brio\u202E'), 'Mario');
      expect(pulisciNome('Mario\tRossi'), 'Mario Rossi');
      expect(pulisciNome('Mario\nRossi'), 'Mario Rossi');
      expect(
        validaNome('<script>x</script>'),
        ErroreCampoProfilo.nomeNonAmmesso,
      );
      expect(validaNome('Mario > Luca'), ErroreCampoProfilo.nomeNonAmmesso);
      expect(
        validaNome('mario chiocciola x'),
        ErroreCampoProfilo.nomeNonAmmesso,
      );
      expect(validaNome('Ma\u200Brio'), isNull); // dopo la pulizia è "Mario"
    });

    test('presentazione: camuffamenti e HTML rifiutati, bidi tolto', () {
      expect(pulisciPresentazione('Ciao\u202E\nok\u0000'), 'Ciao\nok');
      expect(
        validaPresentazione('scrivimi 333 123 45 67'),
        ErroreCampoProfilo.presentazioneNonAmmessa,
      );
      expect(
        validaPresentazione('ciao <b>a</b>'),
        ErroreCampoProfilo.presentazioneNonAmmessa,
      );
      expect(validaPresentazione('amo la bici <3'), isNull);
    });

    test('saluto: pulito e controllato', () {
      expect(pulisciSaluto(' Ciao\u200B! '), 'Ciao!');
      expect(validaSaluto('333-123-4567'), ErroreSaluto.contenutoVietato);
      expect(validaSaluto('<a href=x>'), ErroreSaluto.contenutoVietato);
      expect(validaSaluto('a\u202Eb'), ErroreSaluto.contenutoVietato);
      expect(validaSaluto('Ciao, ci vediamo al parco?'), isNull);
    });

    test(
      'messaggio: invisibili tolti, solo invisibili = vuoto, link ammessi',
      () {
        expect(pulisciTestoMessaggio(' apri \u202Egnp.exe '), 'apri gnp.exe');
        expect(pulisciTestoMessaggio('\u200B\u200B'), '');
        expect(pulisciTestoMessaggio('\u200D\u200D'), '');
        expect(validaTestoMessaggio('\u200D'), ErroreTestoMessaggio.vuoto);
        expect(validaTestoMessaggio('a\u0000'), ErroreTestoMessaggio.vuoto);
        expect(validaTestoMessaggio('vedi http://x.it <b>'), isNull);
      },
    );

    test('nota di segnalazione: pulita, solo invisibili = vuota', () {
      expect(pulisciNotaSegnalazione(' a\u202Eb '), 'ab');
      expect(
        validaNotaSegnalazione('\u200B\u200B', MotivoSegnalazione.altro),
        ErroreNotaSegnalazione.vuotaConAltro,
      );
      expect(validaNotaSegnalazione('spam', MotivoSegnalazione.altro), isNull);
    });
  });

  group('coerenza con firestore.rules', () {
    test('caratteriVietati: stessa lista di code point (0..U+FFFF)', () {
      final regole = _comeDart(_espressioneDelleRegole('caratteriVietati'));
      final diversi = <String>[];
      for (var c = 0; c <= 0xFFFF; c++) {
        if (c >= 0xD800 && c <= 0xDFFF) continue; // metà di coppie surrogate
        final s = String.fromCharCode(c);
        if (regole.hasMatch(s) != contieneCaratteriVietati(s)) {
          diversi.add(c.toRadixString(16));
        }
      }
      expect(diversi, isEmpty);
    });

    test('contenutoVietato: stesso esito su esempi vietati e ammessi', () {
      final regole = _comeDart(_espressioneDelleRegole('contenutoVietato'));
      for (final t in [
        'mario@gmail.com',
        'mario chiocciola gmail punto com',
        'mario (at) gmail dot com',
        'tre tre tre 1 2 3 4 5 6 7',
        'scrivimi 333 123 45 67',
        'zero tre tre tre uno due tre',
        'h t t p s : / / x . it',
        'mario\uFF20gmail.com',
        '\uFF48\uFF54\uFF54\uFF50://x.it',
        '\uFF13\uFF13\uFF13\uFF11\uFF12\uFF13\uFF14\uFF15\uFF16\uFF17',
        '333-123-4567',
        'riga\nwww.x.it',
        'Papà di 2 bimbi (3 e 5 anni) <3',
        'Sei un papà? Treno e 12345 idee',
        'Mi piace il punto di vista',
        'Papà 12345',
      ]) {
        expect(regole.hasMatch(t), contieneContattoOCamuffato(t), reason: t);
      }
    });
  });

  group('chat dell\'evento: email e telefoni (P5.3)', () {
    test('email e numeri, anche camuffati, rifiutati', () {
      for (final t in [
        'mario@posta.it',
        'mario chiocciola posta',
        'mario (at) posta',
        '333 123 45 67',
        'tre tre tre uno due tre',
      ]) {
        expect(testoVietatoNellaChatEvento(t), isTrue, reason: t);
      }
    });
    test('link, orari e numeri corti ammessi', () {
      for (final t in [
        'https://www.comune.it/parco',
        'www.parco.it',
        'Alle 16:30, siamo in 12',
        'Ci vediamo al parco',
      ]) {
        expect(testoVietatoNellaChatEvento(t), isFalse, reason: t);
      }
    });
  });
}
