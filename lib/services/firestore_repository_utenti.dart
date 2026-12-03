import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/documento_utente.dart';
import '../models/errore_accesso.dart';
import '../models/versioni_consensi.dart';
import 'repository_utenti.dart';
import 'traduzione_errori.dart';

/// Nome della collezione dei documenti privati degli utenti.
const String collezioneUtenti = 'utenti';

/// Implementazione di [RepositoryUtenti] con Cloud Firestore.
class FirestoreRepositoryUtenti implements RepositoryUtenti {
  /// [db] di solito è `FirebaseFirestore.instance`; nei test si passa un finto.
  FirestoreRepositoryUtenti(this._db, {this._timeout = timeoutOperazioni});

  final FirebaseFirestore _db;
  final Duration _timeout;

  DocumentReference<Map<String, dynamic>> _riferimento(String uid) =>
      _db.collection(collezioneUtenti).doc(uid);

  @override
  Stream<DocumentoUtente?> osservaDocumento(String uid) {
    return _riferimento(uid).snapshots().map<DocumentoUtente?>((istantanea) {
      final dati = istantanea.data();
      if (!istantanea.exists || dati == null) return null;
      return DocumentoUtente.fromMap(convertiDateDaFirestore(dati));
    }).handleError((Object errore, StackTrace traccia) {
      // Traduciamo l'errore e lo rilanciamo nel flusso come EccezioneAccesso.
      final tradotto = traduciEccezione(errore);
      registraErrore('osservaDocumento', errore, traccia, tradotto);
      throw EccezioneAccesso(tradotto);
    });
  }

  @override
  Future<void> salvaConsensi(String uid) {
    return eseguiProtetto('salvaConsensi', () async {
      final riferimento = _riferimento(uid);
      final esistente = await riferimento.get();
      final oraServer = FieldValue.serverTimestamp();
      if (esistente.exists) {
        await riferimento.update(datiAggiornamentoConsensi(oraServer));
      } else {
        await riferimento.set(datiCreazioneUtente(oraServer));
      }
    }, timeout: _timeout);
  }
}

/// Dati per CREARE `utenti/{uid}`: tutti i campi di modello-dati §3, con le
/// date uguali a [oraServer] (in produzione `FieldValue.serverTimestamp()`;
/// le regole verificano che siano uguali a `request.time`).
Map<String, Object> datiCreazioneUtente(Object oraServer) {
  return {
    DocumentoUtente.campoMaggiorenne: true,
    DocumentoUtente.campoMaggiorenneDichiaratoIl: oraServer,
    DocumentoUtente.campoInformativaVersione: VersioniConsensi.informativa,
    DocumentoUtente.campoInformativaAccettataIl: oraServer,
    DocumentoUtente.campoTerminiVersione: VersioniConsensi.termini,
    DocumentoUtente.campoTerminiAccettatiIl: oraServer,
    DocumentoUtente.campoCreatoIl: oraServer,
    DocumentoUtente.campoAggiornatoIl: oraServer,
  };
}

/// Dati per AGGIORNARE i consensi di un documento esistente: tutti i campi
/// tranne `creatoIl`, che resta quello originale (regola R12).
Map<String, Object> datiAggiornamentoConsensi(Object oraServer) {
  return Map.of(datiCreazioneUtente(oraServer))
    ..remove(DocumentoUtente.campoCreatoIl);
}

/// Converte i `Timestamp` di Firestore in `DateTime` così che il modello
/// [DocumentoUtente] resti indipendente da Firebase.
///
/// P5.2: converte anche le date dentro le mappe annidate (es.
/// `ultimoMessaggio.inviatoIl` della chat dell'evento, che serve al pallino
/// "nuovi messaggi"; prima restava un `Timestamp` e il modello lo ignorava).
Map<String, dynamic> convertiDateDaFirestore(Map<String, dynamic> dati) {
  Object? converti(Object? valore) => switch (valore) {
    Timestamp() => valore.toDate(),
    Map() => {
      for (final e in valore.entries) '${e.key}': converti(e.value),
    },
    _ => valore,
  };
  return dati.map((chiave, valore) => MapEntry(chiave, converti(valore)));
}

/// Crea il repository collegato all'istanza Firestore predefinita.
/// Usato da `repositoryUtentiProvider` (così i provider non importano Firebase).
RepositoryUtenti creaRepositoryUtentiFirestore() =>
    FirestoreRepositoryUtenti(FirebaseFirestore.instance);
