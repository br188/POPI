// Test unitari dei modelli e delle funzioni pure degli eventi (P5.2,
// eventi.md CE4, CE7, CE9, CE10 e §5).

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/celle_eventi.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/bozza_evento.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/evento.dart';
import 'package:popi/models/filtri_eventi.dart';
import 'package:popi/models/riepilogo_chat_evento.dart';
import 'package:popi/models/riepilogo_conversazione.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/providers/eventi_provider.dart';
import 'package:popi/services/firestore_repository_chat.dart';
import 'package:popi/services/firestore_repository_eventi.dart';

import '../providers/finti_eventi.dart';

void main() {
  group('CE9: celle di 4 caratteri entro 25 km', () {
    test('dal centro di u0nd9 sono le 8 di §4.2', () {
      expect(celleEventiEntroRaggio(centroGeohash('u0nd9'), 25), [
        'u0n3',
        'u0n6',
        'u0n7',
        'u0n9',
        'u0nd',
        'u0ne',
        'u0nf',
        'u0ng',
      ]);
    });
    test('CE7: Parco Sempione -> u0nd', () {
      expect(codificaGeohash(const Punto(45.4723, 9.1767), 4), 'u0nd');
    });
    test('evento a 24 km tenuto, a 26 km scartato', () {
      const partenza = Punto(45.4642, 9.19);
      // 1 grado di latitudine ≈ 111,2 km.
      final a24 = eventoDiProva(
        id: 'a',
        luogo: const Punto(45.4642 + 0.2158, 9.19),
      );
      final a26 = eventoDiProva(
        id: 'b',
        luogo: const Punto(45.4642 + 0.2338, 9.19),
      );
      final voci = filtraEventiVicini(
        eventi: [a24, a26],
        partenza: partenza,
        uidEsclusi: const {},
        adesso: DateTime(2026, 12, 1),
      );
      expect([for (final v in voci) v.evento.id], ['a']);
      expect(voci.single.distanzaKm, 24);
    });
    test('scartati: esclusi, iniziati, annullati', () {
      final adesso = DateTime(2026, 12, 14, 11);
      final voci = filtraEventiVicini(
        eventi: [
          eventoDiProva(
            id: 'escluso',
            organizzatore: 'X',
            inizio: DateTime(2026, 12, 15),
          ),
          eventoDiProva(id: 'iniziato', inizio: DateTime(2026, 12, 14, 10)),
          eventoDiProva(
            id: 'annullato',
            inizio: DateTime(2026, 12, 15),
            stato: StatoEvento.annullato,
          ),
          eventoDiProva(id: 'ok', inizio: DateTime(2026, 12, 15)),
        ],
        partenza: const Punto(45.4723, 9.1767),
        uidEsclusi: const {'X'},
        adesso: adesso,
      );
      expect([for (final v in voci) v.evento.id], ['ok']);
    });
  });

  group('CE10: intervalli dei filtri', () {
    test('mercoledì 11/12 10:00', () {
      final adesso = DateTime(2024, 12, 11, 10);
      final s = intervalloEventi(PeriodoEventi.settimana, adesso);
      expect(s.da, adesso);
      expect(s.a, DateTime(2024, 12, 16));
      final w = intervalloEventi(PeriodoEventi.weekend, adesso);
      expect(w.da, DateTime(2024, 12, 14));
      expect(w.a, DateTime(2024, 12, 16));
      final t = intervalloEventi(PeriodoEventi.tutti, adesso);
      expect(t.a, adesso.add(const Duration(days: 90)));
    });
    test('domenica 15/12 18:00: weekend da adesso', () {
      final adesso = DateTime(2024, 12, 15, 18);
      final w = intervalloEventi(PeriodoEventi.weekend, adesso);
      expect(w.da, adesso);
      expect(w.a, DateTime(2024, 12, 16));
    });
    test('filtro tipo', () {
      expect(const FiltriEventi(tipo: TipoEventi.soloPapa).conBambini, isFalse);
      expect(const FiltriEventi().conBambini, isNull);
    });
  });

  group('CE4: validatori', () {
    test('titolo 5–80 e contenuto vietato', () {
      expect(validaTitoloEvento('Ciao'), ErroreCampoEvento.troppoCorto);
      expect(validaTitoloEvento('Calcetto'), isNull);
      expect(validaTitoloEvento('x' * 81), ErroreCampoEvento.troppoLungo);
      expect(
        validaTitoloEvento('Scrivi a a@b.it'),
        ErroreCampoEvento.contenutoVietato,
      );
      expect(
        validaTitoloEvento('Vedi www.sito.it'),
        ErroreCampoEvento.contenutoVietato,
      );
      expect(
        validaTitoloEvento('Chiama 333 123 45'),
        ErroreCampoEvento.contenutoVietato,
      );
      expect(
        validaTitoloEvento('Calcetto <b>bello</b>'),
        ErroreCampoEvento.contenutoVietato,
      );
    });
    test('descrizione 10–1000, luogo 2–80, indirizzo, nota, motivo', () {
      expect(validaDescrizioneEvento('corta'), ErroreCampoEvento.troppoCorto);
      expect(
        validaDescrizioneEvento('x' * 1001),
        ErroreCampoEvento.troppoLungo,
      );
      expect(validaLuogoNome('P'), ErroreCampoEvento.troppoCorto);
      expect(validaIndirizzo(''), isNull);
      expect(validaIndirizzo('x' * 151), ErroreCampoEvento.troppoLungo);
      expect(validaNotaCosto('x' * 81), ErroreCampoEvento.troppoLungo);
      expect(
        validaMotivoAnnullamento('x' * 201),
        ErroreCampoEvento.troppoLungo,
      );
      expect(validaMotivoAnnullamento('Pioggia'), isNull);
    });
    test('inizio tra +1 h e +90 giorni, durata 30 min–12 h, massimo 2–30', () {
      final adesso = DateTime(2026, 12, 1, 10);
      expect(
        validaInizioEvento(adesso.add(const Duration(minutes: 30)), adesso),
        ErroreCampoEvento.orarioFuoriIntervallo,
      );
      expect(
        validaInizioEvento(adesso.add(const Duration(hours: 1)), adesso),
        isNull,
      );
      expect(
        validaInizioEvento(adesso.add(const Duration(days: 91)), adesso),
        ErroreCampoEvento.orarioFuoriIntervallo,
      );
      expect(
        validaDurataEvento(const Duration(minutes: 20)),
        ErroreCampoEvento.durataNonValida,
      );
      expect(validaDurataEvento(const Duration(hours: 12)), isNull);
      expect(
        validaDurataEvento(const Duration(hours: 13)),
        ErroreCampoEvento.durataNonValida,
      );
      expect(validaMaxPartecipanti(1), ErroreCampoEvento.fuoriIntervallo);
      expect(validaMaxPartecipanti(31), ErroreCampoEvento.fuoriIntervallo);
      expect(
        validaMaxPartecipanti(5, attuali: 6),
        ErroreCampoEvento.sottoPartecipanti,
      );
    });
    test('bozza: passo Dove senza spunta, dati ripuliti', () {
      final adesso = DateTime(2026, 12, 1, 10);
      var b = BozzaEvento(
        titolo: '  Calcetto   al parco ',
        descrizione: 'Partitella e merenda insieme',
        conBambini: false,
        fasceBambini: const ['3-5'],
        inizio: DateTime(2026, 12, 5, 10),
        durata: const Duration(hours: 2),
        luogo: const Punto(45.472312345, 9.176712345),
        luogoNome: 'Parco Sempione',
        comune: 'Milano',
      );
      expect(b.errori(PassoEvento.dove, adesso).keys, [
        CampoEvento.luogoPubblico,
      ]);
      b = b.copia(luogoPubblicoConfermato: true);
      final d = b.dati(adesso)!;
      expect(d.titolo, 'Calcetto al parco');
      expect(d.fasceBambini, isEmpty);
      expect(d.luogo.latitudine, 45.47231);
      expect(d.geohash4, 'u0nd');
    });
  });

  group('Dati per Firestore', () {
    final dati = BozzaEvento(
      titolo: 'Calcetto al parco',
      descrizione: 'Partitella e merenda insieme',
      conBambini: true,
      inizio: DateTime(2026, 12, 5, 10),
      durata: const Duration(hours: 2),
      luogo: const Punto(45.4723, 9.1767),
      luogoNome: 'Parco Sempione',
      comune: 'Milano',
      luogoPubblicoConfermato: true,
    ).dati(DateTime(2026, 12, 1))!;

    test('T1: tutti e soli i campi di Evento.campi', () {
      final m = datiNuovoEvento(
        me: 'A',
        dati: dati,
        luogo: 'GEO',
        oraServer: 'ORA',
      );
      expect(m.keys.toSet(), Evento.campi.toSet());
      expect(m[Evento.campoNumeroPartecipanti], 1);
      expect(m[Evento.campoStato], 'attivo');
      expect(m[Evento.campoGeohash4], 'u0nd');
    });
    test('T4: cambioImportanteIl solo se cambiano data o luogo', () {
      final prima = eventoDiProva(inizio: dati.inizio).dati;
      final stesso = datiModificaEvento(
        dati: prima,
        prima: prima,
        luogo: 'G',
        oraServer: 'ORA',
      );
      expect(stesso.containsKey(Evento.campoCambioImportanteIl), isFalse);
      final diverso = datiModificaEvento(
        dati: dati,
        prima: eventoDiProva(inizio: DateTime(2026, 12, 6)).dati,
        luogo: 'G',
        oraServer: 'ORA',
      );
      expect(diverso[Evento.campoCambioImportanteIl], 'ORA');
    });
    test('contatore: 3 al giorno, il giorno dopo riparte', () {
      final ora = DateTime.utc(2026, 12, 1, 12);
      expect(
        contatoreDopoEvento(giorno: null, nelGiorno: null, ora: ora)!.numero,
        1,
      );
      expect(
        contatoreDopoEvento(
          giorno: DateTime.utc(2026, 12, 1),
          nelGiorno: 3,
          ora: ora,
        ),
        isNull,
      );
      expect(
        contatoreDopoEvento(
          giorno: DateTime.utc(2026, 11, 30),
          nelGiorno: 3,
          ora: ora,
        )!.numero,
        1,
      );
    });
    test('chat: anteprima di 100 caratteri e mappa dell\'ultimo messaggio', () {
      final lungo = '😀' * 150;
      expect(anteprimaTesto(lungo).runes.length, 100);
      final m = datiUltimoMessaggioEvento(
        me: 'A',
        messaggioId: 'm1',
        testo: 'Ciao',
        oraServer: 'ORA',
      );
      expect(m.keys, [Chat.campoUltimoMessaggio]);
    });
    test('segnalazione evento con eventoId, utente senza', () {
      final e = const Segnalazione.evento(
        autore: 'B',
        organizzatore: 'A',
        motivo: MotivoSegnalazione.luogoNonPubblico,
        nota: '',
        eventoId: 'ev1',
      ).toMap('ORA');
      expect(e['tipo'], 'evento');
      expect(e['eventoId'], 'ev1');
      expect(e['segnalato'], 'A');
      expect(
        motiviSegnalazioneUtente,
        isNot(contains(MotivoSegnalazione.luogoNonPubblico)),
      );
    });
  });

  group('Modelli', () {
    test('Evento.fromMap e proprietà', () {
      final e = Evento.fromMap('x', {
        ...datiNuovoEvento(
          me: 'A',
          dati: eventoDiProva(max: 2).dati,
          luogo: const Punto(45.4723, 9.1767),
          oraServer: DateTime(2026, 12, 1),
        ),
      })!;
      expect(e.ultimoPosto, isTrue);
      expect(e.idChat, 'evento_x');
      expect(idEventoDaChat('evento_x'), 'x');
      expect(idEventoDaChat('a_b'), isNull);
      expect(e.toString(), 'Evento(attivo)');
      expect(Evento.fromMap('x', {'titolo': 'a'}), isNull);
    });
    test('chat chiusa 7 giorni dopo la fine o se annullato', () {
      final e = eventoDiProva(inizio: DateTime(2026, 12, 14, 10));
      expect(e.chatChiusa(DateTime(2026, 12, 21, 11)), isFalse);
      expect(e.chatChiusa(DateTime(2026, 12, 21, 13)), isTrue);
      expect(
        e.copia(stato: StatoEvento.annullato).chatChiusa(DateTime(2026, 12, 1)),
        isTrue,
      );
    });
    test('Chat evento e pallino', () {
      final c = Chat.fromMap('evento_x', {
        'tipo': 'evento',
        'evento': 'x',
        'ultimoMessaggio': {
          'id': 'm',
          'autore': 'B',
          'testo': 'Ciao',
          'inviatoIl': DateTime(2026, 12, 2),
        },
        'creataIl': DateTime(2026, 12, 1),
      })!;
      expect(c.tipo, TipoChat.evento);
      final u = c.ultimoMessaggio;
      expect(
        haPallino(ultimo: u, lettoFinoA: DateTime(2026, 12, 1), me: 'A'),
        isTrue,
      );
      expect(
        haPallino(ultimo: u, lettoFinoA: DateTime(2026, 12, 3), me: 'A'),
        isFalse,
      );
      expect(
        haPallino(ultimo: u, lettoFinoA: DateTime(2026, 12, 1), me: 'B'),
        isFalse,
      );
      expect(
        RiepilogoChatEvento.fromMap('evento_x', {
          'tipo': 'evento',
          'evento': 'y',
        }),
        isNull,
      );
      expect(UltimoMessaggio.fromMap(null), isNull);
    });
    test('azione principale del dettaglio', () {
      final adesso = DateTime(2026, 12, 13);
      AzioneEvento a(
        Evento e, {
        bool p = false,
        bool o = false,
        bool d = true,
      }) => azioneEvento(
        evento: e,
        partecipo: p,
        organizzo: o,
        organizzatoreDisponibile: d,
        adesso: adesso,
      );
      final e = eventoDiProva(inizio: DateTime(2026, 12, 14, 10), max: 2);
      expect(a(e), AzioneEvento.partecipa);
      expect(a(e.copia(numeroPartecipanti: 2)), AzioneEvento.completo);
      expect(a(e, p: true), AzioneEvento.partecipo);
      expect(a(e, o: true), AzioneEvento.organizzo);
      expect(a(e, d: false), AzioneEvento.organizzatoreNonDisponibile);
      expect(a(e.copia(stato: StatoEvento.annullato)), AzioneEvento.annullato);
      expect(
        azioneEvento(
          evento: e,
          partecipo: true,
          organizzo: false,
          organizzatoreDisponibile: true,
          adesso: DateTime(2026, 12, 14, 11),
        ),
        AzioneEvento.inCorso,
      );
    });
    test('I miei: sezioni', () {
      final adesso = DateTime(2026, 12, 10);
      final s = sezioniMieiEventi(
        eventi: [
          eventoDiProva(
            id: 'o',
            organizzatore: 'ME',
            inizio: DateTime(2026, 12, 12),
          ),
          eventoDiProva(id: 'p', inizio: DateTime(2026, 12, 11)),
          eventoDiProva(id: 'vecchio', inizio: DateTime(2026, 12, 1)),
          eventoDiProva(
            id: 'annullato',
            inizio: DateTime(2026, 12, 15),
            stato: StatoEvento.annullato,
          ),
          eventoDiProva(
            id: 'rimosso',
            inizio: DateTime(2026, 12, 15),
            stato: StatoEvento.rimosso,
          ),
        ],
        me: 'ME',
        adesso: adesso,
      );
      expect([for (final e in s.organizzo) e.id], ['o']);
      expect([for (final e in s.partecipo) e.id], ['p']);
      expect([for (final e in s.passati) e.id], ['annullato', 'vecchio']);
    });
  });
}
