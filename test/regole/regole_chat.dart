// Regole della chat 1:1 RM1-RM17 (specifica chat.md §10) provate contro
// l'emulatore Firestore via REST. Il "batch di invio" è l'insieme di tre
// scritture atomiche (chat.md §4.2): il messaggio e i due riepiloghi, con il
// contatore dei non letti dell'altro aumentato con `increment` come fa l'app
// (FieldValue.increment), così due invii ravvicinati contano entrambi (RM17).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

String _riep(String uid) => 'utenti/$uid/conversazioni/$coppiaAB';

/// Chat A_B pronta: profili, contatto accettato, chat, riepiloghi con un
/// ultimo messaggio (m0 di B) e 3 non letti per A.
Future<void> _chatPronta() async {
  await profiloAdmin(uidA);
  await profiloAdmin(uidB);
  await profiloAdmin(uidC);
  await contattoAdmin(uidA, uidB);
  await chatAdmin(
    uidA,
    uidB,
    nonLettiX: 3,
    nonLettiY: 0,
    ultimo: ultimoMessaggioDi('m0', uidB, 'Ciao'),
  );
  await messaggioAdmin(coppiaAB, 'm0', uidB, 'Ciao');
}

/// Il batch di invio corretto di [chi]. I parametri introducono un difetto.
List<Scr> _invio({
  String chi = uidA,
  String id = 'm1',
  String testo = 'Ciao a tutti',
  Map<String, Object?> cambiMessaggio = const {},
  Map<String, Object?> cambiUltimo = const {},
  Object incrementoAltro = const Incrementa(1),
  bool senzaMessaggio = false,
  bool senzaMio = false,
  bool senzaAltro = false,
}) {
  final altro = chi == uidA ? uidB : uidA;
  Map<String, Object?> ultimo() => {
    'id': id,
    'autore': chi,
    'testo': testo,
    'inviatoIl': server,
    ...cambiUltimo,
  };
  return [
    if (!senzaMessaggio)
      Scr.crea('chat/$coppiaAB/messaggi/$id', {
        'autore': chi,
        'testo': testo,
        'inviatoIl': server,
        ...cambiMessaggio,
      }),
    if (!senzaMio)
      Scr.aggiorna(_riep(chi), {
        'ultimoMessaggio': ultimo(),
        'aggiornataIl': server,
      }),
    if (!senzaAltro)
      Scr.aggiorna(_riep(altro), {
        'ultimoMessaggio': ultimo(),
        'aggiornataIl': server,
        'nonLetti': incrementoAltro,
      }),
  ];
}

String _tok(String uid) => uid == uidA ? tA : (uid == uidB ? tB : tC);

Future<int> _query(String tok, {int? limit, String chatId = coppiaAB}) =>
    interrogaColl('messaggi', tok, padre: 'chat/$chatId', limit: limit);

/// Batch di creazione della chat con i due riepiloghi (RM13, RM14).
List<Scr> _creaChat({
  String id = coppiaAB,
  List<String> membri = const [uidA, uidB],
  String tipo = 'diretta',
  Map<String, Object?> cambiChat = const {},
  Map<String, Object?> cambiRiepilogo = const {},
  bool senzaRiepA = false,
  bool senzaRiepB = false,
  List<Scr> extra = const [],
}) {
  Map<String, Object?> riepilogo(String altro) => {
    'tipo': 'diretta',
    'altro': altro,
    'ultimoMessaggio': null,
    'nonLetti': 0,
    'creataIl': server,
    'aggiornataIl': server,
    ...cambiRiepilogo,
  };
  return [
    Scr.crea('chat/$id', {
      'tipo': tipo,
      'membri': membri,
      'creataIl': server,
      ...cambiChat,
    }),
    if (!senzaRiepA)
      Scr.crea('utenti/$uidA/conversazioni/$id', riepilogo(uidB)),
    if (!senzaRiepB)
      Scr.crea('utenti/$uidB/conversazioni/$id', riepilogo(uidA)),
    ...extra,
  ];
}

