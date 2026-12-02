import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:geocoding/geocoding.dart' as geo;

import '../core/geo/geohash.dart';
import '../models/errore_profilo.dart';
import 'servizio_geocodifica.dart';

/// Implementazione di [ServizioGeocodifica] con il pacchetto `geocoding`.
///
/// Nota: sul web il pacchetto non ha un'implementazione; ogni chiamata
/// fallisce con `EccezioneProfilo(sconosciuto)` (la build web serve solo a
/// verificare la compilazione).
class PiattaformaServizioGeocodifica implements ServizioGeocodifica {
  PiattaformaServizioGeocodifica({this.risultatiMassimi = 5});

  /// Quanti risultati della geocodifica diretta trasformare in luoghi
  /// (ognuno richiede una geocodifica inversa).
  final int risultatiMassimi;

  geo.Geocoding? _geocoding;

  // Creato al primo uso, così l'app si avvia anche dove il plugin manca.
  geo.Geocoding get _g =>
      _geocoding ??= geo.Geocoding(locale: const Locale('it', 'IT'));

  @override
  Future<LuogoGeocodificato?> inversa(Punto centroCella) {
    return _protetto('inversa', () async {
      final risultati = await _g.placemarkFromCoordinates(
        centroCella.latitudine,
        centroCella.longitudine,
      );
      if (risultati.isEmpty) return null;
      return luogoDaPlacemark(risultati.first);
    }, seVuoto: null);
  }

  @override
  Future<List<LuogoGeocodificato>> diretta(String testo) {
    return _protetto('diretta', () async {
      final posizioni = await _g.locationFromAddress(testo);
      final luoghi = <LuogoGeocodificato>[];
      for (final p in posizioni.take(risultatiMassimi)) {
        final punto = Punto(p.latitude, p.longitude);
        final segnaposti =
            await _g.placemarkFromCoordinates(p.latitude, p.longitude);
        if (segnaposti.isEmpty) continue;
        luoghi.add(luogoDaPlacemark(segnaposti.first, punto: punto));
      }
      return luoghi;
    }, seVuoto: const []);
  }

  /// Esegue [operazione] traducendo gli errori del plugin:
  /// - nessun risultato → [seVuoto];
  /// - errori di rete o timeout → `nessunaRete`;
  /// - tutto il resto → `sconosciuto` (dettaglio nel log, MAI le coordinate).
  Future<T> _protetto<T>(
    String nome,
    Future<T> Function() operazione, {
    required T seVuoto,
  }) async {
    try {
      return await operazione().timeout(const Duration(seconds: 15));
    } on TimeoutException {
      developer.log('$nome: timeout', name: 'popi.zona');
      throw const EccezioneProfilo(ErroreProfilo.nessunaRete);
    } on PlatformException catch (e) {
      developer.log('$nome fallita: ${e.code}', name: 'popi.zona');
      final codice = e.code.toUpperCase();
      if (codice.contains('NOT_FOUND') || codice.contains('NO_RESULT')) {
        return seVuoto;
      }
      if (codice.contains('IO') || codice.contains('NETWORK')) {
        throw const EccezioneProfilo(ErroreProfilo.nessunaRete);
      }
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    } catch (e) {
      developer.log('$nome fallita: ${e.runtimeType}', name: 'popi.zona');
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    }
  }
}

/// Trasforma un `Placemark` del plugin in [LuogoGeocodificato] (§4.3):
/// città = `locality`, in mancanza `subAdministrativeArea`; quartiere =
/// `subLocality`; paese = `isoCountryCode` in maiuscolo. Stringhe vuote → `null`.
LuogoGeocodificato luogoDaPlacemark(geo.Placemark p, {Punto? punto}) {
  String? pulito(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }

  return LuogoGeocodificato(
    citta: pulito(p.locality) ?? pulito(p.subAdministrativeArea),
    quartiere: pulito(p.subLocality),
    provincia: pulito(p.subAdministrativeArea),
    paese: pulito(p.isoCountryCode)?.toUpperCase(),
    punto: punto,
  );
}
