import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/validazione/validatori_accesso.dart';
import 'package:popi/models/errore_campo.dart';

void main() {
  group('pulisciEmail', () {
    test('toglie spazi e porta in minuscolo (CA5)', () {
      expect(pulisciEmail('  Papa@Esempio.IT '), 'papa@esempio.it');
    });
  });

  group('validaEmail', () {
    test('vuota o solo spazi', () {
      expect(validaEmail(''), ErroreCampo.emailVuota);
      expect(validaEmail('   '), ErroreCampo.emailVuota);
      expect(validaEmail(null), ErroreCampo.emailVuota);
    });

    test('formati non validi', () {
      for (final email in [
        'papa',
        'papa@',
        'papa@esempio',
        '@esempio.it',
        'pa pa@esempio.it',
        'papa@@esempio.it',
        'papa@esempio.i',
      ]) {
        expect(validaEmail(email), ErroreCampo.emailNonValida, reason: email);
      }
    });

    test('oltre 254 caratteri', () {
      final lunga = '${'a' * 250}@esempio.it';
      expect(validaEmail(lunga), ErroreCampo.emailNonValida);
    });

    test('valide, anche con spazi e maiuscole', () {
      expect(validaEmail('papa@esempio.it'), isNull);
      expect(validaEmail('  Mario.Rossi+popi@posta.esempio.com '), isNull);
    });
  });

  group('validaPasswordNuova', () {
    test('vuota', () {
      expect(validaPasswordNuova(''), ErroreCampo.passwordVuota);
    });

    test('non conforme: corta, senza cifre, senza lettere', () {
      expect(validaPasswordNuova('abc123'), ErroreCampo.passwordNonConforme);
      expect(validaPasswordNuova('abcdefgh'), ErroreCampo.passwordNonConforme);
      expect(validaPasswordNuova('12345678'), ErroreCampo.passwordNonConforme);
    });

    test('limiti di lunghezza 8 e 128', () {
      expect(validaPasswordNuova('abcdefg1'), isNull);
      expect(validaPasswordNuova('a1${'x' * 126}'), isNull);
      expect(
        validaPasswordNuova('a1${'x' * 127}'),
        ErroreCampo.passwordTroppoLunga,
      );
    });

    test('lettere accentate contano come lettere', () {
      expect(validaPasswordNuova('èèèèèèè1'), isNull);
    });
  });

  test('validaPasswordAccesso: basta che non sia vuota', () {
    expect(validaPasswordAccesso(''), ErroreCampo.passwordVuota);
    expect(validaPasswordAccesso('x'), isNull);
  });

  test('validaConfermaPassword', () {
    expect(validaConfermaPassword('abcdefg1', 'abcdefg1'), isNull);
    expect(
      validaConfermaPassword('abcdefg1', 'abcdefg2'),
      ErroreCampo.passwordDiverse,
    );
    expect(validaConfermaPassword('abcdefg1', ''), ErroreCampo.passwordDiverse);
  });

  test('caselle 18+ e consensi', () {
    expect(validaMaggiorenne(true), isNull);
    expect(validaMaggiorenne(false), ErroreCampo.maggiorenneMancante);
    expect(validaMaggiorenne(null), ErroreCampo.maggiorenneMancante);
    expect(validaConsensi(true), isNull);
    expect(validaConsensi(false), ErroreCampo.consensiMancanti);
  });
}
