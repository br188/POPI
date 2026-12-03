import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_evento.dart';
import '../../../providers/eventi_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/passo_cosa.dart';
import '../widgets/passo_dove.dart';
import '../widgets/passo_partecipanti.dart';
import '../widgets/passo_quando.dart';
import '../widgets/passo_riepilogo.dart';

/// Crea evento (`/eventi/nuovo`) e Modifica evento (`/evento/:id/modifica`):
/// il modulo in 5 passi di eventi.md §3.3 e §3.6. Con [id] è la modifica.
class ModuloEventoScreen extends ConsumerStatefulWidget {
  const ModuloEventoScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ModuloEventoScreen> createState() => _ModuloEventoScreenState();
}

class _ModuloEventoScreenState extends ConsumerState<ModuloEventoScreen> {
  bool _concluso = false;

  Future<void> _esci() async {
    final stato = ref.read(moduloEventoProvider(widget.id));
    if (_concluso || stato.profiloNonVisibile || !stato.bozza.haDati) {
      _chiudi();
      return;
    }
    final esci = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text(TestiEventi.uscireTitolo),
        content: Text(
          widget.id == null
              ? TestiEventi.uscireTesto
              : TestiEventi.uscireModificaTesto,
        ),
        actions: [
          TextButton(
            key: const Key('esci_resta'),
            onPressed: () => Navigator.of(c).pop(false),
            child: const Text(TestiEventi.resta),
          ),
          FilledButton(
            key: const Key('esci_conferma'),
            onPressed: () => Navigator.of(c).pop(true),
            child: const Text(TestiEventi.esci),
          ),
        ],
      ),
    );
    if (esci == true && mounted) {
      _concluso = true;
      _chiudi();
    }
  }

  void _chiudi() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        widget.id == null ? Percorsi.eventi : Percorsi.eventoDi(widget.id!),
      );
    }
  }

  Future<void> _pubblica() async {
    final id = widget.id;
    final modulo = ref.read(moduloEventoProvider(id).notifier);
    final adesso = ref.read(orologioProvider)();
    final nuovi = ref.read(moduloEventoProvider(id)).bozza.dati(adesso);
    final prima = id == null ? null : ref.read(eventoProvider(id)).value?.dati;
    final risultato = await modulo.pubblica();
    if (risultato == null || !mounted) return;
    _concluso = true;
    if (id == null) {
      context.pushReplacement(
        Percorsi.eventoDi(risultato),
        extra: TestiEventi.pubblicato,
      );
      return;
    }
    final cambiato =
        nuovi != null && prima != null && nuovi.cambioImportanteRispetto(prima);
    final messaggio = cambiato
        ? TestiEventi.aggiornatoCambiato
        : TestiEventi.aggiornato;
    final messaggero = ScaffoldMessenger.of(context);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Percorsi.eventoDi(risultato));
    }
    messaggero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(messaggio)));
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(moduloEventoProvider(widget.id));
    final modulo = ref.read(moduloEventoProvider(widget.id).notifier);
    final tema = Theme.of(context);
    final modifica = widget.id != null;
    final titolo = modifica
        ? TestiEventi.modificaTitolo
        : TestiEventi.creaEvento;
    final ultimo = stato.passo == PassoEvento.riepilogo;
    final n = stato.passo.index + 1;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _esci();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('modulo_chiudi'),
            tooltip: TestiEventi.chiudi,
            icon: const Icon(Icons.close),
            onPressed: _esci,
          ),
          title: Semantics(header: true, child: Text(titolo)),
        ),
        body: SafeArea(
          child: stato.profiloNonVisibile
              ? _ProfiloNascosto(
                  onRendiVisibile: () => context.push(Percorsi.profiloModifica),
                )
              : !stato.pronto
              ? const Center(child: CircularProgressIndicator())
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: SpaziatureApp.larghezzaMassima,
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            SpaziatureApp.margineSchermata,
                            SpaziatureApp.s,
                            SpaziatureApp.margineSchermata,
                            SpaziatureApp.s,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  '${TestiEventi.passo(n)} · '
                                  '${TestiEventi.nomePasso(stato.passo)}',
                                  key: const Key('modulo_passo'),
                                  style: tema.textTheme.titleMedium,
                                ),
                              ),
                              const SizedBox(height: SpaziatureApp.s),
                              ExcludeSemantics(
                                child: LinearProgressIndicator(
                                  value: n / 5,
                                  minHeight: 6,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            key: Key('modulo_${stato.passo.name}'),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.all(
                              SpaziatureApp.margineSchermata,
                            ),
                            child: switch (stato.passo) {
                              PassoEvento.cosa => PassoCosa(
                                moduloId: widget.id,
                              ),
                              PassoEvento.quando => PassoQuando(
                                moduloId: widget.id,
                              ),
                              PassoEvento.dove => PassoDove(
                                moduloId: widget.id,
                              ),
                              PassoEvento.partecipanti => PassoPartecipanti(
                                moduloId: widget.id,
                              ),
                              PassoEvento.riepilogo => PassoRiepilogo(
                                moduloId: widget.id,
                              ),
                            },
                          ),
                        ),
                        _PiedeModulo(
                          primo: stato.passo == PassoEvento.cosa,
                          ultimo: ultimo,
                          modifica: modifica,
                          inInvio: stato.inInvio,
                          puoAvanzare: modulo.puoAvanzare,
                          onIndietro: modulo.indietro,
                          onAvanti: modulo.avanti,
                          onPubblica: _pubblica,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}

