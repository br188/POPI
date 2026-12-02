import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Etichetta (non interattiva) di un interesse. Se [inComune] è vero è
/// evidenziata con colore, spunta e grassetto (non solo colore).
class EtichettaInteresse extends StatelessWidget {
  const EtichettaInteresse({
    super.key,
    required this.testo,
    this.inComune = false,
  });

  final String testo;
  final bool inComune;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SpaziatureApp.s + 2,
        vertical: SpaziatureApp.xs,
      ),
      decoration: BoxDecoration(
        color: inComune
            ? colori.primary.withValues(alpha: 0.16)
            : colori.onSurface.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: inComune ? Border.all(color: colori.primary) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (inComune) ...[
            Icon(Icons.check, size: 14, color: colori.primary),
            const SizedBox(width: SpaziatureApp.xs),
          ],
          Flexible(
            child: Text(
              testo,
              style: tema.textTheme.bodySmall?.copyWith(
                color: colori.onSurface,
                fontWeight: inComune ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
