import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_errori.dart';
import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_sicurezza.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/blocco.dart';
import '../../../providers/sicurezza_provider.dart';
import '../../profilo/widgets/avatar_profilo.dart';
import '../../vicini/widgets/stati_elenco.dart';
import '../widgets/dialoghi_sicurezza.dart';

/// Papà bloccati (`/bloccati`, sicurezza.md §3.2): elenco con "Sblocca" e
/// "Segnala". Nessuna foto: il profilo di un bloccato non si legge.
class BloccatiScreen extends ConsumerWidget {
  const BloccatiScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bloccati = ref.watch(bloccatiProvider);
    final tema = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const Key('bloccati_indietro'),
          tooltip: TestiProfilo.indietro,
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go(Percorsi.profilo),
        ),
        title: Text(
          TestiSicurezza.bloccatiTitolo,
          style: tema.textTheme.titleLarge,
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: SpaziatureApp.larghezzaMassima,
            ),
            child: bloccati.when(
              loading: () => Center(
                child: Semantics(
                  label: TestiProfilo.caricamento,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
                child: StatoMessaggio(
                  icona: Icons.error_outline,
                  titolo: TestiErrori.sconosciuto,
                  azioni: [
                    FilledButton(
                      key: const Key('bloccati_riprova'),
                      onPressed: () => ref.invalidate(bloccatiProvider),
                      child: const Text(TestiProfilo.riprova),
                    ),
                  ],
                ),
              ),
              data: (lista) => ListView(
                padding: const EdgeInsets.all(SpaziatureApp.margineSchermata),
                children: [
                  Text(
                    TestiSicurezza.bloccatiRiga,
                    key: const Key('bloccati_riga'),
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (lista.isEmpty)
                    const StatoMessaggio(
                      icona: Icons.block_outlined,
                      titolo: TestiSicurezza.bloccatiVuoto,
                    )
                  else
                    for (final b in lista) _RigaBloccato(blocco: b),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RigaBloccato extends ConsumerWidget {
  const _RigaBloccato({required this.blocco});

  final Blocco blocco;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final nome = nomeOSegnaposto(blocco.nomeBloccato);
    final inCorso = ref.watch(
      azioniSicurezzaProvider.select((s) => s.inCorso != null),
    );
    return Semantics(
      container: true,
      label: '$nome. ${TestiSicurezza.bloccatoIl(blocco.creatoIl)}',
      child: Padding(
        key: Key('bloccato_${blocco.bloccato}'),
        padding: const EdgeInsets.only(top: SpaziatureApp.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: AvatarProfilo(nome: nome, diametro: 48),
                ),
                const SizedBox(width: SpaziatureApp.m - 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nome, style: tema.textTheme.titleMedium),
                      Text(
                        TestiSicurezza.bloccatoIl(blocco.creatoIl),
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: tema.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  key: Key('sblocca_${blocco.bloccato}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      SpaziatureApp.areaMinima,
                      SpaziatureApp.areaMinima,
                    ),
                  ),
                  onPressed: inCorso
                      ? null
                      : () => sbloccaConDialogo(
                          context,
                          ref,
                          uid: blocco.bloccato,
                          nome: nome,
                        ),
                  child: const Text(TestiSicurezza.sblocca),
                ),
                PopupMenuButton<String>(
                  key: Key('bloccato_menu_${blocco.bloccato}'),
                  tooltip: TestiSicurezza.menuRiga,
                  onSelected: (_) =>
                      segnala(context, ref, uid: blocco.bloccato, nome: nome),
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'segnala',
                      child: Text('Segnala $nome'),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
