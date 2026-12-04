import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/geo/geohash.dart';
import '../models/chat.dart';
import '../models/costanti_eventi.dart';
import '../models/errore_eventi.dart';
import '../models/evento.dart';
import '../models/profilo.dart';
import '../models/riepilogo_chat_evento.dart';
import '../models/segnalazione.dart';
import 'dati_contatti_firestore.dart'
    show
        collezioneChat,
        collezioneSegnalazioni,
        sottocollezioneConversazioni;
import 'errori_firestore.dart';
import 'firebase_repository_profili.dart' show collezioneProfili;
import 'firestore_repository_utenti.dart'
    show collezioneUtenti, convertiDateDaFirestore;
import 'repository_eventi.dart';

/// Collezione degli eventi e sottocollezione dei partecipanti (§5.1, §5.2).
const String collezioneEventi = 'eventi';
const String sottocollezionePartecipanti = 'partecipanti';

/// Canale del log: mai coordinate, geohash, uid, titoli o testi (§7.6).
const String _canale = 'popi.eventi';

// ---------------------------------------------------------------------------
// Mappe pure (si provano senza Firestore)
// ---------------------------------------------------------------------------

/// I campi scelti dall'organizzatore, come si scrivono in `eventi/{id}`
/// (creazione e modifica). [luogo] è il valore Firestore del luogo
/// (`GeoPoint`; nei test una mappa qualsiasi).
Map<String, Object> datiCampiEvento(DatiEvento d, {required Object luogo}) => {
  Evento.campoTitolo: d.titolo,
  Evento.campoDescrizione: d.descrizione,
  Evento.campoConBambini: d.conBambini,
  Evento.campoFasceBambini: d.conBambini ? d.fasceBambini : const <String>[],
  Evento.campoInizio: d.inizio,
  Evento.campoFine: d.fine,
  Evento.campoLuogoNome: d.luogoNome,
  Evento.campoIndirizzo: d.indirizzo,
  Evento.campoComune: d.comune,
  Evento.campoLuogo: luogo,
  Evento.campoGeohash4: d.geohash4,
  Evento.campoMaxPartecipanti: d.maxPartecipanti,
  Evento.campoGratuito: d.gratuito,
  Evento.campoNotaCosto: d.gratuito ? '' : d.notaCosto,
};

/// Il documento completo di un nuovo evento (T1): tutti e soli i campi di
/// §5.1, con l'organizzatore unico partecipante.
Map<String, Object?> datiNuovoEvento({
  required String me,
  required DatiEvento dati,
  required Object luogo,
  required Object oraServer,
}) => {
  Evento.campoOrganizzatore: me,
  ...datiCampiEvento(dati, luogo: luogo),
  Evento.campoLuogoPubblicoConfermato: true,
  Evento.campoNumeroPartecipanti: 1,
  Evento.campoStato: StatoEvento.attivo.codice,
  Evento.campoMotivoAnnullamento: '',
  Evento.campoAnnullatoIl: null,
  Evento.campoCambioImportanteIl: null,
  Evento.campoCreatoIl: oraServer,
  Evento.campoAggiornatoIl: oraServer,
};

/// T4: i campi modificati più `aggiornatoIl` e, se cambiano data, ora,
/// durata o luogo, `cambioImportanteIl` (§3.6).
Map<String, Object> datiModificaEvento({
  required DatiEvento dati,
  required DatiEvento prima,
  required Object luogo,
  required Object oraServer,
}) => {
  ...datiCampiEvento(dati, luogo: luogo),
  Evento.campoAggiornatoIl: oraServer,
  if (dati.cambioImportanteRispetto(prima))
    Evento.campoCambioImportanteIl: oraServer,
};

/// T5: solo stato, motivo e le due date.
Map<String, Object> datiAnnullamento(String motivo, Object oraServer) => {
  Evento.campoStato: StatoEvento.annullato.codice,
  Evento.campoMotivoAnnullamento: motivo,
  Evento.campoAnnullatoIl: oraServer,
  Evento.campoAggiornatoIl: oraServer,
};

