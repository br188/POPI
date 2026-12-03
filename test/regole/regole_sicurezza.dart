// Regole di blocchi e segnalazioni RB1-RB9 e RG1-RG10 (specifica sicurezza.md
// §9) provate contro gli emulatori Firestore e Storage via REST.
// RB9 (foto in Storage) richiede che l'emulatore Storage legga Firestore:
// con HTTPS_PROXY impostato non ci riesce e la regola lascia passare, quindi
// l'esecuzione va fatta con `env -u HTTPS_PROXY -u https_proxy ...`.

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

Future<void> _base() async {
  await profiloAdmin(uidA);
  await profiloAdmin(uidB);
  await profiloAdmin(uidC);
}

Map<String, Object?> _blocco([Map<String, Object?> cambi = const {}]) => {
  'bloccante': uidA,
  'bloccato': uidB,
  'nomeBloccato': 'Luca',
  'creatoIl': server,
  ...cambi,
};

/// Scrittura che chiude il contatto A_B come farebbe l'app insieme al blocco.
Scr _chiudiContatto() => Scr.aggiorna('contatti/$coppiaAB', {
  'stato': 'chiusa',
  'chiusaDa': uidA,
  'chiusaIl': server,
  'aggiornataIl': server,
  'saluto': '',
});

Map<String, Object?> _segnalazioneUtente([
  Map<String, Object?> cambi = const {},
]) => {
  'autore': uidA,
  'tipo': 'utente',
  'segnalato': uidB,
  'motivo': 'molestie',
  'nota': '',
  'chatId': null,
  'messaggioId': null,
  'testoMessaggio': null,
  'creataIl': server,
  ...cambi,
};

Map<String, Object?> _segnalazioneMessaggio([
  Map<String, Object?> cambi = const {},
]) => {
  'autore': uidA,
  'tipo': 'messaggio',
  'segnalato': uidB,
  'motivo': 'molestie',
  'nota': '',
  'chatId': coppiaAB,
  'messaggioId': 'm1',
  'testoMessaggio': 'Ciao, come va?',
  'creataIl': server,
  ...cambi,
};

/// Chat A_B con un messaggio di B (m1) e uno di A (m2).
Future<void> _chatConMessaggi() async {
  await _base();
  await contattoAdmin(uidA, uidB);
  await chatAdmin(uidA, uidB);
  await messaggioAdmin(coppiaAB, 'm1', uidB, 'Ciao, come va?');
  await messaggioAdmin(coppiaAB, 'm2', uidA, 'Tutto bene, tu?');
}

Future<int> _segnala(Map<String, Object?> dati, String? tok) =>
    commit([Scr.crea('segnalazioni/s1', dati)], tok);

