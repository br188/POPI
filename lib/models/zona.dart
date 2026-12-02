/// Da dove viene la zona del profilo.
enum OrigineZona {
  /// Dalla posizione del telefono ("Usa la mia posizione").
  posizione,

  /// Scelta a mano dalla ricerca ("Inserisco la città a mano").
  manuale,
}

/// La zona di un papà (profilo.md §4): città, quartiere, paese e geohash di
/// 5 caratteri. Non contiene MAI coordinate: è già arrotondata.
///
/// Si usa sia per la zona ricavata dalla posizione sia per i risultati della
/// ricerca a mano (in quel caso [provincia] serve a mostrare "Comune (Provincia)").
class Zona {
  const Zona({
    required this.citta,
    required this.paese,
    required this.geohash,
    required this.origine,
    this.quartiere,
    this.provincia,
  });

  /// Nome del comune (1–60 caratteri).
  final String citta;

  /// Quartiere ricavato dal geocoder (`null` se non disponibile o a mano).
  /// Si salva solo se il papà lascia acceso "Mostra il mio quartiere".
  final String? quartiere;

  /// Solo per l'interfaccia (es. "Milano (MI)" o "Città Metropolitana di
  /// Milano", dipende dal geocoder): non si salva.
  final String? provincia;

  /// Codice ISO 3166-1 alfa-2 maiuscolo.
  final String paese;

  /// Geohash di 5 caratteri: l'unico dato di posizione salvato.
  final String geohash;

  final OrigineZona origine;

  /// `true` se la zona è stata scelta a mano (campo privato `utenti.cittaManuale`).
  bool get manuale => origine == OrigineZona.manuale;

  @override
  bool operator ==(Object other) =>
      other is Zona &&
      other.citta == citta &&
      other.quartiere == quartiere &&
      other.provincia == provincia &&
      other.paese == paese &&
      other.geohash == geohash &&
      other.origine == origine;

  @override
  int get hashCode =>
      Object.hash(citta, quartiere, provincia, paese, geohash, origine);

  /// Niente geohash nel testo, per non farlo finire nei log.
  @override
  String toString() => 'Zona($citta, $quartiere, $paese, ${origine.name})';
}
