// Verifica P5: ripiego della mappa dell'evento e regole di testo della chat
// dell'evento. Riusa l'ambiente di `eventi_test.dart`.

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/chat.dart';

import '../providers/finti_eventi.dart';
import 'aiuti_messaggi.dart';
import 'eventi_test.dart' hide main;

void main() {
  group('Ripiego della mappa nel dettaglio evento', () {
    testWidgets(
      'se lo stile non si carica: "Mappa non disponibile", indirizzo e Riprova che ricarica',
      (t) async {
        final a = await apri(
          t,
          percorso: '/evento/e1',
          prepara: (a) => a.stileInErrore = true,
        );
        expect(chiave('mappa_non_disponibile'), findsOneWidget);
        expect(find.text('Mappa non disponibile'), findsOneWidget);
        expect(
          find.text('Parco Sempione, ingresso Arco della Pace'),
          findsWidgets,
        );
        expect(chiave('mappa_riprova'), findsOneWidget);

        final prima = a.caricamentiStile;
        a.stileInErrore = false;
        await t.ensureVisible(chiave('mappa_riprova'));
        await t.tap(chiave('mappa_riprova'));
        await t.pumpAndSettle();
        expect(a.caricamentiStile, greaterThan(prima));
        expect(chiave('mappa_non_disponibile'), findsNothing);
        expect(chiave('mappa_attribuzione'), findsOneWidget);
      },
    );
  });

  group('Chat dell\'evento: privacy del testo', () {
    Future<AmbienteEventi> chat(WidgetTester t) => apri(
      t,
      percorso: '/chat/evento_ch',
      prepara: (a) {
        a.eventi.aggiungi(
          eventoDiProva(
            id: 'ch',
            organizzatore: 'ORG',
            inizio: oraDiProva().add(const Duration(days: 1)),
            titolo: 'Merenda al parco',
          ),
          altri: [a.io, 'P1'],
        );
        a.f.chat.chat['evento_ch'] = Chat(
          id: 'evento_ch',
          tipo: TipoChat.evento,
          membri: const [],
          creataIl: oraDiProva(),
          evento: 'ch',
        );
      },
    );

    testWidgets(
      'l\'avviso "Non condividere telefono o indirizzo." è visibile',
      (t) async {
        await chat(t);
        expect(chiave('chat_avviso_privacy'), findsOneWidget);
        expect(
          find.text('Non condividere telefono o indirizzo.'),
          findsOneWidget,
        );
      },
    );

    for (final testo in [
      'Chiamami al 333 1234567',
      'Scrivi a papa@esempio.it',
    ]) {
      testWidgets('il testo "$testo" non viene inviato e compare l\'errore', (
        t,
      ) async {
        final a = await chat(t);
        await t.enterText(chiave('chat_campo'), testo);
        await t.pump();
        await t.tap(chiave('chat_invia'));
        await t.pumpAndSettle();
        expect(
          find.textContaining('sembra contenere un telefono'),
          findsOneWidget,
        );
        expect(a.f.chat.messaggi['evento_ch'] ?? const [], isEmpty);
        expect(find.text(testo), findsOneWidget); // resta solo nel campo
      });
    }
  });
}
