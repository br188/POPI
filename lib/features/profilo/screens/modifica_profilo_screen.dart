import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/modifica_profilo_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../widgets/campi_testo_profilo.dart';
import '../widgets/passo_zona.dart';
import '../widgets/selettore_foto.dart';
import '../widgets/selettori_scelta.dart';

/// Modifica profilo (S5, profilo.md §3.8): una sola schermata, precompilata.
class ModificaProfiloScreen extends ConsumerStatefulWidget {
  const ModificaProfiloScreen({super.key});

  @override
  ConsumerState<ModificaProfiloScreen> createState() =>
      _ModificaProfiloScreenState();
}

class _ModificaProfiloScreenState extends ConsumerState<ModificaProfiloScreen> {
  TextEditingController? _nome;
  TextEditingController? _presentazione;
  bool _uscitaConsentita = false;

  @override
  void dispose() {
    _nome?.dispose();
    _presentazione?.dispose();
    super.dispose();
  }

  Future<void> _chiediUscita() async {
    final esci = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiProfilo.uscireSenzaSalvare),
        actions: [
          TextButton(
            key: const Key('modifica_resta'),
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiProfilo.resta),
          ),
          FilledButton(
            key: const Key('modifica_esci'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiProfilo.esci),
          ),
        ],
      ),
    );
    if (esci == true && mounted) _chiudi();
  }

  void _chiudi() {
    setState(() => _uscitaConsentita = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.pop();
    });
  }

  Future<void> _salva() async {
    final notifier = ref.read(modificaProfiloProvider.notifier);
    final messaggi = ScaffoldMessenger.of(context);
    if (await notifier.salva() && mounted) {
      messaggi.showSnackBar(
        // Durata breve: la snackbar floating non deve coprire a lungo
        // il pulsante "Modifica profilo" (BUG-003).
        const SnackBar(
          content: Text(TestiProfilo.profiloAggiornato),
          duration: Duration(seconds: 2),
        ),
      );
      _chiudi();
    }
  }

  void _apriZona(AvvioZona avvio) {
    final azioni = ref.read(modificaProfiloProvider.notifier);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (contesto) => Scaffold(
          appBar: AppBar(
            title: Text(TestiProfilo.modificaZonaTitolo,
                style: Theme.of(contesto).textTheme.titleLarge),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                      maxWidth: SpaziatureApp.larghezzaMassima),
                  child: PassoZona(
                    avvio: avvio,
                    onConfermata: (zona, mostra) {
                      azioni.impostaZona(zona);
                      azioni.impostaMostraQuartiere(mostra);
                      Navigator.of(contesto).pop();
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stato = ref.watch(modificaProfiloProvider);
    final azioni = ref.read(modificaProfiloProvider.notifier);
    final tema = Theme.of(context);
    if (stato.caricato) {
      _nome ??= TextEditingController(text: stato.bozza.nome);
      _presentazione ??= TextEditingController(text: stato.bozza.presentazione);
    }

    return PopScope(
      canPop: _uscitaConsentita || !stato.cambiato,
      onPopInvokedWithResult: (esce, _) {
        if (!esce) _chiediUscita();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(TestiProfilo.modificaTitolo,
              style: tema.textTheme.titleLarge),
        ),
        body: SafeArea(
          child: !stato.caricato
              ? const Center(child: CircularProgressIndicator())
              : _corpo(context, stato, azioni),
        ),
      ),
    );
  }

  Widget _corpo(BuildContext context, StatoModificaProfilo stato,
      ModificaProfiloNotifier azioni) {
    final tema = Theme.of(context);
    final bozza = stato.bozza;
    final errore = stato.operazione.errore;
    final zona = bozza.zona;
    Widget titolo(String testo) => Padding(
          padding: const EdgeInsets.only(bottom: SpaziatureApp.s),
          child: Semantics(
              header: true, child: Text(testo, style: tema.textTheme.titleLarge)),
        );
    const spazio = SizedBox(height: SpaziatureApp.xl);

    final contenuto = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SelettoreFoto(
          bozza: bozza,
          azioni: azioni,
          fotoEsistenteIl: stato.originale?.fotoAggiornataIl,
        ),
        const SizedBox(height: SpaziatureApp.l),
        CampoNome(
          controller: _nome!,
          onChanged: azioni.impostaNome,
          errore: bozza.erroreNome,
          abilitato: stato.identitaModificabile,
        ),
        if (!stato.identitaModificabile)
          Padding(
            padding: const EdgeInsets.only(top: SpaziatureApp.s),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_clock_outlined,
                    color: tema.colorScheme.secondary),
                const SizedBox(width: SpaziatureApp.s),
                Expanded(
                  child: Text(
                    TestiProfilo.identitaBloccata(
                        _dataOra(stato.identitaBloccataFinoA!)),
                    key: const Key('modifica_identita_bloccata'),
                    style: tema.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        spazio,
        titolo(TestiProfilo.zonaEtichetta),
        if (zona != null) ...[
          Text(
            TestiProfilo.cittaQuartiere(zona.citta, bozza.quartiereDaSalvare),
            key: const Key('modifica_zona'),
            style: tema.textTheme.bodyLarge,
          ),
          Text(
            zona.manuale
                ? TestiProfilo.zonaAMano
                : TestiProfilo.zonaDallaPosizione,
            style: tema.textTheme.bodyMedium
                ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
          ),
        ],
        if (bozza.quartiereDisponibile)
          SwitchListTile(
            key: const Key('modifica_mostra_quartiere'),
            contentPadding: EdgeInsets.zero,
            title: const Text(TestiProfilo.mostraQuartiere),
            value: bozza.mostraQuartiere,
            onChanged: azioni.impostaMostraQuartiere,
          ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('modifica_zona_posizione'),
          etichetta: TestiProfilo.aggiornaDallaPosizione,
          secondario: true,
          onPressed: stato.identitaModificabile
              ? () => _apriZona(AvvioZona.leggiSePermesso)
              : null,
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('modifica_zona_mano'),
          etichetta: TestiProfilo.cittaAManoModifica,
          secondario: true,
          onPressed: stato.identitaModificabile
              ? () => _apriZona(AvvioZona.manuale)
              : null,
        ),
        spazio,
        titolo(TestiProfilo.interessiTitolo),
        SelettoreInteressi(bozza: bozza, azioni: azioni),
        spazio,
        titolo(TestiProfilo.figliTitolo),
        SelettoreFigli(bozza: bozza, azioni: azioni),
        spazio,
        titolo(TestiProfilo.presentazioneTitolo),
        CampoPresentazione(
          controller: _presentazione!,
          onChanged: azioni.impostaPresentazione,
          errore: bozza.errorePresentazione,
        ),
        spazio,
        titolo(TestiProfilo.visibilitaTitolo),
        SwitchListTile(
          key: const Key('modifica_visibile'),
          contentPadding: EdgeInsets.zero,
          title: const Text(TestiProfilo.mostraProfilo),
          subtitle: const Text(TestiProfilo.mostraProfiloAiuto),
          value: bozza.visibile,
          onChanged: azioni.impostaVisibile,
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('modifica_errore'),
            testo: TestiProfilo.perErrore(errore),
          ),
        ],
      ],
    );

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                    maxWidth: SpaziatureApp.larghezzaMassima),
                child: contenuto,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            SpaziatureApp.margineSchermata,
            SpaziatureApp.s,
            SpaziatureApp.margineSchermata,
            SpaziatureApp.m,
          ),
          child: Center(
            child: SizedBox(
              width: SpaziatureApp.larghezzaMassima,
              child: PulsanteConIndicatore(
                chiave: const Key('modifica_salva'),
                etichetta: TestiProfilo.salva,
                inCorso: stato.operazione.inCorso,
                onPressed: stato.puoSalvare ? _salva : null,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "3/12/2026 alle 10:30", nell'ora locale.
String _dataOra(DateTime data) {
  final d = data.toLocal();
  String due(int n) => n.toString().padLeft(2, '0');
  return '${d.day}/${d.month}/${d.year} alle ${due(d.hour)}:${due(d.minute)}';
}
