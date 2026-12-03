// Azioni di accesso esposte alle schermate (contratto 2.4).
//
// Ogni azione ha il suo provider con uno [StatoOperazione]:
//   final stato = ref.watch(accessoProvider);          // inCorso, errore, riuscita
//   final ok = await ref.read(accessoProvider.notifier).accedi(email: e, password: p);
//
// Regole comuni:
// - se l'azione è già in corso, una seconda chiamata viene ignorata e
//   restituisce `false` senza chiamare il servizio (doppio tocco, CA6);
// - gli errori finiscono SOLO in `stato.errore` come [ErroreAccesso]
//   (nessuna eccezione arriva alla schermata);
// - i provider sono `autoDispose`: quando la schermata si chiude lo stato
//   torna iniziale. Se la schermata si chiude a operazione in corso (es. il
//   router cambia pagina dopo la registrazione) l'operazione finisce lo stesso.

import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/errore_accesso.dart';
import '../models/stato_operazione.dart';
import 'citta_provider.dart' show cancellaPreferenzeCitta;
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Base comune: gestisce "in corso", errori e doppio tocco.
abstract class OperazioneAccessoNotifier extends Notifier<StatoOperazione> {
  @override
  StatoOperazione build() => StatoOperazione.iniziale;

  /// Esegue [operazione] aggiornando lo stato. Restituisce `true` se è riuscita.
  Future<bool> esegui(String nome, Future<void> Function() operazione) async {
    if (state.inCorso) return false; // secondo tocco: ignorato
    state = const StatoOperazione(inCorso: true);
    try {
      await operazione();
      if (ref.mounted) state = const StatoOperazione(riuscita: true);
      return true;
    } on EccezioneAccesso catch (e) {
      if (ref.mounted) state = StatoOperazione(errore: e.errore);
      return false;
    } catch (errore, traccia) {
      // Un errore inatteso (un bug): lo registriamo e mostriamo il messaggio generico.
      developer.log(
        '$nome: errore inatteso',
        name: 'popi.accesso',
        error: errore,
        stackTrace: traccia,
      );
      if (ref.mounted) {
        state = const StatoOperazione(errore: ErroreAccesso.sconosciuto);
      }
      return false;
    }
  }

  /// Riporta lo stato a quello iniziale (es. per nascondere un errore).
  void reimposta() => state = StatoOperazione.iniziale;
}

/// Registrazione (autenticazione.md §3.3, passi 3–5).
class RegistrazioneNotifier extends OperazioneAccessoNotifier {
  /// Crea l'account, salva 18+ e consensi, invia l'email di verifica.
  ///
  /// [maggiorenne] e [consensiAccettati] devono essere `true` (la schermata
  /// li convalida prima): se non lo sono non parte nessuna richiesta.
  /// Fallisce solo se la creazione dell'account fallisce: se poi il
  /// salvataggio dei consensi o l'invio dell'email non riescono, l'account
  /// resta creato (l'utente rifarà i consensi in S3 e potrà reinviare l'email).
  Future<bool> registra({
    required String email,
    required String password,
    required bool maggiorenne,
    required bool consensiAccettati,
  }) {
    if (!maggiorenne || !consensiAccettati) return Future.value(false);
    final servizio = ref.read(servizioAccessoProvider);
    final repository = ref.read(repositoryUtentiProvider);
    return esegui('registra', () async {
      final utente = await servizio.registra(email: email, password: password);
      try {
        await repository.salvaConsensi(utente.uid);
      } on EccezioneAccesso catch (e) {
        developer.log(
          'registra: consensi non salvati (${e.errore.name}), verranno richiesti in S3',
          name: 'popi.accesso',
        );
      }
      try {
        await servizio.inviaVerificaEmail();
      } on EccezioneAccesso catch (e) {
        developer.log(
          'registra: email di verifica non inviata (${e.errore.name})',
          name: 'popi.accesso',
        );
      }
    });
  }
}

/// Accesso con email e password (§3.5).
class AccessoNotifier extends OperazioneAccessoNotifier {
  Future<bool> accedi({required String email, required String password}) {
    final servizio = ref.read(servizioAccessoProvider);
    return esegui(
      'accedi',
      () => servizio.accedi(email: email, password: password),
    );
  }
}