/// La partecipazione `partecipanti/{uid}` (§5.2): due soli campi.
Map<String, Object> datiPartecipazione(String uid, Object oraServer) => {
  Partecipazione.campoUid: uid,
  Partecipazione.campoIscrittoIl: oraServer,
};

/// Il documento `chat/evento_{id}` (§5.4), senza ultimo messaggio.
Map<String, Object?> datiChatEvento(String eventoId, Object oraServer) => {
  Chat.campoTipo: TipoChat.evento.codice,
  Chat.campoEvento: eventoId,
  Chat.campoUltimoMessaggio: null,
  Chat.campoCreataIl: oraServer,
};

/// Il mio riepilogo `utenti/{me}/conversazioni/evento_{id}` (§5.4).
Map<String, Object> datiRiepilogoEvento(String eventoId, Object oraServer) => {
  RiepilogoChatEvento.campoTipo: TipoChat.evento.codice,
  RiepilogoChatEvento.campoEvento: eventoId,
  RiepilogoChatEvento.campoLettoFinoA: oraServer,
  RiepilogoChatEvento.campoCreataIl: oraServer,
};

/// Contatore di creazione in `utenti/{me}` (§5.3).
Map<String, Object> datiContatoreEventi({
  required Object giorno,
  required int numero,
  required String idEvento,
  required Object oraServer,
}) => {
  CampiContatoreEventi.campoEventiGiorno: giorno,
  CampiContatoreEventi.campoEventiNelGiorno: numero,
  CampiContatoreEventi.campoUltimoEvento: idEvento,
  'aggiornatoIl': oraServer,
};

/// Converte un documento di Firestore in [Evento] (date e luogo).
Evento? eventoDaFirestore(String id, Map<String, dynamic> dati) {
  final mappa = convertiDateDaFirestore(dati);
  final luogo = mappa[Evento.campoLuogo];
  if (luogo is GeoPoint) {
    mappa[Evento.campoLuogo] = Punto(luogo.latitude, luogo.longitude);
  }
  return Evento.fromMap(id, mappa);
}

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

class _CursoreFirestore extends CursoreEventi {
  const _CursoreFirestore(this.documento);
  final DocumentSnapshot<Map<String, dynamic>> documento;
}

/// Errore interno per uscire da una transazione con un [ErroreEventi]
/// deciso sul telefono (non va tradotto di nuovo).
class _Fermati implements Exception {
  const _Fermati(this.errore);
  final ErroreEventi errore;
}

/// Implementazione di [RepositoryEventi] con Cloud Firestore.
class FirestoreRepositoryEventi implements RepositoryEventi {
  FirestoreRepositoryEventi(
    this._db, {
    this._timeout = CostantiEventi.attesaMassimaAzioni,
    DateTime Function()? orologio,
  }) : _ora = orologio ?? DateTime.now;

  final FirebaseFirestore _db;
  final Duration _timeout;
  final DateTime Function() _ora;

  DocumentReference<Map<String, dynamic>> _evento(String id) =>
      _db.collection(collezioneEventi).doc(id);

  DocumentReference<Map<String, dynamic>> _partecipazione(
    String id,
    String uid,
  ) => _evento(id).collection(sottocollezionePartecipanti).doc(uid);

  DocumentReference<Map<String, dynamic>> _riepilogo(String me, String id) =>
      _db
          .collection(collezioneUtenti)
          .doc(me)
          .collection(sottocollezioneConversazioni)
          .doc(idChatEvento(id));

  static GeoPoint _geo(Punto p) => GeoPoint(p.latitudine, p.longitudine);

