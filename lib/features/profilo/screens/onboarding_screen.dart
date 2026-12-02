import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_profilo.dart';
import '../../../models/errore_profilo.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../../../providers/onboarding_provider.dart';
import '../widgets/avatar_profilo.dart';
import '../widgets/campi_testo_profilo.dart';
import '../widgets/passo_zona.dart';
import '../widgets/scheda_profilo.dart';
import '../widgets/selettore_foto.dart';
import '../widgets/selettori_scelta.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';

/// Onboarding in 5 passi (S4, profilo.md §3.1–3.6). Dopo "Completa il
/// profilo" non si naviga: il router porta a Home.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _passi = 5;
  int _passo = 0; // 0..4
  late final TextEditingController _nome;
  late final TextEditingController _presentazione;

  @override
  void initState() {
    super.initState();
    final bozza = ref.read(bozzaOnboardingProvider);
    _nome = TextEditingController(text: bozza.nome);
    _presentazione = TextEditingController(text: bozza.presentazione);
  }

  @override
  void dispose() {
    _nome.dispose();
    _presentazione.dispose();
    super.dispose();
  }

  void _vaiA(int passo) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _passo = passo);
  }

  Future<void> _esci() async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiProfilo.esciTitolo),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiProfilo.annulla),
          ),
          FilledButton(
            key: const Key('onboarding_esci_conferma'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiProfilo.esci),
          ),
        ],
      ),
    );
    if (conferma == true) await ref.read(uscitaProvider.notifier).esci();
  }

  @override
  Widget build(BuildContext context) {
    final bozza = ref.watch(bozzaOnboardingProvider);
    final azioni = ref.read(bozzaOnboardingProvider.notifier);
    final completamento = ref.watch(completamentoProfiloProvider);

    final Widget contenuto;
    Widget? piede;
    switch (_passo) {
      case 0:
        contenuto = _passoNome(bozza, azioni);
        piede = _avanti(bozza.erroreNome == null);
      case 1:
        contenuto = PassoZona(
          zonaIniziale: bozza.zona,
          mostraQuartiereIniziale: bozza.mostraQuartiere,
          onConfermata: (zona, mostra) {
            azioni.impostaZona(zona);
            azioni.impostaMostraQuartiere(mostra);
            _vaiA(2);
          },
        );
      case 2:
        contenuto = _passoInteressi(bozza, azioni);
        piede = _avanti(bozza.erroreInteressi == null);
      case 3:
        contenuto = _passoFigli(bozza, azioni);
        piede = _piedeFigli(bozza, azioni);
      default:
        contenuto = _passoPresentazione(bozza, azioni, completamento.errore);
        piede = _piedeCompleta(bozza, completamento.inCorso);
    }

    return PopScope(
      canPop: _passo == 0,
      onPopInvokedWithResult: (esce, _) {
        if (!esce) _vaiA(_passo - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          leading: _passo == 0
              ? null
              : IconButton(
                  key: const Key('onboarding_indietro'),
                  tooltip: TestiProfilo.indietro,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => _vaiA(_passo - 1),
                ),
          title: Text(
            TestiProfilo.passoDi(_passo + 1),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          actions: [
            PopupMenuButton<void>(
              key: const Key('onboarding_menu'),
              tooltip: TestiProfilo.menu,
              itemBuilder: (_) => [
                PopupMenuItem<void>(
                  key: const Key('onboarding_esci'),
                  onTap: _esci,
                  child: const Text(TestiProfilo.esci),
                ),
              ],
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: LinearProgressIndicator(
              value: (_passo + 1) / _passi,
              semanticsLabel: TestiProfilo.passoDi(_passo + 1),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.symmetric(
                    horizontal: SpaziatureApp.margineSchermata,
                    vertical: SpaziatureApp.l,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          maxWidth: SpaziatureApp.larghezzaMassima),
                      child: contenuto,
                    ),
                  ),
                ),
              ),
              if (piede != null)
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
                      child: piede,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _titolo(String testo) => Padding(
        padding: const EdgeInsets.only(bottom: SpaziatureApp.m),
        child: Semantics(
          header: true,
          child: Text(testo, style: Theme.of(context).textTheme.headlineMedium),
        ),
      );

  Widget _avanti(bool abilitato) => PulsanteConIndicatore(
        chiave: const Key('onboarding_avanti'),
        etichetta: TestiProfilo.avanti,
        onPressed: abilitato ? () => _vaiA(_passo + 1) : null,
      );

  Widget _passoNome(BozzaProfilo bozza, BozzaOnboardingNotifier azioni) {
    final errore = bozza.nome.isEmpty ? null : bozza.erroreNome;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(TestiProfilo.nomeTitolo),
        Text(TestiProfilo.nomeAiuto,
            style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: SpaziatureApp.l),
        SelettoreFoto(bozza: bozza, azioni: azioni),
        const SizedBox(height: SpaziatureApp.l),
        CampoNome(
          controller: _nome,
          onChanged: azioni.impostaNome,
          errore: errore,
        ),
      ],
    );
  }

  Widget _passoInteressi(BozzaProfilo bozza, BozzaOnboardingNotifier azioni) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(TestiProfilo.interessiTitolo),
        SelettoreInteressi(bozza: bozza, azioni: azioni),
      ],
    );
  }

  Widget _passoFigli(BozzaProfilo bozza, BozzaOnboardingNotifier azioni) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(TestiProfilo.figliTitolo),
        Text(TestiProfilo.figliAiuto,
            style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: SpaziatureApp.l),
        SelettoreFigli(bozza: bozza, azioni: azioni),
      ],
    );
  }

  Widget _piedeFigli(BozzaProfilo bozza, BozzaOnboardingNotifier azioni) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _avanti(bozza.erroreFigli == null),
        TextButton(
          key: const Key('onboarding_salta'),
          onPressed: () {
            azioni.saltaFigli();
            _vaiA(4);
          },
          child: const Text(TestiProfilo.salta),
        ),
      ],
    );
  }

  Widget _passoPresentazione(
      BozzaProfilo bozza, BozzaOnboardingNotifier azioni, ErroreProfilo? errore) {
    final tema = Theme.of(context);
    final zona = bozza.zona;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _titolo(TestiProfilo.presentazioneTitolo),
        CampoPresentazione(
          controller: _presentazione,
          onChanged: azioni.impostaPresentazione,
          errore: bozza.errorePresentazione,
        ),
        const SizedBox(height: SpaziatureApp.l),
        Semantics(
          header: true,
          child: Text(TestiProfilo.anteprimaTitolo,
              style: tema.textTheme.titleMedium),
        ),
        const SizedBox(height: SpaziatureApp.s),
        SchedaProfilo(
          avatar: AvatarProfilo(nome: bozza.nome, byteFoto: bozza.fotoNuova),
          nome: bozza.nome.trim(),
          citta: zona?.citta ?? '',
          quartiere: bozza.quartiereDaSalvare,
          interessi: bozza.interessi,
          figliNumero: bozza.figliNumero,
          figliFasce: bozza.figliFasce,
          presentazione: bozza.presentazione,
        ),
        const SizedBox(height: SpaziatureApp.m),
        Text(
          TestiProfilo.notaNascondi,
          style: tema.textTheme.bodyMedium
              ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
        ),
        if (errore != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          MessaggioAuth(
            chiave: const Key('completa_errore'),
            testo: TestiProfilo.perErrore(errore),
          ),
        ],
      ],
    );
  }

  Widget _piedeCompleta(BozzaProfilo bozza, bool inCorso) {
    final stato = ref.watch(completamentoProfiloProvider);
    final notifier = ref.read(completamentoProfiloProvider.notifier);
    final fotoFallita = stato.errore == ErroreProfilo.caricamentoFotoFallito;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PulsanteConIndicatore(
          chiave: const Key('onboarding_completa'),
          etichetta: fotoFallita ? TestiProfilo.riprova : TestiProfilo.completa,
          inCorso: inCorso,
          onPressed: bozza.valida ? () => notifier.completa() : null,
        ),
        if (fotoFallita) ...[
          const SizedBox(height: SpaziatureApp.s),
          PulsanteConIndicatore(
            chiave: const Key('onboarding_senza_foto'),
            etichetta: TestiProfilo.continuaSenzaFoto,
            secondario: true,
            onPressed: () => notifier.completa(senzaFoto: true),
          ),
        ],
      ],
    );
  }
}
