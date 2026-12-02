// SEGNAPOSTO: da riscrivere dal designer (P0.13)

import 'package:material_ui/material_ui.dart';

/// Schermata "Recupero password" (segnaposto minimo creato dallo sviluppatore).
///
/// [emailIniziale] è l'email già scritta in Accedi, se presente (spec §3.5).
class RecuperoPasswordScreen extends StatelessWidget {
  const RecuperoPasswordScreen({super.key, this.emailIniziale});

  final String? emailIniziale;

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Recupero password')));
  }
}