  @override
  Future<PaginaEventi> cerca({
    required List<String> celle,
    required DateTime da,
    required DateTime a,
    bool soloGratuiti = false,
    bool? conBambini,
    CursoreEventi? dopo,
  }) async {
    if (celle.isEmpty || celle.length > CostantiEventi.celleMassime) {
      throw ArgumentError.value(celle.length, 'celle', 'da 1 a 30');
    }
    Query<Map<String, dynamic>> q = _db
        .collection(collezioneEventi)
        .where(Evento.campoGeohash4, whereIn: celle)
        .where(Evento.campoStato, isEqualTo: StatoEvento.attivo.codice)
        .where(Evento.campoInizio, isGreaterThanOrEqualTo: Timestamp.fromDate(da))
        .where(Evento.campoInizio, isLessThan: Timestamp.fromDate(a));
    if (soloGratuiti) q = q.where(Evento.campoGratuito, isEqualTo: true);
    if (conBambini != null) {
      q = q.where(Evento.campoConBambini, isEqualTo: conBambini);
    }
    q = q
        .orderBy(Evento.campoInizio)
        .orderBy(FieldPath.documentId)
        .limit(CostantiEventi.paginaEventi);
    if (dopo is _CursoreFirestore) q = q.startAfterDocument(dopo.documento);
    try {
      final s = await q.get().timeout(_timeout);
      return PaginaEventi(
        eventi: [
          for (final d in s.docs) ?eventoDaFirestore(d.id, d.data()),
        ],
        cursore: s.docs.isEmpty ? null : _CursoreFirestore(s.docs.last),
        daCache: s.metadata.isFromCache,
        piena: s.docs.length >= CostantiEventi.paginaEventi,
      );
    } catch (e) {
      throw EccezioneEventi(_traduci('cerca', e));
    }
  }

  Stream<T> _protetto<T>(String operazione, Stream<T> flusso) =>
      flusso.handleError((Object e, StackTrace _) {
        final tradotto = _traduci(operazione, e);
        throw EccezioneEventi(
          tradotto == ErroreEventi.nonPermesso
              ? ErroreEventi.nonDisponibile
              : tradotto,
        );
      });

  @override
  Stream<Evento?> ascoltaEvento(String id) => _protetto(
    'ascoltaEvento',
    _evento(id)
        .snapshots(includeMetadataChanges: true)
        // Un'assenza vista solo nella cache non è affidabile.
        .where((s) => s.exists || !s.metadata.isFromCache)
        .map((s) {
          final dati = s.data();
          return dati == null ? null : eventoDaFirestore(s.id, dati);
        }),
  );

  @override
  Future<Evento?> leggiEvento(String id) async {
    try {
      final s = await _evento(id).get().timeout(_timeout);
      final dati = s.data();
      return dati == null ? null : eventoDaFirestore(s.id, dati);
    } catch (e) {
      final tradotto = _traduci('leggiEvento', e);
      if (tradotto == ErroreEventi.nonPermesso) return null;
      throw EccezioneEventi(tradotto);
    }
  }

  @override
  Stream<Partecipazione?> ascoltaMiaPartecipazione(String me, String id) =>
      _protetto(
        'ascoltaMiaPartecipazione',
        _partecipazione(id, me).snapshots().map((s) {
          final dati = s.data();
          return dati == null
              ? null
              : Partecipazione.fromMap(convertiDateDaFirestore(dati));
        }),
      );

  @override
  Stream<List<Partecipazione>> ascoltaPartecipanti(String id) => _protetto(
    'ascoltaPartecipanti',
    _evento(id)
        .collection(sottocollezionePartecipanti)
        .limit(CostantiEventi.partecipantiMassimo + 5)
        .snapshots()
        .map((s) {
          final lista = [
            for (final d in s.docs)
              ?Partecipazione.fromMap(convertiDateDaFirestore(d.data())),
          ];
          // In ordine d'iscrizione; quelle non ancora confermate in fondo.
          lista.sort((a, b) {
            final x = a.iscrittoIl, y = b.iscrittoIl;
            if (x == null || y == null) {
              return x == null ? (y == null ? 0 : 1) : -1;
            }
            return x.compareTo(y);
          });
          return lista;
        }),
  );

