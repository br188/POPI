// Test dei provider della chat con i finti (chat.md §3–§4, §8; CM1–CM12).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_chat.dart';
import 'package:popi/models/messaggio.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/validatori_contatti_chat.dart';
import 'package:popi/providers/chat_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

void main() {
  late FintiM3M4 finti;
  late RepositoryViciniFinto vicini;
  late StreamController<Profilo?> mioProfilo;
  final ora = DateTime.utc(2026, 12, 2, 10);

  ProviderContainer crea(String me) => ProviderContainer.test(
    overrides: [
      statoAccessoProvider.overrideWithValue(
        StatoAccesso(fase: FaseAccesso.attivo, uid: me),
      ),
      profiloUtenteProvider.overrideWith((ref) => mioProfilo.stream),
      repositoryViciniProvider.overrideWithValue(vicini),
      orologioProvider.overrideWithValue(() => ora),
      ...finti.override,
    ],
  );

  Future<void> attendi() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  void contattoAccettato(String a, String b) => finti.contatti.aggiungi(
    documentoContatto(
      mittente: a,
      destinatario: b,
      stato: StatoContatto.accettata,
    ),
  );

  setUp(() {
    finti = FintiM3M4();
    finti.contatti.ora = () => ora;
    finti.chat.ora = () => ora;
    vicini = RepositoryViciniFinto();
    for (final (uid, nome) in [
      ('A', 'Marco'),
      ('B', 'Luca'),
      ('C', 'Giorgio'),
    ]) {
      vicini.profili[uid] = profiloVicino(nome: nome);
    }
    mioProfilo = StreamController<Profilo?>.broadcast();
    addTearDown(mioProfilo.close);
  });

  group('elenco delle conversazioni e totale', () {
    test('ordine, non letti, totale con le richieste ricevute', () async {
      contattoAccettato('A', 'B');
      contattoAccettato('A', 'C');
      finti.chat.aggiungiDiretta(
        'A',
        'B',
        messaggiDiProva: 5,
        ultimoDi: 'B',
        nonLettiPer: {'A': 3},
      );
      finti.chat.aggiungiDiretta('A', 'C', inizio: DateTime.utc(2026, 11, 1));
      // Una richiesta ricevuta in attesa da D.
      vicini.profili['D'] = profiloVicino(nome: 'Dario');
      finti.contatti.aggiungi(
        documentoContatto(mittente: 'D', destinatario: 'A', saluto: 'Ciao'),
      );

      final a = crea('A');
      a.listen(conversazioniProvider, (_, _) {});
      a.listen(totaleDaLeggereProvider, (_, _) {});
      await attendi();

      final stato = a.read(conversazioniProvider);
      expect(stato.caricamento, isFalse);
      expect([for (final v in stato.voci) v.chatId], ['A_B', 'A_C']);
      expect(stato.voci.first.riepilogo.nonLetti, 3);
      expect(stato.voci.first.riepilogo.ultimoMio('A'), isFalse);
      expect(stato.voci.last.riepilogo.ultimoMessaggio, isNull);
      expect(a.read(totaleDaLeggereProvider), 4);
    });

    test('un papà bloccato sparisce dall\'elenco e dal totale', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta(
        'A',
        'B',
        messaggiDiProva: 2,
        nonLettiPer: {'A': 2},
      );
      finti.sicurezza.aggiungiBlocco('B', 'A');

      final a = crea('A');
      a.listen(conversazioniProvider, (_, _) {});
      a.listen(totaleDaLeggereProvider, (_, _) {});
      await attendi();
      expect(a.read(conversazioniProvider).voci, isEmpty);
      expect(a.read(totaleDaLeggereProvider), 0);
    });

    test('contatto chiuso: voce attenuata', () async {
      finti.contatti.aggiungi(
        documentoContatto(
          mittente: 'A',
          destinatario: 'B',
          stato: StatoContatto.chiusa,
          chiusaDa: 'B',
        ),
      );
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 1);
      final a = crea('A');
      a.listen(conversazioniProvider, (_, _) {});
      await attendi();
      expect(a.read(conversazioniProvider).voci.single.contattoAttivo, isFalse);
    });
  });

  group('conversazione aperta', () {
    test('75 messaggi: 30 subito, poi pagine precedenti senza duplicati, '
        'inizio della conversazione', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 75);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();

      var s = a.read(conversazioneProvider('A_B'));
      expect(s.messaggi, hasLength(30));
      expect(s.haAltri, isTrue);
      expect(s.puoScrivere, isTrue);
      expect(s.messaggi.last.testo, 'Messaggio 75');

      final c = a.read(conversazioneProvider('A_B').notifier);
      await c.caricaPrecedenti();
      await attendi();
      s = a.read(conversazioneProvider('A_B'));
      expect(s.messaggi, hasLength(60));

      await c.caricaPrecedenti();
      await attendi();
      s = a.read(conversazioneProvider('A_B'));
      expect(s.messaggi, hasLength(75));
      expect({for (final m in s.messaggi) m.id}, hasLength(75));
      expect(s.messaggi.first.testo, 'Messaggio 1');
      expect(s.haAltri, isFalse);
      expect(s.inizioConversazione, isTrue);
    });

    test('errore sulle precedenti: errorePrecedenti, poi Riprova', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 40);
      finti.chat.errorePrecedenti = ErroreChat.nessunaRete;
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      final c = a.read(conversazioneProvider('A_B').notifier);
      await c.caricaPrecedenti();
      expect(a.read(conversazioneProvider('A_B')).errorePrecedenti, isTrue);
      await c.caricaPrecedenti();
      final s = a.read(conversazioneProvider('A_B'));
      expect(s.errorePrecedenti, isFalse);
      expect(s.messaggi, hasLength(40));
    });

    test('aprire la conversazione azzera i miei non letti', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta(
        'A',
        'B',
        messaggiDiProva: 3,
        nonLettiPer: {'A': 3, 'B': 1},
      );
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      expect(finti.chat.riepiloghi['A']!['A_B']!.nonLetti, 0);
      // Quelli dell'altro non si toccano.
      expect(finti.chat.riepiloghi['B']!['A_B']!.nonLetti, 1);
    });

    test('in secondo piano non si azzera', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 1);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      a.read(conversazioneProvider('A_B').notifier).impostaPrimoPiano(false);
      finti.chat.riceviMessaggio('A_B', 'B', 'Ci sei?');
      await attendi();
      expect(finti.chat.riepiloghi['A']!['A_B']!.nonLetti, 1);
      a.read(conversazioneProvider('A_B').notifier).impostaPrimoPiano(true);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await attendi();
      expect(finti.chat.riepiloghi['A']!['A_B']!.nonLetti, 0);
    });

    test('invio: In invio, poi inviato; il riepilogo dell\'altro +1', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B');
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      expect(a.read(conversazioneProvider('A_B')).vuota, isTrue);

      final coda = finti.chat.invioInAttesa = Completer<void>();
      final c = a.read(conversazioneProvider('A_B').notifier);
      expect(c.invia('  Ciao Luca  '), isNull);
      await attendi();
      var m = a.read(conversazioneProvider('A_B')).messaggi.single;
      expect(m.testo, 'Ciao Luca');
      expect(m.stato, StatoMessaggio.inInvio);
      expect(m.inviatoIl, isNotNull);

      coda.complete();
      finti.chat.invioInAttesa = null;
      await attendi();
      m = a.read(conversazioneProvider('A_B')).messaggi.single;
      expect(m.stato, StatoMessaggio.inviato);
      expect(finti.chat.riepiloghi['B']!['A_B']!.nonLetti, 1);
      expect(
        finti.chat.riepiloghi['B']!['A_B']!.ultimoMessaggio?.testo,
        'Ciao Luca',
      );
    });

    test(
      'testo vuoto o troppo lungo: errore di validazione, niente invio',
      () async {
        contattoAccettato('A', 'B');
        finti.chat.aggiungiDiretta('A', 'B');
        final a = crea('A');
        a.listen(conversazioneProvider('A_B'), (_, _) {});
        await attendi();
        final c = a.read(conversazioneProvider('A_B').notifier);
        expect(c.invia(' \n '), ErroreTestoMessaggio.vuoto);
        expect(c.invia('x' * 1001), ErroreTestoMessaggio.troppoLungo);
        expect(
          finti.chat.scritture.where((s) => s.startsWith('invia')),
          isEmpty,
        );
      },
    );

    test('invio rifiutato: Non inviato, poi Riprova o Elimina', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B');
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      final c = a.read(conversazioneProvider('A_B').notifier);

      finti.chat.prossimoErroreInvio = ErroreChat.nonPermesso;
      c.invia('Primo');
      await attendi();
      var m = a.read(conversazioneProvider('A_B')).messaggi.single;
      expect(m.stato, StatoMessaggio.nonInviato);

      c.riprova(m.id);
      await attendi();
      m = a.read(conversazioneProvider('A_B')).messaggi.single;
      expect(m.stato, StatoMessaggio.inviato);
      expect(m.testo, 'Primo');

      finti.chat.prossimoErroreInvio = ErroreChat.sconosciuto;
      c.invia('Secondo');
      await attendi();
      final rifiutato = a
          .read(conversazioneProvider('A_B'))
          .messaggi
          .firstWhere((m) => m.stato == StatoMessaggio.nonInviato);
      c.elimina(rifiutato.id);
      await attendi();
      expect(a.read(conversazioneProvider('A_B')).messaggi, hasLength(1));
    });

    test('messaggio in arrivo appare senza duplicati', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 2);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      finti.chat.riceviMessaggio('A_B', 'B', 'Nuovo');
      await attendi();
      final s = a.read(conversazioneProvider('A_B'));
      expect(s.messaggi, hasLength(3));
      expect(s.messaggi.last.testo, 'Nuovo');
    });

    test('contatto chiuso: sola lettura, si può chiedere di nuovo', () async {
      finti.contatti.aggiungi(
        documentoContatto(
          mittente: 'A',
          destinatario: 'B',
          stato: StatoContatto.chiusa,
          chiusaDa: 'B',
          chiusaIl: DateTime.utc(2026, 10, 1),
        ),
      );
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 3);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      final s = a.read(conversazioneProvider('A_B'));
      expect(s.messaggi, hasLength(3));
      expect(s.puoScrivere, isFalse);
      expect(s.motivoSolaLettura, MotivoSolaLettura.contattoChiuso);
      expect(s.puoChiedereDiNuovo, isTrue);
    });

    test('il mio profilo sospeso: sola lettura', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 1);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      expect(a.read(conversazioneProvider('A_B')).puoScrivere, isTrue);
      mioProfilo.add(profiloVicino(nome: 'Marco', sospeso: true));
      await attendi();
      expect(
        a.read(conversazioneProvider('A_B')).motivoSolaLettura,
        MotivoSolaLettura.profiloSospeso,
      );
    });

    test('blocco: non disponibile e nessun messaggio letto', () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 3);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      expect(a.read(conversazioneProvider('A_B')).messaggi, hasLength(3));

      finti.sicurezza.aggiungiBlocco('B', 'A');
      await attendi();
      final s = a.read(conversazioneProvider('A_B'));
      expect(s.disponibilita, DisponibilitaConversazione.nonDisponibile);
      expect(s.messaggi, isEmpty);
    });

    test('chat di altri: non disponibile senza letture', () async {
      contattoAccettato('B', 'C');
      finti.chat.aggiungiDiretta('B', 'C', messaggiDiProva: 3);
      final a = crea('A');
      a.listen(conversazioneProvider('B_C'), (_, _) {});
      await attendi();
      expect(
        a.read(conversazioneProvider('B_C')).disponibilita,
        DisponibilitaConversazione.nonDisponibile,
      );
    });

    test('chat assente con contatto accettato: viene preparata', () async {
      contattoAccettato('A', 'C');
      final a = crea('A');
      a.listen(conversazioneProvider('A_C'), (_, _) {});
      await attendi();
      expect(finti.chat.scritture, contains('prepara A_C'));
      final s = a.read(conversazioneProvider('A_C'));
      expect(s.disponibilita, DisponibilitaConversazione.disponibile);
      expect(s.vuota, isTrue);
      expect(a.read(chatDirettaConProvider('C')), 'A_C');
    });

    test('chat assente senza contatto: non disponibile', () async {
      final a = crea('A');
      a.listen(conversazioneProvider('A_C'), (_, _) {});
      await attendi();
      expect(
        a.read(conversazioneProvider('A_C')).disponibilita,
        DisponibilitaConversazione.nonDisponibile,
      );
      expect(finti.chat.scritture, isEmpty);
    });
  });
}
