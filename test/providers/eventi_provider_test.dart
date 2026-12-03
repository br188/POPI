// Test dei provider degli eventi con i finti (P5.2; eventi.md §3–§5, §9).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/chat.dart';
import 'package:popi/models/errore_eventi.dart';
import 'package:popi/models/filtri_eventi.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/chat_provider.dart';
import 'package:popi/providers/citta_provider.dart';
import 'package:popi/providers/contatti_provider.dart';
import 'package:popi/providers/eventi_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/sicurezza_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

import 'finti_eventi.dart';
import 'finti_m3_m4.dart';
import 'finti_vicini.dart' show profiloVicino;

const _io = 'IO';

/// Luogo attivo fisso: la zona di casa a Milano (`u0nd9`).
class _LuogoFinto extends LuogoAttivoNotifier {
  _LuogoFinto(this.luogo);
  final LuogoAttivo? luogo;

  @override
  Future<StatoLuogoAttivo> build() async => StatoLuogoAttivo(luogo: luogo);
}

Profilo _profilo({bool visibile = true}) =>
    profiloVicino(nome: 'Io', visibile: visibile);

void main() {
  final adesso = DateTime(2026, 12, 10, 9);
  late RepositoryEventiFinto eventi;
  late FintiM3M4 finti;
  late ProviderContainer c;

  ProviderContainer crea({
    LuogoAttivo? luogo = const LuogoCasa(
      citta: 'Milano',
      quartiere: null,
      geohash5: 'u0nd9',
    ),
    Set<String> esclusi = const {},
    bool visibile = true,
  }) {
    final container = ProviderContainer.test(
      overrides: [
        statoAccessoProvider.overrideWithValue(
          const StatoAccesso(fase: FaseAccesso.attivo, uid: _io),
        ),
        ...finti.override,
        servizioLuogoProvider.overrideWithValue(ServizioLuogoFinto()),
        orologioProvider.overrideWithValue(() => adesso),
        luogoAttivoProvider.overrideWith(() => _LuogoFinto(luogo)),
        uidEsclusiProvider.overrideWithValue(esclusi),
        profiloUtenteProvider.overrideWith(
          (ref) => Stream.value(_profilo(visibile: visibile)),
        ),
        profiloPapaProvider.overrideWith((ref, uid) async => _profilo()),
      ],
    );
    return container;
  }

  Future<void> attendi() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() {
    eventi = RepositoryEventiFinto(orologio: () => adesso)
      ..aggiungiDatiDiProva(adesso);
    finti = FintiM3M4(eventi: eventi);
    finti.chat.ora = () => adesso;
  });

  group('Elenco "Vicino"', () {
    test('eventi entro 25 km in ordine; Roma esclusa', () async {
      c = crea();
      c.listen(elencoEventiProvider, (_, _) {});
      await attendi();
      final s = c.read(elencoEventiProvider);
      expect([for (final v in s.voci) v.evento.id], ['e1', 'e2', 'e3']);
      expect(s.finito, isTrue);
      expect(s.voci.first.distanzaKm, greaterThanOrEqualTo(1));
    });
    test('senza luogo: nessuna query', () async {
      c = crea(luogo: null);
      c.listen(elencoEventiProvider, (_, _) {});
      await attendi();
      expect(c.read(elencoEventiProvider).senzaLuogo, isTrue);
      expect(eventi.ricerche, 0);
    });
    test('CE13: organizzatore escluso non compare', () async {
      c = crea(esclusi: {'ORG2'});
      c.listen(elencoEventiProvider, (_, _) {});
      await attendi();
      expect(
        [for (final v in c.read(elencoEventiProvider).voci) v.evento.id],
        ['e1', 'e3'],
      );
    });
    test('filtri: gratis e solo papà', () async {
      c = crea();
      c.listen(elencoEventiProvider, (_, _) {});
      c
          .read(filtriEventiProvider.notifier)
          .imposta(const FiltriEventi(tipo: TipoEventi.soloPapa));
      await attendi();
      expect(
        [for (final v in c.read(elencoEventiProvider).voci) v.evento.id],
        ['e3'],
      );
      c
          .read(filtriEventiProvider.notifier)
          .imposta(const FiltriEventi(gratis: true));
      await attendi();
      expect(
        [for (final v in c.read(elencoEventiProvider).voci) v.evento.id],
        ['e1', 'e2'],
      );
    });
    test('errore di rete: stato con nessunaRete', () async {
      eventi.erroreCerca = ErroreEventi.nessunaRete;
      c = crea();
      c.listen(elencoEventiProvider, (_, _) {});
      await attendi();
      expect(c.read(elencoEventiProvider).errore, ErroreEventi.nessunaRete);
    });
  });

  group('Dettaglio e azioni', () {
    test('CE17: partecipa e ritirati', () async {
      c = crea();
      c.listen(dettaglioEventoProvider('e1'), (_, _) {});
      await attendi();
      expect(
        c.read(dettaglioEventoProvider('e1')).azione,
        AzioneEvento.partecipa,
      );
      expect(
        await c.read(azioniEventoProvider('e1').notifier).partecipa(),
        isNull,
      );
      await attendi();
      final d = c.read(dettaglioEventoProvider('e1'));
      expect(d.azione, AzioneEvento.partecipo);
      expect(d.evento!.numeroPartecipanti, 2);
      expect(eventi.riepiloghi[_io], contains('e1'));
      expect(
        await c.read(azioniEventoProvider('e1').notifier).ritirati(),
        isNull,
      );
      await attendi();
      expect(
        c.read(dettaglioEventoProvider('e1')).azione,
        AzioneEvento.partecipa,
      );
      expect(eventi.eventi['e1']!.numeroPartecipanti, 1);
    });
    test('CE18/CE19: evento completo', () async {
      c = crea();
      c.listen(dettaglioEventoProvider('e2'), (_, _) {});
      await attendi();
      expect(
        c.read(dettaglioEventoProvider('e2')).azione,
        AzioneEvento.completo,
      );
      expect(
        await c.read(azioniEventoProvider('e2').notifier).partecipa(),
        ErroreEventi.completo,
      );
    });
    test('CE16: partecipanti solo se partecipo, organizzatore primo', () async {
      c = crea();
      c.listen(partecipantiEventoProvider('e2'), (_, _) {});
      await attendi();
      expect(c.read(partecipantiEventoProvider('e2')).value, isEmpty);
      eventi.aggiungi(
        eventoDiProva(
          id: 'e5',
          organizzatore: 'ORG2',
          inizio: adesso.add(const Duration(days: 1)),
        ),
        altri: ['P1', _io],
      );
      c.listen(partecipantiEventoProvider('e5'), (_, _) {});
      await attendi();
      final voci = c.read(partecipantiEventoProvider('e5')).value!;
      expect(voci.first.uid, 'ORG2');
      expect(voci.first.organizzatore, isTrue);
      expect(voci, hasLength(3));
    });
    test('evento non leggibile: nonDisponibile', () async {
      eventi.illeggibili.add('e1');
      c = crea();
      c.listen(dettaglioEventoProvider('e1'), (_, _) {});
      await attendi();
      expect(
        c.read(dettaglioEventoProvider('e1')).azione,
        AzioneEvento.nonDisponibile,
      );
    });
    test('organizzatore: annulla e segnala non offerto', () async {
      eventi.aggiungi(
        eventoDiProva(
          id: 'mio',
          organizzatore: _io,
          inizio: adesso.add(const Duration(days: 1)),
        ),
      );
      c = crea();
      c.listen(dettaglioEventoProvider('mio'), (_, _) {});
      await attendi();
      final d = c.read(dettaglioEventoProvider('mio'));
      expect(d.azione, AzioneEvento.organizzo);
      expect(d.puoSegnalare, isFalse);
      expect(
        await c.read(azioniEventoProvider('mio').notifier).annulla(' Pioggia '),
        isNull,
      );
      await attendi();
      expect(
        c.read(dettaglioEventoProvider('mio')).azione,
        AzioneEvento.annullato,
      );
    });
    test('CE28: segnala evento', () async {
      c = crea();
      c.listen(eventoProvider('e1'), (_, _) {});
      await attendi();
      expect(
        await c
            .read(azioniEventoProvider('e1').notifier)
            .segnala(MotivoSegnalazione.luogoNonPubblico, ''),
        isNull,
      );
      expect(eventi.segnalazioni.single.eventoId, 'e1');
    });
    test('tolto con un blocco: il riepilogo si cancella', () async {
      (eventi.riepiloghi[_io] ??= {})['e1'] = adesso;
      c = crea();
      c.listen(dettaglioEventoProvider('e1'), (_, _) {});
      await attendi();
      expect(eventi.riepiloghi[_io], isNot(contains('e1')));
    });
  });

  group('Modulo crea / modifica', () {
    test('CE3: profilo nascosto', () async {
      c = crea(visibile: false);
      c.listen(moduloEventoProvider(null), (_, _) {});
      c.listen(profiloUtenteProvider, (_, _) {});
      await attendi();
      expect(c.read(moduloEventoProvider(null)).profiloNonVisibile, isTrue);
    });
    test('pubblica e limite di 3 al giorno', () async {
      c = crea();
      c.listen(moduloEventoProvider(null), (_, _) {});
      final m = c.read(moduloEventoProvider(null).notifier);
      expect(m.puoAvanzare, isFalse);
      m.aggiorna(
        (b) => b.copia(
          titolo: 'Calcetto al parco',
          descrizione: 'Partitella e merenda',
          conBambini: true,
          inizio: adesso.add(const Duration(days: 2)),
          durata: const Duration(hours: 2),
          luogoNome: 'Parco Sempione',
          luogoPubblicoConfermato: true,
        ),
      );
      expect(m.puoAvanzare, isTrue);
      final esito = await c
          .read(ricercaLuogoProvider.notifier)
          .scegliPunto(null, const Punto(45.47231, 9.17671));
      expect(esito, isNull);
      expect(c.read(moduloEventoProvider(null)).bozza.comune, 'Milano');
      final id = await m.pubblica();
      expect(id, isNotNull);
      expect(eventi.eventi[id]!.organizzatore, _io);
      eventi.creatiOggi[_io] = 3;
      expect(await m.pubblica(), isNull);
      expect(
        c.read(moduloEventoProvider(null)).errore,
        ErroreEventi.limiteGiornaliero,
      );
    });
    test('modifica precompilata', () async {
      eventi.aggiungi(
        eventoDiProva(
          id: 'mio',
          organizzatore: _io,
          inizio: adesso.add(const Duration(days: 1)),
        ),
      );
      c = crea();
      c.listen(eventoProvider('mio'), (_, _) {});
      c.listen(moduloEventoProvider('mio'), (_, _) {});
      await attendi();
      final s = c.read(moduloEventoProvider('mio'));
      expect(s.modifica, isTrue);
      expect(s.pronto, isTrue);
      expect(s.bozza.titolo, 'Calcetto e merenda al parco');
    });
  });

  group('I miei e chat in Messaggi', () {
    test('I miei: partecipo e organizzo', () async {
      eventi.aggiungi(
        eventoDiProva(
          id: 'mio',
          organizzatore: _io,
          inizio: adesso.add(const Duration(days: 1)),
        ),
      );
      await eventi.partecipa(_io, 'e1');
      c = crea();
      c.listen(mieiEventiProvider, (_, _) {});
      await attendi();
      final s = c.read(mieiEventiProvider);
      expect([for (final e in s.organizzo) e.id], ['mio']);
      expect([for (final e in s.partecipo) e.id], ['e1']);
    });
    test('pallino e totale della barra', () async {
      await eventi.partecipa(_io, 'e1');
      eventi.riepiloghi[_io]!['e1'] = adesso.subtract(const Duration(hours: 1));
      finti.chat.chat['evento_e1'] = Chat(
        id: 'evento_e1',
        tipo: TipoChat.evento,
        membri: const [],
        creataIl: adesso,
        evento: 'e1',
      );
      finti.chat.riceviMessaggio('evento_e1', 'ORG', 'Ciao a tutti');
      c = crea();
      c.listen(chatEventiProvider, (_, _) {});
      c.listen(totaleDaLeggereProvider, (_, _) {});
      await attendi();
      final voci = c.read(chatEventiProvider);
      expect(voci.single.pallino, isTrue);
      expect(c.read(chatEventiConPallinoProvider), 1);
      expect(c.read(totaleDaLeggereProvider), 1);
    });
    test(
      'chat dell\'evento: partecipante legge, non partecipante no',
      () async {
        await eventi.partecipa(_io, 'e1');
        finti.chat.chat['evento_e1'] = Chat(
          id: 'evento_e1',
          tipo: TipoChat.evento,
          membri: const [],
          creataIl: adesso,
          evento: 'e1',
        );
        finti.chat.chat['evento_e3'] = Chat(
          id: 'evento_e3',
          tipo: TipoChat.evento,
          membri: const [],
          creataIl: adesso,
          evento: 'e3',
        );
        c = crea();
        c.listen(conversazioneEventoProvider('evento_e1'), (_, _) {});
        c.listen(conversazioneEventoProvider('evento_e3'), (_, _) {});
        await attendi();
        expect(
          c.read(conversazioneEventoProvider('evento_e1')).disponibilita,
          DisponibilitaConversazione.disponibile,
        );
        expect(
          c.read(conversazioneEventoProvider('evento_e3')).disponibilita,
          DisponibilitaConversazione.nonDisponibile,
        );
        expect(
          c
              .read(conversazioneEventoProvider('evento_e1').notifier)
              .invia('Ci sono!'),
          isNull,
        );
        await attendi();
        expect(
          finti.chat.chat['evento_e1']!.ultimoMessaggio!.testo,
          'Ci sono!',
        );
        expect(eventi.letture, contains((_io, 'e1')));
      },
    );
  });
}
