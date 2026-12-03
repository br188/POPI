import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/geo/geohash.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';

/// Fornitore delle tile della mappa. In produzione scarica da OpenStreetMap;
/// i test lo sostituiscono con uno che non usa la rete.
final fornitoreTileEventiProvider = Provider<TileProvider>(
  (ref) => NetworkTileProvider(),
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

/// Mappa `flutter_map` degli eventi (eventi.md §3.2, §3.3): attribuzione
/// delle tile sempre visibile, nessun segnaposto dell'utente. Se le tile non
/// si caricano mostra "Mappa non disponibile" sopra uno sfondo neutro.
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
  });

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
  bool _tileNonCaricate = false;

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

  void _segnalaErrore() {
    if (_tileNonCaricate || !mounted) return;
    setState(() => _tileNonCaricate = true);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final mappa = FlutterMap(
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
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'it.popi.app',
          tileProvider: ref.watch(fornitoreTileEventiProvider),
          errorTileCallback: (_, _, _) => _segnalaErrore(),
          tileDisplay: const TileDisplay.fadeIn(),
        ),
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
        SimpleAttributionLayer.singleLink(
          text: TestiEventi.attribuzioneMappa,
          backgroundColor: colori.surface.withValues(alpha: 0.85),
          foregroundColor: colori.onSurface,
        ),
      ],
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
              if (_tileNonCaricate)
                Positioned(
                  top: SpaziatureApp.s,
                  left: SpaziatureApp.s,
                  right: SpaziatureApp.s,
                  child: Center(
                    child: Container(
                      key: const Key('mappa_non_disponibile'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SpaziatureApp.m,
                        vertical: SpaziatureApp.s,
                      ),
                      decoration: BoxDecoration(
                        color: colori.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: colori.outline),
                      ),
                      child: Text(
                        TestiEventi.mappaNonDisponibile,
                        style: tema.textTheme.labelLarge,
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
}
