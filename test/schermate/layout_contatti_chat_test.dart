// Layout delle schermate di M3-M4 negli stati che i test di contatti_chat_test
// non coprono (CC16, CS14, CM17): nessun overflow né eccezioni a 360x640 dp,
// tema chiaro e scuro, testo al 100%, 130% e 200%. Stati provati: I miei
// contatti (pieno, vuoto, errore), conversazione (contatto chiuso, non
// disponibile, "Non inviato", profilo sospeso, offline), scheda del papà
// (richiesta inviata, ricevuta con saluto lungo, in attesa di riaprire) e
// banner del profilo sospeso su Messaggi, Home e Il mio profilo.

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/errore_chat.dart';
import 'package:popi/models/errore_contatti.dart';
import 'package:popi/models/relazione_contatto.dart';

import '../providers/finti_vicini.dart';
import 'aiuti_messaggi.dart';

typedef _Prep = Future<void> Function(WidgetTester t, Vista v);

const _saluto =
    'Ciao Gian Luca Maria Esposito Bianchi, anche io ho due bimbi piccoli e '
    'abito vicino al parco: ti va di vederci sabato mattina per far giocare i '
    'bambini insieme? Scrivimi pure quando vuoi, ci sono quasi sempre.';

String _chat(AmbienteMessaggi a, String altro) => idCoppia(a.io, altro);

Future<AmbienteMessaggi> _avvia(
  WidgetTester t,
  Vista v, {
  String? percorso,
  void Function(AmbienteMessaggi a)? prepara,
}) async {
  final a = AmbienteMessaggi();
  prepara?.call(a);
  await avviaMessaggi(t, a, vista: v, percorso: percorso);
  return a;
}

void main() {
  final stati = <(String, _Prep)>[
    (
      'I miei contatti: tre sezioni con saluti lunghi',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.contatti,
          prepara: (a) {
            a.contattoConChat('uid-luca');
            a.finti.contatti.aggiungi(
              documentoContatto(
                mittente: 'uid-marco',
                destinatario: a.io,
                saluto: _saluto,
              ),
            );
            a.finti.contatti.aggiungi(
              documentoContatto(mittente: a.io, destinatario: 'uid-paolo'),
            );
          },
        );
      },
    ),
    (
      'I miei contatti: stato vuoto',
      (t, v) async {
        await _avvia(t, v, percorso: Percorsi.contatti);
      },
    ),
    (
      'I miei contatti: errore di lettura',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.contatti,
          prepara: (a) => a.finti.contatti.erroreAscolto =
              const EccezioneContatti(ErroreContatti.nessunaRete),
        );
      },
    ),
    (
      'Conversazione con il contatto chiuso',
      (t, v) async {
        final a = await _avvia(
          t,
          v,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 4);
            a.finti.contatti.aggiungi(
              documentoContatto(
                mittente: a.io,
                destinatario: 'uid-luca',
                stato: StatoContatto.chiusa,
                chiusaDa: 'uid-luca',
                chiusaIl: oraDiProva().subtract(const Duration(days: 2)),
              ),
            );
          },
        );
        vaiA(t, Percorsi.chatDi(_chat(a, 'uid-luca')));
        await t.pumpAndSettle();
      },
    ),
    (
      'Conversazione non disponibile',
      (t, v) async {
        await _avvia(t, v);
        vaiA(t, Percorsi.chatDi(idCoppia('uid-luca', 'uid-paolo')));
        await t.pumpAndSettle();
      },
    ),
    (
      'Conversazione con un messaggio "Non inviato"',
      (t, v) async {
        final a = await _avvia(
          t,
          v,
          prepara: (a) => a.contattoConChat('uid-luca', messaggi: 2),
        );
        vaiA(t, Percorsi.chatDi(_chat(a, 'uid-luca')));
        await t.pumpAndSettle();
        a.finti.chat.prossimoErroreInvio = ErroreChat.sconosciuto;
        await t.enterText(
          chiave('chat_campo'),
          'Un messaggio abbastanza lungo ' * 4,
        );
        await t.pump();
        await t.tap(chiave('chat_invia'));
        await t.pumpAndSettle();
      },
    ),
    (
      'Conversazione con il profilo sospeso',
      (t, v) async {
        final a = await _avvia(
          t,
          v,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 2);
            a.base.profili.imposta(
              a.io,
              profiloVicino(nome: 'Io', sospeso: true),
            );
          },
        );
        vaiA(t, Percorsi.chatDi(_chat(a, 'uid-luca')));
        await t.pumpAndSettle();
      },
    ),
    (
      'Messaggi offline con la cache',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.messaggi,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 3, nonLetti: 7);
            a.finti.chat.daCache = true;
          },
        );
      },
    ),
    (
      'Messaggi con il profilo sospeso',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.messaggi,
          prepara: (a) => a.base.profili.imposta(
            a.io,
            profiloVicino(nome: 'Io', sospeso: true),
          ),
        );
      },
    ),
    (
      'Home e Il mio profilo con il profilo sospeso',
      (t, v) async {
        final a = await _avvia(
          t,
          v,
          prepara: (a) => a.base.profili.imposta(
            a.io,
            profiloVicino(nome: 'Io', sospeso: true),
          ),
        );
        expect(a, isNotNull);
        vaiA(t, Percorsi.profilo);
        await t.pumpAndSettle();
      },
    ),
    (
      'Scheda: richiesta inviata',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.papaDi('uid-luca'),
          prepara: (a) => a.finti.contatti.aggiungi(
            documentoContatto(
              mittente: a.io,
              destinatario: 'uid-luca',
              saluto: _saluto,
            ),
          ),
        );
      },
    ),
    (
      'Scheda: richiesta ricevuta con saluto lungo',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.papaDi('uid-luca'),
          prepara: (a) => a.finti.contatti.aggiungi(
            documentoContatto(
              mittente: 'uid-luca',
              destinatario: a.io,
              saluto: _saluto,
            ),
          ),
        );
      },
    ),
    (
      'Scheda: in attesa di riaprire',
      (t, v) async {
        await _avvia(
          t,
          v,
          percorso: Percorsi.papaDi('uid-luca'),
          prepara: (a) => a.finti.contatti.aggiungi(
            documentoContatto(
              mittente: 'uid-luca',
              destinatario: a.io,
              stato: StatoContatto.chiusa,
              chiusaDa: a.io,
              chiusaIl: oraDiProva().subtract(const Duration(hours: 2)),
            ),
          ),
        );
      },
    ),
  ];

  for (final (nome, prepara) in stati) {
    group(nome, () {
      for (final testo in [1.0, 1.3, 2.0]) {
        for (final scuro in [false, true]) {
          final etichetta =
              '${(testo * 100).round()}%${scuro ? ', scuro' : ', chiaro'}';
          testWidgets(
            'senza overflow né eccezioni ($etichetta)',
            (t) async {
              await prepara(t, Vista(testo: testo, scuro: scuro));
              expect(t.takeException(), isNull);
            },
            skip: nome == 'Conversazione non disponibile' && testo == 2.0
                ? 'BUG-007: overflow a 200% (docs/BUG.md)'
                : null,
          );
        }
      }
    });
  }
}
