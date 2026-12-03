// Finti (fake) del servizio di accesso e del repository utenti.
//
// Servono ai test per non usare Firebase: si passano con
//   ProviderScope(overrides: [
//     servizioAccessoProvider.overrideWithValue(servizio),
//     repositoryUtentiProvider.overrideWithValue(repository),
//   ])
// Anche il tester può importarli da `test/providers/finti_accesso.dart`.

import 'dart:async';

import 'package:popi/models/documento_utente.dart';
import 'package:popi/models/errore_accesso.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/models/versioni_consensi.dart';
import 'package:popi/services/repository_utenti.dart';
import 'package:popi/services/servizio_accesso.dart';

/// Servizio di accesso finto, interamente in memoria.
class ServizioAccessoFinto implements ServizioAccesso {
  ServizioAccessoFinto({UtenteAuth? utenteIniziale}) : _utente = utenteIniziale;

  UtenteAuth? _utente;
  final StreamController<UtenteAuth?> _cambiamenti =
      StreamController<UtenteAuth?>.broadcast();

  /// Account registrati: email -> password.
  final Map<String, String> account = {};

  /// Se impostato, la prossima operazione fallisce con questo errore.
  ErroreAccesso? prossimoErrore;

  /// Se impostato, le operazioni attendono questo completer (per provare "in corso").
  Completer<void>? attesa;

  /// Contatori delle chiamate, per verificare i doppi tocchi.
  int chiamateRegistra = 0;
  int chiamateAccedi = 0;
  int chiamateVerifica = 0;
  int chiamateRicarica = 0;
  int chiamateEsci = 0;
  int chiamateRecupero = 0;
  final List<String> emailRecupero = [];

  /// Simula l'apertura del link di verifica (la prossima ricarica lo vedrà).
  bool emailVerificataSulServer = false;

  Future<void> _prima() async {
    if (attesa != null) await attesa!.future;
    final errore = prossimoErrore;
    if (errore != null) {
      prossimoErrore = null;
      throw EccezioneAccesso(errore);
    }
  }

  void _imposta(UtenteAuth? utente) {
    _utente = utente;
    _cambiamenti.add(utente);
  }

  @override
  Stream<UtenteAuth?> cambiamentiUtente() async* {
    yield _utente;
    yield* _cambiamenti.stream;
  }

  @override
  UtenteAuth? get utenteCorrente => _utente;

  @override
  Future<UtenteAuth> registra({
    required String email,
    required String password,
  }) async {
    chiamateRegistra++;
    await _prima();
    final pulita = email.trim().toLowerCase();
    if (account.containsKey(pulita)) {
      throw const EccezioneAccesso(ErroreAccesso.emailGiaRegistrata);
    }
    account[pulita] = password;
    final utente = UtenteAuth(
      uid: 'uid-$pulita',
      email: pulita,
      emailVerificata: false,
    );
    _imposta(utente);
    return utente;
  }

  @override
  Future<void> inviaVerificaEmail() async {
    chiamateVerifica++;
    await _prima();
  }

  @override
  Future<UtenteAuth?> ricaricaUtente() async {
    chiamateRicarica++;
    await _prima();
    final attuale = _utente;
    if (attuale == null) return null;
    final aggiornato = attuale.copyWith(
      emailVerificata: emailVerificataSulServer,
    );
    _imposta(aggiornato);
    return aggiornato;
  }

  @override
  Future<UtenteAuth> accedi({
    required String email,
    required String password,
  }) async {
    chiamateAccedi++;
    await _prima();
    final pulita = email.trim().toLowerCase();
    if (account[pulita] != password) {
      throw const EccezioneAccesso(ErroreAccesso.credenzialiErrate);
    }
    final utente = UtenteAuth(
      uid: 'uid-$pulita',
      email: pulita,
      emailVerificata: emailVerificataSulServer,
    );
    _imposta(utente);
    return utente;
  }

  @override
  Future<void> esci() async {
    chiamateEsci++;
    await _prima();
    _imposta(null);
  }

  @override
  Future<void> inviaRecuperoPassword(String email) async {
    chiamateRecupero++;
    await _prima();
    emailRecupero.add(email.trim().toLowerCase());
  }
}

/// Repository utenti finto, in memoria.
class RepositoryUtentiFinto implements RepositoryUtenti {
  final Map<String, DocumentoUtente> documenti = {};
  final StreamController<String> _modifiche =
      StreamController<String>.broadcast();

  ErroreAccesso? prossimoErrore;
  int chiamateSalva = 0;

  /// Inserisce direttamente un documento (es. con versioni vecchie).
  void imposta(String uid, DocumentoUtente? documento) {
    if (documento == null) {
      documenti.remove(uid);
    } else {
      documenti[uid] = documento;
    }
    _modifiche.add(uid);
  }

  @override
  Stream<DocumentoUtente?> osservaDocumento(String uid) async* {
    yield documenti[uid];
    yield* _modifiche.stream.where((u) => u == uid).map((u) => documenti[u]);
  }

  @override
  Future<void> salvaConsensi(String uid) async {
    chiamateSalva++;
    final errore = prossimoErrore;
    if (errore != null) {
      prossimoErrore = null;
      throw EccezioneAccesso(errore);
    }
    final adesso = DateTime.now();
    imposta(
      uid,
      documentoCorrente(adesso: adesso, creatoIl: documenti[uid]?.creatoIl),
    );
  }
}

/// Documento con i consensi correnti, comodo nei test.
DocumentoUtente documentoCorrente({
  DateTime? adesso,
  DateTime? creatoIl,
  String informativa = VersioniConsensi.informativa,
  String termini = VersioniConsensi.termini,
}) {
  final data = adesso ?? DateTime.utc(2026, 12, 2, 10);
  return DocumentoUtente(
    maggiorenne: true,
    maggiorenneDichiaratoIl: data,
    informativaVersione: informativa,
    informativaAccettataIl: data,
    terminiVersione: termini,
    terminiAccettatiIl: data,
    creatoIl: creatoIl ?? data,
    aggiornatoIl: data,
  );
}