  @override
  Stream<List<RiepilogoChatEvento>> ascoltaMieiRiepiloghi(String me) =>
      _protetto(
        'ascoltaMieiRiepiloghi',
        _db
            .collection(collezioneUtenti)
            .doc(me)
            .collection(sottocollezioneConversazioni)
            .where(RiepilogoChatEvento.campoTipo, isEqualTo: 'evento')
            .limit(CostantiEventi.riepiloghiMassimi)
            .snapshots()
            .map(
              (s) => [
                for (final d in s.docs)
                  ?RiepilogoChatEvento.fromMap(
                    d.id,
                    convertiDateDaFirestore(d.data()),
                  ),
              ],
            ),
      );

  @override
  Future<String> crea(String me, DatiEvento dati) async {
    final riferimento = _db.collection(collezioneEventi).doc();
    final id = riferimento.id;
    await _transazione('crea', (tx) async {
      // 1. Il mio profilo deve essere completo, visibile e non sospeso.
      final profilo = (await tx.get(
        _db.collection(collezioneProfili).doc(me),
      )).data();
      if (profilo == null ||
          profilo[Profilo.campoCompleto] != true ||
          profilo[Profilo.campoVisibile] != true ||
          profilo[Profilo.campoSospeso] != false) {
        throw const _Fermati(ErroreEventi.profiloNonVisibile);
      }
      // 2. Il contatore di oggi (§5.3).
      final utenteRif = _db.collection(collezioneUtenti).doc(me);
      final utente = convertiDateDaFirestore(
        (await tx.get(utenteRif)).data() ?? {},
      );
      final giorno = utente[CampiContatoreEventi.campoEventiGiorno];
      final nel = utente[CampiContatoreEventi.campoEventiNelGiorno];
      final prossimo = contatoreDopoEvento(
        giorno: giorno is DateTime ? giorno : null,
        nelGiorno: nel is int ? nel : null,
        ora: _ora(),
      );
      if (prossimo == null) {
        throw const _Fermati(ErroreEventi.limiteGiornaliero);
      }
      // 3. Le cinque scritture insieme (T1): le regole le controllano con
      //    existsAfter/getAfter.
      final ora = FieldValue.serverTimestamp();
      tx
        ..set(
          riferimento,
          datiNuovoEvento(
            me: me,
            dati: dati,
            luogo: _geo(dati.luogo),
            oraServer: ora,
          ),
        )
        ..set(_partecipazione(id, me), datiPartecipazione(me, ora))
        ..set(
          _db.collection(collezioneChat).doc(idChatEvento(id)),
          datiChatEvento(id, ora),
        )
        ..set(_riepilogo(me, id), datiRiepilogoEvento(id, ora))
        ..update(
          utenteRif,
          datiContatoreEventi(
            giorno: Timestamp.fromDate(prossimo.giorno),
            numero: prossimo.numero,
            idEvento: id,
            oraServer: ora,
          ),
        );
    }, permessoNegato: () => _orarioAlLimite(dati.inizio));
    return id;
  }

  /// Le regole usano l'ora del server: se l'orario è vicino ai limiti
  /// (1 ora / 90 giorni) il rifiuto è quasi certamente per l'orario.
  ErroreEventi _orarioAlLimite(DateTime inizio) {
    final ora = _ora();
    const margine = Duration(minutes: 10);
    final troppoPresto = inizio.isBefore(
      ora.add(CostantiEventi.anticipoMinimo + margine),
    );
    final troppoTardi = inizio.isAfter(
      ora.add(CostantiEventi.anticipoMassimo - margine),
    );
    return troppoPresto || troppoTardi
        ? ErroreEventi.orarioNonValido
        : ErroreEventi.nonPermesso;
  }

  /// Legge l'evento dentro la transazione; `nonDisponibile` se assente o
  /// illeggibile.
  Future<Evento> _leggiInTx(Transaction tx, String id) async {
    final DocumentSnapshot<Map<String, dynamic>> s;
    try {
      s = await tx.get(_evento(id));
    } catch (e) {
      if (classificaErrore(e) == CategoriaErrore.permesso) {
        throw const _Fermati(ErroreEventi.nonDisponibile);
      }
      rethrow;
    }
    final dati = s.data();
    final evento = dati == null ? null : eventoDaFirestore(id, dati);
    if (evento == null) throw const _Fermati(ErroreEventi.nonDisponibile);
    return evento;
  }

