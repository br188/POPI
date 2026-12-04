import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/area_ricerca.dart';
import '../models/costanti_vicini.dart';
import '../models/documento_utente.dart';
import '../models/profilo.dart';
import 'firebase_repository_profili.dart'
    show collezioneProfili, eseguiProtettoProfilo;
import 'firestore_repository_utenti.dart'
    show collezioneUtenti, convertiDateDaFirestore;
import 'repository_vicini.dart';

/// Implementazione di [RepositoryVicini] con Cloud Firestore
/// (papa-vicini.md §4.3–4.5, §8.2).
class FirestoreRepositoryVicini implements RepositoryVicini {
  FirestoreRepositoryVicini(
    this._db, {
    this._timeout = CostantiVicini.attesaMassima,
    DateTime Function()? orologio,
  }) : _orologio = orologio ?? DateTime.now;

  final FirebaseFirestore _db;
  final Duration _timeout;

  /// Ora del telefono, per il giorno del contatore dei cambi di area
  /// (sostituibile nei test).
  final DateTime Function() _orologio;

  @override
  Future<PaginaVicini> cercaPagina({
    required List<String> celle,
    required int limite,
    String? dopoUid,
  }) {
    controllaRichiestaPagina(celle: celle, limite: limite);
    // Nel log va solo il nome dell'operazione: mai celle, uid o filtri (§10.3).
    return eseguiProtettoProfilo('cercaVicini', () async {
      // I tre filtri di uguaglianza sono OBBLIGATORI: senza, le regole
      // negano la query (RP28, RV3). `orderBy(documentId)` rende l'ordine
      // stabile per `startAfter`; `limit` ≤ 50 è richiesto dalle regole (RV5).
      Query<Map<String, dynamic>> query = _db
          .collection(collezioneProfili)
          .where(Profilo.campoCompleto, isEqualTo: true)
          .where(Profilo.campoVisibile, isEqualTo: true)
          .where(Profilo.campoSospeso, isEqualTo: false)
          .where(Profilo.campoGeohash, whereIn: celle)
          .orderBy(FieldPath.documentId)
          .limit(limite);
      if (dopoUid != null) query = query.startAfter([dopoUid]);

      // `get()` una tantum: dal server, oppure dalla cache se non c'è rete.
      final istantanea = await query.get();
      final documenti = <({String uid, Profilo profilo})>[];
      for (final doc in istantanea.docs) {
        final profilo = Profilo.fromMap(convertiDateDaFirestore(doc.data()));
        // Doppio controllo sul telefono: un documento della cache potrebbe
        // essere vecchio. Un profilo non visibile non deve mai comparire.
        if (profilo.completo && profilo.visibile && !profilo.sospeso) {
          documenti.add((uid: doc.id, profilo: profilo));
        }
      }
      return PaginaVicini(
        documenti: documenti,
        daCache: istantanea.metadata.isFromCache,
        letti: istantanea.docs.length,
        ultimoUid: istantanea.docs.isEmpty ? null : istantanea.docs.last.id,
      );
    }, timeout: _timeout);
  }

  @override
  Future<Profilo?> leggiProfilo(String uid) {
    return eseguiProtettoProfilo('leggiProfiloVicino', () async {
      try {
        final doc = await _db.collection(collezioneProfili).doc(uid).get();
        final dati = doc.data();
        if (!doc.exists || dati == null) return null;
        return Profilo.fromMap(convertiDateDaFirestore(dati));
      } on FirebaseException catch (e) {
        // Le regole negano il `get` di un profilo nascosto, sospeso o
        // incompleto (RV9): per la scheda significa "non più disponibile".
        if (e.code == 'permission-denied') return null;
        rethrow;
      }
    }, timeout: _timeout);
  }

