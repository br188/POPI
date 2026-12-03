import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Scheletro di una scheda mentre l'elenco si carica (§9).
class ScheletroScheda extends StatelessWidget {
  const ScheletroScheda({super.key});

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final base = colori.onSurface.withValues(alpha: 0.08);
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
      child: Container(
        margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
        padding: const EdgeInsets.all(SpaziatureApp.m),
        decoration: BoxDecoration(
          color: colori.surface,
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
          border: Border.all(color: colori.outline.withValues(alpha: 0.2)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(color: base, shape: BoxShape.circle),
            ),
            const SizedBox(width: SpaziatureApp.m - 4),
            Expanded(
              child: Column(
                children: [
                  barra(18, 0.5),
                  const SizedBox(height: SpaziatureApp.s + 2),
                  barra(12, 0.7),
                  const SizedBox(height: SpaziatureApp.s + 4),
                  barra(24, 0.9),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Stato vuoto o di errore: icona, messaggio e fino a due azioni.
class StatoMessaggio extends StatelessWidget {
  const StatoMessaggio({
    super.key,
    required this.icona,
    required this.titolo,
    this.dettaglio,
    this.azioni = const [],
  });

  final IconData icona;
  final String titolo;
  final String? dettaglio;
  final List<Widget> azioni;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: SpaziatureApp.xl),
      child: Column(
        children: [
          ExcludeSemantics(
            child: Icon(icona, size: 56, color: tema.colorScheme.primary),
          ),
          const SizedBox(height: SpaziatureApp.m),
          Semantics(
            liveRegion: true,
            child: Text(
              titolo,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge,
            ),
          ),
          if (dettaglio != null) ...[
            const SizedBox(height: SpaziatureApp.s),
            Text(
              dettaglio!,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge,
            ),
          ],
          for (final a in azioni) ...[
            const SizedBox(height: SpaziatureApp.m),
            a,
          ],
        ],
      ),
    );
  }
}

/// Riquadro informativo (offline, profilo nascosto).
class BannerInfo extends StatelessWidget {
  const BannerInfo({
    super.key,
    required this.icona,
    required this.testo,
    this.azione,
  });

  final IconData icona;
  final String testo;
  final Widget? azione;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final colori = tema.colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: SpaziatureApp.s + 4),
      padding: const EdgeInsets.all(SpaziatureApp.s + 4),
      decoration: BoxDecoration(
        color: colori.primary.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        border: Border.all(color: colori.primary.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(icona, size: 20, color: colori.primary),
          ),
          const SizedBox(width: SpaziatureApp.s + 2),
          Expanded(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('$testo ', style: tema.textTheme.bodyMedium),
                ?azione,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
