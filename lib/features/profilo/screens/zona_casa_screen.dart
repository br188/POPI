import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_profilo.dart';
import '../../../models/zona.dart';
import '../../../providers/zona_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../widgets/conferma_zona.dart';
import '../widgets/ricerca_citta.dart';

enum _Fase { inizio, lettura, conferma, cerca }

/// Schermata "Zona di casa" (`/zona-casa`, citta-ricerca.md §3.5): stato
/// attuale, "Usa la mia posizione", "Cerca il tuo comune" e "Togli la zona
/// di casa". Non mostra mai coordinate.
class ZonaCasaScreen extends ConsumerStatefulWidget {
  const ZonaCasaScreen({super.key});

  @override
  ConsumerState<ZonaCasaScreen> createState() => _ZonaCasaScreenState();
}

class _ZonaCasaScreenState extends ConsumerState<ZonaCasaScreen> {
  _Fase _fase = _Fase.inizio;
  Zona? _candidata;
  bool _mostraQuartiere = true;
  ErroreProfilo? _avviso;

  Future<void> _leggi() async {
    ref.read(zonaCasaProvider.notifier).reimpostaErrore();
    setState(() {
      _fase = _Fase.lettura;
      _avviso = null;
    });
    final zona = await ref.read(letturaZonaProvider.notifier).leggi();
    if (!mounted) return;
    if (zona != null) {
      setState(() {
        _candidata = zona;
        _mostraQuartiere = zona.quartiere != null;
        _fase = _Fase.conferma;
      });
      return;
    }
    final errore =
        ref.read(letturaZonaProvider).errore ?? ErroreProfilo.sconosciuto;
    setState(() {
      _avviso = errore;
      _candidata = null;
      // Rete assente o errore generico: si resta qui e si può riprovare.
      // Gli altri casi portano alla ricerca (nessun vicolo cieco).
      _fase = (errore == ErroreProfilo.nessunaRete ||
              errore == ErroreProfilo.sconosciuto)
          ? _Fase.inizio
          : _Fase.cerca;
    });
  }

  void _vaiA(_Fase fase) => setState(() {
        _fase = fase;
        _candidata = null;
        if (fase != _Fase.cerca) _avviso = null;
      });

  Future<void> _salva(Zona zona, bool quartiere) async {
    final messaggi = ScaffoldMessenger.of(context);
    final ok = await ref
        .read(zonaCasaProvider.notifier)
        .imposta(zona, mostraQuartiere: quartiere);
    if (!mounted) return;
    if (ok) {
      messaggi.showSnackBar(const SnackBar(
        content: Text(TestiCitta.zonaAggiornata),
        duration: Duration(seconds: 2),
      ));
      _chiudi();
    } else {
      _vaiA(_Fase.inizio);
    }
  }

