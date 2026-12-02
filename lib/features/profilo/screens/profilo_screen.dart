// SEGNAPOSTO: da riscrivere dal designer (P1.4).
// Creato dallo sviluppatore (P1.2) solo perché il router possa riferirsi alla
// classe concordata. Provider da usare: profiloUtenteProvider,
// urlFotoProfiloProvider (vedi docs/consegne/M1-profilo.md).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Il mio profilo (S5, profilo.md §3.7).
class ProfiloScreen extends ConsumerWidget {
  const ProfiloScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      body: SafeArea(child: Center(child: Text('Il mio profilo'))),
    );
  }
}
