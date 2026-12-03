import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/bozza_profilo.dart';
import '../models/documento_utente.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import '../models/zona.dart';
import 'firestore_repository_utenti.dart';
import 'repository_profili.dart';
import 'servizio_foto.dart' show fotoPronta;
import 'traduzione_errori.dart' show timeoutOperazioni;

/// Nome della collezione dei profili pubblici.
const String collezioneProfili = 'profili';

/// Campo privato di `utenti/{uid}` aggiunto in M1 (§5.6).
const String campoCittaManuale = 'cittaManuale';

/// Percorso della foto in Storage: sempre questo, mai salvato in Firestore.
String percorsoFoto(String uid) => 'profili/$uid/foto.jpg';

/// Implementazione di [RepositoryProfili] con Cloud Firestore e Cloud Storage.
class FirebaseRepositoryProfili implements RepositoryProfili {
  FirebaseRepositoryProfili(
    this._db,
    this._storage, {
    this._timeout = timeoutOperazioni,
  });

  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final Duration _timeout;

  DocumentReference<Map<String, dynamic>> _profilo(String uid) =>
      _db.collection(collezioneProfili).doc(uid);

  DocumentReference<Map<String, dynamic>> _utente(String uid) =>
      _db.collection(collezioneUtenti).doc(uid);

  @override
  Stream<Profilo?> osservaProfilo(String uid) {
    return _profilo(uid)
        .snapshots(includeMetadataChanges: true)
        // "Assente" letto dalla cache non è affidabile: lo scartiamo e
        // aspettiamo la risposta del server (§2, §6).
        .where((s) => s.exists || !s.metadata.isFromCache)
        .map<Profilo?>((s) {
      final dati = s.data();
      if (!s.exists || dati == null) return null;
      return Profilo.fromMap(convertiDateDaFirestore(dati));
    }).handleError((Object errore, StackTrace traccia) {
      throw EccezioneProfilo(traduciErroreProfilo('osservaProfilo', errore));
    });
  }

  @override
  Future<void> caricaFoto(String uid, Uint8List jpeg) {
    // BUG-009 / SEC-009: si carica solo un JPEG ricodificato senza EXIF
    // (le regole di Storage non possono controllare i byte).
    if (!fotoPronta(jpeg)) {
      developer.log('caricaFoto: byte non validi', name: 'popi.profilo');
      return Future.error(
        const EccezioneProfilo(ErroreProfilo.immagineNonValida),
      );
    }
    return eseguiProtettoProfilo('caricaFoto', () async {
      await _storage.ref(percorsoFoto(uid)).putData(
            jpeg,
            SettableMetadata(contentType: 'image/jpeg'),
          );
    }, timeout: _timeout);
  }

  @override
  Future<void> eliminaFoto(String uid) {
    return eseguiProtettoProfilo('eliminaFoto', () async {
      try {
        await _storage.ref(percorsoFoto(uid)).delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') rethrow; // già assente: va bene
      }
    }, timeout: _timeout);
  }

  @override
  Future<String?> urlFoto(String uid) {
    return eseguiProtettoProfilo('urlFoto', () async {
      try {
        return await _storage.ref(percorsoFoto(uid)).getDownloadURL();
      } on FirebaseException catch (e) {
        if (e.code == 'object-not-found') return null;
        rethrow;
      }
    }, timeout: _timeout);
  }

  @override
  Future<void> creaProfilo(
    String uid,
    DatiProfilo dati, {
    required bool conFoto,
  }) {
    return eseguiProtettoProfilo('creaProfilo', () async {
      final ora = FieldValue.serverTimestamp();
      await _profilo(uid)
          .set(datiCreazioneProfilo(dati, ora, conFoto: conFoto));
    }, timeout: _timeout);
  }

  @override
  Future<void> aggiornaProfilo(
    String uid, {
    required Profilo originale,
    required DatiProfilo nuovi,
    CambioFoto foto = CambioFoto.invariata,
  }) {
    return eseguiProtettoProfilo('aggiornaProfilo', () async {
      final ora = FieldValue.serverTimestamp();
      await _profilo(uid).update(
        datiAggiornamentoProfilo(originale, nuovi, ora, foto: foto),
      );
    }, timeout: _timeout);
  }

  @override
  Future<void> impostaZona(
    String uid,
    Zona zona, {
    required bool mostraQuartiere,
  }) {
    return eseguiProtettoProfilo('impostaZona', () async {
      final ora = FieldValue.serverTimestamp();
      final batch = _db.batch()
        ..update(
          _profilo(uid),
          datiImpostaZona(zona, ora, mostraQuartiere: mostraQuartiere),
        )
        ..update(_utente(uid), datiCittaManuale(zona.manuale, ora));
      await batch.commit();
    }, timeout: _timeout);
  }

