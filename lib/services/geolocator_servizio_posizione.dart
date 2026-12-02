import 'package:geolocator/geolocator.dart';

import '../core/geo/geohash.dart';
import 'servizio_posizione.dart';

/// Implementazione di [ServizioPosizione] con il pacchetto `geolocator`.
///
/// - precisione `LocationAccuracy.low` (Android: posizione approssimativa,
///   basta `ACCESS_COARSE_LOCATION`);
/// - una sola lettura con `getCurrentPosition` (MAI `getPositionStream`);
/// - nessun log delle coordinate.
class GeolocatorServizioPosizione implements ServizioPosizione {
  const GeolocatorServizioPosizione();

  @override
  Future<bool> serviziAttivi() => Geolocator.isLocationServiceEnabled();

  @override
  Future<PermessoPosizione> statoPermesso() async =>
      _converti(await Geolocator.checkPermission());

  @override
  Future<PermessoPosizione> richiediPermesso() async =>
      _converti(await Geolocator.requestPermission());

  @override
  Future<Punto> leggiUnaVolta({required Duration attesa}) async {
    final posizione = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: attesa,
      ),
    ).timeout(attesa); // doppia protezione: alcune piattaforme ignorano timeLimit
    return Punto(posizione.latitude, posizione.longitude);
  }

  @override
  Future<bool> apriImpostazioniApp() => Geolocator.openAppSettings();

  @override
  Future<bool> apriImpostazioniPosizione() => Geolocator.openLocationSettings();

  static PermessoPosizione _converti(LocationPermission permesso) {
    return switch (permesso) {
      LocationPermission.always ||
      LocationPermission.whileInUse =>
        PermessoPosizione.concesso,
      LocationPermission.deniedForever => PermessoPosizione.negatoPerSempre,
      // denied e unableToDetermine (web prima della richiesta): si può chiedere.
      _ => PermessoPosizione.daChiedere,
    };
  }
}
