import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/services/servizio_foto.dart';

import '../providers/finti_profilo.dart';

/// Immagine di prova 1200 × 800 con EXIF (anche GPS e orientamento).
Uint8List immagineConGps() {
  final sorgente = img.Image(width: 1200, height: 800);
  img.fill(sorgente, color: img.ColorRgb8(200, 100, 50));
  sorgente.exif.imageIfd['Make'] = 'FotocameraDiProva';
  sorgente.exif.gpsIfd['GPSLatitudeRef'] = img.IfdValueAscii('N');
  sorgente.exif.gpsIfd['GPSLatitude'] = img.IfdValueRational(45, 1);
  sorgente.exif.gpsIfd['GPSLongitudeRef'] = img.IfdValueAscii('E');
  sorgente.exif.gpsIfd['GPSLongitude'] = img.IfdValueRational(9, 1);
  return img.encodeJpg(sorgente);
}

/// `true` se il JPEG contiene un segmento APP1 (dove sta l'EXIF).
bool haSegmentoApp1(Uint8List jpeg) {
  for (var i = 0; i < jpeg.length - 1; i++) {
    if (jpeg[i] == 0xFF && jpeg[i + 1] == 0xE1) return true;
  }
  return false;
}

void main() {
  test(
    'la sorgente di prova contiene davvero EXIF con GPS (controllo del test)',
    () {
      final sorgente = immagineConGps();
      expect(haSegmentoApp1(sorgente), isTrue);
      expect(img.decodeJpg(sorgente)!.exif.gpsIfd.isEmpty, isFalse);
    },
  );

  test('CP20: JPEG 512 × 512 senza blocco EXIF e sotto 1 MB', () {
    final risultato = elaboraFoto(immagineConGps());
    final decodificata = img.decodeJpg(risultato)!;
    expect(decodificata.width, 512);
    expect(decodificata.height, 512);
    expect(decodificata.exif.isEmpty, isTrue);
    expect(haSegmentoApp1(risultato), isFalse);
    expect(String.fromCharCodes(risultato), isNot(contains('Exif')));
    expect(
      String.fromCharCodes(risultato),
      isNot(contains('FotocameraDiProva')),
    );
    expect(risultato.lengthInBytes, lessThan(1024 * 1024));
  });

  test('anche da PNG verticale: ritaglio quadrato 512', () {
    final png = img.encodePng(img.Image(width: 300, height: 900));
    final d = img.decodeJpg(elaboraFoto(png))!;
    expect((d.width, d.height), (512, 512));
  });

  test('file non immagine -> immagineNonValida', () {
    expect(
      () => elaboraFoto(Uint8List.fromList(List.filled(100, 7))),
      throwsA(
        isA<EccezioneProfilo>().having(
          (e) => e.errore,
          'errore',
          ErroreProfilo.immagineNonValida,
        ),
      ),
    );
  });

  group('ServizioFoto', () {
    test('annullato -> null; scelta -> foto elaborata', () async {
      final selettore = SelettoreImmaginiFinto();
      final servizio = ServizioFoto(selettore, elabora: (b) async => b);
      expect(await servizio.scegliEdElabora(SorgenteFoto.galleria), isNull);
      selettore.byte = Uint8List.fromList([1, 2, 3]);
      expect(await servizio.scegliEdElabora(SorgenteFoto.fotocamera), [
        1,
        2,
        3,
      ]);
      expect(selettore.sorgenti, [
        SorgenteFoto.galleria,
        SorgenteFoto.fotocamera,
      ]);
    });

    test('permesso negato passa così com\'è; errore di elaborazione -> immagineNonValida', () async {
      final negato = ServizioFoto(
        SelettoreImmaginiFinto(errore: ErroreProfilo.permessoFotoNegato),
      );
      await expectLater(
        negato.scegliEdElabora(SorgenteFoto.fotocamera),
        throwsA(
          isA<EccezioneProfilo>().having(
            (e) => e.errore,
            'e',
            ErroreProfilo.permessoFotoNegato,
          ),
        ),
      );
      final rotto = ServizioFoto(
        SelettoreImmaginiFinto(byte: Uint8List(1)),
        elabora: (_) async => throw StateError('x'),
      );
      await expectLater(
        rotto.scegliEdElabora(SorgenteFoto.galleria),
        throwsA(
          isA<EccezioneProfilo>().having(
            (e) => e.errore,
            'e',
            ErroreProfilo.immagineNonValida,
          ),
        ),
      );
    });
  });
}