  @override
  Future<void> togliZona(String uid) {
    return eseguiProtettoProfilo('togliZona', () async {
      final ora = FieldValue.serverTimestamp();
      final batch = _db.batch()
        ..update(_profilo(uid), datiTogliZona(ora))
        ..update(_utente(uid), {
          campoCittaManuale: FieldValue.delete(),
          DocumentoUtente.campoAggiornatoIl: ora,
        });
      await batch.commit();
    }, timeout: _timeout);
  }
}

/// Mappa per CREARE `profili/{uid}` (§5.5): tutti e soli i 17 campi, con
/// `completo: true`, `sospeso: false` e le date uguali a [oraServer]
/// (in produzione `FieldValue.serverTimestamp()`). Nessuna coordinata.
/// P5.0: il profilo nasce SENZA zona di casa (citta-ricerca.md §6.1, RR1):
/// città, paese, geohash, quartiere e `zonaCambiataIl` sono `null`.
Map<String, Object?> datiCreazioneProfilo(
  DatiProfilo dati,
  Object oraServer, {
  required bool conFoto,
}) {
  return {
    Profilo.campoNomeVisualizzato: dati.nomeVisualizzato,
    Profilo.campoFotoAggiornataIl: conFoto ? oraServer : null,
    Profilo.campoPresentazione: dati.presentazione,
    Profilo.campoInteressi: List<String>.of(dati.interessi),
    Profilo.campoFigliNumero: dati.figliNumero,
    Profilo.campoFigliFasce: List<String>.of(dati.figliFasce),
    Profilo.campoCitta: null,
    Profilo.campoQuartiere: null,
    Profilo.campoPaese: null,
    Profilo.campoGeohash: null,
    Profilo.campoVisibile: dati.visibile,
    Profilo.campoSospeso: false,
    Profilo.campoCompleto: true,
    Profilo.campoCreatoIl: oraServer,
    Profilo.campoAggiornatoIl: oraServer,
    Profilo.campoIdentitaCambiataIl: oraServer,
    Profilo.campoZonaCambiataIl: null,
  };
}

/// Aggiornamento di `profili/{uid}` che IMPOSTA o CAMBIA la zona di casa
/// (citta-ricerca.md §6.1, RR4): i tre campi, il quartiere (solo se la zona
/// viene dalla posizione e [mostraQuartiere] è acceso), `zonaCambiataIl` e
/// `aggiornatoIl` all'ora del server. `identitaCambiataIl` non si tocca (RR9).
Map<String, Object?> datiImpostaZona(
  Zona zona,
  Object oraServer, {
  required bool mostraQuartiere,
}) =>
    {
      Profilo.campoCitta: zona.citta,
      Profilo.campoPaese: zona.paese,
      Profilo.campoGeohash: zona.geohash,
      Profilo.campoQuartiere:
          !zona.manuale && mostraQuartiere ? zona.quartiere : null,
      Profilo.campoZonaCambiataIl: oraServer,
      Profilo.campoAggiornatoIl: oraServer,
    };

/// Aggiornamento di `profili/{uid}` che TOGLIE la zona di casa (RR6): tutti
/// i campi della zona a `null`, `zonaCambiataIl` invariato (così togliere e
/// rimettere non aggira le 24 ore).
Map<String, Object?> datiTogliZona(Object oraServer) => {
      Profilo.campoCitta: null,
      Profilo.campoPaese: null,
      Profilo.campoGeohash: null,
      Profilo.campoQuartiere: null,
      Profilo.campoAggiornatoIl: oraServer,
    };

/// `true` se tra [originale] e [nuovi] cambia il nome: è il cambio soggetto
/// al limite di 24 ore (§7.8). Da P5.0 la zona ha un limite suo
/// (`zonaCambiataIl`) e non passa da qui.
bool identitaCambiata(Profilo originale, DatiProfilo nuovi) =>
    originale.nomeVisualizzato != nuovi.nomeVisualizzato;

