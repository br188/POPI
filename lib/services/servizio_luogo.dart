import '../core/geo/geohash.dart';

/// Un luogo trovato con la geocodifica della piattaforma (eventi.md §4.4).
class LuogoTrovato {
  const LuogoTrovato({
    required this.punto,
    required this.paese,
    this.nome = '',
    this.indirizzo = '',
    this.comune = '',
  });

  /// Coordinate del luogo (già arrotondate a 5 decimali).
  final Punto punto;

  /// Codice ISO del paese (`IT`...). Gli eventi si creano solo in Italia.
  final String paese;

  /// Nome del luogo se la piattaforma lo dà (es. "Parco Sempione").
  final String nome;

  /// Via e numero ("Piazza Sempione 1"), può essere vuoto.
  final String indirizzo;

  /// Comune ("Milano"), può essere vuoto.
  final String comune;

  bool get inItalia => paese == 'IT';

  /// Niente coordinate né indirizzi nei log (§7.6).
  @override
  String toString() => 'LuogoTrovato($paese)';
}

/// Ricerca del luogo pubblico nella creazione dell'evento (§3.3 passo Dove,
/// §4.4): geocodifica della piattaforma (gratuita, senza chiavi), solo al
/// tocco di "Cerca", MAI la posizione GPS del telefono.
///
/// Errori: lancia solo `EccezioneEventi` (`nessunaRete` o `sconosciuto`).
abstract interface class ServizioLuogo {
  /// Fino a 5 luoghi IN ITALIA per [testo] (gli altri si scartano). Lista
  /// vuota: "Nessun luogo trovato. Sposta il segnaposto sulla mappa."
  Future<List<LuogoTrovato>> cerca(String testo);

  /// Geocodifica inversa del segnaposto: indirizzo e comune proposti
  /// (modificabili). `null` se la piattaforma non risponde nulla.
  Future<LuogoTrovato?> indirizzoDi(Punto punto);
}
