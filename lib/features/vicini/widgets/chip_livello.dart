import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_vicini.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/affidabilita.dart';

/// Chip "Nuovo" / "Attivo" (affidabilita.md §6.1): testo e icona, non solo
/// colore. Se [onTap] è presente, tocco → "Come funziona l'affidabilità".
class ChipLivello extends StatelessWidget {
  const ChipLivello({super.key, required this.livello, this.onTap});

  final LivelloAffidabilita livello;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final attivo = livello == LivelloAffidabilita.attivo;
    final testo = TestiVicini.livello(livello);
    final contenuto = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: attivo ? colori.primary.withValues(alpha: 0.14) : null,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: attivo ? colori.primary : colori.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (attivo) ...[
            Icon(Icons.check_circle_outline, size: 14, color: colori.primary),
            const SizedBox(width: SpaziatureApp.xs),
          ],
          Text(
            testo,
            style: tema.textTheme.labelMedium?.copyWith(
              color: attivo ? colori.primary : colori.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) {
      return ExcludeSemantics(child: contenuto);
    }
    return Semantics(
      button: true,
      label: TestiVicini.livelloInfo(testo),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: SpaziatureApp.areaMinima),
          child: Center(widthFactor: 1, child: contenuto),
        ),
      ),
    );
  }
}
