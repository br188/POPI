import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_citta.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/citta_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';

/// Apre il foglio a tutta altezza "Dove cerchi?" (citta-ricerca.md §3.2).
Future<void> mostraFoglioDoveCerchi(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (contesto) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(contesto).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.92,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SpaziatureApp.margineSchermata,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        TestiCitta.doveCerchi,
                        style: Theme.of(contesto).textTheme.titleLarge,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('foglio_citta_chiudi'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, SpaziatureApp.areaMinima),
                    ),
                    onPressed: () => Navigator.of(contesto).pop(),
                    child: const Text(TestiCitta.chiudi),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ContenutoDoveCerchi(
                autofocus: true,
                onFatto: () => Navigator.of(contesto).pop(),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Campo di ricerca, "Usa la mia posizione", zona di casa e recenti. Serve
/// al foglio e alla scheda "Dove vuoi cercare papà?" (aperta in linea).
class ContenutoDoveCerchi extends ConsumerStatefulWidget {
  const ContenutoDoveCerchi({
    super.key,
    required this.onFatto,
    this.autofocus = false,
    this.scorrevole = true,
  });

  /// Chiamato dopo una scelta riuscita (il foglio si chiude).
  final VoidCallback onFatto;
  final bool autofocus;

  /// `false` quando è dentro un'altra lista (nessuno scorrimento proprio).
  final bool scorrevole;

  @override
  ConsumerState<ContenutoDoveCerchi> createState() => _ContenutoState();
}

class _ContenutoState extends ConsumerState<ContenutoDoveCerchi> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _scegli(Comune c) async {
    await ref.read(luogoAttivoProvider.notifier).scegliComune(c);
    if (mounted) widget.onFatto();
  }

  Future<void> _scegliCasa() async {
    await ref.read(luogoAttivoProvider.notifier).scegliZonaCasa();
    if (mounted) widget.onFatto();
  }

  Future<void> _usaPosizione() async {
    final ok = await ref.read(posizioneBarraProvider.notifier).usa();
    if (ok && mounted) widget.onFatto();
  }

  @override
  Widget build(BuildContext context) {
    final ricerca = ref.watch(ricercaComuniProvider);
    final luogo = ref.watch(luogoAttivoProvider);
    final tema = Theme.of(context);
    final figli = <Widget>[
      TextField(
        key: const Key('campo_comune'),
        controller: _controller,
        autofocus: widget.autofocus,
        textInputAction: TextInputAction.search,
        textCapitalization: TextCapitalization.words,
        onChanged: ref.read(ricercaComuniProvider.notifier).aggiornaTesto,
        decoration: InputDecoration(
          labelText: TestiCitta.cercaComune,
          helperText: TestiCitta.soloItalia,
          helperMaxLines: 2,
          prefixIcon: const Icon(Icons.search),
          suffixIcon: ricerca.testo.isEmpty
              ? null
              : IconButton(
                  key: const Key('campo_comune_svuota'),
                  tooltip: TestiCitta.annulla,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _controller.clear();
                    ref.read(ricercaComuniProvider.notifier).svuota();
                  },
                ),
        ),
      ),
      const SizedBox(height: SpaziatureApp.s),
    ];
    if (ricerca.errore) {
      figli.addAll([
        const MessaggioAuth(
          chiave: Key('ricerca_comuni_errore'),
          testo: TestiCitta.erroreGenerico,
        ),
        const SizedBox(height: SpaziatureApp.s),
        OutlinedButton(
          key: const Key('ricerca_comuni_riprova'),
          onPressed: () {
            ref.invalidate(elencoComuniProvider);
            ref
                .read(ricercaComuniProvider.notifier)
                .aggiornaTesto(ricerca.testo);
          },
          child: const Text(TestiCitta.riprova),
        ),
      ]);
    } else if (ricerca.nessunRisultato) {
      figli.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.m),
          child: Semantics(
            liveRegion: true,
            child: Text(
              TestiCitta.nessunComune,
              key: const Key('ricerca_comuni_nessuno'),
              style: tema.textTheme.bodyLarge,
            ),
          ),
        ),
      );
    } else if (ricerca.cercato) {
      for (final c in ricerca.risultati) {
        figli.add(
          ListTile(
            key: Key('comune_${c.codice}'),
            minTileHeight: SpaziatureApp.areaMinima,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.place_outlined),
            title: Text(c.nomeConProvincia),
            onTap: () => _scegli(c),
          ),
        );
      }
    } else {
      figli.addAll(_voci(context, luogo));
    }
    final lista = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: figli,
    );
    const imbottitura = EdgeInsets.fromLTRB(
      SpaziatureApp.margineSchermata,
      SpaziatureApp.s,
      SpaziatureApp.margineSchermata,
      SpaziatureApp.l,
    );
    if (!widget.scorrevole) return lista;
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: imbottitura,
      child: lista,
    );
  }

  List<Widget> _voci(BuildContext context, AsyncValue<StatoLuogoAttivo> luogo) {
    final tema = Theme.of(context);
    final posizione = ref.watch(posizioneBarraProvider);
    final stato = luogo.value;
    final errore = posizione.errore;
    final conImpostazioni =
        errore == ErroreLuogo.permessoNegatoPerSempre ||
        errore == ErroreLuogo.localizzazioneSpenta;
    return [
      ListTile(
        key: const Key('usa_posizione'),
        minTileHeight: SpaziatureApp.areaMinima,
        contentPadding: EdgeInsets.zero,
        leading: posizione.inCorso
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : const Icon(Icons.my_location),
        title: Text(
          posizione.inCorso
              ? TestiCitta.leggoPosizione
              : TestiCitta.usaPosizione,
        ),
        onTap: posizione.inCorso ? null : _usaPosizione,
      ),
      Padding(
        padding: const EdgeInsets.only(bottom: SpaziatureApp.s),
        child: Text(
          TestiCitta.spiegazionePosizione,
          style: tema.textTheme.bodySmall?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      if (errore != null) ...[
        MessaggioAuth(
          chiave: const Key('posizione_errore'),
          errore: errore != ErroreLuogo.permessoNegato,
          testo: TestiCitta.perErrore(errore),
        ),
        if (conImpostazioni)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('posizione_impostazioni'),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, SpaziatureApp.areaMinima),
              ),
              onPressed: () {
                final n = ref.read(posizioneBarraProvider.notifier);
                errore == ErroreLuogo.localizzazioneSpenta
                    ? n.apriImpostazioniPosizione()
                    : n.apriImpostazioniApp();
              },
              child: const Text(TestiCitta.apriImpostazioni),
            ),
          ),
        const SizedBox(height: SpaziatureApp.s),
      ],
      if (stato?.casa case final casa?)
        ListTile(
          key: const Key('scegli_casa'),
          minTileHeight: SpaziatureApp.areaMinima,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.home_outlined),
          title: Text(
            '${TestiCitta.laMiaZona} · '
            '${TestiCitta.nomeLuogo(casa)}',
          ),
          onTap: _scegliCasa,
        ),
      if (stato != null && stato.recenti.isNotEmpty) ...[
        const SizedBox(height: SpaziatureApp.s),
        Semantics(
          header: true,
          child: Text(TestiCitta.recenti, style: tema.textTheme.titleMedium),
        ),
        for (final c in stato.recenti)
          ListTile(
            key: Key('recente_${c.codice}'),
            minTileHeight: SpaziatureApp.areaMinima,
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.history),
            title: Text(c.nomeConProvincia),
            trailing: IconButton(
              key: Key('recente_togli_${c.codice}'),
              tooltip: TestiCitta.togliRecente(c.nome),
              icon: const Icon(Icons.close),
              onPressed: () => ref
                  .read(luogoAttivoProvider.notifier)
                  .togliRecente(c.codice),
            ),
            onTap: () => _scegli(c),
            onLongPress: () => ref
                .read(luogoAttivoProvider.notifier)
                .togliRecente(c.codice),
          ),
        TextButton(
          key: const Key('cancella_recenti'),
          style: TextButton.styleFrom(
            minimumSize: const Size(0, SpaziatureApp.areaMinima),
          ),
          onPressed: ref.read(luogoAttivoProvider.notifier).cancellaRecenti,
          child: const Text(TestiCitta.cancellaRecenti),
        ),
      ],
      if (luogo.hasError && stato == null)
        const MessaggioAuth(
          chiave: Key('luogo_errore'),
          testo: TestiCitta.erroreGenerico,
        ),
    ];
  }
}
