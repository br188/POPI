import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/bozza_profilo.dart';
import '../../../models/costanti_profilo.dart';
import '../../../providers/onboarding_provider.dart';
import '../../auth/widgets/messaggio_errore.dart';

/// Griglia di interessi selezionabili (da 1 a 10), con contatore.
class SelettoreInteressi extends StatefulWidget {
  const SelettoreInteressi({
    super.key,
    required this.bozza,
    required this.azioni,
  });

  final BozzaProfilo bozza;
  final MetodiBozza azioni;

  @override
  State<SelettoreInteressi> createState() => _SelettoreInteressiState();
}

class _SelettoreInteressiState extends State<SelettoreInteressi> {
  bool _troppi = false;

  void _tocca(String codice) {
    final ok = widget.azioni.alternaInteresse(codice);
    setState(() => _troppi = !ok);
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final scelti = widget.bozza.interessi;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            TestiProfilo.interessiContatore(
                scelti.length, CostantiProfilo.interessiMassimo),
            key: const Key('interessi_contatore'),
            style: tema.textTheme.bodyMedium
                ?.copyWith(color: tema.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: SpaziatureApp.s),
        Wrap(
          spacing: SpaziatureApp.s,
          runSpacing: SpaziatureApp.xs,
          children: [
            for (final codice in CostantiProfilo.interessi)
              FilterChip(
                key: Key('interesse_$codice'),
                label: Text(TestiProfilo.interesse(codice)),
                selected: scelti.contains(codice),
                onSelected: (_) => _tocca(codice),
              ),
          ],
        ),
        if (_troppi) ...[
          const SizedBox(height: SpaziatureApp.m),
          const MessaggioAuth(
            chiave: Key('interessi_troppi'),
            testo: TestiProfilo.interessiTroppi,
          ),
        ] else if (scelti.isEmpty) ...[
          const SizedBox(height: SpaziatureApp.m),
          Text(
            TestiProfilo.interessiNessuno,
            key: const Key('interessi_nessuno'),
            style: tema.textTheme.bodyMedium
                ?.copyWith(color: tema.colorScheme.error),
          ),
        ],
      ],
    );
  }
}

/// Numero di figli (0–10 oppure "Preferisco non dirlo") e fasce d'età.
/// Tutto facoltativo, nessun testo libero.
class SelettoreFigli extends StatelessWidget {
  const SelettoreFigli({
    super.key,
    required this.bozza,
    required this.azioni,
  });

  final BozzaProfilo bozza;
  final MetodiBozza azioni;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    Widget titolo(String testo) => Padding(
          padding: const EdgeInsets.only(bottom: SpaziatureApp.s),
          child: Semantics(
            header: true,
            child: Text(testo, style: tema.textTheme.titleMedium),
          ),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        titolo(TestiProfilo.figliQuanti),
        Wrap(
          spacing: SpaziatureApp.s,
          runSpacing: SpaziatureApp.xs,
          children: [
            ChoiceChip(
              key: const Key('figli_nessuna_risposta'),
              label: const Text(TestiProfilo.preferiscoNonDirlo),
              selected: bozza.figliNumero == null,
              onSelected: (_) => azioni.impostaFigliNumero(null),
            ),
            for (var n = CostantiProfilo.figliMinimo;
                n <= CostantiProfilo.figliMassimo;
                n++)
              ChoiceChip(
                key: Key('figli_$n'),
                label: Text('$n'),
                selected: bozza.figliNumero == n,
                onSelected: (_) => azioni.impostaFigliNumero(n),
              ),
          ],
        ),
        const SizedBox(height: SpaziatureApp.l),
        titolo(TestiProfilo.figliFasce),
        Wrap(
          spacing: SpaziatureApp.s,
          runSpacing: SpaziatureApp.xs,
          children: [
            for (final codice in CostantiProfilo.fasceFigli)
              FilterChip(
                key: Key('fascia_$codice'),
                label: Text(TestiProfilo.fascia(codice)),
                selected: bozza.figliFasce.contains(codice),
                onSelected: (_) => azioni.alternaFascia(codice),
              ),
          ],
        ),
      ],
    );
  }
}
