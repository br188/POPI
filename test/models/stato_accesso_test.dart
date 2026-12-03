import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/models/versioni_consensi.dart';

import '../providers/finti_profilo.dart';

void main() {
  const nonVerificato = UtenteAuth(
    uid: 'u1',
    email: 'papa@esempio.it',
    emailVerificata: false,
  );
  const verificato = UtenteAuth(
    uid: 'u1',
    email: 'papa@esempio.it',
    emailVerificata: true,
  );

  DocumentoUtente documento({
    String informativa = VersioniConsensi.informativa,
  }) => DocumentoUtente(
    maggiorenne: true,
    maggiorenneDichiaratoIl: null,
    informativaVersione: informativa,
    informativaAccettataIl: null,
    terminiVersione: VersioniConsensi.termini,
    terminiAccettatiIl: null,
    creatoIl: null,
    aggiornatoIl: null,
  );

  group('calcolaStatoAccesso (autenticazione.md §2)', () {
    test('S1: nessun utente', () {
      expect(calcolaStatoAccesso(null, null).fase, FaseAccesso.ospite);
    });

    test('S2: email non verificata, anche con documento completo', () {
      final stato = calcolaStatoAccesso(nonVerificato, documento());
      expect(stato.fase, FaseAccesso.daVerificare);
      expect(stato.email, 'papa@esempio.it');
      expect(stato.uid, 'u1');
    });

    test('S3: verificata senza documento', () {
      expect(
        calcolaStatoAccesso(verificato, null).fase,
        FaseAccesso.senzaConsensi,
      );
    });

    test('S3: verificata con informativa di versione vecchia', () {
      expect(
        calcolaStatoAccesso(verificato, documento(informativa: 'vecchia')).fase,
        FaseAccesso.senzaConsensi,
      );
    });

    test(
      'S4: verificata con consensi correnti ma senza profilo (profilo.md §2)',
      () {
        final stato = calcolaStatoAccesso(verificato, documento());
        expect(stato.fase, FaseAccesso.profiloDaCompletare);
        expect(stato.errore, isNull);
      },
    );

    test('S4: profilo presente ma non completo', () {
      final stato = calcolaStatoAccesso(
        verificato,
        documento(),
        profiloCompleto(completo: false),
      );
      expect(stato.fase, FaseAccesso.profiloDaCompletare);
    });

    test('S5: consensi correnti e profilo completo', () {
      final stato = calcolaStatoAccesso(
        verificato,
        documento(),
        profiloCompleto(),
      );
      expect(stato.fase, FaseAccesso.attivo);
    });

    test('S3 prevale sul profilo: consensi vecchi con profilo completo', () {
      expect(
        calcolaStatoAccesso(
          verificato,
          documento(informativa: 'vecchia'),
          profiloCompleto(),
        ).fase,
        FaseAccesso.senzaConsensi,
      );
    });
  });

  test('StatoAccesso: uguaglianza per valore', () {
    expect(const StatoAccesso.ospite(), const StatoAccesso.ospite());
    expect(
      const StatoAccesso.caricamento(),
      isNot(const StatoAccesso.ospite()),
    );
  });

  test('UtenteAuth: copyWith e uguaglianza', () {
    expect(nonVerificato.copyWith(emailVerificata: true), verificato);
    expect(verificato.hashCode, verificato.copyWith().hashCode);
  });
}