bool _listeUguali(List<String> a, List<String> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Mappa per AGGIORNARE il profilo: solo i campi cambiati, più
/// `aggiornatoIl` e, se cambia il nome, `identitaCambiataIl`.
/// Restituisce solo `aggiornatoIl` se non cambia nulla (chi chiama deve
/// evitarlo: vedi [modificheProfilo]).
Map<String, Object?> datiAggiornamentoProfilo(
  Profilo originale,
  DatiProfilo nuovi,
  Object oraServer, {
  CambioFoto foto = CambioFoto.invariata,
}) {
  final mappa = modificheProfilo(originale, nuovi, foto: foto)
      .map((campo, valore) => MapEntry(
            campo,
            campo == Profilo.campoFotoAggiornataIl && valore == true
                ? oraServer
                : valore,
          ));
  mappa[Profilo.campoAggiornatoIl] = oraServer;
  if (identitaCambiata(originale, nuovi)) {
    mappa[Profilo.campoIdentitaCambiataIl] = oraServer;
  }
  return mappa;
}

/// Campi cambiati tra [originale] e [nuovi] (senza date). Per la foto il
/// valore è `true` (nuova: diventerà l'ora del server) o `null` (rimossa).
/// Mappa vuota = nessun cambiamento.
Map<String, Object?> modificheProfilo(
  Profilo originale,
  DatiProfilo nuovi, {
  CambioFoto foto = CambioFoto.invariata,
}) {
  final m = <String, Object?>{};
  void se(bool cambiato, String campo, Object? valore) {
    if (cambiato) m[campo] = valore;
  }

  se(originale.nomeVisualizzato != nuovi.nomeVisualizzato,
      Profilo.campoNomeVisualizzato, nuovi.nomeVisualizzato);
  se(originale.presentazione != nuovi.presentazione,
      Profilo.campoPresentazione, nuovi.presentazione);
  se(!_listeUguali(originale.interessi, nuovi.interessi),
      Profilo.campoInteressi, List<String>.of(nuovi.interessi));
  se(originale.figliNumero != nuovi.figliNumero, Profilo.campoFigliNumero,
      nuovi.figliNumero);
  se(!_listeUguali(originale.figliFasce, nuovi.figliFasce),
      Profilo.campoFigliFasce, List<String>.of(nuovi.figliFasce));
  se(originale.visibile != nuovi.visibile, Profilo.campoVisibile,
      nuovi.visibile);
  switch (foto) {
    case CambioFoto.nuova:
      m[Profilo.campoFotoAggiornataIl] = true;
    case CambioFoto.rimossa:
      if (originale.haFoto) m[Profilo.campoFotoAggiornataIl] = null;
    case CambioFoto.invariata:
      break;
  }
  return m;
}

/// Aggiornamento di `utenti/{uid}` con il solo campo privato di M1 (le
/// regole richiedono anche `aggiornatoIl` = ora del server).
Map<String, Object> datiCittaManuale(bool cittaManuale, Object oraServer) => {
      campoCittaManuale: cittaManuale,
      DocumentoUtente.campoAggiornatoIl: oraServer,
    };

/// Traduce un errore tecnico in [ErroreProfilo] e lo registra nel log
/// (solo codice e plugin, mai dati personali).
ErroreProfilo traduciErroreProfilo(String operazione, Object errore) {
  final ErroreProfilo tradotto;
  if (errore is EccezioneProfilo) {
    tradotto = errore.errore;
  } else if (errore is TimeoutException) {
    tradotto = ErroreProfilo.nessunaRete;
  } else if (errore is FirebaseException) {
    tradotto = switch (errore.code) {
      'unavailable' ||
      'network-request-failed' ||
      'deadline-exceeded' ||
      'retry-limit-exceeded' =>
        ErroreProfilo.nessunaRete,
      _ => ErroreProfilo.sconosciuto,
    };
  } else {
    tradotto = ErroreProfilo.sconosciuto;
  }
  final dettaglio = switch (errore) {
    FirebaseException(:final plugin, :final code) => '$plugin/$code',
    TimeoutException() => 'timeout',
    _ => errore.runtimeType.toString(),
  };
  developer.log('$operazione fallita: $dettaglio -> ${tradotto.name}',
      name: 'popi.profilo');
  return tradotto;
}

/// Come `eseguiProtetto` di M0, ma con [EccezioneProfilo]: timeout di 15 s,
/// errori registrati e tradotti; nessun codice Firebase esce da qui.
Future<T> eseguiProtettoProfilo<T>(
  String operazione,
  Future<T> Function() corpo, {
  Duration timeout = timeoutOperazioni,
}) async {
  try {
    return await corpo().timeout(timeout);
  } catch (errore) {
    throw EccezioneProfilo(traduciErroreProfilo(operazione, errore));
  }
}

/// Crea il repository collegato alle istanze predefinite di Firestore e Storage.
RepositoryProfili creaRepositoryProfiliFirebase() => FirebaseRepositoryProfili(
      FirebaseFirestore.instance,
      FirebaseStorage.instance,
    );
