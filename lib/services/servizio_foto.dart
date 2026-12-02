// Foto del profilo (profilo.md §5.2): scelta con `image_picker` ed
// elaborazione sul dispositivo con il pacchetto `image`.

import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show PlatformException;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';

/// Da dove scegliere la foto.
enum SorgenteFoto { fotocamera, galleria }

/// Selettore di immagini del sistema (fotocamera o galleria).
///
/// Interfaccia astratta: l'app usa [ImagePickerSelettore], i test un finto
/// (override di `selettoreImmaginiProvider`).
abstract interface class SelettoreImmagini {
  /// Byte del file scelto, oppure `null` se il papà annulla.
  /// Lancia `EccezioneProfilo(permessoFotoNegato)` o `(immagineNonValida)`.
  Future<Uint8List?> scegli(SorgenteFoto sorgente);
}

/// Implementazione con `image_picker`. Il permesso del sistema viene chiesto
/// dal plugin solo ora, al tocco su "Scatta una foto"/"Scegli dalla galleria".
class ImagePickerSelettore implements SelettoreImmagini {
  ImagePickerSelettore([ImagePicker? picker]) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> scegli(SorgenteFoto sorgente) async {
    try {
      final file = await _picker.pickImage(
        source: sorgente == SorgenteFoto.fotocamera
            ? ImageSource.camera
            : ImageSource.gallery,
        // Limiti larghi: riducono la memoria e su iOS fanno convertire HEIC
        // in JPEG dal sistema. L'elaborazione vera (512 px) viene dopo.
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 95,
        // iOS: non chiede l'accesso completo alla libreria foto.
        requestFullMetadata: false,
      );
      if (file == null) return null;
      if (await file.length() > CostantiProfilo.fotoSorgenteMassimaByte) {
        throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
      }
      return await file.readAsBytes();
    } on EccezioneProfilo {
      rethrow;
    } on PlatformException catch (e) {
      developer.log('scegli foto: ${e.code}', name: 'popi.foto');
      if (e.code.contains('access_denied') || e.code.contains('permission')) {
        throw const EccezioneProfilo(ErroreProfilo.permessoFotoNegato);
      }
      throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
    } catch (e) {
      developer.log('scegli foto: ${e.runtimeType}', name: 'popi.foto');
      throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
    }
  }
}

/// Elabora la foto (§5.2), funzione pura e sincrona:
/// 1. decodifica (JPEG, PNG, WebP, GIF, BMP, TIFF);
/// 2. applica l'orientamento EXIF ai pixel (altrimenti, tolti i metadati,
///    la foto potrebbe risultare ruotata);
/// 3. ritaglio quadrato centrato e riduzione a 512 × 512;
/// 4. ricodifica JPEG qualità 85 SENZA metadati (EXIF, GPS, profilo colore).
///
/// Lancia `EccezioneProfilo(immagineNonValida)` se il file non è
/// un'immagine leggibile o è troppo grande.
Uint8List elaboraFoto(Uint8List sorgente) {
  if (sorgente.lengthInBytes > CostantiProfilo.fotoSorgenteMassimaByte) {
    throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
  }
  final img.Image? originale;
  try {
    originale = img.decodeImage(sorgente);
  } catch (_) {
    throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
  }
  if (originale == null || originale.width == 0 || originale.height == 0) {
    throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
  }

  final dritta = img.bakeOrientation(originale);
  final lato = dritta.width < dritta.height ? dritta.width : dritta.height;
  final quadrata = img.copyCrop(
    dritta,
    x: (dritta.width - lato) ~/ 2,
    y: (dritta.height - lato) ~/ 2,
    width: lato,
    height: lato,
  );
  final ridotta = img.copyResize(
    quadrata,
    width: CostantiProfilo.fotoLato,
    height: CostantiProfilo.fotoLato,
    interpolation: img.Interpolation.average,
  );

  // Togliamo TUTTI i metadati prima della codifica: l'encoder JPEG scrive
  // il blocco EXIF se l'immagine ne ha uno.
  ridotta.exif = img.ExifData();
  ridotta.iccProfile = null;
  ridotta.textData = null;

  final jpeg = img.encodeJpg(ridotta, quality: CostantiProfilo.fotoQualita);
  if (jpeg.lengthInBytes >= CostantiProfilo.fotoCaricataMassimaByte) {
    throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
  }
  return jpeg;
}

/// Sceglie e elabora una foto.
class ServizioFoto {
  ServizioFoto(this._selettore, {Future<Uint8List> Function(Uint8List)? elabora})
      : _elabora = elabora ?? _elaboraInBackground;

  final SelettoreImmagini _selettore;
  final Future<Uint8List> Function(Uint8List) _elabora;

  /// L'elaborazione è pesante: su Android e iOS gira in un isolate separato
  /// (`compute`) per non bloccare l'interfaccia.
  static Future<Uint8List> _elaboraInBackground(Uint8List sorgente) =>
      compute(elaboraFoto, sorgente);

  /// Foto pronta da caricare (JPEG 512 × 512 senza EXIF), oppure `null` se
  /// il papà annulla. Lancia solo [EccezioneProfilo].
  Future<Uint8List?> scegliEdElabora(SorgenteFoto sorgente) async {
    final sorgenteByte = await _selettore.scegli(sorgente);
    if (sorgenteByte == null) return null;
    try {
      return await _elabora(sorgenteByte);
    } on EccezioneProfilo {
      rethrow;
    } catch (e) {
      developer.log('elaboraFoto: ${e.runtimeType}', name: 'popi.foto');
      throw const EccezioneProfilo(ErroreProfilo.immagineNonValida);
    }
  }
}
