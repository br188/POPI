import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/eventi_provider.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../vicini/widgets/barra_citta.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/barra_filtri_eventi.dart';
import '../widgets/contenuto_miei.dart';
import '../widgets/contenuto_vicino.dart';

/// Eventi (`/eventi`, eventi.md §3.1): titolo, barra della città, schede
/// "Vicino" e "I miei", filtri, interruttore Elenco | Mappa e il pulsante
/// "Crea evento" sempre visibile.
class EventiScreen extends ConsumerStatefulWidget {
  const EventiScreen({super.key});

  @override
  ConsumerState<EventiScreen> createState() => _EventiScreenState();
}

class _EventiScreenState extends ConsumerState<EventiScreen> {
  static const double _sogliaCaricamento = 600;

  bool _miei = false;
  bool _mappa = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final elenco = ref.watch(elencoEventiProvider);
    final filtri = ref.watch(filtriEventiProvider);
    final miei = ref.watch(mieiEventiProvider);

    final righe = <Widget>[
      const BannerSospeso(),
      if (!_miei && elenco.daCache)
        const BannerInfo(
          icona: Icons.cloud_off_outlined,
          testo: TestiEventi.offline,
        ),
      if (!_miei && !elenco.senzaLuogo) ...[
        const SizedBox(height: SpaziatureApp.s),
        const BarraFiltriEventi(),
        _InterruttoreVista(
          mappa: _mappa,
          onCambia: (v) => setState(() => _mappa = v),
        ),
      ],
      if (_miei)
        ...righeMiei(
          context,
          ref,
          miei,
          vaiAVicino: () => setState(() => _miei = false),
        )
      else if (_mappa && !elenco.senzaLuogo && elenco.luogo != null)
        VistaMappaEventi(stato: elenco)
      else
        ...righeVicino(context, ref, elenco, filtri),
    ];

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('eventi_crea'),
        onPressed: () => context.push(Percorsi.eventoNuovo),
        icon: const Icon(Icons.add),
        label: const Text(TestiEventi.creaEvento),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SpaziatureApp.larghezzaMassima,
            ),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final s = ref.read(elencoEventiProvider);
                if (!_miei &&
                    !_mappa &&
                    n.metrics.extentAfter < _sogliaCaricamento &&
                    !s.finito &&
                    !s.caricandoAltri &&
                    s.errore == null &&
                    !s.caricamentoIniziale &&
                    !s.senzaLuogo) {
                  ref.read(elencoEventiProvider.notifier).caricaAltri();
                }
                return false;
              },
              child: RefreshIndicator(
                onRefresh: () async {
                  if (_miei) {
                    ref.invalidate(mieiEventiProvider);
                  } else {
                    ref.read(elencoEventiProvider.notifier).aggiorna();
                  }
                },
                child: ListView(
                  key: const Key('eventi_lista'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    SpaziatureApp.margineSchermata,
                    SpaziatureApp.m,
                    SpaziatureApp.margineSchermata,
                    // Spazio per il pulsante flottante esteso.
                    88,
                  ),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        TestiEventi.titolo,
                        style: tema.textTheme.headlineMedium,
                      ),
                    ),
                    const SizedBox(height: SpaziatureApp.s + 4),
                    const BarraCitta(),
                    const SizedBox(height: SpaziatureApp.s + 4),
                    _Schede(
                      miei: _miei,
                      onCambia: (v) => setState(() => _miei = v),
                    ),
                    ...righe,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      backgroundColor: colori.surface,
    );
  }
}

/// "Vicino" | "I miei".
class _Schede extends StatelessWidget {
  const _Schede({required this.miei, required this.onCambia});

  final bool miei;
  final ValueChanged<bool> onCambia;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<bool>(
      key: const Key('eventi_schede'),
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(
          value: false,
          label: Text(TestiEventi.schedaVicino, key: Key('scheda_vicino')),
        ),
        ButtonSegment(
          value: true,
          label: Text(TestiEventi.schedaMiei, key: Key('scheda_miei')),
        ),
      ],
      selected: {miei},
      onSelectionChanged: (s) => onCambia(s.first),
    );
  }
}

/// "Elenco" | "Mappa".
class _InterruttoreVista extends StatelessWidget {
  const _InterruttoreVista({required this.mappa, required this.onCambia});

  final bool mappa;
  final ValueChanged<bool> onCambia;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: SpaziatureApp.xs),
      child: SegmentedButton<bool>(
        key: const Key('eventi_vista'),
        segments: const [
          ButtonSegment(
            value: false,
            icon: Icon(Icons.view_list_outlined),
            label: Text(TestiEventi.vistaElenco, key: Key('vista_elenco')),
          ),
          ButtonSegment(
            value: true,
            icon: Icon(Icons.map_outlined),
            label: Text(TestiEventi.vistaMappa, key: Key('vista_mappa')),
          ),
        ],
        selected: {mappa},
        onSelectionChanged: (s) => onCambia(s.first),
      ),
    );
  }
}
