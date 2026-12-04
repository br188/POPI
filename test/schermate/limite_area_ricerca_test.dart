// Widget test SEC-015: messaggio gentile (senza "Riprova") quando l'area di
// ricerca è già cambiata troppe volte oggi, in Papà vicini ed Eventi.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:popi/core/testi/testi_citta.dart';
import 'package:popi/core/testi/testi_vicini.dart';
import 'package:popi/features/eventi/widgets/contenuto_vicino.dart';
import 'package:popi/models/area_ricerca.dart';
import 'package:popi/models/errore_eventi.dart';
import 'package:popi/models/filtri_eventi.dart';
import 'package:popi/providers/eventi_provider.dart';

import '../providers/finti_vicini.dart';
import 'aiuti_profilo.dart';

class _RepositoryAlLimite extends RepositoryViciniFinto {
  @override
  Future<void> impostaAreaRicerca(String uid, String cella) async {
    throw const EccezioneLimiteAreaRicerca();
  }
}

void main() {
  testWidgets('Papà vicini: messaggio dedicato e nessun "Riprova"', (t) async {
    final repo = _RepositoryAlLimite()..aggiungiDatiDiProva();
    final a = AmbienteProfilo(vicini: repo);
    a.profili.imposta(
      a.uid,
      profiloVicino(nome: 'Io', interessi: const ['calcio']),
    );
    await avviaProfilo(t, a, vista: const Vista(altezza: 3000));
    expect(find.text(TestiCitta.limiteAreaRicerca), findsOneWidget);
    expect(find.byKey(const Key('vicini_riprova')), findsNothing);
    expect(find.text(TestiVicini.erroreGenerico), findsNothing);
  });

  testWidgets('Eventi: messaggio dedicato e nessun "Riprova"', (t) async {
    await t.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ListView(
                children: righeVicino(
                  context,
                  ref,
                  const StatoElencoEventi(
                    caricamentoIniziale: false,
                    finito: true,
                    errore: ErroreEventi.sconosciuto,
                    limiteAreaRicerca: true,
                  ),
                  const FiltriEventi(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text(TestiCitta.limiteAreaRicerca), findsOneWidget);
    expect(find.byKey(const Key('eventi_riprova')), findsNothing);
  });
}
