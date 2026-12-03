// Test dei modelli puri della chat e delle mappe di scrittura (chat.md §4–§5,
// §10; CM3, CM4, CM9, CM10).

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/messaggio.dart';
import 'package:popi/models/riepilogo_conversazione.dart';
import 'package:popi/models/validatori_contatti_chat.dart';
import 'package:popi/services/firestore_repository_chat.dart';

Messaggio _m(String id, int? minuto, {StatoMessaggio? stato}) => Messaggio(
  id: id,
  autore: 'A',
  testo: id,
  inviatoIl: minuto == null ? null : DateTime.utc(2026, 12, 2, 10, minuto),
  stato: stato ?? StatoMessaggio.inviato,
);

RiepilogoConversazione _r(String id, int nonLetti, DateTime? quando) =>
    RiepilogoConversazione(
      chatId: id,
      tipo: TipoChat.diretta,
      altro: 'B',
      ultimoMessaggio: null,
      nonLetti: nonLetti,
      creataIl: quando,
      aggiornataIl: quando,
    );

void main() {
  group('testo del messaggio (CM3)', () {
    test('pulizia: spazi esterni via, a capo interni restano', () {
      expect(pulisciTestoMessaggio('  ciao\n\nLuca \n'), 'ciao\n\nLuca');
    });

    test('vuoto e troppo lungo', () {
      expect(validaTestoMessaggio(''), ErroreTestoMessaggio.vuoto);
      expect(validaTestoMessaggio('x' * 1000), isNull);
      expect(
        validaTestoMessaggio('x' * 1001),
        ErroreTestoMessaggio.troppoLungo,
      );
    });

    test('troncatura senza spezzare una emoji', () {
      final (corto, troncato) = troncaTestoMessaggio('x' * 999 + '😀');
      expect(troncato, isTrue);
      expect(corto, 'x' * 999);
      expect(troncaTestoMessaggio('ciao'), ('ciao', false));
    });
  });

  group('unione dei messaggi (CM9)', () {
    test('per id, senza duplicati, in ordine cronologico', () {
      final unione = unisciMessaggi(
        [_m('b', 2), _m('a', 1)],
        [_m('b', 2), _m('c', 3)],
      );
      expect([for (final m in unione) m.id], ['a', 'b', 'c']);
    });

    test('quelli senza data (in invio) vanno in fondo', () {
      final unione = unisciMessaggi(
        [_m('z', null, stato: StatoMessaggio.inInvio)],
        [_m('a', 5)],
      );
      expect([for (final m in unione) m.id], ['a', 'z']);
    });

    test('l\'arrivato sostituisce lo stato dell\'esistente', () {
      final unione = unisciMessaggi(
        [_m('a', 1, stato: StatoMessaggio.inInvio)],
        [_m('a', 1)],
      );
      expect(unione.single.stato, StatoMessaggio.inviato);
    });
  });

  group('riepiloghi e totale (CM10)', () {
    test('ordine dal più recente, quelli senza data in cima', () {
      final ordinati = ordinaRiepiloghi([
        _r('x', 0, DateTime.utc(2026, 11, 1)),
        _r('y', 0, null),
        _r('z', 0, DateTime.utc(2026, 12, 1)),
      ]);
      expect([for (final r in ordinati) r.chatId], ['y', 'z', 'x']);
    });

    test('totale = non letti + richieste; etichetta 99+', () {
      expect(totaleDaLeggere([_r('x', 3, null), _r('y', 2, null)], 1), 6);
      expect(etichettaNumero(0), isNull);
      expect(etichettaNumero(7), '7');
      expect(etichettaNumero(100), '99+');
    });
  });

  group('mappe del batch di invio (§4.2)', () {
    test('il messaggio ha tutti e soli i tre campi', () {
      final mappa = datiMessaggio(me: 'A', testo: 'Ciao', oraServer: 'ORA');
      expect(mappa.keys.toSet(), Messaggio.campi.toSet());
    });

    test('il mio riepilogo non cambia i non letti, quello dell\'altro sì', () {
      final incremento = FieldValue.increment(1);
      final mio = datiRiepilogoDopoInvio(
        proprietario: 'A',
        me: 'A',
        messaggioId: 'm1',
        testo: 'Ciao',
        oraServer: 'ORA',
        incremento: incremento,
      );
      final suo = datiRiepilogoDopoInvio(
        proprietario: 'B',
        me: 'A',
        messaggioId: 'm1',
        testo: 'Ciao',
        oraServer: 'ORA',
        incremento: incremento,
      );
      expect(mio.containsKey(RiepilogoConversazione.campoNonLetti), isFalse);
      expect(suo[RiepilogoConversazione.campoNonLetti], incremento);
      for (final m in [mio, suo]) {
        final ultimo = m[RiepilogoConversazione.campoUltimoMessaggio]! as Map;
        expect(ultimo[UltimoMessaggio.campoId], 'm1');
        expect(ultimo[UltimoMessaggio.campoAutore], 'A');
        expect(m[RiepilogoConversazione.campoAggiornataIl], 'ORA');
      }
    });
  });
}
