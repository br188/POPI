import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_eventi.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/filtri_eventi.dart';
import '../../../providers/eventi_provider.dart';

/// Chip dei filtri rapidi in una riga scorrevole (eventi.md §3.1, §4.3):
/// periodo (scelta singola), "Gratis" (sì/no), "Con bambini" / "Solo papà"
/// (scelta singola facoltativa: un secondo tocco la toglie).
class BarraFiltriEventi extends ConsumerWidget {
  const BarraFiltriEventi({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filtri = ref.watch(filtriEventiProvider);
    final notificatore = ref.read(filtriEventiProvider.notifier);
    Widget chip({
      required Key chiave,
      required String testo,
      required bool attivo,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.only(right: SpaziatureApp.s),
        child: Semantics(
          button: true,
          selected: attivo,
          label: TestiEventi.filtroAttivo(testo, attivo),
          excludeSemantics: true,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SpaziatureApp.areaMinima,
            ),
            child: Center(
              child: FilterChip(
                key: chiave,
                label: Text(testo),
                selected: attivo,
                showCheckmark: true,
                onSelected: (_) => onTap(),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: SpaziatureApp.areaMinima,
      // Riga con tutti i chip sempre costruiti (lettore di schermo).
      child: SingleChildScrollView(
        key: const Key('eventi_filtri'),
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final p in PeriodoEventi.values)
              chip(
                chiave: Key('filtro_${p.name}'),
                testo: TestiEventi.periodo(p),
                attivo: filtri.periodo == p,
                onTap: () => notificatore.imposta(filtri.copia(periodo: p)),
              ),
            chip(
              chiave: const Key('filtro_gratis'),
              testo: TestiEventi.gratis,
              attivo: filtri.gratis,
              onTap: () =>
                  notificatore.imposta(filtri.copia(gratis: !filtri.gratis)),
            ),
            for (final t in TipoEventi.values)
              chip(
                chiave: Key('filtro_${t.name}'),
                testo: TestiEventi.tipo(t),
                attivo: filtri.tipo == t,
                onTap: () => notificatore.imposta(
                  filtri.tipo == t
                      ? filtri.copia(togliTipo: true)
                      : filtri.copia(tipo: t),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
