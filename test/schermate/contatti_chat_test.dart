// Widget test delle schermate di M3-M4 (P3.4 + P4.4): barra di navigazione,
// Messaggi, scheda del papà (azioni di contatto), I miei contatti,
// conversazione, bloccati e segnalazioni. Riferimenti: contatti.md §3 e §8,
// sicurezza.md §3, chat.md §3 e §8 (CC, CS, CM).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/router/percorsi.dart';
import 'package:popi/core/router/reindirizzamento.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/errore_chat.dart';
import 'package:popi/models/errore_contatti.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/stato_accesso.dart';

import '../providers/finti_vicini.dart';
import 'aiuti_messaggi.dart';

Finder testo(String s) => find.text(s);

Future<AmbienteMessaggi> apri(
  WidgetTester t, {
  void Function(AmbienteMessaggi a)? prepara,
  String? percorso,
  Vista vista = const Vista(),
  bool nascosto = false,
}) async {
  final a = AmbienteMessaggi(nascosto: nascosto);
  prepara?.call(a);
  await avviaMessaggi(t, a, percorso: percorso, vista: vista);
  return a;
}

String chatCon(AmbienteMessaggi a, String altro) => idCoppia(a.io, altro);

void main() {
  group('Barra di navigazione', () {
    testWidgets('quattro voci (con "Eventi" dal M5) e si passa a Messaggi', (
      t,
    ) async {
      await apri(t);
      expect(chiave('barra_vicini'), findsOneWidget);
      expect(chiave('barra_messaggi'), findsOneWidget);
      expect(chiave('barra_profilo'), findsOneWidget);
      expect(chiave('barra_eventi'), findsOneWidget);
      await t.tap(chiave('barra_messaggi'));
      await t.pumpAndSettle();
      expect(chiave('messaggi_lista'), findsOneWidget);
      await t.tap(chiave('barra_profilo'));
      await t.pumpAndSettle();
      expect(chiave('profilo_bloccati'), findsOneWidget);
    });

    testWidgets('numero = non letti + richieste ricevute; nascosto a 0', (
      t,
    ) async {
      await apri(
        t,
        prepara: (a) {
          a.contattoConChat('uid-luca', messaggi: 4, nonLetti: 2);
          a.finti.contatti.aggiungi(
            documentoContatto(
              mittente: 'uid-marco',
              destinatario: a.io,
              saluto: 'Ciao!',
            ),
          );
        },
      );
      expect(chiave('barra_messaggi_numero'), findsOneWidget);
      expect(
        find.descendant(
          of: chiave('barra_messaggi_numero'),
          matching: testo('3'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('senza nulla da leggere il numero è nascosto', (t) async {
      await apri(t);
      expect(chiave('barra_messaggi_numero'), findsNothing);
    });

    testWidgets('oltre 99 si legge "99+"', (t) async {
      await apri(
        t,
        prepara: (a) =>
            a.contattoConChat('uid-luca', messaggi: 3, nonLetti: 120),
      );
      expect(testo('99+'), findsOneWidget);
    });
  });

  group('Messaggi', () {
    testWidgets('stato vuoto con "Cerca papà vicini"', (t) async {
      await apri(t, percorso: Percorsi.messaggi);
      expect(testo('Nessuna conversazione, per ora.'), findsOneWidget);
      expect(chiave('messaggi_cerca'), findsOneWidget);
      await t.tap(chiave('messaggi_cerca'));
      await t.pumpAndSettle();
      expect(chiave('vicini_scroll'), findsOneWidget);
    });

    testWidgets('conversazioni: anteprima, "Tu:", non letti in tondino', (
      t,
    ) async {
      final a = await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) {
          a.contattoConChat('uid-luca', messaggi: 3, nonLetti: 2);
          a.contattoConChat('uid-marco', messaggi: 2, ultimoDi: a.io);
        },
      );
      final luca = chatCon(a, 'uid-luca');
      final marco = chatCon(a, 'uid-marco');
      expect(chiave('conversazione_$luca'), findsOneWidget);
      expect(
        find.descendant(of: chiave('non_letti_$luca'), matching: testo('2')),
        findsOneWidget,
      );
      expect(chiave('non_letti_$marco'), findsNothing);
      expect(find.textContaining('Tu: Messaggio 2'), findsOneWidget);
      expect(find.textContaining('Messaggio 3'), findsOneWidget);
      expect(testo('Luca'), findsWidgets);
    });

    testWidgets('conversazione senza messaggi: invito a scrivere', (t) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.contattoConChat('uid-luca'),
      );
      expect(
        testo('Siete in contatto: scrivi il primo messaggio'),
        findsOneWidget,
      );
    });

    testWidgets('richieste in cima: accetta, snackbar e conversazione', (
      t,
    ) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.finti.contatti.aggiungi(
          documentoContatto(
            mittente: 'uid-marco',
            destinatario: a.io,
            saluto: 'Ciao, ho due bimbi piccoli.',
          ),
        ),
      );
      expect(testo('Richieste di contatto · 1'), findsOneWidget);
      expect(find.textContaining('due bimbi piccoli'), findsOneWidget);
      expect(testo('Nessuna conversazione, per ora.'), findsNothing);
      await t.tap(chiave('richiesta_accetta_uid-marco'));
      await t.pumpAndSettle();
      expect(testo('Marco è ora tra i tuoi contatti.'), findsOneWidget);
      expect(chiave('richiesta_uid-marco'), findsNothing);
    });

    testWidgets('rifiuta: nessun "Annulla" e snackbar', (t) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.finti.contatti.aggiungi(
          documentoContatto(mittente: 'uid-marco', destinatario: a.io),
        ),
      );
      await t.tap(chiave('richiesta_rifiuta_uid-marco'));
      await t.pumpAndSettle();
      expect(testo('Richiesta rifiutata.'), findsOneWidget);
      expect(find.byType(SnackBarAction), findsNothing);
      expect(chiave('richiesta_uid-marco'), findsNothing);
    });

    testWidgets('più di 3 richieste: "Vedi tutte" apre I miei contatti', (
      t,
    ) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        vista: const Vista(altezza: 2400),
        prepara: (a) {
          for (final u in ['uid-luca', 'uid-marco', 'uid-paolo', 'uid-x']) {
            a.finti.contatti.aggiungi(
              documentoContatto(mittente: u, destinatario: a.io),
            );
          }
        },
      );
      expect(testo('Richieste di contatto · 4'), findsOneWidget);
      expect(find.byType(Card), findsNothing);
      expect(chiave('messaggi_vedi_tutte'), findsOneWidget);
      await t.tap(chiave('messaggi_vedi_tutte'));
      await t.pumpAndSettle();
      expect(chiave('contatti_lista'), findsOneWidget);
    });

    testWidgets('errore di lettura: messaggio e "Riprova"', (t) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.finti.chat.erroreAscolto = const EccezioneChat(
          ErroreChat.nessunaRete,
        ),
      );
      expect(
        testo('Nessuna connessione. Controlla la rete e riprova.'),
        findsOneWidget,
      );
      expect(chiave('messaggi_riprova'), findsOneWidget);
    });

    testWidgets('offline con cache: banner', (t) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) {
          a.contattoConChat('uid-luca', messaggi: 2);
          a.finti.chat.daCache = true;
        },
      );
      expect(find.textContaining('Sei offline: i messaggi'), findsOneWidget);
    });

    testWidgets('profilo sospeso: banner fisso', (t) async {
      await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.base.profili.imposta(
          a.io,
          profiloVicino(nome: 'Io', sospeso: true),
        ),
      );
      expect(find.textContaining('Il tuo profilo è sospeso'), findsOneWidget);
    });
  });

  group('Scheda del papà: area azioni (contatti.md §3.1)', () {
    testWidgets('nessuno: "Chiedi il contatto" con la nota', (t) async {
      await apri(t, percorso: Percorsi.papaDi('uid-luca'));
      expect(chiave('contatto_chiedi'), findsOneWidget);
      expect(testo('Potrete scrivervi solo se accetta.'), findsOneWidget);
    });

    testWidgets(
      'foglio: saluto vietato blocca l\'invio, poi richiesta inviata',
      (t) async {
        final a = await apri(t, percorso: Percorsi.papaDi('uid-luca'));
        await t.tap(chiave('contatto_chiedi'));
        await t.pumpAndSettle();
        expect(testo('Chiedi il contatto a Luca'), findsOneWidget);
        // Senza saluto l'invio è attivo.
        expect(
          t.widget<FilledButton>(chiave('chiedi_invia')).onPressed,
          isNotNull,
        );
        await t.enterText(
          chiave('chiedi_saluto'),
          'scrivimi a papa@esempio.it',
        );
        await t.pump();
        expect(
          testo('Niente email, link o numeri di telefono nel saluto.'),
          findsOneWidget,
        );
        expect(
          t.widget<FilledButton>(chiave('chiedi_invia')).onPressed,
          isNull,
        );
        await t.enterText(chiave('chiedi_saluto'), 'Ciao Luca!');
        await t.pump();
        expect(testo('10/200'), findsOneWidget);
        await t.tap(chiave('chiedi_invia'));
        await t.pumpAndSettle();
        expect(testo('Richiesta inviata a Luca.'), findsOneWidget);
        expect(chiave('contatto_inviata'), findsOneWidget);
        expect(chiave('contatto_ritira'), findsOneWidget);
        expect(a.finti.contatti.scritture, isNotEmpty);
      },
    );

    testWidgets('limite giornaliero: errore nel foglio', (t) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) =>
            a.finti.contatti.prossimoErrore = ErroreContatti.limiteGiornaliero,
      );
      await t.tap(chiave('contatto_chiedi'));
      await t.pumpAndSettle();
      await t.tap(chiave('chiedi_invia'));
      await t.pumpAndSettle();
      expect(
        testo(
          'Hai inviato molte richieste oggi. Potrai inviarne altre domani.',
        ),
        findsOneWidget,
      );
      // Il foglio resta aperto e il pulsante è di nuovo attivo.
      expect(
        t.widget<FilledButton>(chiave('chiedi_invia')).onPressed,
        isNotNull,
      );
    });

    testWidgets('profilo nascosto: avviso con "Rendilo visibile"', (t) async {
      await apri(t, percorso: Percorsi.papaDi('uid-luca'), nascosto: true);
      await t.tap(chiave('contatto_chiedi'));
      await t.pumpAndSettle();
      expect(
        testo('Per chiedere un contatto il tuo profilo deve essere visibile.'),
        findsOneWidget,
      );
      expect(chiave('nascosto_rendi_visibile'), findsOneWidget);
      expect(chiave('chiedi_saluto'), findsNothing);
    });

    testWidgets('inviata: Ritira con dialogo', (t) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) => a.finti.contatti.aggiungi(
          documentoContatto(mittente: a.io, destinatario: 'uid-luca'),
        ),
      );
      expect(testo('Richiesta inviata'), findsOneWidget);
      await t.tap(chiave('contatto_ritira'));
      await t.pumpAndSettle();
      expect(testo('Ritirare la richiesta a Luca?'), findsOneWidget);
      await t.tap(chiave('ritira_conferma'));
      await t.pumpAndSettle();
      expect(chiave('contatto_chiedi_disattivo'), findsOneWidget);
    });

    testWidgets('ricevuta: saluto, Accetta e passaggio a "Scrivi a Luca"', (
      t,
    ) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) => a.finti.contatti.aggiungi(
          documentoContatto(
            mittente: 'uid-luca',
            destinatario: a.io,
            saluto: 'Ciao, facciamo due passi?',
          ),
        ),
      );
      expect(testo('Luca vorrebbe entrare in contatto'), findsOneWidget);
      expect(find.textContaining('facciamo due passi'), findsOneWidget);
      await t.tap(chiave('contatto_accetta'));
      await t.pumpAndSettle();
      expect(chiave('contatto_scrivi'), findsOneWidget);
      expect(testo('Scrivi a Luca'), findsOneWidget);
    });

    testWidgets('ricevuta: Rifiuta senza conferma', (t) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) => a.finti.contatti.aggiungi(
          documentoContatto(mittente: 'uid-luca', destinatario: a.io),
        ),
      );
      await t.tap(chiave('contatto_rifiuta'));
      await t.pumpAndSettle();
      expect(testo('Richiesta rifiutata.'), findsOneWidget);
    });

    testWidgets('in attesa di riaprire: pulsante non attivo con la data', (
      t,
    ) async {
      await apri(
        t,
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
      expect(
        t.widget<FilledButton>(chiave('contatto_chiedi_disattivo')).onPressed,
        isNull,
      );
      expect(chiave('contatto_riapri'), findsOneWidget);
      expect(
        find.textContaining('Potrai inviare una nuova richiesta dal'),
        findsOneWidget,
      );
    });

    testWidgets('contatto: "Scrivi a Luca" apre la conversazione', (t) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 2),
      );
      await t.tap(chiave('contatto_scrivi'));
      await t.pumpAndSettle();
      expect(chiave('chat_elenco'), findsOneWidget);
      expect(chiave('chat_campo'), findsOneWidget);
    });

    testWidgets('menu: Rimuovi contatto con dialogo, poi attesa', (t) async {
      await apri(
        t,
        percorso: Percorsi.papaDi('uid-luca'),
        prepara: (a) => a.contattoConChat('uid-luca'),
      );
      await t.tap(chiave('scheda_menu'));
      await t.pumpAndSettle();
      expect(testo('Segnala Luca'), findsOneWidget);
      expect(testo('Blocca Luca'), findsOneWidget);
      await t.tap(chiave('scheda_menu_rimuovi'));
      await t.pumpAndSettle();
      expect(testo('Rimuovere Luca dai contatti?'), findsOneWidget);
      expect(find.textContaining('Luca non riceve avvisi.'), findsOneWidget);
      await t.tap(chiave('rimuovi_conferma'));
      await t.pumpAndSettle();
      expect(testo('Luca non è più tra i tuoi contatti.'), findsOneWidget);
      expect(chiave('contatto_chiedi_disattivo'), findsOneWidget);
    });

    testWidgets('menu: senza contatto non c\'è "Rimuovi contatto"', (t) async {
      await apri(t, percorso: Percorsi.papaDi('uid-luca'));
      await t.tap(chiave('scheda_menu'));
      await t.pumpAndSettle();
      expect(chiave('scheda_menu_rimuovi'), findsNothing);
    });

    testWidgets('blocca dalla scheda: dialogo, snackbar, ritorno all\'elenco', (
      t,
    ) async {
      final a = await apri(
        t,
        prepara: (a) => a.base.vicini.aggiungiDatiDiProva(),
      );
      a.base.vicini.profili['uid-luca'] = a.base.vicini.profili['uid-luca']!;
      vaiA(t, Percorsi.papaDi('uid-luca'));
      await t.pumpAndSettle();
      await t.tap(chiave('scheda_menu'));
      await t.pumpAndSettle();
      await t.tap(chiave('scheda_menu_blocca'));
      await t.pumpAndSettle();
      expect(testo('Bloccare Luca?'), findsOneWidget);
      expect(find.textContaining('Luca non riceve avvisi'), findsOneWidget);
      await t.tap(chiave('blocca_conferma'));
      await t.pumpAndSettle();
      expect(testo('Hai bloccato Luca.'), findsOneWidget);
      expect(a.finti.sicurezza.blocchi.length, 1);
    });

    testWidgets('segnala utente: motivi, 112, "Altro" richiede la nota', (
      t,
    ) async {
      final a = await apri(t, percorso: Percorsi.papaDi('uid-luca'));
      await t.tap(chiave('scheda_menu'));
      await t.pumpAndSettle();
      await t.tap(chiave('scheda_menu_segnala'));
      await t.pumpAndSettle();
      expect(testo('Perché vuoi segnalare Luca?'), findsOneWidget);
      expect(chiave('segnala_112'), findsOneWidget);
      expect(chiave('segnala_motivo_profiloFalso'), findsOneWidget);
      expect(t.widget<FilledButton>(chiave('segnala_invia')).onPressed, isNull);
      await t.tap(chiave('segnala_motivo_altro'));
      await t.pump();
      expect(testo('Scrivi almeno qualche parola.'), findsOneWidget);
      expect(t.widget<FilledButton>(chiave('segnala_invia')).onPressed, isNull);
      await t.enterText(chiave('segnala_nota'), 'Mi ha scritto cose strane');
      await t.pump();
      await t.ensureVisible(chiave('segnala_invia'));
      await t.tap(chiave('segnala_invia'));
      await t.pumpAndSettle();
      expect(testo('Segnalazione inviata. Grazie.'), findsOneWidget);
      expect(a.finti.sicurezza.segnalazioni.length, 1);
      // Offerta di blocco: "Non ora" la chiude senza bloccare.
      expect(testo('Vuoi anche bloccare Luca?'), findsOneWidget);
      await t.ensureVisible(chiave('offerta_non_ora'));
      await t.tap(chiave('offerta_non_ora'));
      await t.pumpAndSettle();
      expect(a.finti.sicurezza.blocchi, isEmpty);
    });
  });

  group('I miei contatti (contatti.md §3.4)', () {
    testWidgets('tre sezioni, ritiro e rimozione', (t) async {
      await apri(
        t,
        percorso: Percorsi.contatti,
        vista: const Vista(altezza: 1600),
        prepara: (a) {
          a.contattoConChat('uid-luca');
          a.finti.contatti.aggiungi(
            documentoContatto(mittente: 'uid-marco', destinatario: a.io),
          );
          a.finti.contatti.aggiungi(
            documentoContatto(mittente: a.io, destinatario: 'uid-paolo'),
          );
        },
      );
      expect(
        testo('Solo tu vedi l\'elenco dei tuoi contatti.'),
        findsOneWidget,
      );
      expect(testo('Richieste ricevute'), findsOneWidget);
      expect(testo('Richieste inviate'), findsOneWidget);
      expect(testo('Contatti'), findsOneWidget);
      expect(find.textContaining('Inviata il 1 dicembre'), findsOneWidget);
      await t.tap(chiave('inviata_ritira_uid-paolo'));
      await t.pumpAndSettle();
      await t.tap(chiave('ritira_conferma'));
      await t.pumpAndSettle();
      expect(testo('Richieste inviate'), findsNothing);
      await t.tap(chiave('contatto_menu_uid-luca'));
      await t.pumpAndSettle();
      await t.tap(chiave('contatto_menu_rimuovi'));
      await t.pumpAndSettle();
      await t.tap(chiave('rimuovi_conferma'));
      await t.pumpAndSettle();
      expect(testo('Contatti'), findsNothing);
    });

    testWidgets('stato vuoto', (t) async {
      await apri(t, percorso: Percorsi.contatti);
      expect(find.textContaining('Non hai ancora contatti.'), findsOneWidget);
      expect(chiave('contatti_cerca'), findsOneWidget);
    });

    testWidgets('un papà bloccato non compare', (t) async {
      await apri(
        t,
        percorso: Percorsi.contatti,
        prepara: (a) {
          a.contattoConChat('uid-luca');
          a.contattoConChat('uid-marco');
          a.finti.sicurezza.aggiungiBlocco(a.io, 'uid-marco', nome: 'Marco');
        },
      );
      expect(chiave('contatto_uid-luca'), findsOneWidget);
      expect(chiave('contatto_uid-marco'), findsNothing);
    });
  });

  group('Conversazione (chat.md §3.2, §3.3)', () {
    testWidgets('bolle, separatore di giorno, ora e barra di scrittura', (
      t,
    ) async {
      final a = await apri(
        t,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 3),
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      expect(testo('Messaggio 1'), findsOneWidget);
      expect(testo('Messaggio 3'), findsOneWidget);
      expect(testo('Ieri'), findsOneWidget);
      expect(testo('Luca'), findsWidgets);
      expect(chiave('chat_campo'), findsOneWidget);
      expect(chiave('chat_inizio'), findsOneWidget);
      expect(t.widget<IconButton>(chiave('chat_invia')).onPressed, isNull);
    });

    testWidgets('conversazione vuota: invito e luogo pubblico', (t) async {
      final a = await apri(t, prepara: (a) => a.contattoConChat('uid-luca'));
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      expect(
        testo('Siete in contatto. Scrivi tu il primo messaggio a Luca.'),
        findsOneWidget,
      );
      expect(
        testo('Per il primo incontro scegli un luogo pubblico.'),
        findsOneWidget,
      );
    });

    testWidgets('invio: il messaggio compare e il campo si svuota', (t) async {
      final a = await apri(t, prepara: (a) => a.contattoConChat('uid-luca'));
      final id = chatCon(a, 'uid-luca');
      vaiA(t, Percorsi.chatDi(id));
      await t.pumpAndSettle();
      await t.enterText(chiave('chat_campo'), '  Ci vediamo al parco?  ');
      await t.pump();
      await t.tap(chiave('chat_invia'));
      await t.pumpAndSettle();
      expect(testo('Ci vediamo al parco?'), findsOneWidget);
      expect(
        t.widget<TextField>(chiave('chat_campo')).controller!.text,
        isEmpty,
      );
      expect(a.finti.chat.scritture.last, 'invia $id Ci vediamo al parco?');
    });

    testWidgets('solo spazi: Invio non attivo', (t) async {
      final a = await apri(t, prepara: (a) => a.contattoConChat('uid-luca'));
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      await t.enterText(chiave('chat_campo'), '   \n  ');
      await t.pump();
      expect(t.widget<IconButton>(chiave('chat_invia')).onPressed, isNull);
    });

    testWidgets('invio rifiutato: "Non inviato", Riprova e Elimina', (t) async {
      final a = await apri(t, prepara: (a) => a.contattoConChat('uid-luca'));
      final id = chatCon(a, 'uid-luca');
      vaiA(t, Percorsi.chatDi(id));
      await t.pumpAndSettle();
      a.finti.chat.prossimoErroreInvio = ErroreChat.sconosciuto;
      await t.enterText(chiave('chat_campo'), 'Ciao');
      await t.pump();
      await t.tap(chiave('chat_invia'));
      await t.pumpAndSettle();
      expect(testo('Non inviato · Tocca per riprovare'), findsOneWidget);
      await t.tap(chiave('messaggio_riprova'));
      await t.pumpAndSettle();
      expect(testo('Non inviato · Tocca per riprovare'), findsNothing);
      expect(testo('Ciao'), findsOneWidget);
      // Un secondo messaggio fallito si può eliminare.
      a.finti.chat.prossimoErroreInvio = ErroreChat.sconosciuto;
      await t.enterText(chiave('chat_campo'), 'Altro');
      await t.pump();
      await t.tap(chiave('chat_invia'));
      await t.pumpAndSettle();
      await t.tap(chiave('messaggio_elimina'));
      await t.pumpAndSettle();
      expect(testo('Altro'), findsNothing);
    });

    testWidgets('contatore da 900 caratteri e limite a 1000', (t) async {
      final a = await apri(t, prepara: (a) => a.contattoConChat('uid-luca'));
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      await t.enterText(chiave('chat_campo'), 'a' * 899);
      await t.pump();
      expect(chiave('chat_contatore'), findsNothing);
      await t.enterText(chiave('chat_campo'), 'a' * 950);
      await t.pump();
      expect(testo('950/1000'), findsOneWidget);
      // Incollato oltre il limite: troncato con avviso.
      await t.enterText(chiave('chat_campo'), 'b' * 1200);
      await t.pump();
      expect(
        t.widget<TextField>(chiave('chat_campo')).controller!.text.length,
        1000,
      );
      expect(
        testo('Il messaggio può avere al massimo 1000 caratteri.'),
        findsOneWidget,
      );
    });

    testWidgets('paginazione: scorrendo in alto arrivano i messaggi vecchi', (
      t,
    ) async {
      final a = await apri(
        t,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 70),
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      expect(chiave('chat_inizio'), findsNothing);
      for (
        var i = 0;
        i < 40 &&
            a.finti.chat.scritture
                .where((s) => s.startsWith('precedenti'))
                .isEmpty;
        i++
      ) {
        await t.drag(chiave('chat_elenco'), const Offset(0, 600));
        await t.pump(const Duration(milliseconds: 100));
      }
      await t.pumpAndSettle();
      expect(
        a.finti.chat.scritture.where((s) => s.startsWith('precedenti')),
        isNotEmpty,
      );
    });

    testWidgets(
      'contatto chiuso: sola lettura e "Chiedi di nuovo il contatto"',
      (t) async {
        final a = await apri(
          t,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 2);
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
        vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
        await t.pumpAndSettle();
        expect(testo('Non siete più in contatto.'), findsOneWidget);
        expect(chiave('chat_campo'), findsNothing);
        expect(testo('Messaggio 2'), findsOneWidget);
      },
    );

    testWidgets('chat di cui non sono membro: non disponibile', (t) async {
      final a = await apri(t);
      vaiA(t, Percorsi.chatDi(idCoppia('uid-luca', 'uid-marco')));
      await t.pumpAndSettle();
      expect(
        testo('Questa conversazione non è più disponibile.'),
        findsOneWidget,
      );
      await t.tap(chiave('chat_torna'));
      await t.pumpAndSettle();
      expect(chiave('messaggi_lista'), findsOneWidget);
      expect(a, isNotNull);
    });

    testWidgets(
      'papà bloccato: conversazione non disponibile, mai "bloccato"',
      (t) async {
        final a = await apri(
          t,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 2);
            a.finti.sicurezza.aggiungiBlocco('uid-luca', a.io, nome: 'Io');
          },
        );
        vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
        await t.pumpAndSettle();
        expect(
          testo('Questa conversazione non è più disponibile.'),
          findsOneWidget,
        );
        expect(find.textContaining('bloccat'), findsNothing);
        expect(find.textContaining('Messaggio'), findsNothing);
      },
    );

    testWidgets('segnala un messaggio ricevuto con pressione lunga', (t) async {
      final a = await apri(
        t,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 2),
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      // Ultimo messaggio (2) dell'altro; il primo è mio.
      await t.longPress(testo('Messaggio 2'));
      await t.pumpAndSettle();
      expect(chiave('messaggio_segnala'), findsOneWidget);
      await t.tap(chiave('messaggio_segnala'));
      await t.pumpAndSettle();
      expect(testo('Perché vuoi segnalare questo messaggio?'), findsOneWidget);
      // Senza "Profilo falso" per i messaggi.
      expect(chiave('segnala_motivo_profiloFalso'), findsNothing);
      await t.tap(chiave('segnala_motivo_spam'));
      await t.pump();
      await t.ensureVisible(chiave('segnala_invia'));
      await t.tap(chiave('segnala_invia'));
      await t.pumpAndSettle();
      expect(testo('Segnalazione inviata. Grazie.'), findsOneWidget);
      expect(a.finti.sicurezza.segnalazioni.length, 1);
    });

    testWidgets('sui propri messaggi non si offre "Segnala"', (t) async {
      final a = await apri(
        t,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 2),
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      await t.longPress(testo('Messaggio 1'));
      await t.pumpAndSettle();
      expect(chiave('messaggio_copia'), findsOneWidget);
      expect(chiave('messaggio_segnala'), findsNothing);
    });

    testWidgets('menu: blocca da conversazione torna a Messaggi', (t) async {
      final a = await apri(
        t,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 2),
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      await t.tap(chiave('chat_menu'));
      await t.pumpAndSettle();
      expect(testo('Segnala Luca'), findsOneWidget);
      await t.tap(chiave('chat_menu_blocca'));
      await t.pumpAndSettle();
      await t.tap(chiave('blocca_conferma'));
      await t.pumpAndSettle();
      expect(testo('Hai bloccato Luca.'), findsOneWidget);
      expect(chiave('messaggi_lista'), findsOneWidget);
      expect(chiave('conversazione_${chatCon(a, 'uid-luca')}'), findsNothing);
    });
  });

  group('Papà bloccati (sicurezza.md §3.2)', () {
    testWidgets('elenco, sblocca con dialogo e stato vuoto', (t) async {
      await apri(
        t,
        percorso: Percorsi.bloccati,
        prepara: (a) =>
            a.finti.sicurezza.aggiungiBlocco(a.io, 'uid-luca', nome: 'Luca'),
      );
      expect(
        testo('Chi blocchi non lo sa e non ti vede più nell\'app.'),
        findsOneWidget,
      );
      expect(testo('Luca'), findsOneWidget);
      expect(find.textContaining('Bloccato il 2 dicembre'), findsOneWidget);
      await t.tap(chiave('sblocca_uid-luca'));
      await t.pumpAndSettle();
      expect(testo('Sbloccare Luca?'), findsOneWidget);
      expect(find.textContaining('serve una nuova richiesta'), findsOneWidget);
      await t.tap(chiave('sblocca_conferma'));
      await t.pumpAndSettle();
      expect(testo('Hai sbloccato Luca.'), findsOneWidget);
      expect(testo('Non hai bloccato nessuno.'), findsOneWidget);
    });

    testWidgets('si raggiunge da Il mio profilo', (t) async {
      await apri(t, percorso: Percorsi.profilo);
      await t.ensureVisible(chiave('profilo_bloccati'));
      await t.tap(chiave('profilo_bloccati'));
      await t.pumpAndSettle();
      expect(testo('Non hai bloccato nessuno.'), findsOneWidget);
    });
  });

  group('Reindirizzamento', () {
    test('messaggi, contatti, bloccati e chat solo con profilo completo', () {
      const attivo = StatoAccesso(
        fase: FaseAccesso.attivo,
        uid: 'a',
        email: 'a@b.it',
      );
      const incompleto = StatoAccesso(
        fase: FaseAccesso.profiloDaCompletare,
        uid: 'a',
        email: 'a@b.it',
      );
      for (final p in [
        Percorsi.messaggi,
        Percorsi.contatti,
        Percorsi.bloccati,
        Percorsi.chatDi('a_b'),
      ]) {
        expect(reindirizzamento(attivo, p), isNull, reason: p);
        expect(reindirizzamento(incompleto, p), Percorsi.onboarding, reason: p);
      }
      expect(reindirizzamento(attivo, '/chat/a_b/extra'), Percorsi.home);
    });
  });

  group('Accessibilità e layout (360 dp, testo 200%, tema scuro)', () {
    for (final vista in [
      const Vista(testo: 2.0),
      const Vista(testo: 2.0, scuro: true),
    ]) {
      final nome =
          '${vista.testo == 2 ? '200%' : '100%'}'
          '${vista.scuro ? ', scuro' : ''}';

      testWidgets('Messaggi senza overflow ($nome)', (t) async {
        await apri(
          t,
          percorso: Percorsi.messaggi,
          vista: vista,
          prepara: (a) {
            a.contattoConChat('uid-luca', messaggi: 3, nonLetti: 120);
            a.finti.contatti.aggiungi(
              documentoContatto(
                mittente: 'uid-marco',
                destinatario: a.io,
                saluto: 'Ciao! ' * 30,
              ),
            );
          },
        );
        expect(t.takeException(), isNull);
      });

      testWidgets('Conversazione e scheda senza overflow ($nome)', (t) async {
        final a = await apri(
          t,
          vista: vista,
          prepara: (a) => a.contattoConChat('uid-luca', messaggi: 8),
        );
        vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
        await t.pumpAndSettle();
        await t.enterText(chiave('chat_campo'), 'a' * 950);
        await t.pump();
        expect(t.takeException(), isNull);
        vaiA(t, Percorsi.papaDi('uid-luca'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });

      testWidgets('Foglio di segnalazione e bloccati ($nome)', (t) async {
        await apri(
          t,
          vista: vista,
          percorso: Percorsi.papaDi('uid-luca'),
          prepara: (a) => a.finti.sicurezza.aggiungiBlocco(
            a.io,
            'uid-marco',
            nome: 'Marco',
          ),
        );
        await t.tap(chiave('scheda_menu'));
        await t.pumpAndSettle();
        await t.tap(chiave('scheda_menu_segnala'));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        vaiA(t, Percorsi.bloccati);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('etichette per il lettore di schermo', (t) async {
      final a = await apri(
        t,
        percorso: Percorsi.messaggi,
        prepara: (a) => a.contattoConChat('uid-luca', messaggi: 3, nonLetti: 2),
      );
      final h = t.ensureSemantics();
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel(
          RegExp(r'Luca, 2 messaggi non letti, ultimo messaggio: Messaggio 3'),
        ),
        findsOneWidget,
      );
      vaiA(t, Percorsi.chatDi(chatCon(a, 'uid-luca')));
      await t.pumpAndSettle();
      expect(
        find.bySemanticsLabel(RegExp(r'^Luca, .*: Messaggio 3$')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Tu, .*: Messaggio 2$')),
        findsOneWidget,
      );
      h.dispose();
    });
  });
}
