// Test dei provider di contatti e sicurezza con i finti (contatti.md §2–§8,
// sicurezza.md §5–§7; CC1, CC2, CC6–CC8, CC10, CC11, CC13, CS1, CS2, CS4, CS6).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_contatti.dart';
import 'package:popi/models/errore_sicurezza.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/contatti_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/sicurezza_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

void main() {
  late FintiM3M4 finti;
  late RepositoryViciniFinto vicini;
  late StreamController<Profilo?> mioProfilo;
  var ora = DateTime.utc(2026, 12, 2, 10);

  ProviderContainer crea(String me) {
    final c = ProviderContainer.test(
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
    return c;
  }

  /// Aspetta che i flussi dei finti abbiano consegnato i valori.
  Future<void> attendi() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  setUp(() {
    ora = DateTime.utc(2026, 12, 2, 10);
    finti = FintiM3M4();
    finti.contatti.ora = () => ora;
    vicini = RepositoryViciniFinto();
    for (final (uid, nome) in [
      ('A', 'Marco'),
      ('B', 'Luca'),
      ('C', 'Giorgio'),
      ('H', 'Hugo'),
      ('D', 'alberto'),
    ]) {
      vicini.profili[uid] = profiloVicino(nome: nome, visibile: uid != 'H');
    }
    mioProfilo = StreamController<Profilo?>.broadcast();
    addTearDown(mioProfilo.close);
  });

  group('relazione e azioni', () {
    test('CC1, CC2: A chiede, poi vede Inviata; B vede Ricevuta', () async {
      final a = crea('A');
      a.listen(relazioneProvider('B'), (_, _) {});
      await attendi();
      expect(
        a.read(relazioneProvider('B')).value?.stato,
        StatoRelazione.nessuno,
      );

      final errore = await a
          .read(azioneContattoProvider('B').notifier)
          .chiedi('  Ciao!  ');
      expect(errore, isNull);
      await attendi();
      expect(
        a.read(relazioneProvider('B')).value?.stato,
        StatoRelazione.inviata,
      );
      expect(finti.contatti.documenti['A_B']?.saluto, 'Ciao!');

      final b = crea('B');
      b.listen(relazioneProvider('A'), (_, _) {});
      b.listen(richiesteRicevuteProvider, (_, _) {});
      await attendi();
      final r = b.read(relazioneProvider('A')).value!;
      expect(r.stato, StatoRelazione.ricevuta);
      expect(r.saluto, 'Ciao!');
      expect(b.read(numeroRichiesteRicevuteProvider), 1);
      // Richiesta incrociata: B non può inviarne una sua.
      expect(
        await b.read(azioneContattoProvider('A').notifier).chiedi(''),
        ErroreContatti.richiestaIncrociata,
      );
    });

    test('saluto non valido: ArgumentError, nessuna scrittura', () async {
      final a = crea('A');
      expect(
        () => a.read(azioneContattoProvider('B').notifier).chiedi('mario@x.it'),
        throwsArgumentError,
      );
      expect(finti.contatti.scritture, isEmpty);
    });

    test('doppio tocco: una sola scrittura', () async {
      final a = crea('A');
      a.listen(azioneContattoProvider('B'), (_, _) {});
      finti.contatti.ritardo = const Duration(milliseconds: 10);
      final n = a.read(azioneContattoProvider('B').notifier);
      final primo = n.chiedi('');
      expect(
        a.read(azioneContattoProvider('B')).inCorso,
        AzioneContatto.chiedi,
      );
      final secondo = n.chiedi('');
      await Future.wait([primo, secondo]);
      expect(finti.contatti.scritture, ['chiedi A->B']);
      expect(
        a.read(azioneContattoProvider('B')).riuscita,
        AzioneContatto.chiedi,
      );
    });

    test('rete assente: errore, nessuna coda', () async {
      finti.contatti.reteAssente = true;
      final a = crea('A');
      a.listen(azioneContattoProvider('B'), (_, _) {});
      expect(
        await a.read(azioneContattoProvider('B').notifier).chiedi(''),
        ErroreContatti.nessunaRete,
      );
      expect(
        a.read(azioneContattoProvider('B')).errore,
        ErroreContatti.nessunaRete,
      );
      expect(finti.contatti.documenti, isEmpty);
    });

    test('CC5: alla 21ª richiesta nel giorno, limite', () async {
      finti.contatti.richiesteOggi['A'] = 20;
      final a = crea('A');
      expect(
        await a.read(azioneContattoProvider('B').notifier).chiedi(''),
        ErroreContatti.limiteGiornaliero,
      );
    });

    test(
      'CC6: B accetta, A vede Contatto senza ricaricare; chat preparata',
      () async {
        finti.contatti.aggiungi(
          documentoContatto(mittente: 'A', destinatario: 'B'),
        );
        final a = crea('A');
        a.listen(relazioneProvider('B'), (_, _) {});
        final b = crea('B');
        await attendi();
        expect(
          await b.read(azioneContattoProvider('A').notifier).accetta(),
          isNull,
        );
        await attendi();
        expect(
          a.read(relazioneProvider('B')).value?.stato,
          StatoRelazione.contatto,
        );
        expect(finti.contatti.chatPreparate, {'A_B'});
      },
    );

    test('accettare una richiesta già ritirata: non più valida', () async {
      final b = crea('B');
      expect(
        await b.read(azioneContattoProvider('A').notifier).accetta(),
        ErroreContatti.nonPiuValida,
      );
    });

    test('CC7, CC8: rifiuto e ritiro con le date di riapertura', () async {
      finti.contatti.aggiungi(
        documentoContatto(mittente: 'A', destinatario: 'B'),
      );
      final a = crea('A');
      final b = crea('B');
      a.listen(relazioneProvider('B'), (_, _) {});
      b.listen(relazioneProvider('A'), (_, _) {});
      await attendi();
      expect(
        await b.read(azioneContattoProvider('A').notifier).rifiuta(),
        isNull,
      );
      await attendi();
      final perA = a.read(relazioneProvider('B')).value!;
      expect(perA.stato, StatoRelazione.inAttesaDiRiaprire);
      expect(perA.riapribileDal, ora.add(const Duration(days: 30)));
      final perB = b.read(relazioneProvider('A')).value!;
      expect(perB.riapribileDal, ora.add(const Duration(hours: 24)));
      // Dopo 24 ore (orologio simulato) B può chiedere lui il contatto.
      ora = ora.add(const Duration(hours: 24));
      b.invalidate(relazioneProvider('A'));
      await attendi();
      expect(
        b.read(relazioneProvider('A')).value?.stato,
        StatoRelazione.nessuno,
      );
    });
  });

  group('elenchi', () {
    test('CC10: tre sezioni, contatti in ordine alfabetico', () async {
      finti.contatti
        ..aggiungiDatiDiProva()
        ..aggiungi(
          documentoContatto(
            mittente: 'D',
            destinatario: 'A',
            stato: StatoContatto.accettata,
          ),
        )
        ..aggiungi(documentoContatto(mittente: 'A', destinatario: 'B'));
      final a = crea('A');
      a.listen(contattiProvider, (_, _) {});
      a.listen(richiesteInviateProvider, (_, _) {});
      a.listen(richiesteRicevuteProvider, (_, _) {});
      await attendi();
      final contatti = a.read(contattiProvider).value!;
      expect([for (final v in contatti) v.uid], ['D', 'C']); // alberto, Giorgio
      expect(contatti.first.profilo.value?.nomeVisualizzato, 'alberto');
      expect(
        [for (final v in a.read(richiesteInviateProvider).value!) v.uid],
        ['B'],
      );
      expect(a.read(richiesteRicevuteProvider).value, isEmpty);
    });

    test(
      'CC13: H nascosto resta visibile al contatto (profilo leggibile)',
      () async {
        finti.contatti.aggiungi(
          documentoContatto(
            mittente: 'B',
            destinatario: 'H',
            stato: StatoContatto.accettata,
          ),
        );
        vicini.nascostiLeggibili.add('H');
        final b = crea('B');
        b.listen(contattiProvider, (_, _) {});
        await attendi();
        final voce = b.read(contattiProvider).value!.single;
        expect(voce.profilo.value?.nomeVisualizzato, 'Hugo');
        expect(voce.nonDisponibile, isFalse);
      },
    );

    test('contatto sospeso o eliminato: profilo non disponibile', () async {
      finti.contatti.aggiungi(
        documentoContatto(
          mittente: 'A',
          destinatario: 'Z',
          stato: StatoContatto.accettata,
        ),
      );
      final a = crea('A');
      a.listen(contattiProvider, (_, _) {});
      await attendi();
      expect(a.read(contattiProvider).value!.single.nonDisponibile, isTrue);
    });

    test('CC11: A rimuove C, C sparisce dai contatti di entrambi', () async {
      finti.contatti.aggiungiDatiDiProva();
      final a = crea('A');
      final c = crea('C');
      a.listen(contattiProvider, (_, _) {});
      c.listen(contattiProvider, (_, _) {});
      await attendi();
      expect(a.read(contattiProvider).value, hasLength(1));
      expect(
        await a.read(azioneContattoProvider('C').notifier).rimuovi(),
        isNull,
      );
      await attendi();
      expect(a.read(contattiProvider).value, isEmpty);
      expect(c.read(contattiProvider).value, isEmpty);
      expect(finti.contatti.documenti['A_C']?.chiusaDa, 'A');
    });

    test('errore di ascolto: AsyncError con EccezioneContatti', () async {
      finti.contatti.erroreAscolto = const EccezioneContatti(
        ErroreContatti.nessunaRete,
      );
      final a = crea('A');
      a.listen(contattiProvider, (_, _) {});
      await attendi();
      expect(a.read(contattiProvider).error, isA<EccezioneContatti>());
      expect(a.read(numeroRichiesteRicevuteProvider), 0);
    });
  });

  group('sicurezza', () {
    test('uidEsclusi in entrambe le direzioni (CS2)', () async {
      finti.sicurezza
        ..aggiungiBlocco('A', 'B')
        ..aggiungiBlocco('C', 'A');
      final a = crea('A');
      a.listen(uidEsclusiProvider, (_, _) {});
      a.listen(esclusioniPronteProvider, (_, _) {});
      expect(a.read(esclusioniPronteProvider), isFalse);
      await attendi();
      expect(a.read(esclusioniPronteProvider), isTrue);
      expect(a.read(uidEsclusiProvider), {'A', 'B', 'C'});
      // Il bloccato vede A "non disponibile", come un profilo nascosto.
      final b = crea('B');
      b.listen(relazioneProvider('A'), (_, _) {});
      await attendi();
      expect(
        b.read(relazioneProvider('A')).value?.stato,
        StatoRelazione.nonDisponibile,
      );
    });

    test(
      'CS1: il blocco chiude il contatto e lo toglie dagli elenchi',
      () async {
        finti.contatti.aggiungiDatiDiProva();
        final a = crea('A');
        a.listen(contattiProvider, (_, _) {});
        a.listen(bloccatiProvider, (_, _) {});
        await attendi();
        expect(a.read(contattiProvider).value, hasLength(1));
        final errore = await a
            .read(azioniSicurezzaProvider.notifier)
            .blocca('C', 'Giorgio');
        expect(errore, isNull);
        await attendi();
        expect(a.read(contattiProvider).value, isEmpty);
        expect(finti.contatti.documenti['A_C']?.stato, StatoContatto.chiusa);
        expect(finti.contatti.documenti['A_C']?.chiusaDa, 'A');
        final bloccati = a.read(bloccatiProvider).value!;
        expect(bloccati.single.nomeBloccato, 'Giorgio');
        // Già bloccato: trattato come riuscito, nessun secondo documento.
        expect(
          await a.read(azioniSicurezzaProvider.notifier).blocca('C', 'Giorgio'),
          isNull,
        );
        expect(finti.sicurezza.blocchi, hasLength(1));
      },
    );

    test(
      'CS2: chi è bloccato non vede più la richiesta né il contatto',
      () async {
        finti.contatti.aggiungiDatiDiProva(); // C → B in attesa
        final b = crea('B');
        b.listen(richiesteRicevuteProvider, (_, _) {});
        await attendi();
        expect(b.read(numeroRichiesteRicevuteProvider), 1);
        // C blocca B: la richiesta si chiude e sparisce, senza avvisi.
        final c = crea('C');
        await c.read(azioniSicurezzaProvider.notifier).blocca('B', 'Luca');
        await attendi();
        expect(b.read(richiesteRicevuteProvider).value, isEmpty);
        expect(b.read(numeroRichiesteRicevuteProvider), 0);
      },
    );

    test(
      'CS6: sblocco, il contatto non si riapre (24 ore per chi ha bloccato)',
      () async {
        finti.contatti.aggiungiDatiDiProva();
        final a = crea('A');
        a.listen(relazioneProvider('C'), (_, _) {});
        a.listen(bloccatiProvider, (_, _) {});
        final azioni = a.read(azioniSicurezzaProvider.notifier);
        await azioni.blocca('C', 'Giorgio');
        await attendi();
        expect(
          a.read(relazioneProvider('C')).value?.stato,
          StatoRelazione.nonDisponibile,
        );
        expect(await azioni.sblocca('C'), isNull);
        await attendi();
        expect(a.read(bloccatiProvider).value, isEmpty);
        final r = a.read(relazioneProvider('C')).value!;
        expect(r.stato, StatoRelazione.inAttesaDiRiaprire);
        expect(r.riapribileDal, ora.add(const Duration(hours: 24)));
      },
    );

    test('segnalazione: nota pulita, errori e nota non valida', () async {
      final a = crea('A');
      a.listen(azioniSicurezzaProvider, (_, _) {});
      final azioni = a.read(azioniSicurezzaProvider.notifier);
      expect(
        () => azioni.segnalaUtente('B', MotivoSegnalazione.altro, '   '),
        throwsArgumentError,
      );
      expect(
        await azioni.segnalaUtente('B', MotivoSegnalazione.altro, '  finto  '),
        isNull,
      );
      expect(finti.sicurezza.segnalazioni.single.nota, 'finto');
      expect(
        a.read(azioniSicurezzaProvider).riuscita,
        AzioneSicurezza.segnalaUtente,
      );
      finti.sicurezza.reteAssente = true;
      expect(
        await azioni.segnalaUtente('B', MotivoSegnalazione.spam, ''),
        ErroreSicurezza.nessunaRete,
      );
      expect(finti.sicurezza.segnalazioni, hasLength(1));
    });

    test('profiloSospesoProvider segue il proprio profilo', () async {
      final a = crea('A');
      a.listen(profiloSospesoProvider, (_, _) {});
      mioProfilo.add(profiloVicino(sospeso: true));
      await attendi();
      expect(a.read(profiloSospesoProvider), isTrue);
      mioProfilo.add(profiloVicino());
      await attendi();
      expect(a.read(profiloSospesoProvider), isFalse);
    });
  });
}
