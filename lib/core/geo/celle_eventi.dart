// Celle geohash di 4 caratteri per la ricerca degli eventi (eventi.md §4.2).
//
// A differenza di Papà vicini (celle di 5 caratteri scelte in base al CENTRO
// della cella), qui una cella entra nella query se il suo RETTANGOLO dista
// al più [raggioKm] dal punto di partenza: un evento sul bordo vicino di una
// cella grande (circa 20 × 28 km) non deve sfuggire. Il controllo preciso
// "entro 25 km" si fa poi sul telefono, evento per evento.
//
// Il luogo di un evento è PUBBLICO (parco, bar...): qui la precisione non è
// un problema di privacy. Il punto di partenza invece è sempre il centro del
// luogo attivo (un comune o una cella), mai una posizione GPS.

import 'dart:math' as math;

import 'geohash.dart';
import 'vicinanza.dart' show distanzaHaversineKm;

/// Lato di una cella di 4 caratteri: 20 bit, 10 di longitudine e 10 di
/// latitudine.
const double _latoLatitudine4 = 180 / 1024;
const double _latoLongitudine4 = 360 / 1024;

/// Distanza in km tra [punto] e il punto più vicino del rettangolo [cella]
/// (0 se [punto] è dentro). Approssimazione: si "schiaccia" il punto sul
/// rettangolo in gradi e si misura con l'haversine (più che sufficiente
/// per rettangoli di 20–30 km).
double distanzaDaRettangoloKm(Punto punto, CellaGeohash cella) {
  final lat = punto.latitudine.clamp(cella.latMin, cella.latMax);
  final lng = punto.longitudine.clamp(cella.lngMin, cella.lngMax);
  return distanzaHaversineKm(punto, Punto(lat, lng));
}

/// Le celle di [precisione] caratteri (4 per gli eventi) il cui rettangolo
/// dista al più [raggioKm] da [centro], in ordine alfabetico.
///
/// Riferimento (CE9): dal centro della cella `u0nd9` (45.461426, 9.206543)
/// con 25 km sono 8: `u0n3`, `u0n6`, `u0n7`, `u0n9`, `u0nd`, `u0ne`, `u0nf`,
/// `u0ng`.
///
/// Solo la precisione 4 è supportata (lancia [ArgumentError] con le altre).
List<String> celleEventiEntroRaggio(
  Punto centro,
  int raggioKm, {
  int precisione = 4,
}) {
  if (precisione != 4) {
    throw ArgumentError.value(precisione, 'precisione', 'solo 4');
  }
  // Quante righe e colonne di celle esplorare intorno al centro: un grado
  // di latitudine è circa 111 km; uno di longitudine 111 km × cos(lat).
  final kmLat = 111.0 * _latoLatitudine4;
  final coseno = math.max(0.05, math.cos(centro.latitudine * math.pi / 180));
  final kmLng = 111.0 * _latoLongitudine4 * coseno;
  final righe = (raggioKm / kmLat).ceil() + 1;
  final colonne = (raggioKm / kmLng).ceil() + 1;

  final trovate = <String>{};
  for (var i = -righe; i <= righe; i++) {
    final lat = centro.latitudine + i * _latoLatitudine4;
    if (lat < -90 || lat > 90) continue;
    for (var j = -colonne; j <= colonne; j++) {
      var lng = centro.longitudine + j * _latoLongitudine4;
      // Riporta la longitudine in [-180, 180].
      if (lng > 180) lng -= 360;
      if (lng < -180) lng += 360;
      final codice = codificaGeohash(Punto(lat, lng), precisione);
      if (trovate.contains(codice)) continue;
      if (distanzaDaRettangoloKm(centro, cellaGeohash(codice)) <= raggioKm) {
        trovate.add(codice);
      }
    }
  }
  return trovate.toList()..sort();
}
