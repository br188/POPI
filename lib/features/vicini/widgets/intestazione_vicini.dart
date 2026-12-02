import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/profilo_provider.dart';
import '../../../providers/vicini_provider.dart';
import '../../profilo/widgets/avatar_profilo.dart';
import 'barra_filtri.dart';
import 'foglio_distanze.dart';
import 'selettore_raggio.dart';
import 'stati_elenco.dart';

/// Parte alta dell'elenco: titolo, zona, "Il mio profilo", avvisi, raggio,
/// riga sulla privacy e filtri (§3.1).
class IntestazioneVicini extends ConsumerWidget {
  const IntestazioneVicini({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final stato = ref.watch(elencoViciniProvider);
    final raggio = ref.watch(raggioViciniProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Saluto(),
                  Semantics(
                    header: true,
                    child: Text(
                      TestiVicini.titolo,
                      style: tema.textTheme.headlineMedium,
                    ),
                  ),
                  const _ZonaDiPartenza(),
                ],
              ),
            ),
            const _PulsanteMioProfilo(),
          ],
        ),
        if (stato.profiloNascosto)
          BannerInfo(
            icona: Icons.visibility_off_outlined,
            testo: TestiVicini.profiloNascosto,
            azione: TextButton(
              key: const Key('vicini_modifica_profilo'),
              style: TextButton.styleFrom(
                minimumSize: const Size(0, SpaziatureApp.areaMinima),
              ),
              onPressed: () => context.push(Percorsi.profiloModifica),
              child: const Text(TestiVicini.modificaProfilo),
            ),
          ),
        const SizedBox(height: SpaziatureApp.m - 2),
        SelettoreRaggio(
          raggioKm: raggio,
          onCambia: (km) =>
              ref.read(raggioViciniProvider.notifier).imposta(km),
        ),
        const RigaPrivacyDistanze(),
        const BarraFiltri(),
        if (stato.daCache)
          const BannerInfo(
            icona: Icons.cloud_off_outlined,
            testo: TestiVicini.offline,
          ),
      ],
    );
  }
}

/// "Ciao, Gian Luca!" sopra il titolo. Va a capo se il nome è lungo (360 dp,
/// testo al 200%) e non mostra mai la posizione.
class _Saluto extends ConsumerWidget {
  const _Saluto();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nome = ref.watch(profiloUtenteProvider).value?.nomeVisualizzato;
    if (nome == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: SpaziatureApp.xs),
      child: Text(
        nome.trim().isEmpty ? TestiAuth.homeSaluto : TestiProfilo.saluto(nome),
        key: const Key('vicini_saluto'),
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}

/// "Da Milano · Brera" (o "Da Milano (centro città)"): tocco → Modifica.
class _ZonaDiPartenza extends ConsumerWidget {
  const _ZonaDiPartenza();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilo = ref.watch(profiloUtenteProvider).value;
    if (profilo == null) return const SizedBox.shrink();
    final manuale = ref.watch(documentoUtenteProvider).value?.cittaManuale;
    final zona = manuale == true
        ? profilo.citta
        : TestiVicini.zona(profilo.citta, profilo.quartiere);
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Semantics(
      button: true,
      hint: TestiVicini.cambiaZona,
      excludeSemantics: true,
      label:
          '${TestiVicini.da}$zona'
          '${manuale == true ? TestiVicini.centroCitta : ''}',
      child: InkWell(
        key: const Key('vicini_zona'),
        onTap: () => context.push(Percorsi.profiloModifica),
        borderRadius: BorderRadius.circular(SpaziatureApp.s),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SpaziatureApp.areaMinima),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.place_outlined, size: 18, color: colori.primary),
              const SizedBox(width: SpaziatureApp.xs),
              Flexible(
                child: Text.rich(
                  TextSpan(
                    style: tema.textTheme.bodyLarge,
                    children: [
                      const TextSpan(text: TestiVicini.da),
                      TextSpan(
                        text: zona,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      if (manuale == true)
                        const TextSpan(text: TestiVicini.centroCitta),
                    ],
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

class _PulsanteMioProfilo extends ConsumerWidget {
  const _PulsanteMioProfilo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilo = ref.watch(profiloUtenteProvider).value;
    return Semantics(
      button: true,
      label: TestiVicini.ilMioProfilo,
      excludeSemantics: true,
      child: InkWell(
        key: const Key('home_profilo'),
        customBorder: const CircleBorder(),
        onTap: () => context.push(Percorsi.profilo),
        child: Padding(
          padding: const EdgeInsets.all(SpaziatureApp.xs),
          child: profilo == null
              ? const SizedBox(width: 44, height: 44)
              : AvatarProfiloUtente(
                  nome: profilo.nomeVisualizzato,
                  fotoAggiornataIl: profilo.fotoAggiornataIl,
                  diametro: 44,
                ),
        ),
      ),
    );
  }
}
