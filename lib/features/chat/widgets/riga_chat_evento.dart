import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/formati_data.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/eventi_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../../providers/stato_accesso_provider.dart';

/// Riga di Messaggi per la chat di un evento (eventi.md §3.8): icona
/// dell'evento, titolo, anteprima e un pallino (non un numero) quando ci
/// sono messaggi nuovi.
class RigaChatEvento extends ConsumerWidget {
  const RigaChatEvento({super.key, required this.voce});

  final VoceChatEvento voce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid)) ?? '';
    final adesso = ref.watch(orologioProvider)();
    final ultimo = voce.ultimoMessaggio;
    final anteprima = ultimo == null
        ? TestiEventi.chatEventoNonAnteprima
        : '${ultimo.autore == me ? TestiChat.tu : ''}${ultimo.testo}';
    final data = ultimo?.inviatoIl;
    final quando = data == null
        ? FormatiData.perElenco(voce.evento.inizio, adesso)
        : FormatiData.perElenco(data, adesso);
    final nuovi = voce.pallino;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: TestiEventi.rigaChatEvento(
        titolo: voce.evento.titolo,
        nuovi: nuovi,
        anteprima: anteprima,
        quando: quando,
      ),
      child: InkWell(
        key: Key('conversazione_${voce.chatId}'),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        onTap: () => context.push(Percorsi.chatDi(voce.chatId)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.s),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: colori.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.event, color: colori.primary),
                ),
                const SizedBox(width: SpaziatureApp.m - 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              voce.evento.titolo,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.titleMedium?.copyWith(
                                fontWeight: nuovi
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: SpaziatureApp.s),
                          Text(
                            quando,
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: nuovi
                                  ? colori.primary
                                  : colori.onSurfaceVariant,
                              fontWeight: nuovi ? FontWeight.w700 : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              anteprima,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.bodyMedium?.copyWith(
                                fontWeight: nuovi ? FontWeight.w700 : null,
                                color: ultimo == null
                                    ? colori.onSurfaceVariant
                                    : colori.onSurface,
                              ),
                            ),
                          ),
                          if (nuovi) ...[
                            const SizedBox(width: SpaziatureApp.s),
                            Container(
                              key: Key('pallino_${voce.chatId}'),
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: colori.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
