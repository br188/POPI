// SEGNAPOSTO: da riscrivere dal designer (P1.4).
// Creato dallo sviluppatore (P1.2) solo perché il router possa riferirsi alla
// classe concordata. Provider da usare: bozzaOnboardingProvider,
// letturaZonaProvider, ricercaCittaProvider, sceltaFotoProvider,
// completamentoProfiloProvider (vedi docs/consegne/M1-profilo.md).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Onboarding in 5 passi (S4, profilo.md §3.1–3.6).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      body: SafeArea(
        child: Center(child: Text('Completa il tuo profilo')),
      ),
    );
  }
}
