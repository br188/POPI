import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/contatti_provider.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import '../../profilo/widgets/avatar_altro.dart';
import 'azioni_contatti.dart';

/// Scheda di una richiesta ricevuta (contatti.md §3.3): foto, nome, zona,
/// saluto (3 righe) e "Accetta" / "Rifiuta". Tocco sulla scheda → profilo.
class SchedaRichiesta extends ConsumerWidget {
  const SchedaRichiesta({super.key, required this.voce});

  final VoceContatto voce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final p = voce.profilo.value;
    final nome = p == null
        ? (voce.profilo.isLoading ? '' : TestiContatti.profiloNonDisponibile)
        : p.nomeVisualizzato;
    final nomeAzioni = nomeOSegnaposto(p?.nomeVisualizzato);
    final zona = p == null
        ? ''
        : TestiVicini.zona(p.cittaCasa ?? '', p.quartiere);
    final saluto = voce.documento.saluto.trim();
    final inCorso = ref.watch(
      azioneContattoProvider(voce.uid).select((s) => s.inCorso != null),
    );
    return Semantics(
      container: true,
      label: TestiContatti.richiestaDa(nome, zona, saluto),
      child: Container(
        key: Key('richiesta_${voce.uid}'),
        margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
        decoration: BoxDecoration(
          color: colori.surface,
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          border: Border.all(color: colori.outline.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              key: Key('richiesta_apri_${voce.uid}'),
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
              onTap: () => context.push(Percorsi.papaDi(voce.uid)),
              child: Padding(
                padding: const EdgeInsets.all(SpaziatureApp.m),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: AvatarAltro(
                        uid: voce.uid,
                        profilo: voce.profilo,
                        diametro: 48,
                      ),
                    ),
                    const SizedBox(width: SpaziatureApp.m - 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nome, style: tema.textTheme.titleMedium),
                          if (zona.isNotEmpty)
                            Text(
                              zona,
                              style: tema.textTheme.bodyMedium?.copyWith(
                                color: colori.onSurfaceVariant,
                              ),
                            ),
                          if (saluto.isNotEmpty) ...[
                            const SizedBox(height: SpaziatureApp.s),
                            Text(
                              TestiContatti.saluto(saluto),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SpaziatureApp.m,
                0,
                SpaziatureApp.m,
                SpaziatureApp.m,
              ),
              child: Wrap(
                spacing: SpaziatureApp.s,
                runSpacing: SpaziatureApp.s,
                children: [
                  if (!voce.nonDisponibile)
                    FilledButton(
                      key: Key('richiesta_accetta_${voce.uid}'),
                      onPressed: inCorso
                          ? null
                          : () => accettaRichiesta(
                              context,
                              ref,
                              uid: voce.uid,
                              nome: nomeAzioni,
                            ),
                      child: const Text(TestiContatti.accetta),
                    ),
                  OutlinedButton(
                    key: Key('richiesta_rifiuta_${voce.uid}'),
                    onPressed: inCorso
                        ? null
                        : () => rifiutaRichiesta(
                            context,
                            ref,
                            uid: voce.uid,
                            nome: nomeAzioni,
                          ),
                    child: const Text(TestiContatti.rifiuta),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