  @override
  Future<void> partecipa(String me, String id) => _transazione(
    'partecipa',
    (tx) async {
      final evento = await _leggiInTx(tx, id);
      final mia = await tx.get(_partecipazione(id, me));
      final riepilogo = await tx.get(_riepilogo(me, id));
      if (mia.exists) return; // già iscritto (doppio tocco)
      if (evento.stato != StatoEvento.attivo || evento.iniziato(_ora())) {
        throw const _Fermati(ErroreEventi.nonPiuPossibile);
      }
      // Dopo un'altra transazione concorrente qui si vede il numero nuovo
      // (Firestore ripete la funzione): "l'ultimo posto è appena stato preso".
      if (evento.completo) throw const _Fermati(ErroreEventi.completo);
      final ora = FieldValue.serverTimestamp();
      tx
        ..set(_partecipazione(id, me), datiPartecipazione(me, ora))
        ..update(_evento(id), {
          Evento.campoNumeroPartecipanti: evento.numeroPartecipanti + 1,
        });
      // Un riepilogo rimasto da una vecchia partecipazione (tolta con un
      // blocco) si aggiorna; altrimenti si crea.
      if (riepilogo.exists) {
        tx.update(_riepilogo(me, id), {
          RiepilogoChatEvento.campoLettoFinoA: ora,
        });
      } else {
        tx.set(_riepilogo(me, id), datiRiepilogoEvento(id, ora));
      }
    },
    permessoNegato: () => ErroreEventi.nonPiuPossibile,
  );

  @override
  Future<void> ritirati(String me, String id) => _transazione(
    'ritirati',
    (tx) async {
      final evento = await _leggiInTx(tx, id);
      final mia = await tx.get(_partecipazione(id, me));
      if (evento.organizzatore == me) {
        throw const _Fermati(ErroreEventi.nonPermesso);
      }
      if (!mia.exists) {
        // Non partecipo già più: resta solo da pulire il riepilogo.
        tx.delete(_riepilogo(me, id));
        return;
      }
      if (evento.iniziato(_ora())) {
        throw const _Fermati(ErroreEventi.nonPiuPossibile);
      }
      aggiungiRitiro(tx, me: me, evento: evento);
    },
    permessoNegato: () => ErroreEventi.nonPiuPossibile,
  );

  /// Le scritture di T3 (usate anche dal blocco, T6): cancella la mia
  /// partecipazione e il mio riepilogo, `numeroPartecipanti - 1`.
  void aggiungiRitiro(
    Transaction tx, {
    required String me,
    required Evento evento,
  }) {
    tx
      ..delete(_partecipazione(evento.id, me))
      ..update(_evento(evento.id), {
        Evento.campoNumeroPartecipanti: evento.numeroPartecipanti - 1,
      })
      ..delete(_riepilogo(me, evento.id));
  }

  @override
  Future<void> modifica(String me, String id, DatiEvento dati) => _transazione(
    'modifica',
    (tx) async {
      final evento = await _leggiInTx(tx, id);
      if (evento.organizzatore != me) {
        throw const _Fermati(ErroreEventi.nonPermesso);
      }
      if (evento.stato != StatoEvento.attivo || evento.iniziato(_ora())) {
        throw const _Fermati(ErroreEventi.nonPiuPossibile);
      }
      if (dati.maxPartecipanti < evento.numeroPartecipanti) {
        throw const _Fermati(ErroreEventi.massimoSottoPartecipanti);
      }
      tx.update(
        _evento(id),
        datiModificaEvento(
          dati: dati,
          prima: evento.dati,
          luogo: _geo(dati.luogo),
          oraServer: FieldValue.serverTimestamp(),
        ),
      );
    },
    permessoNegato: () => _orarioAlLimite(dati.inizio),
  );

