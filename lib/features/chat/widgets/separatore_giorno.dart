import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Etichetta centrale di un nuovo giorno ("Oggi", "Ieri", "lunedì 30
/// novembre") tra i messaggi.
class SeparatoreGiorno extends StatelessWidget {
  const SeparatoreGiorno({super.key, required this.testo});

  final String testo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.m),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SpaziatureApp.m - 4,
              vertical: SpaziatureApp.xs,
            ),
            decoration: BoxDecoration(
              color: tema.colorScheme.onSurface.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
            ),
            child: Text(
              testo,
              style: tema.textTheme.bodySmall?.copyWith(
                color: tema.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