/// Uscita dall'account (Verifica email, Consensi, Home).
///
/// P5.0 (citta-ricerca.md §4.3): prima di uscire cancella dal telefono luogo
/// attivo e comuni recenti di questo account (CR8).
class UscitaNotifier extends OperazioneAccessoNotifier {
  Future<bool> esci() {
    final servizio = ref.read(servizioAccessoProvider);
    final uid = ref.read(statoAccessoProvider).uid;
    final preferenze = ref.read(preferenzeLocaliProvider);
    return esegui('esci', () async {
      if (uid != null) await cancellaPreferenzeCitta(preferenze, uid);
      await servizio.esci();
    });
  }
}

/// "Invia di nuovo l'email" nella schermata Verifica email (§3.4).
/// Il conto alla rovescia di 60 secondi è compito della schermata.
class ReinvioVerificaNotifier extends OperazioneAccessoNotifier {
  Future<bool> invia() {
    final servizio = ref.read(servizioAccessoProvider);
    return esegui('inviaVerificaEmail', servizio.inviaVerificaEmail);
  }
}

/// "Ho confermato" nella schermata Verifica email (§3.4).
class RicaricaUtenteNotifier extends OperazioneAccessoNotifier {
  /// Ricarica l'utente. Restituisce `true` se ora l'email risulta verificata
  /// (il router porterà da solo a Consensi o Home); `false` se non è ancora
  /// verificata OPPURE se c'è stato un errore. Per distinguere i due casi:
  /// se `stato.errore != null` è un errore, altrimenti la schermata mostra
  /// "L'email non risulta ancora confermata."
  Future<bool> ricarica() async {
    final servizio = ref.read(servizioAccessoProvider);
    var verificata = false;
    final riuscita = await esegui('ricaricaUtente', () async {
      final utente = await servizio.ricaricaUtente();
      verificata = utente?.emailVerificata ?? false;
    });
    return riuscita && verificata;
  }
}

/// "Invia link" nella schermata Recupero password (§3.6).
/// Se riesce, la schermata mostra sempre lo stesso messaggio.
class RecuperoPasswordNotifier extends OperazioneAccessoNotifier {
  Future<bool> invia(String email) {
    final servizio = ref.read(servizioAccessoProvider);
    return esegui(
      'inviaRecuperoPassword',
      () => servizio.inviaRecuperoPassword(email),
    );
  }
}

/// "Continua" nella schermata Consensi (§3.7).
class ConsensiNotifier extends OperazioneAccessoNotifier {
  /// Salva 18+ e consensi correnti per l'utente autenticato.
  /// [maggiorenne] e [consensiAccettati] devono essere `true`.
  Future<bool> salva({
    required bool maggiorenne,
    required bool consensiAccettati,
  }) {
    if (!maggiorenne || !consensiAccettati) return Future.value(false);
    final servizio = ref.read(servizioAccessoProvider);
    final repository = ref.read(repositoryUtentiProvider);
    return esegui('salvaConsensi', () async {
      final utente = servizio.utenteCorrente;
      if (utente == null) {
        throw const EccezioneAccesso(ErroreAccesso.sconosciuto);
      }
      await repository.salvaConsensi(utente.uid);
    });
  }
}

final registrazioneProvider =
    NotifierProvider.autoDispose<RegistrazioneNotifier, StatoOperazione>(
  RegistrazioneNotifier.new,
);

final accessoProvider =
    NotifierProvider.autoDispose<AccessoNotifier, StatoOperazione>(
  AccessoNotifier.new,
);

final uscitaProvider =
    NotifierProvider.autoDispose<UscitaNotifier, StatoOperazione>(
  UscitaNotifier.new,
);

final reinvioVerificaProvider =
    NotifierProvider.autoDispose<ReinvioVerificaNotifier, StatoOperazione>(
  ReinvioVerificaNotifier.new,
);

final ricaricaUtenteProvider =
    NotifierProvider.autoDispose<RicaricaUtenteNotifier, StatoOperazione>(
  RicaricaUtenteNotifier.new,
);

final recuperoPasswordProvider =
    NotifierProvider.autoDispose<RecuperoPasswordNotifier, StatoOperazione>(
  RecuperoPasswordNotifier.new,
);

final consensiProvider =
    NotifierProvider.autoDispose<ConsensiNotifier, StatoOperazione>(
  ConsensiNotifier.new,
);
