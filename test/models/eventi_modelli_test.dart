// Test dei primi modelli degli eventi (P5.2, merge #10, lavoro incompleto):
// validatori dei campi (CE4) e intervalli dei filtri di periodo (CE10).
// Solo funzioni pure: nessun Firebase, nessun orologio reale.

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/bozza_evento.dart';
import 'package:popi/models/filtri_eventi.dart';

String ripeti(int n) => 'a' * n;

void main() {
  group('CE4: validatori dei campi dell\'evento', () {
    test('titolo 5–80: limiti inclusi, fuori limite rifiutato', () {
      expect(validaTitoloEvento(ripeti(4)), ErroreCampoEvento.troppoCorto);
      expect(validaTitoloEvento(ripeti(5)), isNull);
      expect(validaTitoloEvento(ripeti(80)), isNull);
      expect(validaTitoloEvento(ripeti(81)), ErroreCampoEvento.troppoLungo);
    });

    test('descrizione 10–1000', () {
      expect(validaDescrizioneEvento(ripeti(9)), ErroreCampoEvento.troppoCorto);
      expect(validaDescrizioneEvento(ripeti(10)), isNull);
      expect(validaDescrizioneEvento(ripeti(1000)), isNull);
      expect(
        validaDescrizioneEvento(ripeti(1001)),
        ErroreCampoEvento.troppoLungo,
      );
    });

    test('nome del luogo 2–80, indirizzo 0–150, nota 0–80, motivo 0–200', () {
      expect(validaLuogoNome(ripeti(1)), ErroreCampoEvento.troppoCorto);
      expect(validaLuogoNome(ripeti(2)), isNull);
      expect(validaLuogoNome(ripeti(81)), ErroreCampoEvento.troppoLungo);
      expect(validaIndirizzo(''), isNull);
      expect(validaIndirizzo(ripeti(150)), isNull);
      expect(validaIndirizzo(ripeti(151)), ErroreCampoEvento.troppoLungo);
      expect(validaNotaCosto(''), isNull);
      expect(validaNotaCosto(ripeti(80)), isNull);
      expect(validaNotaCosto(ripeti(81)), ErroreCampoEvento.troppoLungo);
      expect(validaMotivoAnnullamento(''), isNull);
      expect(validaMotivoAnnullamento(ripeti(200)), isNull);
      expect(
        validaMotivoAnnullamento(ripeti(201)),
        ErroreCampoEvento.troppoLungo,
      );
    });

    test('contenuto vietato (email, link, 6 cifre) rifiutato', () {
      for (final t in [
        'Scrivimi a mario@esempio.it',
        'Info su https://esempio.it',
        'Info su www.esempio.it',
        'Chiamami al 333123456',
      ]) {
        expect(
          validaDescrizioneEvento(t),
          ErroreCampoEvento.contenutoVietato,
          reason: t,
        );
      }
      expect(validaTitoloEvento('Picnic al parco'), isNull);
      expect(validaDescrizioneEvento('Ci vediamo alle 10 al parco'), isNull);
    });

    test('inizio tra +1 h e +90 giorni (inclusi)', () {
      final adesso = DateTime(2026, 12, 3, 10);
      expect(validaInizioEvento(null, adesso), ErroreCampoEvento.mancante);
      expect(
        validaInizioEvento(adesso.add(const Duration(minutes: 59)), adesso),
        ErroreCampoEvento.orarioFuoriIntervallo,
      );
      expect(
        validaInizioEvento(adesso.add(const Duration(hours: 1)), adesso),
        isNull,
      );
      expect(
        validaInizioEvento(adesso.add(const Duration(days: 90)), adesso),
        isNull,
      );
      expect(
        validaInizioEvento(
          adesso.add(const Duration(days: 90, minutes: 1)),
          adesso,
        ),
        ErroreCampoEvento.orarioFuoriIntervallo,
      );
    });

    test('durata 30 min–12 h a passi di 30 minuti', () {
      expect(validaDurataEvento(null), ErroreCampoEvento.mancante);
      expect(
        validaDurataEvento(const Duration(minutes: 29)),
        ErroreCampoEvento.durataNonValida,
      );
      expect(validaDurataEvento(const Duration(minutes: 30)), isNull);
      expect(validaDurataEvento(const Duration(hours: 12)), isNull);
      expect(
        validaDurataEvento(const Duration(hours: 12, minutes: 30)),
        ErroreCampoEvento.durataNonValida,
      );
      expect(
        validaDurataEvento(const Duration(minutes: 45)),
        ErroreCampoEvento.durataNonValida,
      );
    });

    test('massimo partecipanti 2–30, mai sotto gli attuali (CE25)', () {
      expect(validaMaxPartecipanti(1), ErroreCampoEvento.fuoriIntervallo);
      expect(validaMaxPartecipanti(2), isNull);
      expect(validaMaxPartecipanti(30), isNull);
      expect(validaMaxPartecipanti(31), ErroreCampoEvento.fuoriIntervallo);
      expect(
        validaMaxPartecipanti(5, attuali: 6),
        ErroreCampoEvento.sottoPartecipanti,
      );
      expect(validaMaxPartecipanti(6, attuali: 6), isNull);
    });
  });

  group('CE10: intervalli dei filtri di periodo (orologio finto)', () {
    // Nel calendario 2024 l'11/12 è un mercoledì, come nell'esempio di CE10.
    final mercoledi = DateTime(2024, 12, 11, 10);
    final domenica = DateTime(2024, 12, 15, 18);
    final lunedi16 = DateTime(2024, 12, 16);

    test('mercoledì 11/12 10:00: "Questa settimana" fino a lunedì 16/12', () {
      final i = intervalloEventi(PeriodoEventi.settimana, mercoledi);
      expect(i.da, mercoledi);
      expect(i.a, lunedi16);
    });

    test('mercoledì 11/12 10:00: "Weekend" da sabato 14/12 a lunedì 16/12', () {
      final i = intervalloEventi(PeriodoEventi.weekend, mercoledi);
      expect(i.da, DateTime(2024, 12, 14));
      expect(i.a, lunedi16);
    });

    test('domenica 15/12 18:00: "Weekend" da adesso a lunedì 16/12', () {
      final i = intervalloEventi(PeriodoEventi.weekend, domenica);
      expect(i.da, domenica);
      expect(i.a, lunedi16);
    });

    test('"Tutti": da adesso a 90 giorni', () {
      final i = intervalloEventi(PeriodoEventi.tutti, mercoledi);
      expect(i.da, mercoledi);
      expect(i.a, mercoledi.add(const Duration(days: 90)));
    });

    test('filtro tipo: conBambini della query', () {
      expect(const FiltriEventi().conBambini, isNull);
      expect(
        const FiltriEventi(tipo: TipoEventi.conBambini).conBambini,
        isTrue,
      );
      expect(const FiltriEventi(tipo: TipoEventi.soloPapa).conBambini, isFalse);
    });
  });
}