  @override
  Future<void> impostaAreaRicerca(String uid, String cella) async {
    if (!RegExp(r'^[0-9b-hjkmnp-z]{5}$').hasMatch(cella)) {
      throw ArgumentError.value(cella, 'cella', 'geohash di 5 caratteri');
    }
    // SEC-015: transazione che legge l'area attuale e il contatore dei
    // cambi di oggi. Se l'area è già questa non si scrive nulla; se oggi i
    // cambi sono già 10 si lancia EccezioneLimiteAreaRicerca (fuori da
    // eseguiProtettoProfilo, che altrimenti la tradurrebbe in "sconosciuto").
    var limiteRaggiunto = false;
    await eseguiProtettoProfilo('impostaAreaRicerca', () async {
      final riferimento = _db.collection(collezioneUtenti).doc(uid);
      await _db.runTransaction((tx) async {
        final dati = convertiDateDaFirestore(
          (await tx.get(riferimento)).data() ?? {},
        );
        if (dati[CampiAreaRicerca.campoAreaRicerca] == cella) return;
        final giorno = dati[CampiAreaRicerca.campoAreaGiorno];
        final nel = dati[CampiAreaRicerca.campoAreeNelGiorno];
        final prossimo = contatoreDopoCambioArea(
          giorno: giorno is DateTime ? giorno : null,
          nelGiorno: nel is int ? nel : null,
          ora: _orologio(),
        );
        if (prossimo == null) {
          limiteRaggiunto = true;
          return;
        }
        tx.update(
          riferimento,
          datiAreaRicerca(
            cella: cella,
            giorno: Timestamp.fromDate(prossimo.giorno),
            numero: prossimo.numero,
            oraServer: FieldValue.serverTimestamp(),
          ),
        );
      });
    }, timeout: _timeout);
    if (limiteRaggiunto) throw const EccezioneLimiteAreaRicerca();
  }

  @override
  Future<void> salvaRaggio(String uid, int raggioKm) {
    if (!CostantiVicini.raggiAmmessiKm.contains(raggioKm)) {
      throw ArgumentError.value(raggioKm, 'raggioKm', 'ammessi: 5, 10, 25');
    }
    return eseguiProtettoProfilo('salvaRaggio', () async {
      await _db
          .collection(collezioneUtenti)
          .doc(uid)
          .update(datiRaggio(raggioKm, FieldValue.serverTimestamp()));
    }, timeout: _timeout);
  }
}

/// Controlla i limiti di una pagina: 1–24 celle (vedi
/// [CostantiVicini.celleMassimePerQuery]) e
/// `limit` 1–50 (regole). Lancia [ArgumentError] se non sono rispettati.
/// BUG-014: campo privato di `utenti/{uid}` con il centro dell'area di
/// ricerca dei vicini (cella di 5 caratteri). Si sovrascrive a ogni cambio:
/// resta solo l'ultima area.
const String campoAreaRicerca = CampiAreaRicerca.campoAreaRicerca;

void controllaRichiestaPagina({
  required List<String> celle,
  required int limite,
}) {
  if (celle.isEmpty || celle.length > CostantiVicini.celleMassimePerQuery) {
    throw ArgumentError.value(celle.length, 'celle', 'servono 1–24 celle');
  }
  if (limite < 1 || limite > CostantiVicini.limiteQueryRegole) {
    throw ArgumentError.value(limite, 'limite', 'deve essere 1–50');
  }
}

/// SEC-015: aggiornamento di `utenti/{uid}` per un cambio di area di
/// ricerca: la cella, il contatore dei cambi di oggi ([giorno] = mezzanotte
/// UTC, [numero] = cambi di oggi compreso questo) e `aggiornatoIl`.
Map<String, Object> datiAreaRicerca({
  required String cella,
  required Object giorno,
  required int numero,
  required Object oraServer,
}) => {
  CampiAreaRicerca.campoAreaRicerca: cella,
  CampiAreaRicerca.campoAreaGiorno: giorno,
  CampiAreaRicerca.campoAreeNelGiorno: numero,
  DocumentoUtente.campoAggiornatoIl: oraServer,
};

/// Aggiornamento di `utenti/{uid}` per il raggio: il solo campo `raggioKm`
/// più `aggiornatoIl` = ora del server (le regole lo richiedono, RV11).
Map<String, Object> datiRaggio(int raggioKm, Object oraServer) => {
  DocumentoUtente.campoRaggioKm: raggioKm,
  DocumentoUtente.campoAggiornatoIl: oraServer,
};

/// Crea il repository collegato all'istanza Firestore predefinita.
/// Usato da `repositoryViciniProvider` (così i provider non importano Firebase).
RepositoryVicini creaRepositoryViciniFirestore() =>
    FirestoreRepositoryVicini(FirebaseFirestore.instance);
