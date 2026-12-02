import 'package:material_ui/material_ui.dart';

import '../../../core/testi/testi_auth.dart';
import '../../../core/testi/testi_legali.dart';
import '../../../core/theme/spaziature_app.dart';
import '../../../models/tipo_testo_legale.dart';
import '../widgets/messaggio_errore.dart';
import '../widgets/schermata_auth.dart';

/// Schermata dei testi legali (informativa o termini), con testi provvisori.
class TestoLegaleScreen extends StatelessWidget {
  const TestoLegaleScreen({super.key, required this.tipo});

  /// Quale testo mostrare: informativa o termini.
  final TipoTestoLegale tipo;

  @override
  Widget build(BuildContext context) {
    final informativa = tipo == TipoTestoLegale.informativa;
    return SchermataAuth(
      mostraIndietro: true,
      titoloBarra:
          informativa ? TestiAuth.informativaTitolo : TestiAuth.terminiTitolo,
      children: [
        const MessaggioAuth(
          errore: false,
          testo: TestiLegali.avvisoProvvisorio,
        ),
        const SizedBox(height: SpaziatureApp.l),
        Text(
          informativa ? TestiLegali.informativa : TestiLegali.termini,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }
}