class _PiedeModulo extends StatelessWidget {
  const _PiedeModulo({
    required this.primo,
    required this.ultimo,
    required this.modifica,
    required this.inInvio,
    required this.puoAvanzare,
    required this.onIndietro,
    required this.onAvanti,
    required this.onPubblica,
  });

  final bool primo;
  final bool ultimo;
  final bool modifica;
  final bool inInvio;
  final bool puoAvanzare;
  final VoidCallback onIndietro;
  final VoidCallback onAvanti;
  final VoidCallback onPubblica;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    return Material(
      color: colori.surface,
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          SpaziatureApp.s + 4,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.s + 4,
        ),
        child: Row(
          children: [
            if (!primo) ...[
              OutlinedButton(
                key: const Key('modulo_indietro'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(
                    SpaziatureApp.areaMinima,
                    SpaziatureApp.altezzaPulsante,
                  ),
                ),
                onPressed: inInvio ? null : onIndietro,
                child: const Text(TestiEventi.indietro),
              ),
              const SizedBox(width: SpaziatureApp.m),
            ],
            Expanded(
              child: ultimo
                  ? PulsanteConIndicatore(
                      chiave: const Key('modulo_pubblica'),
                      etichetta: modifica
                          ? TestiEventi.salvaModifiche
                          : TestiEventi.pubblica,
                      inCorso: inInvio,
                      onPressed: puoAvanzare ? onPubblica : null,
                    )
                  : FilledButton(
                      key: const Key('modulo_avanti'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(
                          SpaziatureApp.altezzaPulsante,
                        ),
                      ),
                      onPressed: puoAvanzare ? onAvanti : null,
                      child: const Text(TestiEventi.avanti),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Profilo nascosto: il modulo non si apre (§3.3, CE3).
class _ProfiloNascosto extends StatelessWidget {
  const _ProfiloNascosto({required this.onRendiVisibile});

  final VoidCallback onRendiVisibile;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
        child: StatoMessaggio(
          key: const Key('profilo_nascosto'),
          icona: Icons.lock_outline,
          titolo: TestiEventi.profiloNascosto,
          azioni: [
            FilledButton(
              key: const Key('rendi_visibile'),
              onPressed: onRendiVisibile,
              child: const Text(TestiEventi.rendiVisibile),
            ),
          ],
        ),
      ),
    );
  }
}
