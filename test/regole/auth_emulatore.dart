// CA1, CA2, CA5, CA10, CA17, CA19 sull'emulatore Auth (via REST).
// Nota: provano il comportamento dell'emulatore; la pulizia dell'email del
// nostro codice è in test/services/firebase_servizio_accesso_test.dart.

import 'package:flutter_test/flutter_test.dart';

import 'emulatore.dart';

void definisciProveAuth() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  void prova(String nome, Future<void> Function() corpo) {
    test(nome, () async {
      if (motivoSalto != null) {
        markTestSkipped(motivoSalto!);
        return;
      }
      await corpo();
    });
  }

  prova('CA1: registrazione crea l\'utente Auth e il documento utenti/{uid} completo', () async {
    final u = await creaUtente('papa@esempio.it');
    expect(u.uid, isNotEmpty);
    final r = await scrivi(
      'utenti/${u.uid}',
      campiUtenteValidi(),
      token: u.token,
    );
    expect(r.stato, 200, reason: '$r');
    final campi =
        ((await leggi('utenti/${u.uid}', token: u.token)).json as Map)['fields']
            as Map;
    expect(campi['maggiorenne'], {'booleanValue': true});
    expect(campi['informativaVersione'], {
      'stringValue': '2026-12-provvisoria',
    });
    expect(campi['terminiVersione'], {'stringValue': '2026-12-provvisori'});
    for (final d in [
      'maggiorenneDichiaratoIl',
      'informativaAccettataIl',
      'terminiAccettatiIl',
      'creatoIl',
      'aggiornatoIl',
    ]) {
      expect(
        (campi[d] as Map).containsKey('timestampValue'),
        isTrue,
        reason: d,
      );
    }
  });

  prova(
    'CA2: dopo la registrazione c\'è un codice VERIFY_EMAIL per l\'email',
    () async {
      final u = await creaUtente('papa@esempio.it');
      expect((await inviaVerificaAuth(u.token)).stato, 200);
      expect(await codiciPer('papa@esempio.it', 'VERIFY_EMAIL'), hasLength(1));
    },
  );

  prova(
    'CA5: l\'emulatore conserva l\'email passata già pulita (minuscola)',
    () async {
      // La pulizia (trim + minuscolo) è del servizio: qui si prova che
      // l'email pulita risulti registrata come tale.
      final r = await registraAuth('papa@esempio.it', 'Password1');
      expect(r.stato, 200);
      final info = await cercaUtente((r.json as Map)['idToken'] as String);
      expect(
        ((info.json as Map)['users'] as List).first['email'],
        'papa@esempio.it',
      );
      // l'emulatore non considera uguali due email con maiuscole diverse? Verifica doppione:
      final doppia = await registraAuth('papa@esempio.it', 'Password1');
      expect(doppia.stato, 400);
      expect(doppia.testo, contains('EMAIL_EXISTS'));
    },
  );

  prova('CA10: reinvio verifica genera un nuovo codice VERIFY_EMAIL', () async {
    final u = await creaUtente('papa@esempio.it');
    await inviaVerificaAuth(u.token);
    final prima = await codiciPer('papa@esempio.it', 'VERIFY_EMAIL');
    await inviaVerificaAuth(u.token);
    final dopo = await codiciPer('papa@esempio.it', 'VERIFY_EMAIL');
    expect(dopo.length, prima.length + 1);
    expect(dopo.last['oobCode'], isNot(prima.last['oobCode']));
  });

  prova(
    'CA8/CA7: applicato VERIFY_EMAIL l\'utente risulta con email verificata',
    () async {
      final u = await creaUtente('papa@esempio.it');
      await inviaVerificaAuth(u.token);
      var info = await cercaUtente(u.token);
      expect(
        ((info.json as Map)['users'] as List).first['emailVerified'] ?? false,
        isFalse,
      );
      final codice =
          (await codiciPer('papa@esempio.it', 'VERIFY_EMAIL')).first['oobCode']
              as String;
      expect((await applicaCodice(codice)).stato, 200);
      info = await cercaUtente(u.token);
      expect(
        ((info.json as Map)['users'] as List).first['emailVerified'],
        isTrue,
      );
    },
  );

  prova(
    'CA17: recupero password per email registrata crea PASSWORD_RESET',
    () async {
      await creaUtente('papa@esempio.it');
      expect((await inviaResetAuth('papa@esempio.it')).stato, 200);
      expect(
        await codiciPer('papa@esempio.it', 'PASSWORD_RESET'),
        hasLength(1),
      );
    },
  );

  prova('CA18 (E): per email non registrata l\'emulatore non emette codici', () async {
    final r = await inviaResetAuth('nessuno@esempio.it');
    // L'emulatore risponde con errore EMAIL_NOT_FOUND: il nostro servizio deve
    // ignorarlo (coperto in test/services). Qui nessun codice deve esistere.
    expect(r.stato, anyOf(200, 400));
    expect(await codiciPer('nessuno@esempio.it', 'PASSWORD_RESET'), isEmpty);
  });

  prova(
    'CA19: dopo il reset la nuova password funziona e la vecchia no',
    () async {
      await creaUtente('papa@esempio.it', 'VecchiaPass1');
      await inviaResetAuth('papa@esempio.it');
      final codice =
          (await codiciPer(
                'papa@esempio.it',
                'PASSWORD_RESET',
              )).first['oobCode']
              as String;
      expect(
        (await applicaCodice(codice, nuovaPassword: 'NuovaPass2')).stato,
        200,
      );
      expect((await accediAuth('papa@esempio.it', 'NuovaPass2')).stato, 200);
      final vecchia = await accediAuth('papa@esempio.it', 'VecchiaPass1');
      expect(vecchia.stato, 400);
    },
  );

  prova(
    'CA11 (E): credenziali corrette consentono l\'accesso, errate no',
    () async {
      await creaUtente('papa@esempio.it', 'Password1');
      expect((await accediAuth('papa@esempio.it', 'Password1')).stato, 200);
      expect((await accediAuth('papa@esempio.it', 'Sbagliata1')).stato, 400);
      expect((await accediAuth('nessuno@esempio.it', 'Password1')).stato, 400);
    },
  );
}
