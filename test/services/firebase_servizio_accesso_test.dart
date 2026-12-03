// Test del servizio di accesso con un FirebaseAuth finto (nessuna rete).

// FirebaseAuthException ha il costruttore @protected: nei test lo usiamo
// per simulare gli errori che Firebase restituirebbe.
// ignore_for_file: invalid_use_of_protected_member

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/services/firebase_servizio_accesso.dart';

class UserFinto extends Fake implements User {
  UserFinto({required this.uid, this.email, this.emailVerified = false});

  @override
  final String uid;
  @override
  final String? email;
  @override
  bool emailVerified;

  Object? erroreReload;
  bool verificaAlProssimoReload = false;
  int verificheInviate = 0;

  @override
  Future<void> reload() async {
    if (erroreReload != null) throw erroreReload!;
    if (verificaAlProssimoReload) emailVerified = true;
  }

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    verificheInviate++;
  }
}

class CredenzialiFinte extends Fake implements UserCredential {
  CredenzialiFinte(this.user);
  @override
  final User? user;
}

class FirebaseAuthFinto extends Fake implements FirebaseAuth {
  User? utente;
  Object? prossimoErrore;
  Completer<void>? blocco;
  final StreamController<User?> cambi = StreamController<User?>.broadcast();

  String? ultimaEmail;
  String? ultimaPassword;
  String? ultimaEmailRecupero;
  int uscite = 0;

  Future<void> _forseErrore() async {
    if (blocco != null) await blocco!.future;
    final e = prossimoErrore;
    if (e != null) {
      prossimoErrore = null;
      throw e;
    }
  }

  @override
  User? get currentUser => utente;

  @override
  Stream<User?> userChanges() => cambi.stream;

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    ultimaEmail = email;
    ultimaPassword = password;
    await _forseErrore();
    utente = UserFinto(uid: 'nuovo', email: email);
    return CredenzialiFinte(utente);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    ultimaEmail = email;
    await _forseErrore();
    utente = UserFinto(uid: 'esistente', email: email, emailVerified: true);
    return CredenzialiFinte(utente);
  }

  @override
  Future<void> signOut() async {
    uscite++;
    utente = null;
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    ultimaEmailRecupero = email;
    await _forseErrore();
  }
}

Matcher fallisceCon(ErroreAccesso errore) =>
    throwsA(isA<EccezioneAccesso>().having((e) => e.errore, 'errore', errore));

