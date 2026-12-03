import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Scheletro di una riga (foto e due righe di testo) mentre l'elenco si
/// carica. Nascosto ai lettori di schermo.
class ScheletroRiga extends StatelessWidget {
  const ScheletroRiga({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.08);
    Widget barra(double altezza, double fattore) => FractionallySizedBox(
      widthFactor: fattore,
      alignment: Alignment.centerLeft,
      child: Container(
        height: altezza,
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: SpaziatureApp.m),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: base, shape: BoxShape.circle),
            ),
            const SizedBox(width: SpaziatureApp.m - 4),
            Expanded(
              child: Column(
                children: [
                  barra(16, 0.5),
                  const SizedBox(height: SpaziatureApp.s),
                  barra(12, 0.8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
