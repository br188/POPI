// SEGNAPOSTO: da riscrivere dal designer (P1.4).
// Creato dallo sviluppatore (P1.2) solo perché il router possa riferirsi alla
// classe concordata. Provider da usare: modificaProfiloProvider,
// letturaZonaProvider, ricercaCittaProvider, sceltaFotoProvider
// (vedi docs/consegne/M1-profilo.md).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Modifica profilo (S5, profilo.md §3.8).
class ModificaProfiloScreen extends ConsumerWidget {
  const ModificaProfiloScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      body: SafeArea(child: Center(child: Text('Modifica profilo'))),
    );
  }
}
