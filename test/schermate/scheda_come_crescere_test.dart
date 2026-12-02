import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:popi/features/profilo/widgets/scheda_come_crescere.dart';
import 'package:popi/models/profilo.dart';

Profilo _p(DateTime creato) => Profilo(
  nomeVisualizzato: 'Marco',
  fotoAggiornataIl: null,
  presentazione: '',
  interessi: const ['calcio'],
  figliNumero: null,
  figliFasce: const [],
  citta: 'Roma',
  quartiere: null,
  paese: 'IT',
  geohash: 'sr2yk',
  visibile: true,
  sospeso: false,
  completo: true,
  creatoIl: creato,
  aggiornatoIl: creato,
  identitaCambiataIl: null,
);

void main() {
  testWidgets('profilo di oggi: livello Nuovo', (t) async {
    final ora = DateTime(2026, 12, 2);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SchedaComeCrescere(profilo: _p(ora), adesso: ora),
        ),
      ),
    );
    expect(find.text('Il tuo profilo è nato oggi.'), findsOneWidget);
    expect(find.byKey(const Key('crescere_livello')), findsOneWidget);
    expect(find.textContaining('0 su 3'), findsOneWidget);
  });
}
