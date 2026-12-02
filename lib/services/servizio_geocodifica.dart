import '../core/geo/geohash.dart';

/// Un luogo restituito dal geocoder (profilo.md §4.3–4.4).
class LuogoGeocodificato {
  const LuogoGeocodificato({
    this.citta,
    this.quartiere,
    this.provincia,
    this.paese,
    this.punto,
  });

  /// Comune (`locality`, in mancanza `subAdministrativeArea`).
  final String? citta;

  /// Quartiere (`subLocality`), può mancare.
  final String? quartiere;

  /// Provincia o area amministrativa (`subAdministrativeArea`), solo da mostrare.
  final String? provincia;

  /// Codice ISO 3166-1 alfa-2 (`isoCountryCode`).
  final String? paese;

  /// Solo nella geocodifica DIRETTA: il punto del comune trovato (il suo
  /// centro secondo il geocoder, non la posizione del papà).
  final Punto? punto;

  @override
  String toString() => 'LuogoGeocodificato($citta, $quartiere, $paese)';
}

/// Geocodifica con il geocoder del sistema operativo (Google su Android,
/// Apple su iOS).
///
/// Interfaccia astratta: l'app usa [PiattaformaServizioGeocodifica], i test un
/// finto (override di `servizioGeocodificaProvider`). Il filtro dei paesi
/// della ricerca a mano NON è qui ma in `ServizioZona` (costante unica).
///
/// Errori: lancia solo `EccezioneProfilo` (`nessunaRete` o `sconosciuto`).
abstract interface class ServizioGeocodifica {
  /// Geocodifica inversa. [centroCella] deve essere il CENTRO della cella
  /// geohash di 6 caratteri, mai la posizione letta. `null` se nessun risultato.
  Future<LuogoGeocodificato?> inversa(Punto centroCella);

  /// Geocodifica diretta di un testo (ricerca della città a mano).
  /// Ogni risultato ha [LuogoGeocodificato.punto]. Lista vuota se nessun risultato.
  Future<List<LuogoGeocodificato>> diretta(String testo);
}
