// Verifica P5.5: criteri degli eventi senza un test dedicato nelle altre
// suite (CE12 e CR7, CE22, CE24, CE26). Riusa l'ambiente di `eventi_test.dart`.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/evento.dart';

import '../providers/finti_eventi.dart';
import 'aiuti_messaggi.dart';
import 'eventi_test.dart' hide main;

String _nomeBarra(WidgetTester t) =>
    (t.widget(chiave('barra_citta_nome')) as Text).data!;

void main() {
  group('Luogo condiviso tra Eventi e Papà vicini (CE12, CR7)', () {
    testWidgets(
      'CE12/CR7: cambiando città in Eventi cambia anche in Papà vicini e l\'elenco riparte da Roma',
      (t) async {
        await apri(t, percorso: '/eventi');
        expect(find.byKey(const Key('evento_e1')), findsOneWidget);
        expect(find.byKey(const Key('evento_roma')), findsNothing);

        await t.tap(chiave('barra_citta'));
        await t.pumpAndSettle();
        await t.enterText(chiave('campo_comune'), 'Roma');
        await t.pumpAndSettle();
        await t.tap(chiave('comune_058091'));
        await t.pumpAndSettle();

        expect(_nomeBarra(t), 'Roma');
        expect(find.byKey(const Key('evento_roma')), findsOneWidget);
        expect(find.byKey(const Key('evento_e1')), findsNothing);

        vaiA(t, '/home');
        await t.pumpAndSettle();
        expect(_nomeBarra(t), 'Roma');
      },
    );
  });

  group('Chat dell\'evento con un papà bloccato (CE22)', () {
    testWidgets(
      'CE22: i messaggi e il nome di un papà bloccato non compaiono, quelli degli altri sì',
      (t) async {
        await apri(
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
            a.f.chat.riceviMessaggio('evento_ch', 'ORG', 'Ciao a tutti');
            a.f.chat.riceviMessaggio(
              'evento_ch',
              'P1',
              'Messaggio del bloccato',
            );
            a.f.sicurezza.aggiungiBlocco(a.io, 'P1', nome: 'Luca');
          },
        );
        expect(find.text('Ciao a tutti'), findsOneWidget);
        expect(find.text('Messaggio del bloccato'), findsNothing);
        expect(find.text('Luca'), findsNothing);
      },
    );
  });

  group('Modifica e annullamento (CE24, CE26)', () {
    testWidgets(
      'CE24: un partecipante vede il banner "Data o luogo sono cambiati" dopo la modifica',
      (t) async {
        await apri(
          t,
          percorso: '/evento/cam',
          prepara: (a) {
            a.eventi.aggiungi(
              eventoDiProva(
                id: 'cam',
                organizzatore: 'ORG',
                inizio: oraDiProva().add(const Duration(days: 2)),
                cambioImportanteIl: oraDiProva().subtract(
                  const Duration(hours: 1),
                ),
              ),
              altri: [a.io],
            );
          },
        );
        expect(
          find.textContaining('Data o luogo sono cambiati'),
          findsOneWidget,
        );
      },
    );

    testWidgets('CE24: senza cambio importante il banner non compare', (
      t,
    ) async {
      await apri(
        t,
        percorso: '/evento/nocam',
        prepara: (a) {
          a.eventi.aggiungi(
            eventoDiProva(
              id: 'nocam',
              organizzatore: 'ORG',
              inizio: oraDiProva().add(const Duration(days: 2)),
            ),
            altri: [a.io],
          );
        },
      );
      expect(find.textContaining('Data o luogo sono cambiati'), findsNothing);
    });

    testWidgets(
      'CE26: un evento annullato di cui sono partecipante sta in "Passati e annullati" e non in elenco',
      (t) async {
        await apri(
          t,
          prepara: (a) {
            a.eventi.aggiungi(
              eventoDiProva(
                id: 'ann',
                organizzatore: 'ORG',
                inizio: oraDiProva().add(const Duration(days: 2)),
                titolo: 'Torneo annullato',
                stato: StatoEvento.annullato,
              ),
              altri: [a.io],
            );
          },
        );
        expect(find.text('Torneo annullato'), findsNothing);
        await t.tap(chiave('scheda_miei'));
        await t.pumpAndSettle();
        expect(find.text('Passati e annullati'), findsOneWidget);
        expect(find.text('Torneo annullato'), findsWidgets);
      },
    );
  });
}
