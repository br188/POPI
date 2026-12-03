import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/router/percorsi.dart';
import '../../../core/testi/testi_contatti.dart';
import '../../../core/testi/testi_eventi.dart';
import '../../../models/riepilogo_conversazione.dart';
import '../../../providers/chat_provider.dart';

/// Guscio delle schermate principali: contenuto e barra di navigazione
/// in basso "Papà vicini" · "Eventi" · "Messaggi" · "Profilo" (eventi.md §6).
/// Niente voci disattivate o "presto disponibile".
class GuscioApp extends StatelessWidget {
  const GuscioApp({super.key, required this.percorso, required this.child});

  /// Percorso corrente (per evidenziare la voce giusta).
  final String percorso;
  final Widget child;

  static int indiceDi(String percorso) {
    if (percorso.startsWith(Percorsi.eventi)) return 1;
    if (percorso.startsWith(Percorsi.messaggi)) return 2;
    if (percorso.startsWith(Percorsi.profilo)) return 3;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: BarraNavigazione(indice: indiceDi(percorso)),
    );
  }
}

/// Barra di navigazione con il numero sulla voce Messaggi.
class BarraNavigazione extends ConsumerWidget {
  const BarraNavigazione({super.key, required this.indice});

  final int indice;

  static const List<String> _percorsi = [
    Percorsi.home,
    Percorsi.eventi,
    Percorsi.messaggi,
    Percorsi.profilo,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totale = ref.watch(totaleDaLeggereProvider);
    return NavigationBar(
      key: const Key('barra_navigazione'),
      selectedIndex: indice,
      onDestinationSelected: (i) {
        if (i != indice) context.go(_percorsi[i]);
      },
      destinations: [
        const NavigationDestination(
          key: Key('barra_vicini'),
          icon: Icon(Icons.people_outline),
          selectedIcon: Icon(Icons.people),
          label: TestiContatti.barraVicini,
        ),
        const NavigationDestination(
          key: Key('barra_eventi'),
          icon: Icon(Icons.event_outlined),
          selectedIcon: Icon(Icons.event),
          label: TestiEventi.barraEventi,
        ),
        NavigationDestination(
          key: const Key('barra_messaggi'),
          tooltip: totale > 0
              ? TestiContatti.barraMessaggiDaLeggere(totale)
              : TestiContatti.barraMessaggi,
          icon: _IconaConNumero(
            icona: Icons.chat_bubble_outline,
            totale: totale,
          ),
          selectedIcon: _IconaConNumero(
            icona: Icons.chat_bubble,
            totale: totale,
          ),
          label: TestiContatti.barraMessaggi,
        ),
        const NavigationDestination(
          key: Key('barra_profilo'),
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: TestiContatti.barraProfilo,
        ),
      ],
    );
  }
}

/// Icona con il numero di cose da leggere ("99+" oltre 99), nascosto a 0.
class _IconaConNumero extends StatelessWidget {
  const _IconaConNumero({required this.icona, required this.totale});

  final IconData icona;
  final int totale;

  @override
  Widget build(BuildContext context) {
    final icon = Icon(icona);
    final numero = etichettaNumero(totale);
    if (numero == null) return icon;
    return Semantics(
      label: TestiContatti.barraMessaggiDaLeggere(totale),
      excludeSemantics: true,
      child: Badge(
        key: const Key('barra_messaggi_numero'),
        label: Text(numero),
        child: icon,
      ),
    );
  }
}