/// Profili, utenti e contatto di partenza per creare la chat.
Future<void> _senzaChat(String stato) async {
  await profiloAdmin(uidA);
  await profiloAdmin(uidB);
  await profiloAdmin(uidC);
  await contattoAdmin(uidA, uidB, stato: stato, mittente: uidA);
}

Scr _accettaContatto() => Scr.aggiorna('contatti/$coppiaAB', {
  'stato': 'accettata',
  'aggiornataIl': server,
});

Future<Map<String, dynamic>> _documento(String percorso) async {
  final (s, corpo) = await http(
    'GET',
    Uri.http('$hostEmulatori:$portaFirestore', '/v1/$radice/$percorso'),
    token: admin,
  );
  expect(s, 200, reason: 'lettura $percorso');
  return (jsonDecode(corpo) as Map<String, dynamic>)['fields']
      as Map<String, dynamic>;
}

String _idUltimo(Map<String, dynamic> campi) =>
    campi['ultimoMessaggio']['mapValue']['fields']['id']['stringValue']
        as String;

int _nonLetti(Map<String, dynamic> campi) =>
    int.parse(campi['nonLetti']['integerValue'] as String);

void definisciRegoleChat() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  const si = Esito.consentito;
  const no = Esito.negato;

  group('Invio (RM1-RM9)', () {
    casoRegola('RM1', 'A invia un messaggio di esempio', si, () async {
      await _chatPronta();
      return commit(_invio(), tA);
    });
    casoRegola('RM1', 'B invia un messaggio', si, () async {
      await _chatPronta();
      return commit(_invio(chi: uidB), tB);
    });
    casoRegola('RM1', 'testo di 1 carattere', si, () async {
      await _chatPronta();
      return commit(_invio(testo: 'a'), tA);
    });
    casoRegola('RM1', 'testo di 1000 caratteri', si, () async {
      await _chatPronta();
      return commit(_invio(testo: 'a' * 1000), tA);
    });
    casoRegola('RM1', 'testo con a capo interni', si, () async {
      await _chatPronta();
      return commit(_invio(testo: 'prima riga\n\nseconda riga'), tA);
    });
    casoRegola(
      'RM1',
      'due invii consecutivi di A (non letti di B a 2)',
      si,
      () async {
        await _chatPronta();
        final a = await commit(_invio(id: 'm1'), tA);
        if (a != 200) return a;
        return commit(_invio(id: 'm2', testo: 'Secondo'), tA);
      },
    );
    casoRegola(
      'RM1',
      'dopo l\'invio B ha nonLetti +1 e A invariato',
      si,
      () async {
        await _chatPronta();
        final s = await commit(_invio(), tA);
        if (s != 200) return s;
        final riepB = await _documento(_riep(uidB));
        final riepA = await _documento(_riep(uidA));
        expect(_nonLetti(riepB), 1);
        expect(_nonLetti(riepA), 3);
        expect(_idUltimo(riepA), 'm1');
        expect(_idUltimo(riepB), 'm1');
        return 200;
      },
    );

    // RM2
    casoRegola('RM2', 'solo il messaggio, senza riepiloghi', no, () async {
      await _chatPronta();
      return commit(_invio(senzaMio: true, senzaAltro: true), tA);
    });
    casoRegola('RM2', 'riepilogo di B a nonLetti invariato', no, () async {
      await _chatPronta();
      return commit(_invio(incrementoAltro: const Incrementa(0)), tA);
    });
    casoRegola('RM2', 'riepilogo di B a nonLetti +2', no, () async {
      await _chatPronta();
      return commit(_invio(incrementoAltro: const Incrementa(2)), tA);
    });
    casoRegola('RM2', 'ultimoMessaggio.id diverso dal messaggio', no, () async {
      await _chatPronta();
      return commit(_invio(cambiUltimo: {'id': 'altro'}), tA);
    });
    casoRegola(
      'RM2',
      'ultimoMessaggio.testo diverso dal messaggio',
      no,
      () async {
        await _chatPronta();
        return commit(_invio(cambiUltimo: {'testo': 'Testo diverso'}), tA);
      },
    );
    casoRegola(
      'RM2',
      'ultimoMessaggio.autore diverso dal messaggio',
      no,
      () async {
        await _chatPronta();
        return commit(_invio(cambiUltimo: {'autore': uidB}), tA);
      },
    );
    casoRegola('RM2', 'senza aggiornare il proprio riepilogo', no, () async {
      await _chatPronta();
      return commit(_invio(senzaMio: true), tA);
    });
    casoRegola('RM2', 'senza aggiornare il riepilogo di B', no, () async {
      await _chatPronta();
      return commit(_invio(senzaAltro: true), tA);
    });
    casoRegola(
      'RM2',
      'riepiloghi senza il messaggio nello stesso batch',
      no,
      () async {
        await _chatPronta();
        return commit(_invio(senzaMessaggio: true), tA);
      },
    );
    casoRegola(
      'RM2',
      'A azzera i non letti di B nel batch di invio',
      no,
      () async {
        await _chatPronta();
        await adminScrivi(_riep(uidB), {
          'tipo': 'diretta',
          'altro': uidA,
          'ultimoMessaggio': null,
          'nonLetti': 4,
          'creataIl': fa(giorni: 3),
          'aggiornataIl': fa(giorni: 1),
        });
        final l = _invio();
        return commit([
          l[0],
          l[1],
          Scr.aggiorna(_riep(uidB), {
            'ultimoMessaggio': {
              'id': 'm1',
              'autore': uidA,
              'testo': 'Ciao a tutti',
              'inviatoIl': server,
            },
            'aggiornataIl': server,
            'nonLetti': 0,
          }),
        ], tA);
      },
    );
    casoRegola('RM2', 'utente con email non verificata invia', no, () async {
      await _chatPronta();
      return commit(_invio(), tANonVerificato);
    });
    casoRegola('RM2', 'utente non autenticato invia', no, () async {
      await _chatPronta();
      return commit(_invio(), null);
    });

    // RM3
    casoRegola('RM3', 'C scrive un messaggio in chat/A_B', no, () async {
      await _chatPronta();
      return commit(_invio(cambiMessaggio: {'autore': uidC}), tC);
    });
    casoRegola('RM3', 'C legge un messaggio con get', no, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB/messaggi/m0', tC);
    }, lettura: true);
    casoRegola('RM3', 'C esegue la query dei messaggi', no, () async {
      await _chatPronta();
      return _query(tC, limit: 30);
    });
    casoRegola('RM3', 'non autenticato legge un messaggio', no, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB/messaggi/m0', null);
    }, lettura: true);

    // RM4
    casoRegola('RM4', 'messaggio con autore B scritto da A', no, () async {
      await _chatPronta();
      return commit(_invio(cambiMessaggio: {'autore': uidB}), tA);
    });
    casoRegola('RM4', 'inviatoIl non del server', no, () async {
      await _chatPronta();
      return commit(_invio(cambiMessaggio: {'inviatoIl': fa(ore: 2)}), tA);
    });
    casoRegola('RM4', 'campo in più', no, () async {
      await _chatPronta();
      return commit(_invio(cambiMessaggio: {'letto': true}), tA);
    });
    casoRegola('RM4', 'senza il campo inviatoIl', no, () async {
      await _chatPronta();
      return commit(_invio(cambiMessaggio: {'inviatoIl': togli}), tA);
    });
    for (final (nome, testo) in <(String, Object)>[
      ('testo vuoto', ''),
      ('testo di soli spazi', '   '),
      ('spazio iniziale', ' ciao'),
      ('spazio finale', 'ciao '),
      ('a capo finale', 'ciao\n'),
      ('1001 caratteri', 'a' * 1001),
      ('non stringa (numero)', 5),
    ]) {
      casoRegola('RM4', nome, no, () async {
        await _chatPronta();
        final l = _invio();
        return commit([
          Scr.crea('chat/$coppiaAB/messaggi/m1', {
            'autore': uidA,
            'testo': testo,
            'inviatoIl': server,
          }),
          l[1],
          l[2],
        ], tA);
      });
    }

    // RM5
    casoRegola('RM5', 'contatto chiuso: A invia', no, () async {
      await _chatPronta();
      await contattoAdmin(uidA, uidB, stato: 'chiusa');
      return commit(_invio(), tA);
    });
    casoRegola('RM5', 'contatto chiuso: B invia', no, () async {
      await _chatPronta();
      await contattoAdmin(uidA, uidB, stato: 'chiusa');
      return commit(_invio(chi: uidB), tB);
    });
    casoRegola('RM5', 'contatto inAttesa: A invia', no, () async {
      await _chatPronta();
      await contattoAdmin(uidA, uidB, stato: 'inAttesa');
      return commit(_invio(), tA);
    });
    for (final (nome, tok) in [('A', tA), ('B', tB)]) {
      casoRegola(
        'RM5',
        'contatto chiuso: $nome legge un messaggio',
        si,
        () async {
          await _chatPronta();
          await contattoAdmin(uidA, uidB, stato: 'chiusa');
          return leggiDoc('chat/$coppiaAB/messaggi/m0', tok);
        },
        lettura: true,
      );
      casoRegola('RM5', 'contatto chiuso: $nome esegue la query', si, () async {
        await _chatPronta();
        await contattoAdmin(uidA, uidB, stato: 'chiusa');
        return _query(tok, limit: 30);
      });
    }

    // RM6
    for (final (nome, bloccante, bloccato) in [
      ('blocchi/A_B', uidA, uidB),
      ('blocchi/B_A', uidB, uidA),
    ]) {
      for (final chi in [uidA, uidB]) {
        final n = chi == uidA ? 'A' : 'B';
        casoRegola('RM6', 'con $nome $n invia', no, () async {
          await _chatPronta();
          await bloccoAdmin(bloccante, bloccato);
          return commit(_invio(chi: chi), _tok(chi));
        });
        casoRegola('RM6', 'con $nome $n legge un messaggio', no, () async {
          await _chatPronta();
          await bloccoAdmin(bloccante, bloccato);
          return leggiDoc('chat/$coppiaAB/messaggi/m0', _tok(chi));
        }, lettura: true);
        casoRegola('RM6', 'con $nome $n esegue la query', no, () async {
          await _chatPronta();
          await bloccoAdmin(bloccante, bloccato);
          return _query(_tok(chi), limit: 30);
        });
      }
    }
    casoRegola('RM6', 'dopo lo sblocco A invia di nuovo', si, () async {
      await _chatPronta();
      await bloccoAdmin(uidA, uidB);
      await adminCancella(
        'blocchi/$uidA'
        '_$uidB',
      );
      return commit(_invio(), tA);
    });

    // RM7
    casoRegola('RM7', 'con profili/A sospeso, A invia', no, () async {
      await _chatPronta();
      await profiloAdmin(uidA, sospeso: true);
      return commit(_invio(), tA);
    });
    casoRegola(
      'RM7',
      'con profili/A nascosto, A invia (ammesso)',
      si,
      () async {
        await _chatPronta();
        await profiloAdmin(uidA, visibile: false);
        return commit(_invio(), tA);
      },
    );

    // RM8
    for (final (nome, tok) in <(String, String?)>[
      ('A (autore)', tA),
      ('B', tB),
      ('C', tC),
    ]) {
      casoRegola('RM8', '$nome modifica un messaggio', no, () async {
        await _chatPronta();
        await messaggioAdmin(coppiaAB, 'ma', uidA, 'Mio');
        return commit([
          Scr.aggiorna('chat/$coppiaAB/messaggi/ma', {'testo': 'Cambiato'}),
        ], tok);
      });
      casoRegola('RM8', '$nome cancella un messaggio', no, () async {
        await _chatPronta();
        await messaggioAdmin(coppiaAB, 'ma', uidA, 'Mio');
        return commit([Scr.cancella('chat/$coppiaAB/messaggi/ma')], tok);
      });
    }

    // RM9
    casoRegola('RM9', 'query dei messaggi con limit 30', si, () async {
      await _chatPronta();
      return _query(tA, limit: 30);
    });
    casoRegola('RM9', 'query dei messaggi con limit 50', si, () async {
      await _chatPronta();
      return _query(tA, limit: 50);
    });
    casoRegola('RM9', 'query dei messaggi senza limit', no, () async {
      await _chatPronta();
      return _query(tA);
    });
    casoRegola('RM9', 'query dei messaggi con limit 51', no, () async {
      await _chatPronta();
      return _query(tA, limit: 51);
    });
    casoRegola('RM9', 'A legge un messaggio con get', si, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB/messaggi/m0', tA);
    }, lettura: true);
  });

  group('Riepiloghi (RM10-RM12)', () {
    casoRegola('RM10', 'A legge con get il proprio riepilogo', si, () async {
      await _chatPronta();
      return leggiDoc(_riep(uidA), tA);
    }, lettura: true);
    casoRegola('RM10', 'A esegue la query dei propri riepiloghi', si, () async {
      await _chatPronta();
      return interrogaColl('conversazioni', tA, padre: 'utenti/$uidA');
    });
    casoRegola('RM10', 'B legge con get un riepilogo di A', no, () async {
      await _chatPronta();
      return leggiDoc(_riep(uidA), tB);
    }, lettura: true);
    casoRegola('RM10', 'B esegue la query dei riepiloghi di A', no, () async {
      await _chatPronta();
      return interrogaColl('conversazioni', tB, padre: 'utenti/$uidA');
    });
    casoRegola(
      'RM10',
      'A con email non verificata legge il proprio',
      no,
      () async {
        await _chatPronta();
        return leggiDoc(_riep(uidA), tANonVerificato);
      },
      lettura: true,
    );
    casoRegola('RM10', 'non autenticato legge un riepilogo', no, () async {
      await _chatPronta();
      return leggiDoc(_riep(uidA), null);
    }, lettura: true);

    // RM11
    casoRegola('RM11', 'A porta a 0 i nonLetti (unico campo)', si, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 0}),
      ], tA);
    });
    casoRegola('RM11', 'A porta i nonLetti a 5', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 5}),
      ], tA);
    });
    casoRegola('RM11', 'A porta i nonLetti a -1', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': -1}),
      ], tA);
    });
    casoRegola('RM11', 'A porta i nonLetti a "0" (stringa)', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': '0'}),
      ], tA);
    });
    casoRegola('RM11', 'A cambia ultimoMessaggio', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {
          'ultimoMessaggio': ultimoMessaggioDi('m0', uidB, 'Inventato'),
        }),
      ], tA);
    });
    casoRegola('RM11', 'A cambia altro', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'altro': uidC}),
      ], tA);
    });
    casoRegola('RM11', 'A cambia aggiornataIl', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'aggiornataIl': server}),
      ], tA);
    });
    casoRegola(
      'RM11',
      'A porta a 0 i nonLetti e cambia anche aggiornataIl',
      no,
      () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna(_riep(uidA), {'nonLetti': 0, 'aggiornataIl': server}),
        ], tA);
      },
    );

    // RM12
    casoRegola(
      'RM12',
      'B porta a 0 i nonLetti del riepilogo di A',
      no,
      () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna(_riep(uidA), {'nonLetti': 0}),
        ], tB);
      },
    );
    casoRegola(
      'RM12',
      'B aumenta di 1 i nonLetti di A senza messaggio',
      no,
      () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna(_riep(uidA), {'nonLetti': const Incrementa(1)}),
        ], tB);
      },
    );
    casoRegola(
      'RM12',
      'B inventa un ultimoMessaggio in quello di A',
      no,
      () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna(_riep(uidA), {
            'ultimoMessaggio': {
              'id': 'finto',
              'autore': uidB,
              'testo': 'Inventato',
              'inviatoIl': server,
            },
            'aggiornataIl': server,
            'nonLetti': const Incrementa(1),
          }),
        ], tB);
      },
    );
    casoRegola(
      'RM12',
      'B inventa un ultimoMessaggio che punta al messaggio m0',
      no,
      () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna(_riep(uidA), {
            'ultimoMessaggio': ultimoMessaggioDi('m0', uidB, 'Ciao'),
          }),
        ], tB);
      },
    );
    casoRegola('RM12', 'C modifica il riepilogo di A', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna(_riep(uidA), {'nonLetti': 0}),
      ], tC);
    });
  });

  group('Creazione della chat (RM13, RM14)', () {
    casoRegola('RM13', 'nel batch di accettazione (T2) da B', si, () async {
      await _senzaChat('inAttesa');
      return commit([_accettaContatto(), ..._creaChat()], tB);
    });
    casoRegola(
      'RM13',
      'dopo, con contatto accettata e chat assente (A)',
      si,
      () async {
        await _senzaChat('accettata');
        return commit(_creaChat(), tA);
      },
    );
    casoRegola(
      'RM13',
      'dopo, con contatto accettata e chat assente (B)',
      si,
      () async {
        await _senzaChat('accettata');
        return commit(_creaChat(), tB);
      },
    );
    casoRegola('RM13', 'con contatto inAttesa', no, () async {
      await _senzaChat('inAttesa');
      return commit(_creaChat(), tB);
    });
    casoRegola('RM13', 'con contatto chiusa', no, () async {
      await _senzaChat('chiusa');
      return commit(_creaChat(), tA);
    });
    casoRegola('RM13', 'senza documento contatti', no, () async {
      await profiloAdmin(uidA);
      await profiloAdmin(uidB);
      return commit(_creaChat(), tA);
    });
    casoRegola('RM13', 'senza il riepilogo di A', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(senzaRiepA: true), tA);
    });
    casoRegola('RM13', 'senza il riepilogo di B', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(senzaRiepB: true), tA);
    });
    casoRegola('RM13', 'membri non ordinati [B,A]', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(membri: const [uidB, uidA]), tA);
    });
    casoRegola('RM13', 'membri diversi dall\'id ([A,C])', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(membri: const [uidA, uidC]), tA);
    });
    casoRegola('RM13', 'creata da C (estraneo)', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(), tC);
    });
    casoRegola('RM13', 'con un blocco A_B', no, () async {
      await _senzaChat('accettata');
      await bloccoAdmin(uidA, uidB);
      return commit(_creaChat(), tA);
    });
    casoRegola('RM13', 'con un blocco B_A', no, () async {
      await _senzaChat('accettata');
      await bloccoAdmin(uidB, uidA);
      return commit(_creaChat(), tB);
    });
    casoRegola('RM13', 'tipo diverso da diretta', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(tipo: 'evento'), tA);
    });
    casoRegola('RM13', 'campo in più nella chat', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiChat: {'nome': 'x'}), tA);
    });
    casoRegola('RM13', 'creataIl non del server', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiChat: {'creataIl': fa(ore: 1)}), tA);
    });
    casoRegola('RM13', 'chat già esistente: ricrearla', no, () async {
      await _chatPronta();
      return commit([
        Scr.imposta('chat/$coppiaAB', {
          'tipo': 'diretta',
          'membri': [uidA, uidB],
          'creataIl': server,
        }),
      ], tA);
    });

    // RM14
    casoRegola(
      'RM14',
      'riepilogo creato quando la chat esiste già',
      no,
      () async {
        await _chatPronta();
        await adminCancella(_riep(uidA));
        return commit([
          Scr.crea(_riep(uidA), {
            'tipo': 'diretta',
            'altro': uidB,
            'ultimoMessaggio': null,
            'nonLetti': 0,
            'creataIl': server,
            'aggiornataIl': server,
          }),
        ], tA);
      },
    );
    casoRegola('RM14', 'riepilogo con nonLetti diverso da 0', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiRiepilogo: {'nonLetti': 1}), tA);
    });
    casoRegola('RM14', 'riepilogo con ultimoMessaggio non nullo', no, () async {
      await _senzaChat('accettata');
      return commit(
        _creaChat(
          cambiRiepilogo: {
            'ultimoMessaggio': ultimoMessaggioDi('m0', uidB, 'Ciao'),
          },
        ),
        tA,
      );
    });
    casoRegola('RM14', 'riepilogo con altro sbagliato (C)', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiRiepilogo: {'altro': uidC}), tA);
    });
    casoRegola(
      'RM14',
      'riepilogo con altro uguale al proprietario',
      no,
      () async {
        await _senzaChat('accettata');
        return commit(_creaChat(cambiRiepilogo: {'altro': uidA}), tA);
      },
    );
    casoRegola('RM14', 'riepilogo con tipo diverso da diretta', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiRiepilogo: {'tipo': 'evento'}), tA);
    });
    casoRegola('RM14', 'riepilogo con un campo in più', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiRiepilogo: {'silenziata': true}), tA);
    });
    casoRegola('RM14', 'riepilogo con creataIl non del server', no, () async {
      await _senzaChat('accettata');
      return commit(_creaChat(cambiRiepilogo: {'creataIl': fa(ore: 1)}), tA);
    });
    casoRegola(
      'RM14',
      'riepilogo in più per un proprietario estraneo (C)',
      no,
      () async {
        await _senzaChat('accettata');
        return commit(
          _creaChat(
            extra: [
              Scr.crea('utenti/$uidC/conversazioni/$coppiaAB', {
                'tipo': 'diretta',
                'altro': uidA,
                'ultimoMessaggio': null,
                'nonLetti': 0,
                'creataIl': server,
                'aggiornataIl': server,
              }),
            ],
          ),
          tA,
        );
      },
    );
    casoRegola(
      'RM14',
      'riepilogo per un proprietario estraneo al posto di B',
      no,
      () async {
        await _senzaChat('accettata');
        return commit(
          _creaChat(
            senzaRiepB: true,
            extra: [
              Scr.crea('utenti/$uidC/conversazioni/$coppiaAB', {
                'tipo': 'diretta',
                'altro': uidA,
                'ultimoMessaggio': null,
                'nonLetti': 0,
                'creataIl': server,
                'aggiornataIl': server,
              }),
            ],
          ),
          tA,
        );
      },
    );
  });

  group('Immutabilità e lettura della chat (RM15, RM16)', () {
    for (final (nome, tok) in [('A', tA), ('B', tB), ('C', tC)]) {
      casoRegola('RM15', '$nome modifica chat/A_B', no, () async {
        await _chatPronta();
        return commit([
          Scr.aggiorna('chat/$coppiaAB', {'tipo': 'evento'}),
        ], tok);
      });
      casoRegola('RM15', '$nome cancella chat/A_B', no, () async {
        await _chatPronta();
        return commit([Scr.cancella('chat/$coppiaAB')], tok);
      });
    }
    casoRegola('RM15', 'A aggiunge un membro a chat/A_B', no, () async {
      await _chatPronta();
      return commit([
        Scr.aggiorna('chat/$coppiaAB', {
          'membri': [uidA, uidB, uidC],
        }),
      ], tA);
    });
    for (final (nome, tok) in [('A', tA), ('B', tB)]) {
      casoRegola('RM15', '$nome cancella il proprio riepilogo', no, () async {
        await _chatPronta();
        return commit([Scr.cancella(_riep(nome == 'A' ? uidA : uidB))], tok);
      });
    }

    casoRegola('RM16', 'A legge con get chat/A_B esistente', si, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB', tA);
    }, lettura: true);
    casoRegola('RM16', 'B legge con get chat/A_B esistente', si, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB', tB);
    }, lettura: true);
    casoRegola(
      'RM16',
      'A legge con get chat/A_B prima che esista',
      si,
      () async {
        await profiloAdmin(uidA);
        return leggiDoc('chat/$coppiaAB', tA);
      },
      lettura: true,
    );
    casoRegola('RM16', 'C legge con get chat/A_B esistente', no, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB', tC);
    }, lettura: true);
    casoRegola(
      'RM16',
      'C legge con get chat/A_B prima che esista',
      no,
      () async {
        await profiloAdmin(uidA);
        return leggiDoc('chat/$coppiaAB', tC);
      },
      lettura: true,
    );
    casoRegola('RM16', 'A legge con get chat/B_C (estranea)', no, () async {
      await _chatPronta();
      return leggiDoc('chat/utenteB_utenteC', tA);
    }, lettura: true);
    casoRegola('RM16', 'query sull\'intera collezione chat', no, () async {
      await _chatPronta();
      return interrogaColl('chat', tA);
    });
    casoRegola('RM16', 'query su chat con membri che contiene A', no, () async {
      await _chatPronta();
      return interrogaColl(
        'chat',
        tA,
        filtri: [('membri', 'ARRAY_CONTAINS', uidA)],
      );
    });
    casoRegola('RM16', 'non autenticato legge chat/A_B', no, () async {
      await _chatPronta();
      return leggiDoc('chat/$coppiaAB', null);
    }, lettura: true);
  });

  group('Concorrenza (RM17)', () {
    test('RM17: A e B inviano nello stesso momento -> entrambi consentiti, '
        'riepiloghi coerenti, non letti +1 ciascuno', () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await _chatPronta();
      const giri = 8;
      for (var i = 0; i < giri; i++) {
        final stati = await Future.wait([
          commit(_invio(chi: uidA, id: 'a$i', testo: 'da A $i'), tA),
          commit(_invio(chi: uidB, id: 'b$i', testo: 'da B $i'), tB),
        ]);
        expect(stati, [200, 200], reason: 'giro $i: $ultimaRisposta');

        final riepA = await _documento(_riep(uidA));
        final riepB = await _documento(_riep(uidB));
        // Entrambi i riepiloghi puntano allo stesso ultimo messaggio...
        expect(_idUltimo(riepA), _idUltimo(riepB), reason: 'giro $i');
        // ...ed è quello con inviatoIl maggiore.
        final mA = await _documento('chat/$coppiaAB/messaggi/a$i');
        final mB = await _documento('chat/$coppiaAB/messaggi/b$i');
        final tempoA = DateTime.parse(
          mA['inviatoIl']['timestampValue'] as String,
        );
        final tempoB = DateTime.parse(
          mB['inviatoIl']['timestampValue'] as String,
        );
        // Con inviatoIl uguale o a meno di 5 ms l'ordine è indifferente: vale
        // il commit applicato per ultimo (BUG-011: request.time è preso prima
        // della serializzazione dei commit, quindi l'anteprima può restare sul
        // messaggio più vecchio di 1 ms; 1 volta su ~10 in test mirati).
        final attesi = tempoA.difference(tempoB).inMilliseconds.abs() <= 5
            ? ['a$i', 'b$i']
            : [tempoA.isAfter(tempoB) ? 'a$i' : 'b$i'];
        expect(
          attesi,
          contains(_idUltimo(riepA)),
          reason:
              'giro $i: vince il messaggio più recente '
              '(a=${mA['inviatoIl']['timestampValue']} '
              'b=${mB['inviatoIl']['timestampValue']})',
        );
        // A parte da 3 non letti: riceve un messaggio di B per giro.
        expect(_nonLetti(riepA), 3 + i + 1, reason: 'giro $i non letti A');
        expect(_nonLetti(riepB), i + 1, reason: 'giro $i non letti B');
      }
    });
  });
}
