import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/contatti_provider.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import '../../profilo/widgets/avatar_altro.dart';
import 'azioni_contatti.dart';

/// Riga di una richiesta inviata (contatti.md §3.4): foto, nome,
/// "Inviata il 2 dicembre" e "Ritira".
class RigaRichiestaInviata extends ConsumerWidget {
  const RigaRichiestaInviata({super.key, required this.voce});

  final VoceContatto voce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final p = voce.profilo.value;
    final nome =
        p?.nomeVisualizzato ??
        (voce.profilo.isLoading ? '' : TestiContatti.profiloNonDisponibile);
    final inCorso = ref.watch(
      azioneContattoProvider(voce.uid).select((s) => s.inCorso != null),
    );
    final data = TestiContatti.inviataIl(voce.documento.creataIl);
    return Semantics(
      container: true,
      label: '$nome. $data',
      child: Padding(
        key: Key('inviata_${voce.uid}'),
        padding: const EdgeInsets.only(top: SpaziatureApp.s + 4),
        child: Row(
          children: [
            ExcludeSemantics(
              child: AvatarAltro(uid: voce.uid, profilo: voce.profilo),
            ),
            const SizedBox(width: SpaziatureApp.m - 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(nome, style: tema.textTheme.titleMedium),
                  Text(
                    data,
                    style: tema.textTheme.bodyMedium?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              key: Key('inviata_ritira_${voce.uid}'),
              onPressed: inCorso
                  ? null
                  : () => ritiraRichiesta(
                      context,
                      ref,
                      uid: voce.uid,
                      nome: nomeOSegnaposto(p?.nomeVisualizzato),
                    ),
              child: const Text(TestiContatti.ritira),
            ),
          ],
        ),
      ),
    );
  }
}

enum _VoceMenu { scrivi, rimuovi, segnala, blocca }

/// Riga di un contatto (§3.4): foto, nome, zona; tocco → scheda; menu con
/// "Scrivi", "Rimuovi contatto" e "Blocca". Con il profilo non disponibile
/// solo "Rimuovi contatto" e nessuna foto.
class RigaContatto extends ConsumerWidget {
  const RigaContatto({super.key, required this.voce});

  final VoceContatto voce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final p = voce.profilo.value;
    final nonDisponibile = voce.nonDisponibile;
    final nome =
        p?.nomeVisualizzato ??
        (nonDisponibile ? TestiContatti.profiloNonDisponibile : '');
    final nomeAzioni = nomeOSegnaposto(p?.nomeVisualizzato);
    final zona = p == null
        ? ''
        : TestiVicini.zona(p.cittaCasa ?? '', p.quartiere);
    final chatId = ref.watch(chatDirettaConProvider(voce.uid));
    return Semantics(
      container: true,
      label: zona.isEmpty ? nome : '$nome, $zona',
      child: Row(
        key: Key('contatto_${voce.uid}'),
        children: [
          Expanded(
            child: InkWell(
              key: Key('contatto_apri_${voce.uid}'),
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
              onTap: nonDisponibile
                  ? null
                  : () => context.push(Percorsi.papaDi(voce.uid)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: SpaziatureApp.areaMinima,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SpaziatureApp.s,
                  ),
                  child: Row(
                    children: [
                      ExcludeSemantics(
                        child: AvatarAltro(
                          uid: voce.uid,
                          profilo: voce.profilo,
                        ),
                      ),
                      const SizedBox(width: SpaziatureApp.m - 4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nome,
                              style: tema.textTheme.titleMedium?.copyWith(
                                color: nonDisponibile
                                    ? colori.onSurfaceVariant
                                    : null,
                              ),
                            ),
                            if (zona.isNotEmpty)
                              Text(
                                zona,
                                style: tema.textTheme.bodyMedium?.copyWith(
                                  color: colori.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          PopupMenuButton<_VoceMenu>(
            key: Key('contatto_menu_${voce.uid}'),
            tooltip: TestiContatti.menuAzioni,
            onSelected: (v) async {
              switch (v) {
                case _VoceMenu.scrivi:
                  if (chatId != null) context.push(Percorsi.chatDi(chatId));
                case _VoceMenu.rimuovi:
                  await rimuoviContatto(
                    context,
                    ref,
                    uid: voce.uid,
                    nome: nomeAzioni,
                  );
                case _VoceMenu.segnala:
                  await segnala(context, ref, uid: voce.uid, nome: nomeAzioni);
                case _VoceMenu.blocca:
                  await bloccaConDialogo(
                    context,
                    ref,
                    uid: voce.uid,
                    nome: nomeAzioni,
                  );
              }
            },
            itemBuilder: (_) => [
              if (!nonDisponibile)
                PopupMenuItem(
                  key: const Key('contatto_menu_scrivi'),
                  value: _VoceMenu.scrivi,
                  child: const Text(TestiContatti.scriviBreve),
                ),
              PopupMenuItem(
                key: const Key('contatto_menu_rimuovi'),
                value: _VoceMenu.rimuovi,
                child: const Text(TestiContatti.rimuoviContatto),
              ),
              if (!nonDisponibile) ...[
                PopupMenuItem(
                  key: const Key('contatto_menu_segnala'),
                  value: _VoceMenu.segnala,
                  child: Text(TestiContatti.segnala(nomeAzioni)),
                ),
                PopupMenuItem(
                  key: const Key('contatto_menu_blocca'),
                  value: _VoceMenu.blocca,
                  child: Text(TestiContatti.blocca(nomeAzioni)),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
