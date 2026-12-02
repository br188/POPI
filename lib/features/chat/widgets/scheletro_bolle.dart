import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';

/// Scheletri delle bolle mentre si carica la conversazione (chat.md §8).
class ScheletroBolle extends StatelessWidget {
  const ScheletroBolle({super.key});

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: 0.08);
    Widget bolla(bool destra, double larghezza) => Align(
      alignment: destra ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        width: larghezza,
        height: 44,
        margin: const EdgeInsets.symmetric(vertical: SpaziatureApp.xs),
        decoration: BoxDecoration(
          color: base,
          borderRadius: BorderRadius.circular(SpaziatureApp.raggio),
        ),
      ),
    );
    return ExcludeSemantics(
      child: Padding(
        key: const Key('chat_scheletro'),
        padding: const EdgeInsets.all(SpaziatureApp.m),
        child: Column(
          children: [
            bolla(false, 200),
            bolla(true, 150),
            bolla(false, 240),
            bolla(true, 210),
            bolla(false, 120),
          ],
        ),
      ),
    );
  }
}
