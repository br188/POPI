// Regole dei contatti RC1-RC22 (specifica contatti.md §10) provate contro
// l'emulatore Firestore via REST. Le date nel passato (attese di 24 ore e 30
// giorni, contatore di ieri) si preparano con l'accesso amministrativo.
//
//   env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
//     firebase emulators:exec --project demo-popi --only auth,firestore,storage \
//     "flutter test test/regole"

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

/// Documenti di partenza: A e B con profilo disponibile e documento utente.
Future<void> _base() async {
  await profiloAdmin(uidA);
  await profiloAdmin(uidB);
  await utenteAdmin(uidA);
  await utenteAdmin(uidB);
}

/// La richiesta T1 (o T5) valida di [me] verso [altro] più il contatore in
/// `utenti/{me}` nello stesso batch. [cambi] sovrascrive campi del contatto.
/// Con [riapertura] il documento esiste già e lo si aggiorna per intero.
List<Scr> _richiesta({
  String me = uidA,
  String altro = uidB,
  Map<String, Object?> cambi = const {},
  String? id,
  Object? conteggio = 1,
  DateTime? giorno,
  bool riapertura = false,
  bool senzaContatore = false,
}) {
  final dati = <String, Object?>{
    'membri': membriOrdinati(me, altro),
    'mittente': me,
    'destinatario': altro,
    'saluto': 'Ciao!',
    'stato': 'inAttesa',
    'creataIl': server,
    'aggiornataIl': server,
    'chiusaDa': null,
    'chiusaIl': null,
    ...cambi,
  };
  final percorso = 'contatti/${id ?? idCoppia(me, altro)}';
  return [
    if (riapertura) Scr.aggiorna(percorso, dati) else Scr.crea(percorso, dati),
    if (!senzaContatore)
      Scr.aggiorna('utenti/$me', {
        'richiesteGiorno': giorno ?? oggiUtc(),
        'richiesteNelGiorno': conteggio,
        // BUG-008: il contatore dice quale richiesta sta contando.
        'ultimaRichiesta': id ?? idCoppia(me, altro),
        'aggiornatoIl': server,
      }),
  ];
}

Scr _accetta({Map<String, Object?> extra = const {}}) => Scr.aggiorna(
  'contatti/$coppiaAB',
  {'stato': 'accettata', 'aggiornataIl': server, ...extra},
);

Scr _chiudi(String chi, {Map<String, Object?> cambi = const {}}) =>
    Scr.aggiorna('contatti/$coppiaAB', {
      'stato': 'chiusa',
      'chiusaDa': chi,
      'chiusaIl': server,
      'aggiornataIl': server,
      'saluto': '',
      ...cambi,
    });