  Future<void> _togli() async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiCitta.togliTitolo),
        content: const Text(TestiCitta.togliTesto),
        actions: [
          TextButton(
            key: const Key('zona_togli_annulla'),
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiCitta.annulla),
          ),
          FilledButton(
            key: const Key('zona_togli_conferma'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiCitta.togli),
          ),
        ],
      ),
    );
    if (conferma != true || !mounted) return;
    final messaggi = ScaffoldMessenger.of(context);
    final ok = await ref.read(zonaCasaProvider.notifier).togli();
    if (!mounted || !ok) return;
    messaggi.showSnackBar(const SnackBar(
      content: Text(TestiCitta.zonaTolta),
      duration: Duration(seconds: 2),
    ));
    _chiudi();
  }

  void _chiudi() =>
      context.canPop() ? context.pop() : context.go(Percorsi.profilo);

  @override
  Widget build(BuildContext context) {
    // Tiene vivo il provider autoDispose finché la schermata è aperta.
    ref.watch(letturaZonaProvider);
    final stato = ref.watch(zonaCasaProvider);
    return PopScope(
      canPop: _fase == _Fase.inizio || _fase == _Fase.lettura,
      onPopInvokedWithResult: (esce, _) {
        if (!esce) _vaiA(_Fase.inizio);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(TestiCitta.zonaTitolo,
              style: Theme.of(context).textTheme.titleLarge),
        ),
        body: SafeArea(
          child: !stato.caricato
              ? Center(
                  child: Semantics(
                    label: TestiCitta.caricamento,
                    child: const CircularProgressIndicator(),
                  ),
                )
              : SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding:
                      const EdgeInsets.all(SpaziatureApp.margineSchermata),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: SpaziatureApp.larghezzaMassima),
                      child: switch (_fase) {
                        _Fase.inizio => _inizio(context, stato),
                        _Fase.lettura => const _Lettura(),
                        _Fase.conferma => ConfermaZona(
                            zona: _candidata!,
                            mostraQuartiere: _mostraQuartiere,
                            inCorso: stato.operazione.inCorso,
                            onCambia: (v) =>
                                setState(() => _mostraQuartiere = v),
                            onConferma: () => _salva(
                              _candidata!,
                              _mostraQuartiere && _candidata!.quartiere != null,
                            ),
                            onNonGiusta: () => _vaiA(_Fase.cerca),
                          ),
                        _Fase.cerca => _cerca(context, stato),
                      },
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _inizio(BuildContext context, StatoZonaCasa stato) {
    final tema = Theme.of(context);
    final attuale = stato.attuale;
    final errore = stato.operazione.errore;
    final avviso = _avviso;
    final conImpostazioni =
        avviso == ErroreProfilo.permessoPosizioneNegatoPerSempre ||
            avviso == ErroreProfilo.localizzazioneSpenta;
    final blocco = stato.bloccataFinoA;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(TestiCitta.zonaSpiegazione, style: tema.textTheme.bodyLarge),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const Key('zona_informativa'),
            style: TextButton.styleFrom(
                minimumSize: const Size(0, SpaziatureApp.areaMinima)),
            onPressed: () => context.push(Percorsi.informativa),
            child: const Text(TestiCitta.informativa),
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        _StatoAttuale(zona: attuale),
        if (blocco != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('zona_bloccata'),
            errore: false,
            testo: TestiCitta.bloccataFinoA(_dataOra(blocco)),
          ),
        ],
        if (errore != null && errore != ErroreProfilo.limiteCambioIdentita) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('zona_errore_scrittura'),
            testo: TestiProfilo.perErrore(errore),
          ),
        ],
        if (avviso != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('zona_errore'),
            testo: TestiProfilo.perErrore(avviso),
          ),
          if (conImpostazioni)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('zona_impostazioni'),
                onPressed: () {
                  final azioni = ref.read(letturaZonaProvider.notifier);
                  avviso == ErroreProfilo.localizzazioneSpenta
                      ? azioni.apriImpostazioniPosizione()
                      : azioni.apriImpostazioniApp();
                },
                child: const Text(TestiCitta.apriImpostazioni),
              ),
            ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('zona_usa_posizione'),
          etichetta: avviso == null
              ? TestiCitta.usaPosizione
              : TestiCitta.riprova,
          onPressed: stato.puoImpostare ? _leggi : null,
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('zona_cerca_comune'),
          etichetta: TestiCitta.cercaTuoComune,
          secondario: true,
          onPressed: stato.puoImpostare ? () => _vaiA(_Fase.cerca) : null,
        ),
        if (stato.puoTogliere) ...[
          const SizedBox(height: SpaziatureApp.s),
          TextButton(
            key: const Key('zona_togli'),
            style: TextButton.styleFrom(
              minimumSize: const Size(0, SpaziatureApp.altezzaPulsante),
              foregroundColor: tema.colorScheme.error,
            ),
            onPressed: _togli,
            child: const Text(TestiCitta.togliZona),
          ),
        ],
      ],
    );
  }

  Widget _cerca(BuildContext context, StatoZonaCasa stato) {
    final avviso = _avviso;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (avviso != null) ...[
          MessaggioAuth(
            chiave: const Key('zona_avviso'),
            errore: avviso != ErroreProfilo.permessoPosizioneNegato,
            testo: TestiProfilo.perErrore(avviso),
          ),
          const SizedBox(height: SpaziatureApp.m),
        ],
        RicercaCitta(
          scelta: _candidata,
          onScelta: (zona) => setState(() => _candidata = zona),
        ),
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('citta_conferma'),
          etichetta: TestiCitta.conferma,
          inCorso: stato.operazione.inCorso,
          onPressed:
              _candidata == null ? null : () => _salva(_candidata!, false),
        ),
      ],
    );
  }
}

class _Lettura extends StatelessWidget {
  const _Lettura();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: TestiCitta.cercoZona,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.xxl),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: SpaziatureApp.m),
            Text(TestiCitta.cercoZona,
                style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }
}

/// "Milano · Brera, dalla posizione" / "Milano, scelta da te" / "Non indicata".
class _StatoAttuale extends StatelessWidget {
  const _StatoAttuale({required this.zona});

  final Zona? zona;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final z = zona;
    final nome = z == null
        ? TestiCitta.zonaNonIndicata
        : (z.manuale
              ? TestiCitta.zonaScelta(TestiProfilo.cittaQuartiere(z.citta, null))
              : TestiCitta.zonaDallaPosizione(
                  TestiProfilo.cittaQuartiere(z.citta, z.quartiere)));
    return Container(
      key: const Key('zona_attuale'),
      padding: const EdgeInsets.all(SpaziatureApp.m),
      decoration: BoxDecoration(
        color: colori.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: Border.all(color: colori.outline.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Icon(
            z == null ? Icons.location_off_outlined : Icons.home_outlined,
            color: colori.primary,
          ),
          const SizedBox(width: SpaziatureApp.s + 4),
          Expanded(child: Text(nome, style: tema.textTheme.titleMedium)),
        ],
      ),
    );
  }
}

/// "3/12/2026 alle 10:30", nell'ora locale.
String _dataOra(DateTime data) {
  final d = data.toLocal();
  String due(int n) => n.toString().padLeft(2, '0');
  return '${d.day}/${d.month}/${d.year} alle ${due(d.hour)}:${due(d.minute)}';
}
