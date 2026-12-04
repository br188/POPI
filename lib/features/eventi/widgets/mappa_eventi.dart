import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

import '../../../core/geo/geohash.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/stile_mappa_provider.dart';

/// Costruisce il livello delle tessere vettoriali dato lo stile. In
/// produzione è `VectorTileLayer`; i test lo sostituiscono con un livello
/// vuoto perché il disegno vettoriale lascia timer attivi.
final costruttoreTessereProvider = Provider<Widget Function(Style stile)>(
  (ref) =>
      (stile) => VectorTileLayer(
        tileProviders: stile.providers,
        theme: stile.theme,
        sprites: stile.sprites,
        // SEC-017: tessere in cache al massimo 7 giorni (predefinito: 30).
        fileCacheTtl: const Duration(days: 7),
      ),
);

/// Un segnaposto sulla mappa: un luogo pubblico di un evento (mai un papà).
class SegnapostoEvento {
  const SegnapostoEvento({
    required this.id,
    required this.punto,
    required this.etichetta,
    this.selezionato = false,
    this.onTap,
  });

  final String id;
  final Punto punto;
  final String etichetta;
  final bool selezionato;
  final VoidCallback? onTap;
}

LatLng _latLng(Punto p) => LatLng(p.latitudine, p.longitudine);

/// Mappa degli eventi (eventi.md §3.2, §3.3) con tile vettoriali OpenFreeMap:
/// lo stile arriva da [stileMappaProvider]. Attribuzione sempre visibile,
/// nessun segnaposto dell'utente. Se lo stile non si carica mostra il
/// riquadro "Mappa non disponibile" con l'indirizzo e "Riprova".
class MappaEventi extends ConsumerStatefulWidget {
  const MappaEventi({
    super.key,
    required this.centro,
    this.zoom = 9.5,
    this.segnaposti = const [],
    this.interattiva = true,
    this.onTocco,
    this.altezza,
    this.etichetta = TestiEventi.mappaEtichetta,
    this.indirizzo,
  });

  /// Indirizzo testuale del luogo, mostrato se la mappa non è disponibile.
  final String? indirizzo;

  final Punto centro;
  final double zoom;
  final List<SegnapostoEvento> segnaposti;

  /// `false`: mappa piccola non interattiva (dettaglio dell'evento).
  final bool interattiva;

  /// Tocco sulla mappa (passo "Dove"): sposta il segnaposto.
  final void Function(Punto punto)? onTocco;
  final double? altezza;
  final String etichetta;

  @override
  ConsumerState<MappaEventi> createState() => _MappaEventiState();
}

class _MappaEventiState extends ConsumerState<MappaEventi> {
  final _controller = MapController();

  @override
  void didUpdateWidget(MappaEventi vecchia) {
    super.didUpdateWidget(vecchia);
    final c = widget.centro;
    final v = vecchia.centro;
    if (c.latitudine != v.latitudine || c.longitudine != v.longitudine) {
      try {
        _controller.move(_latLng(c), _controller.camera.zoom);
      } catch (_) {
        // Controller non ancora collegato: nessuna azione.
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final stile = ref.watch(stileMappaProvider);
    final mappa = stile.when(
      data: (st) => _mappa(st, colori),
      loading: () => Center(
        child: Semantics(
          label: TestiEventi.mappaCaricamento,
          child: const CircularProgressIndicator(key: Key('mappa_caricamento')),
        ),
      ),
      error: (_, _) => _Ripiego(
        indirizzo: widget.indirizzo,
        onRiprova: () => ref.invalidate(stileMappaProvider),
      ),
    );
    return Semantics(
      container: true,
      label: widget.etichetta,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        child: SizedBox(
          height: widget.altezza,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: colori.surfaceContainerHighest),
              mappa,
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  key: const Key('mappa_attribuzione'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpaziatureApp.xs + 2,
                    vertical: 2,
                  ),
                  color: colori.surface.withValues(alpha: 0.85),
                  child: Text(
                    CostantiMappa.attribuzione,
                    style: tema.textTheme.labelSmall?.copyWith(
                      color: colori.onSurface,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mappa(Style stile, ColorScheme colori) {
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: _latLng(widget.centro),
        initialZoom: widget.zoom,
        minZoom: 4,
        maxZoom: 18,
        interactionOptions: InteractionOptions(
          flags: widget.interattiva
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.none,
        ),
        onTap: widget.onTocco == null
            ? null
            : (_, p) => widget.onTocco!(Punto(p.latitude, p.longitude)),
      ),
      children: [
        ref.watch(costruttoreTessereProvider)(stile),
        MarkerLayer(
          markers: [
            for (final s in widget.segnaposti)
              Marker(
                point: _latLng(s.punto),
                width: 48,
                height: 48,
                alignment: Alignment.topCenter,
                child: Semantics(
                  button: s.onTap != null,
                  label: s.etichetta,
                  excludeSemantics: true,
                  child: GestureDetector(
                    key: Key('segnaposto_${s.id}'),
                    onTap: s.onTap,
                    child: Icon(
                      Icons.location_on,
                      size: s.selezionato ? 48 : 40,
                      color: s.selezionato ? colori.error : colori.primary,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Ripiego senza mappa: messaggio, indirizzo testuale e "Riprova".
class _Ripiego extends StatelessWidget {
  const _Ripiego({required this.indirizzo, required this.onRiprova});

  final String? indirizzo;
  final VoidCallback onRiprova;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Column(
          key: const Key('mappa_non_disponibile'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.map_outlined, color: tema.colorScheme.onSurfaceVariant),
            const SizedBox(height: SpaziatureApp.xs),
            Text(
              TestiEventi.mappaNonDisponibile,
              style: tema.textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            if (indirizzo != null && indirizzo!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: SpaziatureApp.xs),
                child: Text(
                  indirizzo!,
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium,
                ),
              ),
            TextButton(
              key: const Key('mappa_riprova'),
              onPressed: onRiprova,
              child: const Text(TestiEventi.mappaRiprova),
            ),
          ],
        ),
      ),
    );
  }
}
