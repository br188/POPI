import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_profilo.dart';
import '../../../core/theme/spaziature_app.dart';

/// Impaginazione del profilo come lo vedono gli altri papà: anteprima
/// dell'onboarding e "Il mio profilo". Mostra solo città e quartiere.
class SchedaProfilo extends StatelessWidget {
  const SchedaProfilo({
    super.key,
    required this.avatar,
    required this.nome,
    required this.citta,
    required this.quartiere,
    required this.interessi,
    required this.figliNumero,
    required this.figliFasce,
    required this.presentazione,
  });

  final Widget avatar;
  final String nome;
  /// `null` senza zona di casa: la riga della città non compare.
  final String? citta;
  final String? quartiere;
  final List<String> interessi;
  final int? figliNumero;
  final List<String> figliFasce;
  final String presentazione;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    final figli = TestiProfilo.riepilogoFigli(figliNumero, figliFasce);
    final testoPresentazione = presentazione.trim();
    return Container(
      padding: const EdgeInsets.all(SpaziatureApp.l),
      decoration: BoxDecoration(
        color: colori.surface,
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: Border.all(color: colori.outline.withValues(alpha: 0.35)),
        boxShadow: [
          BoxShadow(
            color: colori.onSurface.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: avatar),
          const SizedBox(height: SpaziatureApp.m),
          Semantics(
            header: true,
            child: Text(
              nome,
              textAlign: TextAlign.center,
              style: tema.textTheme.headlineMedium,
            ),
          ),
          const SizedBox(height: SpaziatureApp.xs),
          if (citta != null && citta!.isNotEmpty)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.place_outlined, size: 18, color: colori.secondary),
                const SizedBox(width: SpaziatureApp.xs),
                Flexible(
                  child: Text(
                    TestiProfilo.cittaQuartiere(citta!, quartiere),
                    textAlign: TextAlign.center,
                    style: tema.textTheme.bodyLarge
                        ?.copyWith(color: colori.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          if (figli != null) ...[
            const SizedBox(height: SpaziatureApp.xs),
            Text(
              figli,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium
                  ?.copyWith(color: colori.onSurfaceVariant),
            ),
          ],
          if (testoPresentazione.isNotEmpty) ...[
            const SizedBox(height: SpaziatureApp.m),
            Text(testoPresentazione, style: tema.textTheme.bodyLarge),
          ],
          if (interessi.isNotEmpty) ...[
            const SizedBox(height: SpaziatureApp.m),
            Wrap(
              spacing: SpaziatureApp.s,
              runSpacing: SpaziatureApp.s,
              alignment: WrapAlignment.center,
              children: [
                for (final codice in interessi)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SpaziatureApp.m,
                      vertical: SpaziatureApp.s,
                    ),
                    decoration: BoxDecoration(
                      color: colori.primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
                    ),
                    child: Text(
                      TestiProfilo.interesse(codice),
                      style: tema.textTheme.bodyMedium
                          ?.copyWith(color: colori.onSurface),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
