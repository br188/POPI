// Test dei modelli e delle funzioni pure di contatti e sicurezza
// (contatti.md §2, §4.3, §5; sicurezza.md §5; CC3, CC9, CS7).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/blocco.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/models/validatori_contatti_chat.dart';

import '../providers/finti_contatti.dart' show documentoContatto;

void main() {
  group('idCoppia', () {
    test('ordina i due uid e li unisce con _', () {
      expect(idCoppia('bbb', 'aaa'), 'aaa_bbb');
      expect(idCoppia('aaa', 'bbb'), 'aaa_bbb');
      // Ordine dei caratteri come nelle regole: maiuscole prima.
      expect(idCoppia('a', 'B'), 'B_a');
    });

    test('rifiuta uid uguali, vuoti o con _', () {
      expect(() => idCoppia('a', 'a'), throwsArgumentError);
      expect(() => idCoppia('', 'a'), throwsArgumentError);
      expect(() => idCoppia('a_b', 'c'), throwsArgumentError);
    });

    test('membri e altro membro', () {
      expect(membriDiCoppia('aaa_bbb'), ('aaa', 'bbb'));
      expect(membriDiCoppia('bbb_aaa'), isNull); // non ordinato
      expect(membriDiCoppia('evento_x_y'), isNull);
      expect(altroDellaCoppia('aaa_bbb', 'aaa'), 'bbb');
      expect(altroDellaCoppia('aaa_bbb', 'bbb'), 'aaa');
      expect(altroDellaCoppia('aaa_bbb', 'ccc'), isNull);
    });
  });

  group('puoRiaprire (CC9)', () {
    final chiusa = DateTime.utc(2026, 12, 1, 10);
    final d = documentoContatto(
      mittente: 'A',
      destinatario: 'B',
      stato: StatoContatto.chiusa,
      chiusaDa: 'A',
      chiusaIl: chiusa,
    );

    test('chi ha chiuso: a 23 h no, a 24 h sì', () {
      final r23 = puoRiaprire(d, 'A', chiusa.add(const Duration(hours: 23)));
      expect(r23.puo, isFalse);
      expect(r23.dal, chiusa.add(const Duration(hours: 24)));
      final r24 = puoRiaprire(d, 'A', chiusa.add(const Duration(hours: 24)));
      expect(r24.puo, isTrue);
      expect(r24.dal, isNull);
    });

    test('l\'altro: a 29 giorni no, a 30 giorni sì', () {
      final r29 = puoRiaprire(d, 'B', chiusa.add(const Duration(days: 29)));
      expect(r29.puo, isFalse);
      expect(r29.dal, chiusa.add(const Duration(days: 30)));
      expect(
        puoRiaprire(d, 'B', chiusa.add(const Duration(days: 30))).puo,
        isTrue,
      );
    });

    test('documento non chiuso: nessuna riapertura', () {
      final aperto = documentoContatto(mittente: 'A', destinatario: 'B');
      expect(puoRiaprire(aperto, 'A', chiusa), (puo: false, dal: null));
    });
  });

  group('calcolaRelazione (stati di §2)', () {
    final ora = DateTime.utc(2026, 12, 2, 10);
    RelazioneContatto r(DocumentoContatto? d, {bool escluso = false}) =>
        calcolaRelazione(documento: d, me: 'A', ora: ora, escluso: escluso);

    test('nessuno, inviata, ricevuta, contatto', () {
      expect(r(null).stato, StatoRelazione.nessuno);
      expect(
        r(documentoContatto(mittente: 'A', destinatario: 'B')).stato,
        StatoRelazione.inviata,
      );
      final ricevuta = r(
        documentoContatto(mittente: 'B', destinatario: 'A', saluto: 'Ciao!'),
      );
      expect(ricevuta.stato, StatoRelazione.ricevuta);
      expect(ricevuta.saluto, 'Ciao!');
      expect(
        r(
          documentoContatto(
            mittente: 'B',
            destinatario: 'A',
            stato: StatoContatto.accettata,
          ),
        ).stato,
        StatoRelazione.contatto,
      );
    });

    test('chiusa: in attesa di riaprire con la data, poi nessuno', () {
      final rifiutata = documentoContatto(
        mittente: 'A',
        destinatario: 'B',
        stato: StatoContatto.chiusa,
        chiusaDa: 'B',
        chiusaIl: ora.subtract(const Duration(days: 1)),
      );
      final attesa = r(rifiutata);
      expect(attesa.stato, StatoRelazione.inAttesaDiRiaprire);
      expect(attesa.riapribileDal, ora.add(const Duration(days: 29)));
      final vecchia = documentoContatto(
        mittente: 'A',
        destinatario: 'B',
        stato: StatoContatto.chiusa,
        chiusaDa: 'B',
        chiusaIl: ora.subtract(const Duration(days: 31)),
      );
      expect(r(vecchia).stato, StatoRelazione.nessuno);
    });

    test('il blocco prevale su tutto e non dice la direzione', () {
      final contatto = documentoContatto(
        mittente: 'A',
        destinatario: 'B',
        stato: StatoContatto.accettata,
      );
      final bloccato = r(contatto, escluso: true);
      expect(bloccato.stato, StatoRelazione.nonDisponibile);
      expect(bloccato.documento, isNull);
    });
  });

  group('contatore giornaliero (§5.2)', () {
    final ora = DateTime.utc(2026, 12, 2, 23, 59);
    final oggi = DateTime.utc(2026, 12, 2);

    test('primo invio, giorno nuovo, stesso giorno', () {
      expect(contatoreDopoRichiesta(giorno: null, nelGiorno: null, ora: ora), (
        giorno: oggi,
        numero: 1,
      ));
      expect(
        contatoreDopoRichiesta(
          giorno: DateTime.utc(2026, 12, 1),
          nelGiorno: 20,
          ora: ora,
        ),
        (giorno: oggi, numero: 1),
      );
      expect(contatoreDopoRichiesta(giorno: oggi, nelGiorno: 19, ora: ora), (
        giorno: oggi,
        numero: 20,
      ));
    });

    test('alla 21ª nello stesso giorno: limite (null)', () {
      expect(
        contatoreDopoRichiesta(giorno: oggi, nelGiorno: 20, ora: ora),
        isNull,
      );
    });

    test('il giorno è la mezzanotte UTC anche da un orario locale', () {
      final locale = DateTime.utc(2026, 12, 2, 0, 30).toLocal();
      expect(mezzanotteUtc(locale), oggi);
    });

    test('DocumentoUtente legge e scrive i due campi facoltativi', () {
      final d = DocumentoUtente.fromMap({
        'maggiorenne': true,
        'richiesteGiorno': oggi,
        'richiesteNelGiorno': 3,
      });
      expect(d.richiesteGiorno, oggi);
      expect(d.richiesteNelGiorno, 3);
      expect(d.toMap()['richiesteNelGiorno'], 3);
      final senza = DocumentoUtente.fromMap({'richiesteNelGiorno': '5'});
      expect(senza.richiesteNelGiorno, isNull);
      expect(senza.toMap().containsKey('richiesteGiorno'), isFalse);
    });
  });

  group('DocumentoContatto', () {
    test('fromMap e toMap con tutti e soli i campi di §5.1', () {
      final d = documentoContatto(
        mittente: 'B',
        destinatario: 'A',
        saluto: 'Ciao',
      );
      expect(d.toMap().keys.toSet(), DocumentoContatto.campi.toSet());
      expect(DocumentoContatto.fromMap(d.id, d.toMap()), d);
      expect(d.altro('A'), 'B');
      expect(d.toString(), isNot(contains('Ciao')));
    });

    test('documento rotto: null', () {
      expect(DocumentoContatto.fromMap('a_b', {'stato': 'boh'}), isNull);
      expect(DocumentoContatto.fromMap('a_b', {}), isNull);
    });
  });

  group('validatori del saluto (CC3)', () {
    test('vuoto e normale sono validi', () {
      expect(validaSaluto(''), isNull);
      expect(validaSaluto('Ciao, ho due bimbi di 3 e 5 anni.'), isNull);
    });

    test('email, link e numeri lunghi sono vietati', () {
      for (final s in ['mario@x.it', 'www.x.it', 'HTTP://x', '3331234567']) {
        expect(validaSaluto(s), ErroreSaluto.contenutoVietato, reason: s);
      }
    });

    test('oltre 200 caratteri: troppo lungo', () {
      expect(validaSaluto('a' * 200), isNull);
      expect(validaSaluto('a' * 201), ErroreSaluto.troppoLungo);
    });

    test('pulizia: spazi iniziali e finali, riga di soli spazi = vuoto', () {
      expect(pulisciSaluto('  Ciao\nLuca  '), 'Ciao\nLuca');
      expect(pulisciSaluto('   \n  '), '');
    });
  });

  group('blocchi e uidEsclusi (§5.3)', () {
    Blocco b(String da, String a, [DateTime? quando]) => Blocco(
      bloccante: da,
      bloccato: a,
      nomeBloccato: 'Luca',
      creatoIl: quando,
    );

    test('esclusi in entrambe le direzioni, più il mio uid', () {
      final esclusi = calcolaUidEsclusi(
        me: 'A',
        bloccatiDaMe: [b('A', 'B')],
        chiMiHaBloccato: [b('C', 'A')],
      );
      expect(esclusi, {'A', 'B', 'C'});
    });

    test('blocchi che non mi riguardano sono ignorati', () {
      final esclusi = calcolaUidEsclusi(
        me: 'A',
        bloccatiDaMe: [b('X', 'Y')],
        chiMiHaBloccato: [b('A', 'Z')],
      );
      expect(esclusi, {'A'});
    });

    test('ordine dal più recente, quelli appena scritti in cima', () {
      final lista = ordinaBlocchiRecenti([
        b('A', 'vecchio', DateTime.utc(2026, 11, 1)),
        b('A', 'nuovo', DateTime.utc(2026, 12, 1)),
        b('A', 'adesso'),
      ]);
      expect(
        [for (final x in lista) x.bloccato],
        ['adesso', 'nuovo', 'vecchio'],
      );
    });

    test('id e mappa del blocco', () {
      final x = b('A', 'B', DateTime.utc(2026, 12, 1));
      expect(x.id, 'A_B');
      expect(x.toMap().keys.toSet(), Blocco.campi.toSet());
      expect(Blocco.fromMap(x.toMap()), x);
      expect(x.toString(), isNot(contains('Luca')));
    });
  });

  group('segnalazioni (§5.2, CS7, CS8)', () {
    test('utente: tutti e soli i campi, campi del messaggio nulli', () {
      const s = Segnalazione.utente(
        autore: 'A',
        segnalato: 'B',
        motivo: MotivoSegnalazione.profiloFalso,
        nota: '',
      );
      final m = s.toMap('ORA');
      expect(m.keys.toSet(), Segnalazione.campi.toSet());
      expect(m['tipo'], 'utente');
      expect(m['motivo'], 'profiloFalso');
      expect(m['chatId'], isNull);
      expect(m['testoMessaggio'], isNull);
      expect(m['creataIl'], 'ORA');
      expect(m.containsKey('esito'), isFalse);
    });

    test('messaggio: copia del testo e niente Profilo falso tra i motivi', () {
      const s = Segnalazione.messaggio(
        autore: 'A',
        segnalato: 'B',
        motivo: MotivoSegnalazione.molestie,
        nota: 'x',
        chatId: 'A_B',
        messaggioId: 'm1',
        testoMessaggio: 'testo esatto',
      );
      expect(s.toMap(0)['testoMessaggio'], 'testo esatto');
      expect(
        motiviSegnalazioneMessaggio,
        isNot(contains(MotivoSegnalazione.profiloFalso)),
      );
      expect(motiviSegnalazioneUtente.length, 6);
    });

    test('nota: obbligatoria con Altro, massimo 500', () {
      expect(validaNotaSegnalazione('', MotivoSegnalazione.spam), isNull);
      expect(
        validaNotaSegnalazione('  ', MotivoSegnalazione.altro),
        ErroreNotaSegnalazione.vuotaConAltro,
      );
      expect(validaNotaSegnalazione('ok', MotivoSegnalazione.altro), isNull);
      expect(
        validaNotaSegnalazione('x' * 501, MotivoSegnalazione.spam),
        ErroreNotaSegnalazione.troppoLunga,
      );
    });
  });
}
