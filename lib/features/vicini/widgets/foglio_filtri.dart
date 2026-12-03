import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/costanti_profilo.dart';
import '../../../providers/profilo_provider.dart';
import '../../../providers/vicini_provider.dart';

/// Apre il foglio dei filtri (età dei figli e interessi, §6).
Future<void> mostraFoglioFiltri(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _FoglioFiltri(),
  );
}

class _FoglioFiltri extends ConsumerStatefulWidget {
  const _FoglioFiltri();

  @override
  ConsumerState<_FoglioFiltri> createState() => _FoglioFiltriState();
}

class _FoglioFiltriState extends ConsumerState<_FoglioFiltri> {
  late Set<String> _fasce;
  late Set<String> _interessi;

  @override
  void initState() {
    super.initState();
    final attuali = ref.read(filtriViciniProvider);
    _fasce = {...attuali.fasceFigli};
    _interessi = {...attuali.interessi};
  }

  void _inverti(Set<String> insieme, String codice) => setState(() {
    insieme.contains(codice) ? insieme.remove(codice) : insieme.add(codice);
  });

  void _applica() {
    final n = ref.read(filtriViciniProvider.notifier);
    n.impostaFasce(_fasce);
    n.impostaInteressi(_interessi);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final miei = ref.watch(profiloUtenteProvider).value?.interessi ?? const [];
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        SpaziatureApp.margineSchermata,
        0,
        SpaziatureApp.margineSchermata,
        SpaziatureApp.l + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(TestiVicini.filtri, style: tema.textTheme.titleLarge),
          ),
          const SizedBox(height: SpaziatureApp.m),
          Text(TestiVicini.filtriFigli, style: tema.textTheme.titleMedium),
          const SizedBox(height: SpaziatureApp.s),
          Wrap(
            spacing: SpaziatureApp.s,
            runSpacing: SpaziatureApp.xs,
            children: [
              for (final f in CostantiProfilo.fasceFigli)
                FilterChip(
                  label: Text(TestiProfilo.fascia(f)),
                  selected: _fasce.contains(f),
                  onSelected: (_) => _inverti(_fasce, f),
                ),
            ],
          ),
          const SizedBox(height: SpaziatureApp.xs),
          Text(
            TestiVicini.filtriFigliAiuto,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: SpaziatureApp.m),
          Text(TestiVicini.filtriInteressi, style: tema.textTheme.titleMedium),
          const SizedBox(height: SpaziatureApp.s),
          if (miei.isNotEmpty)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: ActionChip(
                key: const Key('filtri_miei_interessi'),
                label: Text(TestiVicini.mieiInteressi),
                onPressed: () => setState(() => _interessi = {...miei}),
              ),
            ),
          Wrap(
            spacing: SpaziatureApp.s,
            runSpacing: SpaziatureApp.xs,
            children: [
              for (final i in CostantiProfilo.interessi)
                FilterChip(
                  label: Text(TestiProfilo.interesse(i)),
                  selected: _interessi.contains(i),
                  onSelected: (_) => _inverti(_interessi, i),
                ),
            ],
          ),
          const SizedBox(height: SpaziatureApp.l),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const Key('filtri_azzera'),
                  onPressed: () => setState(() {
                    _fasce.clear();
                    _interessi.clear();
                  }),
                  child: const Text(TestiVicini.azzera),
                ),
              ),
              const SizedBox(width: SpaziatureApp.s + 2),
              Expanded(
                child: FilledButton(
                  key: const Key('filtri_applica'),
                  onPressed: _applica,
                  child: const Text(TestiVicini.applica),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
