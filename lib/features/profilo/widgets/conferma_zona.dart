import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_citta.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/zona.dart';
import '../../auth/widgets/pulsante_con_indicatore.dart';

/// "Sei a Milano, zona Brera" con l'interruttore "Mostra il mio quartiere"
/// (profilo.md §3.2). Non scrive nulla: chiama [onConferma].
class ConfermaZona extends StatelessWidget {
  const ConfermaZona({
    super.key,
    required this.zona,
    required this.mostraQuartiere,
    required this.onCambia,
    required this.onConferma,
    required this.onNonGiusta,
    this.inCorso = false,
  });

  final Zona zona;
  final bool mostraQuartiere;
  final bool inCorso;
  final ValueChanged<bool> onCambia;
  final VoidCallback onConferma;
  final VoidCallback onNonGiusta;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final grassetto = tema.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w700,
    );
    final quartiere = !zona.manuale ? zona.quartiere : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text.rich(
            key: const Key('zona_conferma_testo'),
            TextSpan(
              style: tema.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w400,
              ),
              children: [
                const TextSpan(text: TestiCitta.seiA),
                TextSpan(text: zona.citta, style: grassetto),
                if (quartiere != null) ...[
                  const TextSpan(text: TestiCitta.zonaSeparatore),
                  TextSpan(text: quartiere, style: grassetto),
                ],
              ],
            ),
          ),
        ),
        if (quartiere != null) ...[
          const SizedBox(height: SpaziatureApp.m),
          SwitchListTile(
            key: const Key('zona_mostra_quartiere'),
            contentPadding: EdgeInsets.zero,
            title: const Text(TestiCitta.mostraQuartiere),
            value: mostraQuartiere,
            onChanged: onCambia,
          ),
        ],
        const SizedBox(height: SpaziatureApp.l),
        PulsanteConIndicatore(
          chiave: const Key('zona_conferma'),
          etichetta: TestiCitta.conferma,
          inCorso: inCorso,
          onPressed: onConferma,
        ),
        const SizedBox(height: SpaziatureApp.s),
        PulsanteConIndicatore(
          chiave: const Key('zona_non_giusta'),
          etichetta: TestiCitta.nonEGiusto,
          secondario: true,
          onPressed: onNonGiusta,
        ),
      ],
    );
  }
}
