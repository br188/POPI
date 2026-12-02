import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/formati_data.dart';
import '../../../core/testi/testi_chat.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/riepilogo_conversazione.dart';
import '../../../providers/chat_provider.dart';
import '../../../providers/servizi_provider.dart';
import '../../../providers/stato_accesso_provider.dart';
import '../../contatti/widgets/avatar_altro.dart';

/// Riga di Messaggi (chat.md §3.1): foto, nome, anteprima su una riga, ora e
/// tondino dei non letti. Con i non letti nome e anteprima in grassetto; con
/// il contatto chiuso l'anteprima è attenuata.
class RigaConversazione extends ConsumerWidget {
  const RigaConversazione({super.key, required this.voce});

  final VoceConversazione voce;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid)) ?? '';
    final adesso = ref.watch(orologioProvider)();
    final r = voce.riepilogo;
    final p = voce.profilo.value;
    final nonDisponibile = voce.profilo.hasValue && p == null;
    final nome =
        p?.nomeVisualizzato ??
        (nonDisponibile ? TestiChat.profiloNonDisponibile : '');
    final ultimo = r.ultimoMessaggio;
    final anteprima = ultimo == null
        ? TestiChat.primoMessaggio
        : '${r.ultimoMio(me) ? TestiChat.tu : ''}${ultimo.testo}';
    final data = r.aggiornataIl ?? ultimo?.inviatoIl;
    final quando = data == null ? '' : FormatiData.perElenco(data, adesso);
    final conNonLetti = r.nonLetti > 0;
    final numero = etichettaNumero(r.nonLetti);
    final attenuata = !voce.contattoAttivo;
    return Semantics(
      button: true,
      label: TestiChat.rigaVoce(
        nome: nome,
        nonLetti: r.nonLetti,
        anteprima: anteprima,
        quando: quando,
      ),
      excludeSemantics: true,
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
                AvatarAltro(uid: r.altro, profilo: voce.profilo, diametro: 52),
                const SizedBox(width: SpaziatureApp.m - 4),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              nome,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tema.textTheme.titleMedium?.copyWith(
                                fontWeight: conNonLetti
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: nonDisponibile
                                    ? colori.onSurfaceVariant
                                    : null,
                              ),
                            ),
                          ),
                          const SizedBox(width: SpaziatureApp.s),
                          Text(
                            quando,
                            style: tema.textTheme.bodySmall?.copyWith(
                              color: conNonLetti
                                  ? colori.primary
                                  : colori.onSurfaceVariant,
                              fontWeight: conNonLetti ? FontWeight.w700 : null,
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
                                fontWeight: conNonLetti
                                    ? FontWeight.w700
                                    : null,
                                color: attenuata || ultimo == null
                                    ? colori.onSurfaceVariant
                                    : colori.onSurface,
                              ),
                            ),
                          ),
                          if (numero != null) ...[
                            const SizedBox(width: SpaziatureApp.s),
                            Container(
                              key: Key('non_letti_${voce.chatId}'),
                              constraints: const BoxConstraints(
                                minWidth: 24,
                                minHeight: 24,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: colori.primary,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                numero,
                                style: tema.textTheme.labelSmall?.copyWith(
                                  color: colori.onPrimary,
                                  fontWeight: FontWeight.w800,
                                ),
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
