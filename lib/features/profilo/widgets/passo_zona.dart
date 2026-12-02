import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/errore_profilo.dart';
import '../../../models/zona.dart';
import '../../../providers/zona_provider.dart';
import '../../../services/servizio_posizione.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import 'ricerca_citta.dart';

/// Da dove parte il flusso della zona.
enum AvvioZona {
  /// Spiegazione e poi richiesta del permesso (onboarding).
  spiegazione,

  /// Se il permesso c'è già, legge subito; altrimenti spiegazione (Modifica).
  leggiSePermesso,

  /// Direttamente la città a mano.
  manuale,
}

enum _Fase { spiegazione, lettura, conferma, manuale }

/// Flusso della zona (profilo.md §3.2 e §3.3): spiegazione, lettura dalla
/// posizione, conferma o città a mano. Non scrive nulla da sé: chiama
/// [onConfermata] quando il papà preme "Conferma". Non mostra mai coordinate.
class PassoZona extends ConsumerStatefulWidget {
  const PassoZona({
    super.key,
    required this.onConfermata,
    this.avvio = AvvioZona.spiegazione,
    this.zonaIniziale,
    this.mostraQuartiereIniziale = true,
  });

  final AvvioZona avvio;
  final Zona? zonaIniziale;
  final bool mostraQuartiereIniziale;
  final void Function(Zona zona, bool mostraQuartiere) onConfermata;

  @override
  ConsumerState<PassoZona> createState() => _PassoZonaState();
}

class _PassoZonaState extends ConsumerState<PassoZona> {
  late _Fase _fase;
  Zona? _candidata;
  late bool _mostraQuartiere;
  ErroreProfilo? _avviso;

  @override
  void initState() {
    super.initState();
    _mostraQuartiere = widget.mostraQuartiereIniziale;
    if (widget.avvio == AvvioZona.manuale) {
      _fase = _Fase.manuale;
    } else if (widget.zonaIniziale != null) {
      _candidata = widget.zonaIniziale;
      _fase = _Fase.conferma;
    } else {
      _fase = _Fase.spiegazione;
      if (widget.avvio == AvvioZona.leggiSePermesso) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _avviaSePermesso());
      }
    }
  }

  Future<void> _avviaSePermesso() async {
    final permesso = await ref.read(letturaZonaProvider.notifier).statoPermesso();
    if (mounted && permesso == PermessoPosizione.concesso) await _leggi();
  }

  Future<void> _leggi() async {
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
      // Tutti gli altri casi portano alla città a mano (nessun vicolo cieco).
      _fase = (errore == ErroreProfilo.nessunaRete ||
              errore == ErroreProfilo.sconosciuto)
          ? _Fase.spiegazione
          : _Fase.manuale;
    });
  }

  void _vaiAMano() => setState(() {
        _fase = _Fase.manuale;
        _candidata = null;
        _avviso = null;
      });

  @override
  Widget build(BuildContext context) {
    // Tiene vivi i provider autoDispose finché il flusso è aperto.
    ref.watch(letturaZonaProvider);
    return switch (_fase) {
      _Fase.spiegazione => _spiegazione(context),
      _Fase.lettura => _lettura(context),
      _Fase.conferma => _conferma(context),
      _Fase.manuale => _manuale(context),
    };
  }

  Widget _titolo(BuildContext context, String testo) => Padding(
        padding: const EdgeInsets.only(bottom: SpaziatureApp.m),
        child: Semantics(
          header: true,
          child: Text(testo, style: Theme.of(context).textTheme.headlineMedium),
        ),
      );

  Widget _spiegazione(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(context, TestiProfilo.zonaTitolo),
        Text(TestiProfilo.zonaSpiegazione,
            style: Theme.of(context).textTheme.bodyLarge),
        if (_avviso != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('zona_errore'),
            testo: TestiProfilo.perErrore(_avviso!),
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('zona_usa_posizione'),
          etichetta: _avviso == null
              ? TestiProfilo.usaPosizione
              : TestiProfilo.riprova,
          onPressed: _leggi,
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('zona_a_mano'),
          etichetta: TestiProfilo.cittaAMano,
          secondario: true,
          onPressed: _vaiAMano,
        ),
        const SizedBox(height: SpaziatureApp.s),
        Center(
          child: TextButton(
            key: const Key('zona_informativa'),
            onPressed: () => context.push(Percorsi.informativa),
            child: const Text(TestiProfilo.informativa),
          ),
        ),
      ],
    );
  }

  Widget _lettura(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: TestiProfilo.cercoZona,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.xxl),
        child: Column(
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: SpaziatureApp.m),
            Text(TestiProfilo.cercoZona,
                style: Theme.of(context).textTheme.bodyLarge),
          ],
        ),
      ),
    );
  }

  Widget _conferma(BuildContext context) {
    final zona = _candidata!;
    final tema = Theme.of(context);
    final grassetto = tema.textTheme.headlineMedium;
    final quartiereVisibile = !zona.manuale && zona.quartiere != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            TextSpan(
              style: tema.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w400),
              children: [
                const TextSpan(text: TestiProfilo.seiA),
                TextSpan(
                  text: zona.citta,
                  style: grassetto?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (quartiereVisibile) ...[
                  const TextSpan(text: TestiProfilo.zonaSeparatore),
                  TextSpan(
                    text: zona.quartiere,
                    style: grassetto?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
            key: const Key('zona_conferma_testo'),
          ),
        ),
        if (quartiereVisibile) ...[
          const SizedBox(height: SpaziatureApp.m),
          SwitchListTile(
            key: const Key('zona_mostra_quartiere'),
            contentPadding: EdgeInsets.zero,
            title: const Text(TestiProfilo.mostraQuartiere),
            value: _mostraQuartiere,
            onChanged: (v) => setState(() => _mostraQuartiere = v),
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('zona_conferma'),
          etichetta: TestiProfilo.conferma,
          onPressed: () => widget.onConfermata(
              zona, quartiereVisibile && _mostraQuartiere),
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('zona_non_giusta'),
          etichetta: TestiProfilo.nonEGiusto,
          secondario: true,
          onPressed: _vaiAMano,
        ),
      ],
    );
  }

  Widget _manuale(BuildContext context) {
    final avviso = _avviso;
    final conImpostazioni =
        avviso == ErroreProfilo.permessoPosizioneNegatoPerSempre ||
            avviso == ErroreProfilo.localizzazioneSpenta;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(context, TestiProfilo.laTuaCitta),
        if (avviso != null) ...[
          MessaggioAuth(
            chiave: const Key('zona_avviso'),
            errore: avviso != ErroreProfilo.permessoPosizioneNegato,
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
                child: const Text(TestiProfilo.apriImpostazioni),
              ),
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
          etichetta: TestiProfilo.conferma,
          onPressed: _candidata == null
              ? null
              : () => widget.onConfermata(_candidata!, false),
        ),
      ],
    );
  }
}
