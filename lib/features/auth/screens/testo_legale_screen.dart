// SEGNAPOSTO: da riscrivere dal designer (P0.13)

import 'package:material_ui/material_ui.dart';

import '../../../models/tipo_testo_legale.dart';

/// Schermata dei testi legali (segnaposto minimo creato dallo sviluppatore).
class TestoLegaleScreen extends StatelessWidget {
  const TestoLegaleScreen({super.key, required this.tipo});

  /// Quale testo mostrare: informativa o termini.
  final TipoTestoLegale tipo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Testo legale: ${tipo.name}')));
  }
}
