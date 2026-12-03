import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/models/stato_operazione.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/providers/azioni_accesso_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

import 'finti_accesso.dart';
import 'finti_profilo.dart';

void main() {
  late ServizioAccessoFinto servizio;
  late RepositoryUtentiFinto repository;
  late ProviderContainer container;

  setUp(() {
    servizio = ServizioAccessoFinto();
    repository = RepositoryUtentiFinto();
    container = ProviderContainer.test(
      overrides: [
        servizioAccessoProvider.overrideWithValue(servizio),
        repositoryUtentiProvider.overrideWithValue(repository),
        repositoryProfiliProvider.overrideWithValue(RepositoryProfiliFinto()),
      ],
    );
  });

  /// Tiene vivo un provider autoDispose durante il test (come farebbe una schermata).
  void tieniVivo(ProviderListenable<Object?> provider) {
    container.listen(provider, (_, _) {});
  }

  // Lascia scorrere i flussi asincroni (StreamProvider, async*) per qualche giro.
  Future<void> attendiMicrotask() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  /// Attende (al massimo 5 s) che lo stato di accesso raggiunga [fase]: evita
  /// le attese a tempo fisso, instabili quando la macchina è sotto carico.
  Future<void> attendiFase(FaseAccesso fase) async {
    final limite = DateTime.now().add(const Duration(seconds: 5));
    while (container.read(statoAccessoProvider).fase != fase &&
        DateTime.now().isBefore(limite)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
  }

  group('registrazione', () {
    test('crea account, salva i consensi e invia la verifica', () async {
      tieniVivo(registrazioneProvider);
      final ok = await container
          .read(registrazioneProvider.notifier)
          .registra(
            email: ' Papa@Esempio.IT ',
            password: 'Password1',
            maggiorenne: true,
            consensiAccettati: true,
          );
      expect(ok, isTrue);
      expect(container.read(registrazioneProvider).riuscita, isTrue);
      expect(
        repository.documenti['uid-papa@esempio.it']?.consensiCorrenti,
        isTrue,
      );
      expect(servizio.chiamateVerifica, 1);
    });

    test('senza 18+ o consensi non parte nessuna richiesta', () async {
      tieniVivo(registrazioneProvider);
      final notifier = container.read(registrazioneProvider.notifier);
      expect(
        await notifier.registra(
          email: 'a@b.it',
          password: 'Password1',
          maggiorenne: false,
          consensiAccettati: true,
        ),
        isFalse,
      );
      expect(
        await notifier.registra(
          email: 'a@b.it',
          password: 'Password1',
          maggiorenne: true,
          consensiAccettati: false,
        ),
        isFalse,
      );
      expect(servizio.chiamateRegistra, 0);
    });

    test(
      'doppio tocco: una sola chiamata e "in corso" visibile (CA6)',
      () async {
        tieniVivo(registrazioneProvider);
        servizio.attesa = Completer<void>();
        final notifier = container.read(registrazioneProvider.notifier);
        final primo = notifier.registra(
          email: 'a@b.it',
          password: 'Password1',
          maggiorenne: true,
          consensiAccettati: true,
        );
        expect(container.read(registrazioneProvider).inCorso, isTrue);
        final secondo = await notifier.registra(
          email: 'a@b.it',
          password: 'Password1',
          maggiorenne: true,
          consensiAccettati: true,
        );
        expect(secondo, isFalse);
        servizio.attesa!.complete();
        expect(await primo, isTrue);
        expect(servizio.chiamateRegistra, 1);
      },
    );

    test('email già registrata -> errore emailGiaRegistrata (CA4)', () async {
      tieniVivo(registrazioneProvider);
      servizio.account['a@b.it'] = 'Password1';
      final ok = await container
          .read(registrazioneProvider.notifier)
          .registra(
            email: 'a@b.it',
            password: 'Password1',
            maggiorenne: true,
            consensiAccettati: true,
          );
      expect(ok, isFalse);
      expect(
        container.read(registrazioneProvider),
        const StatoOperazione(errore: ErroreAccesso.emailGiaRegistrata),
      );
    });

    test(
      'consensi non salvati: l\'account resta e la registrazione riesce',
      () async {
        tieniVivo(registrazioneProvider);
        repository.prossimoErrore = ErroreAccesso.nessunaRete;
        final ok = await container
            .read(registrazioneProvider.notifier)
            .registra(
              email: 'a@b.it',
              password: 'Password1',
              maggiorenne: true,
              consensiAccettati: true,
            );
        expect(ok, isTrue);
        expect(repository.documenti, isEmpty);
        expect(servizio.chiamateVerifica, 1);
      },
    );
  });

  group('accesso', () {
    test('credenziali errate -> credenzialiErrate', () async {
      tieniVivo(accessoProvider);
      final ok = await container
          .read(accessoProvider.notifier)
          .accedi(email: 'x@y.it', password: 'sbagliata');
      expect(ok, isFalse);
      expect(
        container.read(accessoProvider).errore,
        ErroreAccesso.credenzialiErrate,
      );
    });

    test('senza rete -> nessunaRete', () async {
      tieniVivo(accessoProvider);
      servizio.prossimoErrore = ErroreAccesso.nessunaRete;
      await container
          .read(accessoProvider.notifier)
          .accedi(email: 'x@y.it', password: 'x');
      expect(container.read(accessoProvider).errore, ErroreAccesso.nessunaRete);
    });

    test('reimposta cancella l\'errore', () async {
      tieniVivo(accessoProvider);
      await container
          .read(accessoProvider.notifier)
          .accedi(email: 'x@y.it', password: 'x');
      container.read(accessoProvider.notifier).reimposta();
      expect(container.read(accessoProvider), StatoOperazione.iniziale);
    });
  });

  group('verifica email', () {
    test(
      '"Ho confermato" senza verifica restituisce false senza errore (CA9)',
      () async {
        tieniVivo(ricaricaUtenteProvider);
        await servizio.registra(email: 'a@b.it', password: 'Password1');
        final verificata = await container
            .read(ricaricaUtenteProvider.notifier)
            .ricarica();
        expect(verificata, isFalse);
        expect(container.read(ricaricaUtenteProvider).errore, isNull);
      },
    );

    test('"Ho confermato" dopo la verifica restituisce true', () async {
      tieniVivo(ricaricaUtenteProvider);
      await servizio.registra(email: 'a@b.it', password: 'Password1');
      servizio.emailVerificataSulServer = true;
      expect(
        await container.read(ricaricaUtenteProvider.notifier).ricarica(),
        isTrue,
      );
    });

    test('reinvio della verifica', () async {
      tieniVivo(reinvioVerificaProvider);
      await servizio.registra(email: 'a@b.it', password: 'Password1');
      expect(
        await container.read(reinvioVerificaProvider.notifier).invia(),
        isTrue,
      );
      expect(servizio.chiamateVerifica, 1);
    });
  });

  test('recupero password riesce e passa l\'email al servizio', () async {
    tieniVivo(recuperoPasswordProvider);
    expect(
      await container.read(recuperoPasswordProvider.notifier).invia('a@b.it'),
      isTrue,
    );
    expect(servizio.emailRecupero, ['a@b.it']);
  });

  test('consensi: senza utente fallisce con sconosciuto', () async {
    tieniVivo(consensiProvider);
    final ok = await container
        .read(consensiProvider.notifier)
        .salva(maggiorenne: true, consensiAccettati: true);
    expect(ok, isFalse);
    expect(container.read(consensiProvider).errore, ErroreAccesso.sconosciuto);
  });

  group('statoAccessoProvider con i finti (flusso completo)', () {
    test('registrazione -> S2 -> verifica -> S4 -> uscita -> S1', () async {
      tieniVivo(statoAccessoProvider);
      tieniVivo(registrazioneProvider);
      tieniVivo(ricaricaUtenteProvider);
      tieniVivo(uscitaProvider);
      await attendiFase(FaseAccesso.ospite);
      expect(container.read(statoAccessoProvider).fase, FaseAccesso.ospite);

      await container
          .read(registrazioneProvider.notifier)
          .registra(
            email: 'a@b.it',
            password: 'Password1',
            maggiorenne: true,
            consensiAccettati: true,
          );
      await attendiFase(FaseAccesso.daVerificare);
      expect(
        container.read(statoAccessoProvider).fase,
        FaseAccesso.daVerificare,
      );

      servizio.emailVerificataSulServer = true;
      await container.read(ricaricaUtenteProvider.notifier).ricarica();
      await attendiFase(FaseAccesso.profiloDaCompletare);
      expect(
        container.read(statoAccessoProvider).fase,
        FaseAccesso.profiloDaCompletare,
      );

      await container.read(uscitaProvider.notifier).esci();
      await attendiFase(FaseAccesso.ospite);
      expect(container.read(statoAccessoProvider).fase, FaseAccesso.ospite);
    });

    test(
      'utente verificato senza documento: S3, poi consensi -> S4 (CA20)',
      () async {
        servizio = ServizioAccessoFinto(
          utenteIniziale: const UtenteAuth(
            uid: 'u',
            email: 'a@b.it',
            emailVerificata: true,
          ),
        );
        container = ProviderContainer.test(
          overrides: [
            servizioAccessoProvider.overrideWithValue(servizio),
            repositoryUtentiProvider.overrideWithValue(repository),
            repositoryProfiliProvider.overrideWithValue(
              RepositoryProfiliFinto(),
            ),
          ],
        );
        tieniVivo(statoAccessoProvider);
        tieniVivo(consensiProvider);
        await attendiMicrotask();
        await attendiFase(FaseAccesso.senzaConsensi);
        expect(
          container.read(statoAccessoProvider).fase,
          FaseAccesso.senzaConsensi,
        );

        expect(
          await container
              .read(consensiProvider.notifier)
              .salva(maggiorenne: true, consensiAccettati: true),
          isTrue,
        );
        await attendiFase(FaseAccesso.profiloDaCompletare);
        expect(
          container.read(statoAccessoProvider).fase,
          FaseAccesso.profiloDaCompletare,
        );
      },
    );
  });
}