void definisciRegoleSicurezza() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  const si = Esito.consentito;
  const no = Esito.negato;

  group('Blocchi (RB1-RB8)', () {
    casoRegola('RB1', 'A crea blocchi/A_B senza contatto', si, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco(),
        ),
      ], tA);
    });
    casoRegola(
      'RB1',
      'nomeBloccato di 2 e di 30 caratteri (limiti)',
      si,
      () async {
        await _base();
        final a = await commit([
          Scr.crea(
            'blocchi/$uidA'
            '_$uidB',
            _blocco({'nomeBloccato': 'Lu'}),
          ),
        ], tA);
        if (a != 200) return a;
        return commit([
          Scr.crea(
            'blocchi/$uidA'
            '_$uidC',
            _blocco({'bloccato': uidC, 'nomeBloccato': 'x' * 30}),
          ),
        ], tA);
      },
    );
    casoRegola(
      'RB1',
      'blocco di un utente senza profilo (ammesso)',
      si,
      () async {
        await _base();
        return commit([
          Scr.crea(
            'blocchi/$uidA'
            '_$uidD',
            _blocco({'bloccato': uidD}),
          ),
        ], tA);
      },
    );

    for (final stato in ['accettata', 'inAttesa']) {
      casoRegola(
        'RB2',
        'blocco con contatto $stato chiuso nello stesso batch',
        si,
        () async {
          await _base();
          await contattoAdmin(uidA, uidB, stato: stato);
          return commit([
            Scr.crea(
              'blocchi/$uidA'
              '_$uidB',
              _blocco(),
            ),
            _chiudiContatto(),
          ], tA);
        },
      );
      casoRegola(
        'RB2',
        'blocco con contatto $stato lasciato aperto',
        no,
        () async {
          await _base();
          await contattoAdmin(uidA, uidB, stato: stato);
          return commit([
            Scr.crea(
              'blocchi/$uidA'
              '_$uidB',
              _blocco(),
            ),
          ], tA);
        },
      );
    }
    casoRegola('RB2', 'blocco con contatto già chiuso', si, () async {
      await _base();
      await contattoAdmin(uidA, uidB, stato: 'chiusa');
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco(),
        ),
      ], tA);
    });
    casoRegola(
      'RB2',
      'blocco con contatto accettato solo aggiornato, non chiuso',
      no,
      () async {
        await _base();
        await contattoAdmin(uidA, uidB);
        return commit([
          Scr.crea(
            'blocchi/$uidA'
            '_$uidB',
            _blocco(),
          ),
          Scr.aggiorna('contatti/$coppiaAB', {'aggiornataIl': server}),
        ], tA);
      },
    );

    // RB3
    casoRegola('RB3', 'id B_A con bloccante A', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidB'
          '_$uidA',
          _blocco(),
        ),
      ], tA);
    });
    casoRegola('RB3', 'blocchi/A_A (bloccato == A)', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidA',
          _blocco({'bloccato': uidA}),
        ),
      ], tA);
    });
    casoRegola(
      'RB3',
      'bloccante diverso da A (B blocca scrivendo come A)',
      no,
      () async {
        await _base();
        return commit([
          Scr.crea(
            'blocchi/$uidB'
            '_$uidC',
            _blocco({'bloccante': uidB, 'bloccato': uidC}),
          ),
        ], tA);
      },
    );
    casoRegola(
      'RB3',
      'A crea un blocco con bloccato == A e bloccante B',
      no,
      () async {
        await _base();
        return commit([
          Scr.crea(
            'blocchi/$uidB'
            '_$uidA',
            _blocco({'bloccante': uidB, 'bloccato': uidA}),
          ),
        ], tA);
      },
    );
    casoRegola('RB3', 'campo in più', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco({'motivo': 'x'}),
        ),
      ], tA);
    });
    for (final campo in ['nomeBloccato', 'creatoIl', 'bloccante', 'bloccato']) {
      casoRegola('RB3', 'senza il campo $campo', no, () async {
        await _base();
        return commit([
          Scr.crea(
            'blocchi/$uidA'
            '_$uidB',
            _blocco({campo: togli}),
          ),
        ], tA);
      });
    }
    casoRegola('RB3', 'creatoIl non del server', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco({'creatoIl': fa(ore: 1)}),
        ),
      ], tA);
    });
    casoRegola('RB3', 'nomeBloccato di 1 carattere', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco({'nomeBloccato': 'L'}),
        ),
      ], tA);
    });
    casoRegola('RB3', 'nomeBloccato di 31 caratteri', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco({'nomeBloccato': 'x' * 31}),
        ),
      ], tA);
    });
    casoRegola('RB3', 'nomeBloccato non stringa', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco({'nomeBloccato': 12}),
        ),
      ], tA);
    });

    // RB4
    casoRegola('RB4', 'utente con email non verificata', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco(),
        ),
      ], tANonVerificato);
    });
    casoRegola('RB4', 'utente non autenticato', no, () async {
      await _base();
      return commit([
        Scr.crea(
          'blocchi/$uidA'
          '_$uidB',
          _blocco(),
        ),
      ], null);
    });

    // RB5
    casoRegola('RB5', 'A ricrea blocchi/A_B già esistente', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.imposta(
          'blocchi/$uidA'
          '_$uidB',
          _blocco(),
        ),
      ], tA);
    });
    casoRegola('RB5', 'A modifica nomeBloccato di blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.aggiorna(
          'blocchi/$uidA'
          '_$uidB',
          {'nomeBloccato': 'Altro'},
        ),
      ], tA);
    });
    casoRegola('RB5', 'B modifica blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.aggiorna(
          'blocchi/$uidA'
          '_$uidB',
          {'nomeBloccato': 'Altro'},
        ),
      ], tB);
    });

    // RB6
    casoRegola('RB6', 'A cancella blocchi/A_B (sblocco)', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.cancella(
          'blocchi/$uidA'
          '_$uidB',
        ),
      ], tA);
    });
    casoRegola('RB6', 'B cancella blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.cancella(
          'blocchi/$uidA'
          '_$uidB',
        ),
      ], tB);
    });
    casoRegola('RB6', 'C cancella blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.cancella(
          'blocchi/$uidA'
          '_$uidB',
        ),
      ], tC);
    });
    casoRegola('RB6', 'non autenticato cancella blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return commit([
        Scr.cancella(
          'blocchi/$uidA'
          '_$uidB',
        ),
      ], null);
    });

    // RB7
    final idBlocco =
        '$uidA'
        '_$uidB';
    casoRegola('RB7', 'A legge con get blocchi/A_B', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return leggiDoc('blocchi/$idBlocco', tA);
    }, lettura: true);
    casoRegola('RB7', 'B legge con get blocchi/A_B', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return leggiDoc('blocchi/$idBlocco', tB);
    }, lettura: true);
    casoRegola('RB7', 'C legge con get blocchi/A_B', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return leggiDoc('blocchi/$idBlocco', tC);
    }, lettura: true);
    casoRegola(
      'RB7',
      'C legge con get un blocco assente tra A e B',
      no,
      () async {
        await _base();
        return leggiDoc('blocchi/$idBlocco', tC);
      },
      lettura: true,
    );
    casoRegola('RB7', 'A query bloccante == A', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return interrogaColl(
        'blocchi',
        tA,
        filtri: [('bloccante', 'EQUAL', uidA)],
      );
    });
    casoRegola('RB7', 'B query bloccato == B', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return interrogaColl(
        'blocchi',
        tB,
        filtri: [('bloccato', 'EQUAL', uidB)],
      );
    });
    casoRegola('RB7', 'A query senza filtro', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return interrogaColl('blocchi', tA);
    });
    casoRegola('RB7', 'A query con bloccato == C', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return interrogaColl(
        'blocchi',
        tA,
        filtri: [('bloccato', 'EQUAL', uidC)],
      );
    });
    casoRegola('RB7', 'C query con bloccante == A', no, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return interrogaColl(
        'blocchi',
        tC,
        filtri: [('bloccante', 'EQUAL', uidA)],
      );
    });

    // RB8
    Future<void> conBlocco({
      String bloccante = uidA,
      String bloccato = uidB,
    }) async {
      await _base();
      await contattoAdmin(uidA, uidB);
      await bloccoAdmin(bloccante, bloccato);
    }

    casoRegola('RB8', 'B legge profili/A con blocchi/A_B', no, () async {
      await conBlocco();
      return leggiDoc('profili/$uidA', tB);
    }, lettura: true);
    casoRegola('RB8', 'A legge profili/B con blocchi/A_B', no, () async {
      await conBlocco();
      return leggiDoc('profili/$uidB', tA);
    }, lettura: true);
    casoRegola('RB8', 'B legge profili/A con blocchi/B_A', no, () async {
      await conBlocco(bloccante: uidB, bloccato: uidA);
      return leggiDoc('profili/$uidA', tB);
    }, lettura: true);
    casoRegola('RB8', 'A legge il proprio profilo con il blocco', si, () async {
      await conBlocco();
      return leggiDoc('profili/$uidA', tA);
    }, lettura: true);
    casoRegola('RB8', 'B legge il proprio profilo con il blocco', si, () async {
      await conBlocco();
      return leggiDoc('profili/$uidB', tB);
    }, lettura: true);
    casoRegola(
      'RB8',
      'C legge profili/A e profili/B (nessun blocco suo)',
      si,
      () async {
        await conBlocco();
        final a = await leggiDoc('profili/$uidA', tC);
        if (a != 200) return a;
        return leggiDoc('profili/$uidB', tC);
      },
      lettura: true,
    );
    casoRegola(
      'RB8',
      'dopo lo sblocco B legge profili/A visibile',
      si,
      () async {
        await conBlocco();
        await adminCancella(
          'blocchi/$uidA'
          '_$uidB',
        );
        return leggiDoc('profili/$uidA', tB);
      },
      lettura: true,
    );
    casoRegola(
      'RB8',
      'B legge profili/A nascosto con contatto e blocco',
      no,
      () async {
        await conBlocco();
        await profiloAdmin(uidA, visibile: false);
        return leggiDoc('profili/$uidA', tB);
      },
      lettura: true,
    );
  });

  group('Foto in Storage (RB9)', () {
    final fotoA = 'profili/$uidA/foto.jpg';
    final fotoB = 'profili/$uidB/foto.jpg';

    Future<void> preparaFoto() async {
      await _base();
      final a = await caricaFoto(fotoA, tA);
      final b = await caricaFoto(fotoB, tB);
      expect([a, b], [200, 200], reason: 'caricamento foto: $ultimaRisposta');
    }

    casoRegola(
      'RB9',
      'senza blocchi B scarica la foto di A (controllo)',
      si,
      () async {
        await preparaFoto();
        return scaricaFoto(fotoA, tB);
      },
      storage: true,
    );
    casoRegola('RB9', 'con blocchi/A_B B scarica la foto di A', no, () async {
      await preparaFoto();
      await bloccoAdmin(uidA, uidB);
      return scaricaFoto(fotoA, tB);
    }, storage: true);
    casoRegola('RB9', 'con blocchi/A_B A scarica la foto di B', no, () async {
      await preparaFoto();
      await bloccoAdmin(uidA, uidB);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    casoRegola('RB9', 'con blocchi/B_A B scarica la foto di A', no, () async {
      await preparaFoto();
      await bloccoAdmin(uidB, uidA);
      return scaricaFoto(fotoA, tB);
    }, storage: true);
    casoRegola('RB9', 'con blocchi/A_B C scarica la foto di A', si, () async {
      await preparaFoto();
      await bloccoAdmin(uidA, uidB);
      return scaricaFoto(fotoA, tC);
    }, storage: true);
    casoRegola('RB9', 'con blocchi/A_B C scarica la foto di B', si, () async {
      await preparaFoto();
      await bloccoAdmin(uidA, uidB);
      return scaricaFoto(fotoB, tC);
    }, storage: true);
    casoRegola(
      'RB9',
      'con blocchi/A_B A scarica la propria foto',
      si,
      () async {
        await preparaFoto();
        await bloccoAdmin(uidA, uidB);
        return scaricaFoto(fotoA, tA);
      },
      storage: true,
    );
    casoRegola(
      'RB9',
      'dopo lo sblocco B scarica di nuovo la foto di A',
      si,
      () async {
        await preparaFoto();
        await bloccoAdmin(uidA, uidB);
        await adminCancella(
          'blocchi/$uidA'
          '_$uidB',
        );
        return scaricaFoto(fotoA, tB);
      },
      storage: true,
    );
  });

  // SEC-008: la foto segue la visibilità del profilo (come il get di
  // profili/{uid}): nascosto senza relazione, sospeso o assente -> negata.
  group('Foto e visibilità del profilo (SEC-008)', () {
    final fotoB = 'profili/$uidB/foto.jpg';

    Future<void> preparaFoto() async {
      await _base();
      expect(await caricaFoto(fotoB, tB), 200, reason: ultimaRisposta);
    }

    casoRegola('SEC-008', 'A scarica la foto di B nascosto', no, () async {
      await preparaFoto();
      await profiloAdmin(uidB, visibile: false);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    casoRegola('SEC-008', 'A scarica la foto di B sospeso', no, () async {
      await preparaFoto();
      await profiloAdmin(uidB, sospeso: true);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    casoRegola('SEC-008', 'A scarica la foto di B incompleto', no, () async {
      await preparaFoto();
      await profiloAdmin(uidB, completo: false);
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    casoRegola('SEC-008', 'A scarica la foto di B senza profilo', no, () async {
      await preparaFoto();
      await adminCancella('profili/$uidB');
      return scaricaFoto(fotoB, tA);
    }, storage: true);
    casoRegola(
      'SEC-008',
      'A scarica la foto di B nascosto con contatto accettato',
      si,
      () async {
        await preparaFoto();
        await profiloAdmin(uidB, visibile: false);
        await contattoAdmin(uidA, uidB);
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    casoRegola(
      'SEC-008',
      'A scarica la foto di B nascosto con richiesta in attesa',
      si,
      () async {
        await preparaFoto();
        await profiloAdmin(uidB, visibile: false);
        await contattoAdmin(uidA, uidB, stato: 'inAttesa');
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    casoRegola(
      'SEC-008',
      'A scarica la foto di B nascosto con contatto chiuso',
      no,
      () async {
        await preparaFoto();
        await profiloAdmin(uidB, visibile: false);
        await contattoAdmin(
          uidA,
          uidB,
          stato: 'chiusa',
          chiusaDa: uidB,
          chiusaIl: fa(ore: 1),
        );
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    casoRegola(
      'SEC-008',
      'A scarica la foto di B sospeso con contatto accettato',
      no,
      () async {
        await preparaFoto();
        await profiloAdmin(uidB, sospeso: true);
        await contattoAdmin(uidA, uidB);
        return scaricaFoto(fotoB, tA);
      },
      storage: true,
    );
    casoRegola(
      'SEC-008',
      'B nascosto e sospeso scarica la propria foto',
      si,
      () async {
        await preparaFoto();
        await profiloAdmin(uidB, visibile: false, sospeso: true);
        return scaricaFoto(fotoB, tB);
      },
      storage: true,
    );
  });

  group('Segnalazioni (RG1-RG10)', () {
    casoRegola('RG1', 'A segnala B (utente) con nota vuota', si, () async {
      await _base();
      return _segnala(_segnalazioneUtente(), tA);
    });
    for (final motivo in [
      'profiloFalso',
      'molestie',
      'spam',
      'inappropriato',
      'minori',
    ]) {
      casoRegola(
        'RG1',
        'motivo $motivo con nota di 500 caratteri',
        si,
        () async {
          await _base();
          return _segnala(
            _segnalazioneUtente({'motivo': motivo, 'nota': 'n' * 500}),
            tA,
          );
        },
      );
    }
    casoRegola('RG1', 'motivo altro con una nota', si, () async {
      await _base();
      return _segnala(
        _segnalazioneUtente({'motivo': 'altro', 'nota': 'Non va bene'}),
        tA,
      );
    });

    // RG2
    casoRegola('RG2', 'motivo altro con nota vuota', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'motivo': 'altro'}), tA);
    });
    casoRegola('RG2', 'motivo altro con nota di soli spazi', no, () async {
      await _base();
      return _segnala(
        _segnalazioneUtente({'motivo': 'altro', 'nota': '   \n '}),
        tA,
      );
    });
    casoRegola('RG2', 'nota di 501 caratteri', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'nota': 'n' * 501}), tA);
    });
    casoRegola('RG2', 'motivo non in elenco', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'motivo': 'boh'}), tA);
    });
    casoRegola('RG2', 'nota non stringa', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'nota': 7}), tA);
    });

    // RG3
    casoRegola('RG3', 'segnalato == A (autosegnalazione)', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'segnalato': uidA}), tA);
    });
    casoRegola('RG3', 'segnalato senza documento in profili', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'segnalato': uidD}), tA);
    });
    casoRegola('RG3', 'segnalato non stringa', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'segnalato': 5}), tA);
    });

    // RG4
    casoRegola('RG4', 'autore diverso da A', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'autore': uidC}), tA);
    });
    casoRegola('RG4', 'campo esito presente', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'esito': 'valida'}), tA);
    });
    casoRegola('RG4', 'campo valutataIl presente', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'valutataIl': server}), tA);
    });
    casoRegola('RG4', 'campo in più', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'extra': 'x'}), tA);
    });
    for (final campo in ['nota', 'motivo', 'creataIl', 'chatId']) {
      casoRegola('RG4', 'senza il campo $campo', no, () async {
        await _base();
        return _segnala(_segnalazioneUtente({campo: togli}), tA);
      });
    }
    casoRegola('RG4', 'creataIl non del server', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente({'creataIl': fa(ore: 1)}), tA);
    });
    casoRegola('RG4', 'utente con email non verificata', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente(), tANonVerificato);
    });
    casoRegola('RG4', 'utente non autenticato', no, () async {
      await _base();
      return _segnala(_segnalazioneUtente(), null);
    });
    casoRegola(
      'RG4',
      'tipo utente con campi del messaggio valorizzati',
      no,
      () async {
        await _chatConMessaggi();
        return _segnala(
          _segnalazioneUtente({'chatId': coppiaAB, 'messaggioId': 'm1'}),
          tA,
        );
      },
    );

    // RG5
    casoRegola(
      'RG5',
      'A segnala un messaggio di B (testo identico)',
      si,
      () async {
        await _chatConMessaggi();
        return _segnala(_segnalazioneMessaggio(), tA);
      },
    );
    casoRegola('RG5', 'B segnala un messaggio di A', si, () async {
      await _chatConMessaggi();
      return _segnala(
        _segnalazioneMessaggio({
          'autore': uidB,
          'segnalato': uidA,
          'messaggioId': 'm2',
          'testoMessaggio': 'Tutto bene, tu?',
        }),
        tB,
      );
    });
    casoRegola('RG5', 'motivo spam su un messaggio', si, () async {
      await _chatConMessaggi();
      return _segnala(_segnalazioneMessaggio({'motivo': 'spam'}), tA);
    });

    // RG6
    casoRegola('RG6', 'segnalazione di un proprio messaggio', no, () async {
      await _chatConMessaggi();
      return _segnala(
        _segnalazioneMessaggio({
          'segnalato': uidA,
          'messaggioId': 'm2',
          'testoMessaggio': 'Tutto bene, tu?',
        }),
        tA,
      );
    });
    casoRegola('RG6', 'segnalato B ma messaggio di A', no, () async {
      await _chatConMessaggi();
      return _segnala(
        _segnalazioneMessaggio({
          'messaggioId': 'm2',
          'testoMessaggio': 'Tutto bene, tu?',
        }),
        tA,
      );
    });
    casoRegola('RG6', 'testoMessaggio diverso dal testo vero', no, () async {
      await _chatConMessaggi();
      return _segnala(
        _segnalazioneMessaggio({'testoMessaggio': 'Testo inventato'}),
        tA,
      );
    });
    casoRegola(
      'RG6',
      'C (estraneo alla chat) segnala un messaggio di B',
      no,
      () async {
        await _chatConMessaggi();
        return _segnala(_segnalazioneMessaggio({'autore': uidC}), tC);
      },
    );
    casoRegola('RG6', 'messaggio inesistente', no, () async {
      await _chatConMessaggi();
      return _segnala(_segnalazioneMessaggio({'messaggioId': 'zzz'}), tA);
    });
    casoRegola('RG6', 'chat inesistente', no, () async {
      await _chatConMessaggi();
      return _segnala(
        _segnalazioneMessaggio({'chatId': 'utenteA_utenteD'}),
        tA,
      );
    });
    casoRegola(
      'RG6',
      'segnalato diverso dall\'autore del messaggio (C)',
      no,
      () async {
        await _chatConMessaggi();
        return _segnala(_segnalazioneMessaggio({'segnalato': uidC}), tA);
      },
    );
    casoRegola('RG6', 'profiloFalso con tipo messaggio', no, () async {
      await _chatConMessaggi();
      return _segnala(_segnalazioneMessaggio({'motivo': 'profiloFalso'}), tA);
    });
    casoRegola('RG6', 'tipo messaggio senza chatId', no, () async {
      await _chatConMessaggi();
      return _segnala(_segnalazioneMessaggio({'chatId': null}), tA);
    });
    casoRegola(
      'RG6',
      'messaggio di una chat altrui (A_C) segnalata da A',
      no,
      () async {
        await _chatConMessaggi();
        await contattoAdmin(uidB, uidC);
        await chatAdmin(uidB, uidC);
        await messaggioAdmin('utenteB_utenteC', 'x1', uidC, 'Ciao Luca');
        return _segnala(
          _segnalazioneMessaggio({
            'segnalato': uidC,
            'chatId': 'utenteB_utenteC',
            'messaggioId': 'x1',
            'testoMessaggio': 'Ciao Luca',
          }),
          tA,
        );
      },
    );

    // RG7
    Future<void> conSegnalazione() async {
      await _base();
      await adminScrivi('segnalazioni/s1', {
        ..._segnalazioneUtente({'creataIl': fa(ore: 1)}),
      });
    }

    for (final (chi, tok) in <(String, String?)>[
      ('autore (A)', tA),
      ('segnalato (B)', tB),
      ('estraneo (C)', tC),
      ('non autenticato', null),
    ]) {
      casoRegola('RG7', '$chi legge con get', no, () async {
        await conSegnalazione();
        return leggiDoc('segnalazioni/s1', tok);
      }, lettura: true);
      casoRegola('RG7', '$chi legge con una query', no, () async {
        await conSegnalazione();
        return interrogaColl(
          'segnalazioni',
          tok,
          filtri: [('autore', 'EQUAL', uidA)],
        );
      });
    }

    // RG8
    for (final (chi, tok) in [('A', tA), ('B', tB), ('C', tC)]) {
      casoRegola('RG8', '$chi modifica una segnalazione', no, () async {
        await conSegnalazione();
        return commit([
          Scr.aggiorna('segnalazioni/s1', {'nota': 'modificata'}),
        ], tok);
      });
      casoRegola('RG8', '$chi cancella una segnalazione', no, () async {
        await conSegnalazione();
        return commit([Scr.cancella('segnalazioni/s1')], tok);
      });
    }
    casoRegola('RG8', 'A riscrive una segnalazione esistente', no, () async {
      await conSegnalazione();
      return commit([
        Scr.imposta('segnalazioni/s1', _segnalazioneUtente()),
      ], tA);
    });

    // RG9
    for (final tipo in ['evento', 'affidabilita']) {
      casoRegola('RG9', 'tipo $tipo', no, () async {
        await _base();
        return _segnala(_segnalazioneUtente({'tipo': tipo}), tA);
      });
    }

    // RG10
    casoRegola('RG10', 'con blocchi/A_B A segnala B (utente)', si, () async {
      await _base();
      await bloccoAdmin(uidA, uidB);
      return _segnala(_segnalazioneUtente(), tA);
    });
    casoRegola('RG10', 'con blocchi/B_A A segnala B (utente)', si, () async {
      await _base();
      await bloccoAdmin(uidB, uidA);
      return _segnala(_segnalazioneUtente(), tA);
    });
    casoRegola(
      'RG10',
      'con blocchi/A_B A segnala un messaggio di B',
      si,
      () async {
        await _chatConMessaggi();
        await bloccoAdmin(uidA, uidB);
        return _segnala(_segnalazioneMessaggio(), tA);
      },
    );
  });
}