void definisciRegoleContatti() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  const si = Esito.consentito;
  const no = Esito.negato;
  final lungo200 = 'a' * 200;

  group('Creazione (T1)', () {
    casoRegola('RC1', 'T1 con saluto di esempio e contatore', si, () async {
      await _base();
      return commit(_richiesta(), tA);
    });
    casoRegola('RC1', 'T1 con saluto vuoto', si, () async {
      await _base();
      return commit(_richiesta(cambi: {'saluto': ''}), tA);
    });
    casoRegola('RC1', 'T1 con saluto di 200 caratteri', si, () async {
      await _base();
      return commit(_richiesta(cambi: {'saluto': lungo200}), tA);
    });
    casoRegola(
      'RC1',
      'T1 inviata da B verso A (id ordinato uguale)',
      si,
      () async {
        await _base();
        return commit(_richiesta(me: uidB, altro: uidA), tB);
      },
    );

    // RC2
    casoRegola('RC2', 'id non ordinato (B_A) con membri [A,B]', no, () async {
      await _base();
      return commit(_richiesta(id: 'utenteB_utenteA'), tA);
    });
    casoRegola('RC2', 'membri non ordinati [B,A] sull\'id A_B', no, () async {
      await _base();
      return commit(
        _richiesta(
          cambi: {
            'membri': [uidB, uidA],
          },
          id: coppiaAB,
        ),
        tA,
      );
    });
    casoRegola('RC2', 'membri diversi dall\'id ([A,C] su A_B)', no, () async {
      await _base();
      return commit(
        _richiesta(
          cambi: {
            'membri': [uidA, uidC],
          },
          id: coppiaAB,
        ),
        tA,
      );
    });
    casoRegola('RC2', 'mittente diverso da chi scrive (B)', no, () async {
      await _base();
      return commit(
        _richiesta(cambi: {'mittente': uidB, 'destinatario': uidA}),
        tA,
      );
    });
    casoRegola('RC2', 'destinatario non nei membri', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'destinatario': uidC}), tA);
    });
    casoRegola('RC2', 'A in entrambi i ruoli', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'destinatario': uidA}), tA);
    });

    // RC3
    for (final (nome, visibile, sospeso, completo) in [
      ('nascosto', false, false, true),
      ('sospeso', true, true, true),
      ('incompleto', true, false, false),
    ]) {
      casoRegola('RC3', 'B $nome', no, () async {
        await _base();
        await profiloAdmin(
          uidB,
          visibile: visibile,
          sospeso: sospeso,
          completo: completo,
        );
        return commit(_richiesta(), tA);
      });
    }
    casoRegola('RC3', 'B senza profilo', no, () async {
      await _base();
      await adminCancella('profili/$uidB');
      return commit(_richiesta(), tA);
    });

    // RC4
    for (final (nome, visibile, sospeso) in [
      ('nascosto', false, false),
      ('sospeso', true, true),
    ]) {
      casoRegola('RC4', 'A $nome', no, () async {
        await _base();
        await profiloAdmin(uidA, visibile: visibile, sospeso: sospeso);
        return commit(_richiesta(), tA);
      });
    }
    casoRegola('RC4', 'A senza profilo', no, () async {
      await _base();
      await adminCancella('profili/$uidA');
      return commit(_richiesta(), tA);
    });
    casoRegola('RC4', 'A con email non verificata', no, () async {
      await _base();
      return commit(_richiesta(), tANonVerificato);
    });
    casoRegola('RC4', 'utente non autenticato', no, () async {
      await _base();
      return commit(_richiesta(), null);
    });

    // RC5
    for (final (nome, saluto) in <(String, Object)>[
      ('201 caratteri', 'a' * 201),
      ('con @', 'scrivimi a mario@x.it'),
      ('con http', 'vedi http://x.it'),
      ('con www', 'guarda www.x.it'),
      ('con www maiuscolo', 'guarda WWW.x.it'),
      ('con 6 cifre consecutive', 'chiama 333123'),
      ('non stringa (numero)', 5),
    ]) {
      casoRegola('RC5', 'saluto $nome', no, () async {
        await _base();
        return commit(_richiesta(cambi: {'saluto': saluto}), tA);
      });
    }
    casoRegola('RC5', 'saluto con 5 cifre consecutive (ammesso)', si, () async {
      await _base();
      return commit(_richiesta(cambi: {'saluto': 'ho 12345 idee'}), tA);
    });

    // RC6
    casoRegola('RC6', 'campo in più (motivo)', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'motivo': 'x'}), tA);
    });
    for (final campo in ['saluto', 'chiusaDa', 'chiusaIl', 'stato']) {
      casoRegola('RC6', 'senza il campo $campo', no, () async {
        await _base();
        return commit(_richiesta(cambi: {campo: togli}), tA);
      });
    }
    casoRegola('RC6', 'creataIl diverso dall\'ora del server', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'creataIl': fa(ore: 1)}), tA);
    });
    casoRegola(
      'RC6',
      'aggiornataIl diverso dall\'ora del server',
      no,
      () async {
        await _base();
        return commit(_richiesta(cambi: {'aggiornataIl': fa(ore: 1)}), tA);
      },
    );
    casoRegola('RC6', 'chiusaDa non nullo', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'chiusaDa': uidA}), tA);
    });
    casoRegola('RC6', 'stato diverso da inAttesa', no, () async {
      await _base();
      return commit(_richiesta(cambi: {'stato': 'accettata'}), tA);
    });

    // RC7
    for (final stato in ['inAttesa', 'accettata']) {
      casoRegola(
        'RC7',
        'A riscrive come nuova richiesta un contatto $stato',
        no,
        () async {
          await _base();
          await contattoAdmin(uidA, uidB, stato: stato);
          final s = _richiesta();
          return commit([
            Scr.imposta('contatti/$coppiaAB', s.first.campi),
            s.last,
          ], tA);
        },
      );
      casoRegola(
        'RC7',
        'B riscrive come nuova richiesta un contatto $stato',
        no,
        () async {
          await _base();
          await contattoAdmin(uidA, uidB, stato: stato);
          final s = _richiesta(me: uidB, altro: uidA);
          return commit([
            Scr.imposta('contatti/$coppiaAB', s.first.campi),
            s.last,
          ], tB);
        },
      );
    }

    // RC8
    casoRegola('RC8', 'blocco A_B esistente', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit(_richiesta(), tA);
    });
    casoRegola('RC8', 'blocco B_A esistente', no, () async {
      await _base();
      await bloccoAdmin(uidB, uidA);
      return commit(_richiesta(), tA);
    });
  });

  group('Accettazione (T2)', () {
    Future<void> inAttesa() async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'inAttesa', mittente: uidA);
    }

    casoRegola(
      'RC9',
      'B accetta cambiando solo stato e aggiornataIl',
      si,
      () async {
        await inAttesa();
        return commit([_accetta()], tB);
      },
    );
    casoRegola('RC10', 'A (mittente) accetta', no, () async {
      await inAttesa();
      return commit([_accetta()], tA);
    });
    casoRegola('RC10', 'C accetta', no, () async {
      await inAttesa();
      return commit([_accetta()], tC);
    });
    for (final (campo, nuovo) in <(String, Object)>[
      ('saluto', 'Ciao cambiato'),
      ('mittente', uidB),
      ('creataIl', DateTime.utc(2020)),
    ]) {
      casoRegola('RC10', 'B accetta cambiando anche $campo', no, () async {
        await inAttesa();
        return commit([
          _accetta(extra: {campo: nuovo}),
        ], tB);
      });
    }
    casoRegola('RC10', 'B accetta con un blocco esistente', no, () async {
      await inAttesa();
      await bloccoAdmin(uidA, uidB);
      return commit([_accetta()], tB);
    });
    casoRegola(
      'RC10',
      'B accetta con il proprio profilo sospeso',
      no,
      () async {
        await inAttesa();
        await profiloAdmin(uidB, sospeso: true);
        return commit([_accetta()], tB);
      },
    );
    casoRegola(
      'RC10',
      'B accetta con il profilo nascosto (ammesso)',
      si,
      () async {
        await inAttesa();
        await profiloAdmin(uidB, visibile: false);
        return commit([_accetta()], tB);
      },
    );
    casoRegola('RC10', 'B con email non verificata accetta', no, () async {
      await inAttesa();
      return commit([_accetta()], token(uidB, verificato: false));
    });
  });

  group('Chiusura (T3, T4)', () {
    casoRegola('RC11', 'B rifiuta una richiesta in attesa', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'inAttesa');
      return commit([_chiudi(uidB)], tB);
    });
    casoRegola('RC11', 'A ritira la richiesta in attesa', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'inAttesa');
      return commit([_chiudi(uidA)], tA);
    });
    casoRegola('RC11', 'A rimuove un contatto accettato', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([_chiudi(uidA)], tA);
    });
    casoRegola('RC11', 'B rimuove un contatto accettato', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([_chiudi(uidB)], tB);
    });
    casoRegola(
      'RC11',
      'chiude anche con il proprio profilo sospeso',
      si,
      () async {
        await _base();
        await profiloAdmin(uidB, sospeso: true);
        await contattoAdmin(uidA, uidB);
        return commit([_chiudi(uidB)], tB);
      },
    );
    casoRegola('RC11', 'chiude anche con un blocco esistente', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      await bloccoAdmin(uidB, uidA);
      return commit([_chiudi(uidA)], tA);
    });

    casoRegola('RC12', 'chiusura da C (non membro)', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([_chiudi(uidC)], tC);
    });
    casoRegola('RC12', 'chiusaDa diverso da chi scrive', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([_chiudi(uidB)], tA);
    });
    casoRegola('RC12', 'chiusaIl diverso dall\'ora del server', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([
        _chiudi(uidA, cambi: {'chiusaIl': fa(giorni: 40)}),
      ], tA);
    });
    casoRegola('RC12', 'saluto non svuotato', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([
        _chiudi(uidA, cambi: {'saluto': togli}),
      ], tA);
    });
    casoRegola('RC12', 'chiusura che cambia anche mittente', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([
        _chiudi(uidA, cambi: {'mittente': uidB}),
      ], tA);
    });

    // RC13
    casoRegola('RC13', 'accettata -> inAttesa', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB);
      return commit([
        Scr.aggiorna('contatti/$coppiaAB', {
          'stato': 'inAttesa',
          'aggiornataIl': server,
        }),
      ], tB);
    });
    casoRegola('RC13', 'chiusa -> accettata (B)', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'chiusa');
      return commit([_accetta()], tB);
    });
    casoRegola('RC13', 'inAttesa -> inAttesa con altro saluto', no, () async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'inAttesa');
      return commit([
        Scr.aggiorna('contatti/$coppiaAB', {
          'saluto': 'Altro saluto',
          'aggiornataIl': server,
        }),
      ], tA);
    });
    casoRegola(
      'RC13',
      'inAttesa -> inAttesa con altro saluto (B)',
      no,
      () async {
        await _base();
        await contattoAdmin(uidA, uidB, stato: 'inAttesa');
        return commit([
          Scr.aggiorna('contatti/$coppiaAB', {
            'saluto': 'Altro saluto',
            'aggiornataIl': server,
          }),
        ], tB);
      },
    );
  });

  group('Cancellazione', () {
    for (final (nome, tok) in [('A', tA), ('B', tB), ('C', tC)]) {
      casoRegola('RC14', '$nome cancella contatti/A_B', no, () async {
        await _base();
        await contattoAdmin(uidA, uidB);
        return commit([Scr.cancella('contatti/$coppiaAB')], tok);
      });
    }
  });

  group('Riapertura (T5)', () {
    Future<int> riapri({
      required String chi,
      required String chiusaDa,
      required DateTime chiusaIl,
    }) async {
      await _base();
      await contattoAdmin(
        uidA,
        uidB,
        stato: 'chiusa',
        chiusaDa: chiusaDa,
        chiusaIl: chiusaIl,
      );
      final altro = chi == uidA ? uidB : uidA;
      return commit(
        _richiesta(me: chi, altro: altro, riapertura: true),
        chi == uidA ? tA : tB,
      );
    }

    casoRegola('RC15', 'chi ha chiuso (A) riapre dopo 25 ore', si, () async {
      return riapri(chi: uidA, chiusaDa: uidA, chiusaIl: fa(ore: 25));
    });
    casoRegola('RC15', 'chi ha chiuso (A) riapre dopo 23 ore', no, () async {
      return riapri(chi: uidA, chiusaDa: uidA, chiusaIl: fa(ore: 23));
    });
    casoRegola('RC15', 'l\'altro (B) riapre dopo 31 giorni', si, () async {
      return riapri(chi: uidB, chiusaDa: uidA, chiusaIl: fa(giorni: 31));
    });
    casoRegola('RC15', 'l\'altro (B) riapre dopo 29 giorni', no, () async {
      return riapri(chi: uidB, chiusaDa: uidA, chiusaIl: fa(giorni: 29));
    });
    casoRegola('RC15', 'l\'altro (B) riapre dopo 25 ore', no, () async {
      return riapri(chi: uidB, chiusaDa: uidA, chiusaIl: fa(ore: 25));
    });
    casoRegola(
      'RC15',
      'riapertura senza il contatore nello stesso batch',
      no,
      () async {
        await _base();
        await contattoAdmin(
          uidA,
          uidB,
          stato: 'chiusa',
          chiusaDa: uidA,
          chiusaIl: fa(ore: 25),
        );
        return commit(_richiesta(riapertura: true, senzaContatore: true), tA);
      },
    );
    casoRegola('RC15', 'riapertura con blocco esistente', no, () async {
      await _base();
      await contattoAdmin(
        uidA,
        uidB,
        stato: 'chiusa',
        chiusaDa: uidA,
        chiusaIl: fa(ore: 25),
      );
      await bloccoAdmin(uidB, uidA);
      return commit(_richiesta(riapertura: true), tA);
    });
  });

  group('Limite giornaliero (RC16, RC17)', () {
    casoRegola(
      'RC16',
      'oggi 19: la richiesta porta il contatore a 20',
      si,
      () async {
        await _base();
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 19);
        return commit(_richiesta(conteggio: 20), tA);
      },
    );
    casoRegola(
      'RC16',
      'oggi 20: la richiesta porta il contatore a 21',
      no,
      () async {
        await _base();
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        return commit(_richiesta(conteggio: 21), tA);
      },
    );
    casoRegola(
      'RC16',
      'oggi 20: la richiesta lascia il contatore a 20',
      no,
      () async {
        await _base();
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        return commit(_richiesta(conteggio: 20), tA);
      },
    );
    casoRegola(
      'RC16',
      'oggi 20: anche la riapertura T5 è negata',
      no,
      () async {
        await _base();
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 20);
        await contattoAdmin(
          uidA,
          uidB,
          stato: 'chiusa',
          chiusaDa: uidA,
          chiusaIl: fa(ore: 25),
        );
        return commit(_richiesta(conteggio: 21, riapertura: true), tA);
      },
    );
    casoRegola('RC16', 'ieri 20: oggi il contatore riparte da 1', si, () async {
      await _base();
      await utenteAdmin(
        uidA,
        giorno: oggiUtc().subtract(const Duration(days: 1)),
        nelGiorno: 20,
      );
      return commit(_richiesta(conteggio: 1), tA);
    });
    casoRegola(
      'RC16',
      'ieri 20: ripartire da 2 invece di 1 è negato',
      no,
      () async {
        await _base();
        await utenteAdmin(
          uidA,
          giorno: oggiUtc().subtract(const Duration(days: 1)),
          nelGiorno: 20,
        );
        return commit(_richiesta(conteggio: 2), tA);
      },
    );
    casoRegola('RC16', 'T1 senza aggiornare il contatore', no, () async {
      await _base();
      return commit(_richiesta(senzaContatore: true), tA);
    });
    casoRegola(
      'RC16',
      'T1 con il contatore invariato (solo aggiornatoIl)',
      no,
      () async {
        await _base();
        await utenteAdmin(uidA, giorno: oggiUtc(), nelGiorno: 5);
        return commit([
          _richiesta(senzaContatore: true).first,
          Scr.aggiorna('utenti/$uidA', {'aggiornatoIl': server}),
        ], tA);
      },
    );
    casoRegola(
      'RC16',
      'T1 con il contatore di B invece del proprio',
      no,
      () async {
        await _base();
        return commit([
          _richiesta(senzaContatore: true).first,
          Scr.aggiorna('utenti/$uidB', {
            'richiesteGiorno': oggiUtc(),
            'richiesteNelGiorno': 1,
            'ultimaRichiesta': coppiaAB,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );

    Future<int> aggiornaContatore(
      Map<String, Object?> campi, {
      DateTime? giorno,
      int? nel,
      bool preparaContatore = true,
    }) async {
      await _base();
      if (preparaContatore) {
        await utenteAdmin(uidA, giorno: giorno ?? oggiUtc(), nelGiorno: nel);
      }
      return commit([
        Scr.aggiorna('utenti/$uidA', {...campi, 'aggiornatoIl': server}),
      ], tA);
    }

    casoRegola(
      'RC17',
      'da 15 a 16 nello stesso giorno (ammesso)',
      si,
      () async {
        return aggiornaContatore({'richiesteNelGiorno': 16}, nel: 15);
      },
    );
    casoRegola('RC17', 'da 15 a 3 nello stesso giorno', no, () async {
      return aggiornaContatore({'richiesteNelGiorno': 3}, nel: 15);
    });
    casoRegola('RC17', 'da 15 a 21', no, () async {
      return aggiornaContatore({'richiesteNelGiorno': 21}, nel: 15);
    });
    casoRegola('RC17', 'da 15 a 0', no, () async {
      return aggiornaContatore({'richiesteNelGiorno': 0}, nel: 15);
    });
    casoRegola('RC17', 'da 15 a "5" (stringa)', no, () async {
      return aggiornaContatore({'richiesteNelGiorno': '5'}, nel: 15);
    });
    casoRegola('RC17', 'da 15 a 17 (salto di 2)', no, () async {
      return aggiornaContatore({'richiesteNelGiorno': 17}, nel: 15);
    });
    casoRegola(
      'RC17',
      'richiesteGiorno diverso dalla mezzanotte UTC di oggi',
      no,
      () async {
        return aggiornaContatore({
          'richiesteGiorno': oggiUtc().add(const Duration(hours: 5)),
          'richiesteNelGiorno': 16,
        }, nel: 15);
      },
    );
    casoRegola('RC17', 'richiesteGiorno di domani', no, () async {
      return aggiornaContatore({
        'richiesteGiorno': oggiUtc().add(const Duration(days: 1)),
        'richiesteNelGiorno': 1,
      }, nel: 15);
    });
    casoRegola(
      'RC17',
      'richiesteGiorno di ieri (salto indietro)',
      no,
      () async {
        return aggiornaContatore({
          'richiesteGiorno': oggiUtc().subtract(const Duration(days: 1)),
          'richiesteNelGiorno': 1,
        }, nel: 15);
      },
    );
    casoRegola(
      'RC17',
      'solo richiesteNelGiorno senza richiesteGiorno',
      no,
      () async {
        return aggiornaContatore({
          'richiesteNelGiorno': 5,
        }, preparaContatore: false);
      },
    );
    casoRegola(
      'RC17',
      'creazione di utenti/A con il contatore già dentro',
      no,
      () async {
        await profiloAdmin(uidA);
        return commit([
          Scr.crea('utenti/$uidA', {
            'maggiorenne': true,
            'maggiorenneDichiaratoIl': server,
            'informativaVersione': '2026-12-chat-provvisoria',
            'informativaAccettataIl': server,
            'terminiVersione': '2026-12-provvisori',
            'terminiAccettatiIl': server,
            'creatoIl': server,
            'aggiornatoIl': server,
            'richiesteGiorno': oggiUtc(),
            'richiesteNelGiorno': 0,
          }),
        ], tA);
      },
    );
  });

  group('Lettura', () {
    Future<void> conContatto() async {
      await _base();
      await profiloAdmin(uidC);
      await contattoAdmin(uidA, uidB);
      await contattoAdmin(uidA, uidC, stato: 'inAttesa', mittente: uidC);
    }

    casoRegola('RC18', 'A legge con get contatti/A_B', si, () async {
      await conContatto();
      return leggiDoc('contatti/$coppiaAB', tA);
    }, lettura: true);
    casoRegola('RC18', 'B legge con get contatti/A_B', si, () async {
      await conContatto();
      return leggiDoc('contatti/$coppiaAB', tB);
    }, lettura: true);
    casoRegola(
      'RC18',
      'A query: richieste ricevute (destinatario == A)',
      si,
      () async {
        await conContatto();
        return interrogaColl(
          'contatti',
          tA,
          filtri: [
            ('destinatario', 'EQUAL', uidA),
            ('stato', 'EQUAL', 'inAttesa'),
          ],
        );
      },
    );
    casoRegola(
      'RC18',
      'A query: richieste inviate (mittente == A)',
      si,
      () async {
        await conContatto();
        return interrogaColl(
          'contatti',
          tA,
          filtri: [('mittente', 'EQUAL', uidA), ('stato', 'EQUAL', 'inAttesa')],
        );
      },
    );
    casoRegola(
      'RC18',
      'A query: contatti (membri contiene A, accettata)',
      si,
      () async {
        await conContatto();
        return interrogaColl(
          'contatti',
          tA,
          filtri: [
            ('membri', 'ARRAY_CONTAINS', uidA),
            ('stato', 'EQUAL', 'accettata'),
          ],
        );
      },
    );
    casoRegola('RC19', 'C legge con get contatti/A_B', no, () async {
      await conContatto();
      return leggiDoc('contatti/$coppiaAB', tC);
    }, lettura: true);
    casoRegola(
      'RC19',
      'A query su contatti senza filtro sul proprio uid',
      no,
      () async {
        await conContatto();
        return interrogaColl(
          'contatti',
          tA,
          filtri: [('stato', 'EQUAL', 'accettata')],
        );
      },
    );
    casoRegola('RC19', 'A query su contatti senza alcun filtro', no, () async {
      await conContatto();
      return interrogaColl('contatti', tA);
    });
    casoRegola('RC19', 'A query con destinatario == B', no, () async {
      await conContatto();
      return interrogaColl(
        'contatti',
        tA,
        filtri: [('destinatario', 'EQUAL', uidB)],
      );
    });
    casoRegola('RC19', 'non autenticato legge contatti/A_B', no, () async {
      await conContatto();
      return leggiDoc('contatti/$coppiaAB', null);
    }, lettura: true);
    casoRegola(
      'RC19',
      'A con email non verificata legge contatti/A_B',
      no,
      () async {
        await conContatto();
        return leggiDoc('contatti/$coppiaAB', tANonVerificato);
      },
      lettura: true,
    );
    casoRegola(
      'RC20',
      'A legge con get contatti/A_C inesistente',
      si,
      () async {
        await _base();
        return leggiDoc('contatti/$coppiaAC', tA);
      },
      lettura: true,
    );
    casoRegola(
      'RC20',
      'A legge con get contatti/B_C (non suo, inesistente)',
      no,
      () async {
        await _base();
        return leggiDoc('contatti/utenteB_utenteC', tA);
      },
      lettura: true,
    );
  });

  group('Profili nascosti e sospesi (RC21, RC22)', () {
    Future<void> nascostoConStato(String? stato) async {
      await _base();
      await profiloAdmin(uidC);
      await profiloAdmin(uidA, visibile: false);
      if (stato != null) {
        await contattoAdmin(uidA, uidB, stato: stato, mittente: uidA);
      }
    }

    for (final stato in ['accettata', 'inAttesa']) {
      casoRegola(
        'RC21',
        'B legge A nascosto con contatto $stato',
        si,
        () async {
          await nascostoConStato(stato);
          return leggiDoc('profili/$uidA', tB);
        },
        lettura: true,
      );
    }
    casoRegola(
      'RC21',
      'A legge B nascosto con contatto accettata',
      si,
      () async {
        await _base();
        await profiloAdmin(uidB, visibile: false);
        await contattoAdmin(uidA, uidB);
        return leggiDoc('profili/$uidB', tA);
      },
      lettura: true,
    );
    casoRegola('RC21', 'B legge A nascosto con contatto chiusa', no, () async {
      await nascostoConStato('chiusa');
      return leggiDoc('profili/$uidA', tB);
    }, lettura: true);
    casoRegola(
      'RC21',
      'B legge A nascosto senza documento contatti',
      no,
      () async {
        await nascostoConStato(null);
        return leggiDoc('profili/$uidA', tB);
      },
      lettura: true,
    );
    casoRegola(
      'RC21',
      'C legge A nascosto (contatto A_B accettata)',
      no,
      () async {
        await nascostoConStato('accettata');
        return leggiDoc('profili/$uidA', tC);
      },
      lettura: true,
    );
    casoRegola(
      'RC21',
      'B legge A nascosto e incompleto con contatto accettata',
      no,
      () async {
        await nascostoConStato('accettata');
        await profiloAdmin(uidA, visibile: false, completo: false);
        return leggiDoc('profili/$uidA', tB);
      },
      lettura: true,
    );
    casoRegola('RC21', 'A legge il proprio profilo nascosto', si, () async {
      await nascostoConStato(null);
      return leggiDoc('profili/$uidA', tA);
    }, lettura: true);
    for (final stato in ['accettata', 'inAttesa']) {
      casoRegola('RC22', 'B legge A sospeso con contatto $stato', no, () async {
        await _base();
        await profiloAdmin(uidA, sospeso: true);
        await contattoAdmin(uidA, uidB, stato: stato, mittente: uidA);
        return leggiDoc('profili/$uidA', tB);
      }, lettura: true);
    }
    casoRegola(
      'RC22',
      'B legge A sospeso e nascosto con contatto accettata',
      no,
      () async {
        await _base();
        await profiloAdmin(uidA, sospeso: true, visibile: false);
        await contattoAdmin(uidA, uidB);
        return leggiDoc('profili/$uidA', tB);
      },
      lettura: true,
    );
  });
}
