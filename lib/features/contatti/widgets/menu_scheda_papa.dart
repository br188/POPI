import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../models/relazione_contatto.dart';
import '../../../providers/contatti_provider.dart';
import '../../sicurezza/widgets/dialoghi_sicurezza.dart';
import 'azioni_contatti.dart';

enum _Voce { rimuovi, segnala, blocca }

/// Menu ⋯ della scheda di un papà (contatti.md §3.1): "Rimuovi contatto"
/// (solo se è un contatto), "Segnala Luca", "Blocca Luca".
class MenuSchedaPapa extends ConsumerWidget {
  const MenuSchedaPapa({super.key, required this.uid, required this.nome});

  final String uid;
  final String nome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eContatto =
        ref.watch(relazioneProvider(uid)).value?.stato ==
        StatoRelazione.contatto;
    return PopupMenuButton<_Voce>(
      key: const Key('scheda_menu'),
      tooltip: TestiContatti.menuAzioni,
      onSelected: (voce) async {
        switch (voce) {
          case _Voce.rimuovi:
            await rimuoviContatto(context, ref, uid: uid, nome: nome);
          case _Voce.segnala:
            final bloccato = await segnala(context, ref, uid: uid, nome: nome);
            if (bloccato && context.mounted) _tornaIndietro(context);
          case _Voce.blocca:
            final bloccato = await bloccaConDialogo(
              context,
              ref,
              uid: uid,
              nome: nome,
            );
            if (bloccato && context.mounted) _tornaIndietro(context);
        }
      },
      itemBuilder: (_) => [
        if (eContatto)
          PopupMenuItem(
            key: const Key('scheda_menu_rimuovi'),
            value: _Voce.rimuovi,
            child: const Text(TestiContatti.rimuoviContatto),
          ),
        PopupMenuItem(
          key: const Key('scheda_menu_segnala'),
          value: _Voce.segnala,
          child: Text(TestiContatti.segnala(nome)),
        ),
        PopupMenuItem(
          key: const Key('scheda_menu_blocca'),
          value: _Voce.blocca,
          child: Text(TestiContatti.blocca(nome)),
        ),
      ],
    );
  }

  /// Dopo il blocco si torna a dove si era prima della scheda.
  void _tornaIndietro(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(Percorsi.home);
}
