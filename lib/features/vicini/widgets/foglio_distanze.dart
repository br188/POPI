import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_citta.dart';
import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/luogo_attivo.dart';

/// Riga fissa sulla privacy con il link al foglio "Come calcoliamo le
/// distanze" (§3.1, §10.5).
class RigaPrivacyDistanze extends StatelessWidget {
  const RigaPrivacyDistanze({super.key, this.luogo});

  /// Luogo attivo da cui sono calcolate le distanze (citta-ricerca.md §3.8).
  final LuogoAttivo? luogo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.s),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Icon(Icons.shield_outlined, size: 18, color: colori.primary),
          ),
          const SizedBox(width: SpaziatureApp.s),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${TestiCitta.distanzeDa(luogo)} ',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: colori.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  key: const Key('vicini_come_calcoliamo'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, SpaziatureApp.areaMinima),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: () => mostraFoglioDistanze(context),
                  child: const Text(TestiVicini.comeCalcoliamo),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Foglio con la spiegazione breve del calcolo delle distanze (§10.5).
Future<void> mostraFoglioDistanze(BuildContext context) =>
    mostraFoglioInfo(
      context,
      titolo: TestiVicini.comeCalcoliamo,
      testo: TestiVicini.comeCalcoliamoTesto,
    );

/// Foglio informativo generico con titolo, testo e "Ho capito".
Future<void> mostraFoglioInfo(
  BuildContext context, {
  required String titolo,
  required String testo,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (contesto) {
      final tema = Theme.of(contesto);
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SpaziatureApp.margineSchermata,
          0,
          SpaziatureApp.margineSchermata,
          SpaziatureApp.l,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(titolo, style: tema.textTheme.titleLarge),
            ),
            const SizedBox(height: SpaziatureApp.m),
            Text(testo, style: tema.textTheme.bodyLarge),
            const SizedBox(height: SpaziatureApp.l),
            FilledButton(
              key: const Key('foglio_ho_capito'),
              onPressed: () => Navigator.of(contesto).pop(),
              child: const Text(TestiVicini.hoCapito),
            ),
          ],
        ),
      );
    },
  );
}