void main() {
  late FirebaseAuthFinto auth;
  late FirebaseServizioAccesso servizio;

  setUp(() {
    auth = FirebaseAuthFinto();
    servizio = FirebaseServizioAccesso(
      auth,
      timeout: const Duration(milliseconds: 50),
    );
  });

  group('registra', () {
    test('pulisce l\'email prima di inviarla (CA5)', () async {
      final utente = await servizio.registra(
        email: '  Papa@Esempio.IT ',
        password: 'Password1',
      );
      expect(auth.ultimaEmail, 'papa@esempio.it');
      expect(auth.ultimaPassword, 'Password1');
      expect(utente.email, 'papa@esempio.it');
      expect(utente.emailVerificata, isFalse);
    });

    test('email già registrata -> emailGiaRegistrata', () async {
      auth.prossimoErrore = FirebaseAuthException(code: 'email-already-in-use');
      await expectLater(
        servizio.registra(email: 'a@b.it', password: 'Password1'),
        fallisceCon(ErroreAccesso.emailGiaRegistrata),
      );
    });

    test('nessuna risposta entro il timeout -> nessunaRete', () async {
      auth.blocco = Completer<void>();
      await expectLater(
        servizio.registra(email: 'a@b.it', password: 'Password1'),
        fallisceCon(ErroreAccesso.nessunaRete),
      );
    });
  });

  group('accedi', () {
    test('pulisce l\'email e restituisce l\'utente', () async {
      final utente = await servizio.accedi(
        email: ' A@B.IT',
        password: 'Password1',
      );
      expect(auth.ultimaEmail, 'a@b.it');
      expect(utente.uid, 'esistente');
    });

    test(
      'credenziali errate e utente inesistente danno lo stesso errore',
      () async {
        auth.prossimoErrore = FirebaseAuthException(code: 'wrong-password');
        await expectLater(
          servizio.accedi(email: 'a@b.it', password: 'x'),
          fallisceCon(ErroreAccesso.credenzialiErrate),
        );
        auth.prossimoErrore = FirebaseAuthException(code: 'user-not-found');
        await expectLater(
          servizio.accedi(email: 'a@b.it', password: 'x'),
          fallisceCon(ErroreAccesso.credenzialiErrate),
        );
      },
    );

    test('rete assente -> nessunaRete', () async {
      auth.prossimoErrore = FirebaseAuthException(
        code: 'network-request-failed',
      );
      await expectLater(
        servizio.accedi(email: 'a@b.it', password: 'x'),
        fallisceCon(ErroreAccesso.nessunaRete),
      );
    });
  });

  group('inviaRecuperoPassword', () {
    test('email non registrata: nessun errore (spec §3.6)', () async {
      auth.prossimoErrore = FirebaseAuthException(code: 'user-not-found');
      await servizio.inviaRecuperoPassword(' Nessuno@Esempio.it ');
      expect(auth.ultimaEmailRecupero, 'nessuno@esempio.it');
    });

    test('email non valida: errore mostrato', () async {
      auth.prossimoErrore = FirebaseAuthException(code: 'invalid-email');
      await expectLater(
        servizio.inviaRecuperoPassword('x'),
        fallisceCon(ErroreAccesso.emailNonValida),
      );
    });
  });

  group('verifica email e ricarica', () {
    test('inviaVerificaEmail senza utente -> sconosciuto', () async {
      await expectLater(
        servizio.inviaVerificaEmail(),
        fallisceCon(ErroreAccesso.sconosciuto),
      );
    });

    test('inviaVerificaEmail invia all\'utente corrente', () async {
      final utente = UserFinto(uid: 'u', email: 'a@b.it');
      auth.utente = utente;
      await servizio.inviaVerificaEmail();
      expect(utente.verificheInviate, 1);
    });

    test('ricarica emette l\'utente verificato nel flusso', () async {
      final utente = UserFinto(uid: 'u', email: 'a@b.it')
        ..verificaAlProssimoReload = true;
      auth.utente = utente;

      final emessi = <UtenteAuth?>[];
      final ascolto = servizio.cambiamentiUtente().listen(emessi.add);
      await Future<void>.delayed(Duration.zero);

      final aggiornato = await servizio.ricaricaUtente();
      await Future<void>.delayed(Duration.zero);

      expect(aggiornato?.emailVerificata, isTrue);
      expect(emessi.last?.emailVerificata, isTrue);
      await ascolto.cancel();
    });

    test('account eliminato durante l\'uso: esce e restituisce null', () async {
      auth.utente = UserFinto(uid: 'u', email: 'a@b.it')
        ..erroreReload = FirebaseAuthException(code: 'user-not-found');
      expect(await servizio.ricaricaUtente(), isNull);
      expect(auth.uscite, 1);
    });

    test('ricarica senza rete -> nessunaRete e nessuna uscita', () async {
      auth.utente = UserFinto(uid: 'u', email: 'a@b.it')
        ..erroreReload = FirebaseAuthException(code: 'network-request-failed');
      await expectLater(
        servizio.ricaricaUtente(),
        fallisceCon(ErroreAccesso.nessunaRete),
      );
      expect(auth.uscite, 0);
    });
  });

  test(
    'cambiamentiUtente converte User in UtenteAuth e non ripete duplicati',
    () async {
      final emessi = <UtenteAuth?>[];
      final ascolto = servizio.cambiamentiUtente().listen(emessi.add);
      final utente = UserFinto(uid: 'u', email: 'a@b.it');
      auth.cambi
        ..add(null)
        ..add(utente)
        ..add(utente)
        ..add(null);
      await Future<void>.delayed(Duration.zero);
      expect(emessi, [
        null,
        const UtenteAuth(uid: 'u', email: 'a@b.it', emailVerificata: false),
        null,
      ]);
      await ascolto.cancel();
    },
  );

  test('esci chiama signOut', () async {
    await servizio.esci();
    expect(auth.uscite, 1);
  });
}
