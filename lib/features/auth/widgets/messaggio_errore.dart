import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Messaggio di errore (o di conferma) letto subito dai lettori di schermo.
class MessaggioAuth extends StatelessWidget {
  const MessaggioAuth({
    super.key,
    required this.testo,
    this.errore = true,
    this.chiave,
  });

  final String testo;

  /// `true` per un errore, `false` per una conferma.
  final bool errore;
  final Key? chiave;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final colore = errore ? colori.error : colori.primary;
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        key: chiave,
        padding: const EdgeInsets.all(SpaziatureApp.m),
        decoration: BoxDecoration(
          border: Border.all(color: colore, width: 1.5),
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              errore ? Icons.error_outline : Icons.check_circle_outline,
              color: colore,
            ),
            const SizedBox(width: SpaziatureApp.s),
            Expanded(
              child: Text(
                testo,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: colori.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
