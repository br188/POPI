import 'package:material_ui/material_ui.dart';

import '../../vicini/widgets/elenco_vicini.dart';

/// Home (S5): elenco dei papà vicini (papa-vicini.md §3.1).
///
/// Sostituisce il segnaposto di M1. "Il mio profilo" è in alto a destra;
/// "Esci" si trova in Il mio profilo.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: SafeArea(child: ElencoVicini()));
  }
}
