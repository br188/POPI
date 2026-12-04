import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_citta.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../providers/citta_provider.dart';
import 'foglio_dove_cerchi.dart';

/// Barra della città (citta-ricerca.md §3.1): riga toccabile con il luogo
/// attivo; il tocco apre il foglio "Dove cerchi?". Il luogo è unico per
/// l'app: lo stesso componente va in cima a Papà vicini e a Eventi.
class BarraCitta extends ConsumerWidget {
  const BarraCitta({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stato = ref.watch(luogoAttivoProvider);
    final luogo = stato.value?.luogo;
    final caricamento = stato.isLoading && !stato.hasValue;
    final nome = luogo == null
        ? TestiCitta.scegliCitta
        : TestiCitta.nomeLuogo(luogo);
    final sotto = luogo is LuogoCasa ? TestiCitta.latuaZona : null;
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Semantics(
      button: true,
      excludeSemantics: true,
      label: caricamento
          ? TestiCitta.caricamento
          : TestiCitta.barraEtichetta(nome),
      child: Material(
        color: colori.surfaceContainerHighest.withValues(alpha: 0.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          side: BorderSide(color: colori.outline.withValues(alpha: 0.4)),
        ),
        child: InkWell(
          key: const Key('barra_citta'),
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          ),
          onTap: caricamento ? null : () => mostraFoglioDoveCerchi(context),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SpaziatureApp.m,
                vertical: SpaziatureApp.s,
              ),
              child: Row(
                children: [
                  Icon(Icons.place_outlined, color: colori.primary),
                  const SizedBox(width: SpaziatureApp.s + 4),
                  Expanded(
                    child: caricamento
                        ? const LinearProgressIndicator()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nome,
                                key: const Key('barra_citta_nome'),
                                style: tema.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (sotto != null)
                                Text(
                                  sotto,
                                  style: tema.textTheme.bodySmall?.copyWith(
                                    color: colori.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                  ),
                  Icon(Icons.expand_more, color: colori.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
