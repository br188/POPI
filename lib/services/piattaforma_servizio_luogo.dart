import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart' as geo;

import '../core/geo/geohash.dart';
import '../models/costanti_eventi.dart';
import '../models/errore_eventi.dart';
import '../models/evento.dart' show arrotondaLuogo;
import 'servizio_luogo.dart';

/// [ServizioLuogo] con il geocoder del sistema operativo (pacchetto
/// `geocoding`, già nel progetto). Il testo cercato e le coordinate del
/// luogo scelto escono dal telefono verso il fornitore del sistema
/// operativo: va scritto nell'informativa (§4.4).
class PiattaformaServizioLuogo implements ServizioLuogo {
  PiattaformaServizioLuogo();

  geo.Geocoding? _geocoding;

  geo.Geocoding get _g =>
      _geocoding ??= geo.Geocoding(locale: const Locale('it', 'IT'));

  @override
  Future<List<LuogoTrovato>> cerca(String testo) => _protetto('cerca', () async {
    final posizioni = await _g.locationFromAddress(testo);
    final luoghi = <LuogoTrovato>[];
    // Se ne leggono un po' di più: quelli fuori dall'Italia si scartano.
    for (final p in posizioni.take(CostantiEventi.risultatiLuogoMassimi * 2)) {
      final punto = arrotondaLuogo(Punto(p.latitude, p.longitude));
      final segnaposti = await _g.placemarkFromCoordinates(
        punto.latitudine,
        punto.longitudine,
      );
      if (segnaposti.isEmpty) continue;
      final luogo = luogoDaSegnaposto(segnaposti.first, punto);
      if (luogo.inItalia) luoghi.add(luogo);
      if (luoghi.length >= CostantiEventi.risultatiLuogoMassimi) break;
    }
    return luoghi;
  }, seVuoto: const []);

  @override
  Future<LuogoTrovato?> indirizzoDi(Punto punto) =>
      _protetto('indirizzoDi', () async {
        final p = arrotondaLuogo(punto);
        final segnaposti = await _g.placemarkFromCoordinates(
          p.latitudine,
          p.longitudine,
        );
        return segnaposti.isEmpty
            ? null
            : luogoDaSegnaposto(segnaposti.first, p);
      }, seVuoto: null);

  Future<T> _protetto<T>(
    String nome,
    Future<T> Function() operazione, {
    required T seVuoto,
  }) async {
    try {
      return await operazione().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      developer.log('$nome: timeout', name: 'popi.eventi');
      throw const EccezioneEventi(ErroreEventi.nessunaRete);
    } on PlatformException catch (e) {
      developer.log('$nome fallita: ${e.code}', name: 'popi.eventi');
      final codice = e.code.toUpperCase();
      if (codice.contains('NOT_FOUND') || codice.contains('NO_RESULT')) {
        return seVuoto;
      }
      if (codice.contains('IO') || codice.contains('NETWORK')) {
        throw const EccezioneEventi(ErroreEventi.nessunaRete);
      }
      throw const EccezioneEventi(ErroreEventi.sconosciuto);
    } catch (e) {
      developer.log('$nome fallita: ${e.runtimeType}', name: 'popi.eventi');
      throw const EccezioneEventi(ErroreEventi.sconosciuto);
    }
  }
}

/// Da un segnaposto della piattaforma a [LuogoTrovato] (funzione pura).
LuogoTrovato luogoDaSegnaposto(geo.Placemark p, Punto punto) {
  String pulito(String? s) => s?.trim() ?? '';
  final via = pulito(p.thoroughfare);
  final civico = pulito(p.subThoroughfare);
  final indirizzo = via.isEmpty
      ? pulito(p.street)
      : (civico.isEmpty ? via : '$via $civico');
  final nome = pulito(p.name);
  return LuogoTrovato(
    punto: punto,
    paese: pulito(p.isoCountryCode).toUpperCase(),
    // Il "nome" della piattaforma spesso ripete via o civico: si propone
    // solo se dice qualcosa di diverso.
    nome: nome == indirizzo || nome == civico || nome == via ? '' : nome,
    indirizzo: indirizzo,
    comune: pulito(p.locality).isEmpty
        ? pulito(p.subAdministrativeArea)
        : pulito(p.locality),
  );
}
