import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

/// Costanti della mappa: fornitore OpenFreeMap (DECISIONI 2026-12-03).
/// Nessuna chiave API, nessun account.
abstract final class CostantiMappa {
  /// Indirizzo dello stile "liberty" (tile vettoriali).
  static const String urlStile = 'https://tiles.openfreemap.org/styles/liberty';

  /// Attribuzione obbligatoria: va sempre mostrata sopra la mappa.
  static const String attribuzione =
      'OpenFreeMap © OpenMapTiles Dati © OpenStreetMap contributors';

  /// Tempo massimo di attesa per scaricare lo stile.
  static const Duration timeoutCaricamento = Duration(seconds: 15);
}

/// Funzione che scarica lo stile; sostituibile nei test.
typedef CaricatoreStile = Future<Style> Function();

/// Come si scarica lo stile in produzione (con StyleReader).
final caricatoreStileProvider = Provider<CaricatoreStile>(
  (ref) =>
      () => StyleReader(uri: CostantiMappa.urlStile).read(),
);

/// Stile della mappa, caricato una sola volta e tenuto in memoria.
///
/// Stati per la UI (`AsyncValue`): in caricamento, dati pronti, oppure
/// errore (rete assente, timeout, risposta non valida): in quel caso il
/// designer mostra un ripiego (es. segnaposto senza mappa). Per riprovare:
/// `ref.invalidate(stileMappaProvider)`. I tentativi automatici di Riverpod
/// sono disattivati: l'errore arriva subito alla schermata.
final stileMappaProvider = FutureProvider<Style>(retry: (_, _) => null, (ref) {
  final carica = ref.watch(caricatoreStileProvider);
  return carica().timeout(CostantiMappa.timeoutCaricamento);
});
