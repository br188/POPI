import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/theme/spaziature_app.dart';

/// Logo provvisorio: icona e nome dell'app.
class LogoPopi extends StatelessWidget {
  const LogoPopi({super.key, this.grande = true});

  final bool grande;

  @override
  Widget build(BuildContext context) {
    final colori = Theme.of(context).colorScheme;
    final dimensione = grande ? 72.0 : 48.0;
    return Semantics(
      label: TestiAuth.nomeApp,
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: dimensione,
            height: dimensione,
            decoration: BoxDecoration(
              color: colori.primary,
              borderRadius: BorderRadius.circular(SpaziatureApp.raggio * 1.5),
            ),
            child: Icon(
              Icons.groups_rounded,
              size: dimensione * 0.6,
              color: colori.onPrimary,
            ),
          ),
          const SizedBox(height: SpaziatureApp.s),
          Text(
            TestiAuth.nomeApp,
            style: (grande
                    ? Theme.of(context).textTheme.headlineMedium
                    : Theme.of(context).textTheme.titleLarge)
                ?.copyWith(letterSpacing: 2),
          ),
        ],
      ),
    );
  }
}
