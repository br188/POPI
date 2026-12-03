// Regole Firestore R1-R16 (modello-dati §6) provate contro l'emulatore.
// Eseguire con:
//   firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole"

import 'package:flutter_test/flutter_test.dart';

import 'emulatore.dart';

void definisciRegoleFirestore() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  void provaR(String nome, Future<void> Function() corpo) {
    test(nome, () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await corpo();
    });
  }

  provaR('R1: non autenticato non legge utenti/{qualsiasi}', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    expect((await leggi('utenti/${a.uid}')).stato, 403);
    expect((await leggi('utenti/inesistente')).stato, 403);
  });

  provaR('R2: non autenticato non scrive utenti/{qualsiasi}', () async {
    final r = await scrivi('utenti/xyz', campiUtenteValidi());
    expect(r.stato, 403);
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    final agg = await scrivi(
      'utenti/${a.uid}',
      {'aggiornatoIl': 'SERVER'},
      maschera: ['aggiornatoIl'],
    );
    expect(agg.stato, 403);
  });

  provaR('R3: A legge il proprio utenti/A', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    final r = await leggi('utenti/${a.uid}', token: a.token);
    expect(r.stato, 200, reason: '$r');
  });

  provaR('R4: A non legge utenti/B', () async {
    final a = await creaUtente('a@test.it');
    final b = await creaUtente('b@test.it');
    await creaDocumentoConAmministratore(b.uid);
    expect((await leggi('utenti/${b.uid}', token: a.token)).stato, 403);
  });

  provaR('R5: A crea utenti/A valido con date del server (anche email non verificata)', () async {
    final a = await creaUtente('a@test.it'); // email non verificata
    final r = await scrivi(
      'utenti/${a.uid}',
      campiUtenteValidi(),
      token: a.token,
    );
    expect(r.stato, 200, reason: '$r');
    final letto = await leggi('utenti/${a.uid}', token: a.token);
    expect(letto.stato, 200);
    final campi = (letto.json as Map)['fields'] as Map;
    expect(campi.containsKey('email'), isFalse);
    expect(campi['maggiorenne'], {'booleanValue': true});
  });

  provaR('R6: A non crea utenti/B', () async {
    final a = await creaUtente('a@test.it');
    final b = await creaUtente('b@test.it');
    expect(
      (await scrivi(
        'utenti/${b.uid}',
        campiUtenteValidi(),
        token: a.token,
      )).stato,
      403,
    );
  });

  provaR('R7: A non crea utenti/A con maggiorenne false', () async {
    final a = await creaUtente('a@test.it');
    final campi = campiUtenteValidi()..['maggiorenne'] = false;
    expect((await scrivi('utenti/${a.uid}', campi, token: a.token)).stato, 403);
  });

  provaR('R8: A non crea utenti/A con un campo non previsto (email)', () async {
    final a = await creaUtente('a@test.it');
    final campi = campiUtenteValidi()..['email'] = 'a@test.it';
    expect((await scrivi('utenti/${a.uid}', campi, token: a.token)).stato, 403);
  });

  provaR(
    'R9: A non crea utenti/A senza un campo obbligatorio (ognuno degli 8)',
    () async {
      final a = await creaUtente('a@test.it');
      for (final campo in campiUtenteValidi().keys) {
        final campi = campiUtenteValidi()..remove(campo);
        final r = await scrivi('utenti/${a.uid}', campi, token: a.token);
        expect(r.stato, 403, reason: 'senza $campo: $r');
      }
    },
  );

  provaR(
    'R10: A non crea utenti/A con una data diversa dall\'ora del server',
    () async {
      final a = await creaUtente('a@test.it');
      for (final campo in campiUtenteValidi().keys.where(
        (k) => k.endsWith('Il'),
      )) {
        final campi = campiUtenteValidi()..[campo] = DateTime.utc(2020, 1, 1);
        final r = await scrivi('utenti/${a.uid}', campi, token: a.token);
        expect(r.stato, 403, reason: 'data cliente su $campo: $r');
      }
    },
  );

  provaR('R11: A aggiorna le versioni dei consensi con nuove date', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    final r = await scrivi(
      'utenti/${a.uid}',
      {
        'informativaVersione': '2027-01-nuova',
        'informativaAccettataIl': 'SERVER',
        'terminiVersione': '2027-01-nuovi',
        'terminiAccettatiIl': 'SERVER',
        'aggiornatoIl': 'SERVER',
      },
      token: a.token,
      maschera: [
        'informativaVersione',
        'informativaAccettataIl',
        'terminiVersione',
        'terminiAccettatiIl',
        'aggiornatoIl',
      ],
    );
    expect(r.stato, 200, reason: '$r');
  });

  provaR('R11b: cambiare la versione senza nuova data è negato', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    final r = await scrivi(
      'utenti/${a.uid}',
      {'informativaVersione': '2027-01-nuova', 'aggiornatoIl': 'SERVER'},
      token: a.token,
      maschera: ['informativaVersione', 'aggiornatoIl'],
    );
    expect(r.stato, 403, reason: '$r');
  });

  provaR('R12: A non modifica creatoIl', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    final r = await scrivi(
      'utenti/${a.uid}',
      {'creatoIl': DateTime.utc(2020, 1, 1), 'aggiornatoIl': 'SERVER'},
      token: a.token,
      maschera: ['creatoIl', 'aggiornatoIl'],
    );
    expect(r.stato, 403, reason: '$r');
    final r2 = await scrivi(
      'utenti/${a.uid}',
      {'creatoIl': 'SERVER', 'aggiornatoIl': 'SERVER'},
      token: a.token,
      maschera: ['creatoIl', 'aggiornatoIl'],
    );
    expect(
      r2.stato,
      403,
      reason: 'creatoIl = ora del server ma diverso dall\'originale: $r2',
    );
  });

  provaR('R13: A non aggiorna utenti/B', () async {
    final a = await creaUtente('a@test.it');
    final b = await creaUtente('b@test.it');
    await creaDocumentoConAmministratore(b.uid);
    final r = await scrivi(
      'utenti/${b.uid}',
      {'aggiornatoIl': 'SERVER'},
      token: a.token,
      maschera: ['aggiornatoIl'],
    );
    expect(r.stato, 403);
  });

  provaR('R14: A non cancella utenti/A', () async {
    final a = await creaUtente('a@test.it');
    await creaDocumentoConAmministratore(a.uid);
    expect((await cancella('utenti/${a.uid}', token: a.token)).stato, 403);
    expect((await leggi('utenti/${a.uid}', token: a.token)).stato, 200);
  });

  provaR('R15: percorso non previsto negato in lettura e scrittura', () async {
    final a = await creaUtente('a@test.it');
    expect((await leggi('prova/x', token: a.token)).stato, 403);
    expect((await scrivi('prova/x', {'a': true}, token: a.token)).stato, 403);
    expect(
      (await scrivi('utenti/${a.uid}/figli/x', {
        'a': true,
      }, token: a.token)).stato,
      403,
    );
  });

  provaR('R16: A non legge l\'intera collezione utenti', () async {
    final a = await creaUtente('a@test.it');
    final b = await creaUtente('b@test.it');
    await creaDocumentoConAmministratore(a.uid);
    await creaDocumentoConAmministratore(b.uid);
    expect((await elenca('utenti', token: a.token)).stato, 403);
  });
}
