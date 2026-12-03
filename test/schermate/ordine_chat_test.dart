import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/features/chat/widgets/bolla_messaggio.dart';
import 'package:popi/features/chat/widgets/elenco_messaggi.dart';
import 'package:popi/features/chat/widgets/separatore_giorno.dart';
import 'package:popi/models/messaggio.dart';

// Verifica BUG-018: pillola del giorno sopra il nome sopra la bolla.
void main() {
  final adesso = DateTime(2027, 3, 10, 12);
  final messaggi = [
    Messaggio(
      id: 'm1',
      autore: 'altro',
      testo: 'Ciao a tutti',
      inviatoIl: DateTime(2027, 3, 10, 9),
    ),
  ];

  for (final conNomi in [false, true]) {
    testWidgets('pillola sopra nome sopra bolla (nomi: $conNomi)', (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ElencoMessaggi(
              messaggi: messaggi,
              me: 'io',
              nomeAutore: (_) => 'Marco',
              adesso: () => adesso,
              haAltri: false,
              caricandoPrecedenti: false,
              errorePrecedenti: false,
              onCaricaPrecedenti: () {},
              nomiSopraLeBolle: conNomi,
            ),
          ),
        ),
      );
      await t.pump();
      final giorno = t.getTopLeft(find.byType(SeparatoreGiorno)).dy;
      final bolla = t.getTopLeft(find.byType(BollaMessaggio)).dy;
      expect(giorno, lessThan(bolla));
      if (conNomi) {
        final nome = t.getTopLeft(find.byKey(const Key('autore_m1'))).dy;
        expect(giorno, lessThan(nome));
        expect(nome, lessThan(bolla));
      }
    });
  }
}
