// BUG-009 / SEC-009: il client carica solo JPEG ricodificati senza EXIF.

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:popi/services/servizio_foto.dart';

import 'servizio_foto_test.dart' show immagineConGps;

void main() {
  test('la foto prodotta da elaboraFoto è pronta', () {
    expect(fotoPronta(elaboraFoto(immagineConGps())), isTrue);
    final png = img.encodePng(img.Image(width: 300, height: 900));
    expect(fotoPronta(elaboraFoto(png)), isTrue);
  });

  test('JPEG originale con EXIF e GPS: non pronta', () {
    expect(fotoPronta(immagineConGps()), isFalse);
  });

  test('HTML, PNG, vuoto, troncato: non pronti', () {
    final html = Uint8List.fromList(
      utf8.encode('<html><script>alert(1)</script></html>'),
    );
    expect(fotoPronta(html), isFalse);
    final png = img.encodePng(img.Image(width: 10, height: 10));
    expect(fotoPronta(png), isFalse);
    expect(fotoPronta(Uint8List(0)), isFalse);
    final buona = elaboraFoto(immagineConGps());
    expect(
      fotoPronta(Uint8List.sublistView(buona, 0, buona.length - 10)),
      isFalse,
    );
  });

  test(
    'HTML con intestazione JPEG finta ma senza dati immagine: non pronto',
    () {
      final finto = Uint8List.fromList([
        0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x04, 0x00, 0x00, // APP0 vuoto
        ...utf8.encode('<script>x</script>'),
        0xFF, 0xD9,
      ]);
      expect(fotoPronta(finto), isFalse);
    },
  );

  test('oltre il limite di 1 MB: non pronta', () {
    final grande = Uint8List(1024 * 1024)
      ..[0] = 0xFF
      ..[1] = 0xD8
      ..[2] = 0xFF;
    expect(fotoPronta(grande), isFalse);
  });
}