  @override
  Future<void> annulla(String me, String id, String motivo) => _transazione(
    'annulla',
    (tx) async {
      final evento = await _leggiInTx(tx, id);
      if (evento.organizzatore != me) {
        throw const _Fermati(ErroreEventi.nonPermesso);
      }
      if (evento.stato == StatoEvento.annullato) return; // già annullato
      if (evento.stato != StatoEvento.attivo || evento.finito(_ora())) {
        throw const _Fermati(ErroreEventi.nonPiuPossibile);
      }
      tx.update(
        _evento(id),
        datiAnnullamento(motivo, FieldValue.serverTimestamp()),
      );
    },
    permessoNegato: () => ErroreEventi.nonPiuPossibile,
  );

  @override
  Future<void> segnaLetto(String me, String eventoId) async {
    try {
      // Nessun timeout: offline resta nella coda di Firestore (come
      // l'azzeramento dei non letti della chat 1:1).
      await _riepilogo(me, eventoId).update({
        RiepilogoChatEvento.campoLettoFinoA: FieldValue.serverTimestamp(),
      });
    } catch (e) {
      throw EccezioneEventi(_traduci('segnaLetto', e));
    }
  }

  @override
  Future<void> togliRiepilogo(String me, String eventoId) async {
    try {
      await _riepilogo(me, eventoId).delete().timeout(_timeout);
    } catch (e) {
      throw EccezioneEventi(_traduci('togliRiepilogo', e));
    }
  }

  @override
  Future<void> segnala(
    String me,
    Evento evento,
    MotivoSegnalazione motivo,
    String nota,
  ) async {
    if (!motiviSegnalazioneEvento.contains(motivo)) {
      throw ArgumentError.value(motivo, 'motivo', 'non ammesso per un evento');
    }
    try {
      await _db
          .collection(collezioneSegnalazioni)
          .doc()
          .set(
            Segnalazione.evento(
              autore: me,
              organizzatore: evento.organizzatore,
              motivo: motivo,
              nota: nota,
              eventoId: evento.id,
            ).toMap(FieldValue.serverTimestamp()),
          )
          .timeout(_timeout);
    } catch (e) {
      throw EccezioneEventi(_traduci('segnala', e));
    }
  }

  /// Esegue una transazione con attesa massima [_timeout] (offline fallisce:
  /// nessuna coda). [permessoNegato] decide il codice quando le regole
  /// rifiutano la scrittura.
  Future<void> _transazione(
    String operazione,
    Future<void> Function(Transaction tx) corpo, {
    required ErroreEventi Function() permessoNegato,
  }) async {
    try {
      await _db
          .runTransaction<void>(corpo, timeout: _timeout, maxAttempts: 5)
          .timeout(_timeout);
    } on _Fermati catch (f) {
      registraErroreServizio(_canale, operazione, f, f.errore.name);
      throw EccezioneEventi(f.errore);
    } catch (e) {
      final categoria = classificaErrore(e);
      final tradotto = categoria == CategoriaErrore.permesso
          ? permessoNegato()
          : _traduci(operazione, e);
      if (categoria == CategoriaErrore.permesso) {
        registraErroreServizio(_canale, operazione, e, tradotto.name);
      }
      throw EccezioneEventi(tradotto);
    }
  }

  ErroreEventi _traduci(String operazione, Object errore) {
    final tradotto = switch (classificaErrore(errore)) {
      CategoriaErrore.rete => ErroreEventi.nessunaRete,
      CategoriaErrore.permesso => ErroreEventi.nonPermesso,
      CategoriaErrore.altro => ErroreEventi.sconosciuto,
    };
    registraErroreServizio(_canale, operazione, errore, tradotto.name);
    return tradotto;
  }
}

/// Crea il repository collegato all'istanza Firestore predefinita.
RepositoryEventi creaRepositoryEventiFirestore() =>
    FirestoreRepositoryEventi(FirebaseFirestore.instance);
