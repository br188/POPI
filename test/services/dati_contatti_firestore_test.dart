// Forma esatta delle scritture di contatti, blocchi e chat (contatti.md
// §5, sicurezza.md §5.1, chat.md §5): le regole rifiutano campi in più o
// mancanti, quindi le mappe sono provate qui senza Firebase.

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/blocco.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/riepilogo_conversazione.dart';
import 'package:popi/services/dati_contatti_firestore.dart';

void main() {
  const ora = 'ORA_SERVER';

  test('T1/T5: tutti i campi, membri ordinati, chiusura nulla', () {
    final m = datiNuovaRichiesta(
      me: 'bbb',
      altro: 'aaa',
      saluto: 'Ciao',
      oraServer: ora,
    );
    expect(m.keys.toSet(), DocumentoContatto.campi.toSet());
    expect(m['membri'], ['aaa', 'bbb']);
    expect(m['mittente'], 'bbb');
    expect(m['destinatario'], 'aaa');
    expect(m['stato'], 'inAttesa');
    expect(m['creataIl'], ora);
    expect(m['aggiornataIl'], ora);
    expect(m['chiusaDa'], isNull);
    expect(m['chiusaIl'], isNull);
  });

  test(
    'contatore: giorno, numero, ultimaRichiesta (BUG-008) e aggiornatoIl',
    () {
      expect(
        datiContatore(
          giorno: 'G',
          numero: 3,
          idRichiesta: 'a_b',
          oraServer: ora,
        ),
        {
          'richiesteGiorno': 'G',
          'richiesteNelGiorno': 3,
          'ultimaRichiesta': 'a_b',
          'aggiornatoIl': ora,
        },
      );
    },
  );

  test('T2 cambia solo stato e aggiornataIl', () {
    expect(datiAccettazione(ora), {'stato': 'accettata', 'aggiornataIl': ora});
  });

  test('T3/T4: chiusa da me, saluto svuotato, nessun motivo', () {
    final m = datiChiusura('aaa', ora);
    expect(m, {
      'stato': 'chiusa',
      'aggiornataIl': ora,
      'chiusaDa': 'aaa',
      'chiusaIl': ora,
      'saluto': '',
    });
  });

  test('blocco: quattro campi e nome di 2–30 caratteri', () {
    final m = datiBlocco(me: 'a', altro: 'b', nome: 'Luca', oraServer: ora);
    expect(m.keys.toSet(), Blocco.campi.toSet());
    expect(m['nomeBloccato'], 'Luca');
    expect(nomePerBlocco('  Gian Luca  '), 'Gian Luca');
    expect(nomePerBlocco('x' * 40).length, 30);
    expect(nomePerBlocco('L'), 'Papà');
  });

  test('chat diretta e riepiloghi vuoti', () {
    final c = datiChatDiretta(uidA: 'bbb', uidB: 'aaa', oraServer: ora);
    expect(c.keys.toSet(), Chat.campiDiretta.toSet());
    expect(c['membri'], ['aaa', 'bbb']);
    expect(c['tipo'], 'diretta');
    final r = datiRiepilogoNuovo(altro: 'bbb', oraServer: ora);
    expect(r.keys.toSet(), RiepilogoConversazione.campi.toSet());
    expect(r['nonLetti'], 0);
    expect(r['ultimoMessaggio'], isNull);
    expect(r['altro'], 'bbb');
  });
}
