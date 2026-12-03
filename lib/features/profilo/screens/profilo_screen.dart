import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/testi/testi_sicurezza.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/profilo.dart';
import '../../../providers/azioni_accesso_provider.dart';
import '../../../providers/profilo_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../widgets/avatar_profilo.dart';
import '../widgets/scheda_come_crescere.dart';
import '../widgets/scheda_profilo.dart';

/// Il mio profilo (S5, profilo.md §3.7): come mi vedono gli altri papà.
class ProfiloScreen extends ConsumerWidget {
  const ProfiloScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilo = ref.watch(profiloUtenteProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          TestiProfilo.profiloTitolo,
          style: Theme.of(context).textTheme.titleLarge,
        ),
      ),
      body: SafeArea(
        child: profilo.when(
          loading: () => Center(
            child: Semantics(
              label: TestiAuth.avvioCaricamento,
              child: const CircularProgressIndicator(),
            ),
          ),
          error: (_, _) =>
              _Errore(onRiprova: () => ref.invalidate(profiloUtenteProvider)),
          data: (p) => p == null
              ? const Center(child: CircularProgressIndicator())
              : _Corpo(profilo: p),
        ),
      ),
    );
  }
}

class _Errore extends StatelessWidget {
  const _Errore({required this.onRiprova});

  final VoidCallback onRiprova;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MessaggioAuth(testo: TestiAuth.avvioNonConnesso),
            const SizedBox(height: SpaziatureApp.m),
            PulsanteConIndicatore(
              chiave: const Key('profilo_riprova'),
              etichetta: TestiProfilo.riprova,
              onPressed: onRiprova,
            ),
          ],
        ),
      ),
    );
  }
}

class _Corpo extends ConsumerWidget {
  const _Corpo({required this.profilo});

  final Profilo profilo;

  Future<void> _esci(BuildContext context, WidgetRef ref) async {
    final conferma = await showDialog<bool>(
      context: context,
      builder: (contesto) => AlertDialog(
        title: const Text(TestiAuth.esciTitolo),
        actions: [
          TextButton(
            key: const Key('home_esci_annulla'),
            onPressed: () => Navigator.of(contesto).pop(false),
            child: const Text(TestiAuth.annulla),
          ),
          FilledButton(
            key: const Key('home_esci_conferma'),
            onPressed: () => Navigator.of(contesto).pop(true),
            child: const Text(TestiAuth.esciConferma),
          ),
        ],
      ),
    );
    if (conferma == true) {
      await ref.read(uscitaProvider.notifier).esci();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uscita = ref.watch(uscitaProvider);
    final tema = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: SpaziatureApp.larghezzaMassima,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const BannerSospeso(),
              if (profilo.visibile)
                Text(
                  TestiProfilo.cosiTiVedono,
                  key: const Key('profilo_nota_visibile'),
                  textAlign: TextAlign.center,
                  style: tema.textTheme.bodyMedium?.copyWith(
                    color: tema.colorScheme.onSurfaceVariant,
                  ),
                )
              else
                const MessaggioAuth(
                  chiave: Key('profilo_nascosto'),
                  testo: TestiProfilo.profiloNascosto,
                ),
              const SizedBox(height: SpaziatureApp.m),
              SchedaProfilo(
                avatar: AvatarProfiloUtente(
                  nome: profilo.nomeVisualizzato,
                  fotoAggiornataIl: profilo.fotoAggiornataIl,
                ),
                nome: profilo.nomeVisualizzato,
                citta: profilo.cittaCasa,
                quartiere: profilo.quartiere,
                interessi: profilo.interessi,
                figliNumero: profilo.figliNumero,
                figliFasce: profilo.figliFasce,
                presentazione: profilo.presentazione,
              ),
              const SizedBox(height: SpaziatureApp.m),
              _RigaZonaCasa(profilo: profilo),
              const SizedBox(height: SpaziatureApp.m),
              SchedaComeCrescere(profilo: profilo),
              const SizedBox(height: SpaziatureApp.l),
              const _PrivacyESicurezza(),
              const SizedBox(height: SpaziatureApp.l),
              PulsanteConIndicatore(
                chiave: const Key('profilo_modifica'),
                etichetta: TestiProfilo.modificaProfilo,
                onPressed: () => context.push(Percorsi.profiloModifica),
              ),
              if (uscita.errore != null) ...[
                const SizedBox(height: SpaziatureApp.m),
                MessaggioAuth(testo: TestiErrori.perAccesso(uscita.errore!)),
              ],
              const SizedBox(height: SpaziatureApp.s),
              PulsanteConIndicatore(
                chiave: const Key('home_esci'),
                etichetta: TestiAuth.esci,
                secondario: true,
                inCorso: uscita.inCorso,
                onPressed: () => _esci(context, ref),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sezione "Privacy e sicurezza" (sicurezza.md §2): contatti e bloccati.
class _PrivacyESicurezza extends StatelessWidget {
  const _PrivacyESicurezza();

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget voce(Key chiave, IconData icona, String testo, String percorso) =>
        ListTile(
          key: chiave,
          minTileHeight: SpaziatureApp.areaMinima,
          contentPadding: EdgeInsets.zero,
          leading: Icon(icona),
          title: Text(testo),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(percorso),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            TestiProfilo.privacySicurezza,
            style: tema.textTheme.titleMedium,
          ),
        ),
        voce(
          const Key('profilo_contatti'),
          Icons.group_outlined,
          TestiContatti.contattiTitolo,
          Percorsi.contatti,
        ),
        voce(
          const Key('profilo_bloccati'),
          Icons.block_outlined,
          TestiSicurezza.bloccatiTitolo,
          Percorsi.bloccati,
        ),
      ],
    );
  }
}

/// Riga "Zona di casa" (citta-ricerca.md §3.4, §3.7): apre `/zona-casa`.
class _RigaZonaCasa extends StatelessWidget {
  const _RigaZonaCasa({required this.profilo});

  final Profilo profilo;

  @override
  Widget build(BuildContext context) {
    final citta = profilo.cittaCasa;
    final valore = citta == null
        ? TestiCitta.zonaNonIndicata
        : TestiProfilo.cittaQuartiere(citta, profilo.quartiere);
    return ListTile(
      key: const Key('profilo_zona_casa'),
      minTileHeight: SpaziatureApp.areaMinima,
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.home_outlined),
      title: const Text(TestiCitta.zonaTitolo),
      subtitle: Text(valore),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(Percorsi.zonaCasa),
    );
  }
}
