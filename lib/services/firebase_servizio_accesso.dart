import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../core/validazione/validatori_accesso.dart';
import '../models/errore_accesso.dart';
import '../models/utente_auth.dart';
import 'servizio_accesso.dart';
import 'traduzione_errori.dart';

/// Implementazione di [ServizioAccesso] con Firebase Authentication.
class FirebaseServizioAccesso implements ServizioAccesso {
  /// [auth] di solito è `FirebaseAuth.instance`; nei test si passa un finto.
  FirebaseServizioAccesso(this._auth, {this._timeout = timeoutOperazioni});

  final FirebaseAuth _auth;
  final Duration _timeout;

  /// Canale interno usato per avvisare chi ascolta dopo [ricaricaUtente]:
  /// su alcune piattaforme `userChanges()` non emette quando cambia solo
  /// `emailVerified`, quindi lo facciamo noi.
  final StreamController<UtenteAuth?> _ricariche =
      StreamController<UtenteAuth?>.broadcast();

  /// Converte il `User` di Firebase nel nostro modello.
  static UtenteAuth? _converti(User? utente) {
    if (utente == null) return null;
    return UtenteAuth(
      uid: utente.uid,
      email: utente.email,
      emailVerificata: utente.emailVerified,
    );
  }

  Future<T> _protetto<T>(String nome, Future<T> Function() operazione) =>
      eseguiProtetto(nome, operazione, timeout: _timeout);

  @override
  UtenteAuth? get utenteCorrente => _converti(_auth.currentUser);

  @override
  Stream<UtenteAuth?> cambiamentiUtente() {
    late final StreamController<UtenteAuth?> controllore;
    StreamSubscription<User?>? daFirebase;
    StreamSubscription<UtenteAuth?>? daRicariche;

    controllore = StreamController<UtenteAuth?>(
      onListen: () {
        // userChanges() emette all'accesso, all'uscita e quando cambia il profilo.
        daFirebase = _auth.userChanges().listen(
              (utente) => controllore.add(_converti(utente)),
              onError: (Object errore, StackTrace traccia) {
                final tradotto = traduciEccezione(errore);
                registraErrore('cambiamentiUtente', errore, traccia, tradotto);
                controllore.addError(EccezioneAccesso(tradotto), traccia);
              },
            );
        daRicariche = _ricariche.stream.listen(controllore.add);
      },
      onCancel: () async {
        await daFirebase?.cancel();
        await daRicariche?.cancel();
      },
    );
    // distinct(): non riemette lo stesso utente due volte di fila.
    return controllore.stream.distinct();
  }

  @override
  Future<UtenteAuth> registra({
    required String email,
    required String password,
  }) async {
    final credenziali = await _protetto(
      'registra',
      () => _auth.createUserWithEmailAndPassword(
        email: pulisciEmail(email),
        password: password,
      ),
    );
    final utente = _converti(credenziali.user);
    if (utente == null) throw const EccezioneAccesso(ErroreAccesso.sconosciuto);
    return utente;
  }

  @override
  Future<void> inviaVerificaEmail() async {
    final utente = _auth.currentUser;
    if (utente == null) throw const EccezioneAccesso(ErroreAccesso.sconosciuto);
    await _protetto('inviaVerificaEmail', () => utente.sendEmailVerification());
  }

  @override
  Future<UtenteAuth?> ricaricaUtente() async {
    final utente = _auth.currentUser;
    if (utente == null) return null;
    try {
      await _protetto('ricaricaUtente', () => utente.reload());
    } on EccezioneAccesso catch (e) {
      // Account eliminato o disattivato mentre l'utente era dentro l'app:
      // si esce e lo stato torna a "ospite" (spec §4, ultima riga).
      if (e.errore == ErroreAccesso.credenzialiErrate ||
          e.errore == ErroreAccesso.accountDisattivato) {
        await esci();
        return null;
      }
      rethrow;
    }
    final aggiornato = _converti(_auth.currentUser);
    _ricariche.add(aggiornato);
    return aggiornato;
  }

  @override
  Future<UtenteAuth> accedi({
    required String email,
    required String password,
  }) async {
    final credenziali = await _protetto(
      'accedi',
      () => _auth.signInWithEmailAndPassword(
        email: pulisciEmail(email),
        password: password,
      ),
    );
    final utente = _converti(credenziali.user);
    if (utente == null) throw const EccezioneAccesso(ErroreAccesso.sconosciuto);
    return utente;
  }

  @override
  Future<void> esci() => _protetto('esci', () => _auth.signOut());

  @override
  Future<void> inviaRecuperoPassword(String email) async {
    try {
      await _protetto(
        'inviaRecuperoPassword',
        () => _auth.sendPasswordResetEmail(email: pulisciEmail(email)),
      );
    } on EccezioneAccesso catch (e) {
      // "Utente non trovato" non è un errore da mostrare: il messaggio deve
      // essere identico che l'account esista o no (spec §3.6).
      if (e.errore == ErroreAccesso.credenzialiErrate) return;
      rethrow;
    }
  }
}

/// Crea il servizio collegato all'istanza Firebase predefinita.
/// Usato da `servizioAccessoProvider` (così i provider non importano Firebase).
ServizioAccesso creaServizioAccessoFirebase() =>
    FirebaseServizioAccesso(FirebaseAuth.instance);
