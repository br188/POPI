import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/vicini_provider.dart';
import 'foglio_filtri.dart';

/// Pulsante "Filtri · N" e, accanto, i filtri attivi come chip rimovibili.
class BarraFiltri extends ConsumerWidget {
  const BarraFiltri({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtri = ref.watch(filtriViciniProvider);
    final notifier = ref.read(filtriViciniProvider.notifier);
    final colori = Theme.of(context).colorScheme;
    return Wrap(
      spacing: SpaziatureApp.s,
      runSpacing: SpaziatureApp.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ActionChip(
          key: const Key('vicini_filtri'),
          avatar: Icon(Icons.tune, size: 18, color: colori.primary),
          label: Text(TestiVicini.filtriConNumero(filtri.numeroAttivi)),
          side: BorderSide(color: colori.primary),
          labelStyle: TextStyle(
            color: colori.primary,
            fontWeight: FontWeight.w700,
          ),
          onPressed: () => mostraFoglioFiltri(context),
        ),
        for (final f in filtri.fasceFigli)
          InputChip(
            label: Text(
              TestiVicini.figliChip(TestiVicini.fasciaFiglioBreve(f)),
            ),
            deleteButtonTooltipMessage: TestiVicini.togliFiltro(
              TestiProfilo.fascia(f),
            ),
            onDeleted: () => notifier.invertiFascia(f),
          ),
        for (final i in filtri.interessi)
          InputChip(
            label: Text(TestiProfilo.interesse(i)),
            deleteButtonTooltipMessage: TestiVicini.togliFiltro(
              TestiProfilo.interesse(i),
            ),
            onDeleted: () => notifier.invertiInteresse(i),
          ),
      ],
    );
  }
}
