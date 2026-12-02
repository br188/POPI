import 'package:material_ui/material_ui.dart';

import '../../../core/theme/spaziature_app.dart';
import '../../sicurezza/widgets/banner_sospeso.dart';
import '../../vicini/widgets/elenco_vicini.dart';

/// Home (S5): elenco dei papà vicini (papa-vicini.md §3.1).
///
/// Prima voce della barra di navigazione (il guscio con la barra è in
/// `GuscioApp`). "Il mio profilo" è in alto a destra; "Esci" si trova in
/// Il mio profilo. Se il proprio profilo è sospeso, in alto c'è il banner
/// di sicurezza.md §3.6.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: SpaziatureApp.margineSchermata,
              ),
              child: BannerSospeso(),
            ),
            Expanded(child: ElencoVicini()),
          ],
        ),
      ),
    );
  }
}
