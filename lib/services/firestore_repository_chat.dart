import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat.dart';
import '../models/costanti_chat.dart';
import '../models/costanti_contatti.dart';
import '../models/coppia.dart';
import '../models/errore_chat.dart';
import '../models/messaggio.dart';
import '../models/relazione_contatto.dart';
import '../models/riepilogo_conversazione.dart';
import 'dati_contatti_firestore.dart';
import 'errori_firestore.dart';
import 'firestore_repository_contatti.dart' show aggiungiCreazioneChatDiretta;
import 'firestore_repository_utenti.dart'
    show collezioneUtenti, convertiDateDaFirestore;
import 'repository_chat.dart';

/// Canale del log della chat: mai testi né uid (chat.md §9, CM18).
const String _canale = 'popi.chat';

// ---------------------------------------------------------------------------
// Strategie di riepilogo (chat.md §4.2, §6)
// ---------------------------------------------------------------------------

/// Come si aggiornano i riepiloghi quando arriva un messaggio: dipende dal
/// tipo di chat. Il repository resta generico e chiede alla strategia di
/// aggiungere le sue scritture allo STESSO batch del messaggio.
abstract interface class StrategiaRiepilogo {
  void aggiungiAlBatch(
    WriteBatch batch, {
    required Chat chat,
    required String me,
    required String messaggioId,
    required String testo,
    required Object oraServer,
  });
}

/// Chat 1:1: i due riepiloghi privati puntano al nuovo messaggio; quello
/// dell'altro aumenta i non letti di 1 con `FieldValue.increment` (mai un
/// valore letto e riscritto: due messaggi ravvicinati contano 2).
class RiepilogoDiretta implements StrategiaRiepilogo {
  const RiepilogoDiretta(this._db);

  final FirebaseFirestore _db;

  @override
  void aggiungiAlBatch(
    WriteBatch batch, {
    required Chat chat,
    required String me,
    required String messaggioId,
    required String testo,
    required Object oraServer,
  }) {
    for (final membro in chat.membri) {
      batch.update(
        _db
            .collection(collezioneUtenti)
            .doc(membro)
            .collection(sottocollezioneConversazioni)
            .doc(chat.id),
        datiRiepilogoDopoInvio(
          proprietario: membro,
          me: me,
          messaggioId: messaggioId,
          testo: testo,
          oraServer: oraServer,
          incremento: FieldValue.increment(1),
        ),
      );
    }
  }
}

/// Chat dell'evento (eventi.md §5.4, opzione "pallino" di chat.md §6): nello
/// stesso batch del messaggio si aggiorna SOLO `ultimoMessaggio` del
/// documento `chat/evento_{id}` (2 scritture per messaggio, nessuna nei
/// documenti degli altri). Il pallino si calcola sul telefono confrontando
/// `ultimoMessaggio.inviatoIl` con il mio `lettoFinoA`.
class RiepilogoEvento implements StrategiaRiepilogo {
  const RiepilogoEvento(this._db);

  final FirebaseFirestore _db;

  @override
  void aggiungiAlBatch(
    WriteBatch batch, {
    required Chat chat,
    required String me,
    required String messaggioId,
    required String testo,
    required Object oraServer,
  }) {
    batch.update(
      _db.collection(collezioneChat).doc(chat.id),
      datiUltimoMessaggioEvento(
        me: me,
        messaggioId: messaggioId,
        testo: testo,
        oraServer: oraServer,
      ),
    );
  }
}

/// Lunghezza massima della copia del testo in `ultimoMessaggio` della chat
/// dell'evento (caratteri Unicode, come `size()` nelle regole).
const int lunghezzaAnteprimaEvento = 100;

/// I primi [lunghezzaAnteprimaEvento] caratteri Unicode di [testo] (mai a
/// metà di un carattere fuori dal piano base, es. un'emoji).
String anteprimaTesto(String testo) {
  final r = testo.runes;
  return r.length <= lunghezzaAnteprimaEvento
      ? testo
      : String.fromCharCodes(r.take(lunghezzaAnteprimaEvento));
}

/// Mappa pura dell'aggiornamento di `chat/evento_{id}` nel batch di invio.
Map<String, Object> datiUltimoMessaggioEvento({
  required String me,
  required String messaggioId,
  required String testo,
  required Object oraServer,
}) => {
  Chat.campoUltimoMessaggio: {
    UltimoMessaggio.campoId: messaggioId,
    UltimoMessaggio.campoAutore: me,
    UltimoMessaggio.campoTesto: anteprimaTesto(testo),
    UltimoMessaggio.campoInviatoIl: oraServer,
  },
};

/// Mappa pura dell'aggiornamento di un riepilogo nel batch di invio: il
/// mio non cambia i non letti, quello dell'altro riceve [incremento].
Map<String, Object> datiRiepilogoDopoInvio({
  required String proprietario,
  required String me,
  required String messaggioId,
  required String testo,
  required Object oraServer,
  required Object incremento,
}) => {
  RiepilogoConversazione.campoUltimoMessaggio: {
    UltimoMessaggio.campoId: messaggioId,
    UltimoMessaggio.campoAutore: me,
    UltimoMessaggio.campoTesto: testo,
    UltimoMessaggio.campoInviatoIl: oraServer,
  },
  RiepilogoConversazione.campoAggiornataIl: oraServer,
  if (proprietario != me) RiepilogoConversazione.campoNonLetti: incremento,
};

/// Mappa pura del messaggio: tutti e soli i tre campi (§5.2).
Map<String, Object> datiMessaggio({
  required String me,
  required String testo,
  required Object oraServer,
}) => {
  Messaggio.campoAutore: me,
  Messaggio.campoTesto: testo,
  Messaggio.campoInviatoIl: oraServer,
};

// ---------------------------------------------------------------------------
// Repository
// ---------------------------------------------------------------------------

/// Il cursore Firestore: l'ultimo documento della pagina (per `startAfter`).
class _CursoreFirestore extends CursoreMessaggi {
  const _CursoreFirestore(this.documento);
  final DocumentSnapshot<Map<String, dynamic>> documento;
}

/// Implementazione di [RepositoryChat] con Cloud Firestore.
class FirestoreRepositoryChat implements RepositoryChat {
  FirestoreRepositoryChat(
    this._db, {
    Map<TipoChat, StrategiaRiepilogo>? strategie,
    this._timeoutPreparazione = CostantiContatti.attesaMassimaAzioni,
  }) : _strategie =
           strategie ??
           {
             TipoChat.diretta: RiepilogoDiretta(_db),
             TipoChat.evento: RiepilogoEvento(_db),
           };

  final FirebaseFirestore _db;
  final Map<TipoChat, StrategiaRiepilogo> _strategie;
  final Duration _timeoutPreparazione;

  DocumentReference<Map<String, dynamic>> _chat(String chatId) =>
      _db.collection(collezioneChat).doc(chatId);

  CollectionReference<Map<String, dynamic>> _messaggi(String chatId) =>
      _chat(chatId).collection(sottocollezioneMessaggi);

  DocumentReference<Map<String, dynamic>> _riepilogo(
    String me,
    String chatId,
  ) => _db
      .collection(collezioneUtenti)
      .doc(me)
      .collection(sottocollezioneConversazioni)
      .doc(chatId);

  /// Query delle ultime: dal più recente, con l'id come secondo ordine
  /// (stabile per `startAfter`) e `limit` 30 (le regole vogliono ≤ 50).
  Query<Map<String, dynamic>> _query(String chatId) =>
      _messaggi(chatId)
          .orderBy(Messaggio.campoInviatoIl, descending: true)
          .orderBy(FieldPath.documentId, descending: true)
          .limit(CostantiChat.paginaMessaggi);

  PaginaMessaggi _pagina(QuerySnapshot<Map<String, dynamic>> s) {
    final messaggi = <Messaggio>[];
    for (final d in s.docs) {
      final m = Messaggio.fromMap(
        d.id,
        convertiDateDaFirestore(d.data()),
        stato: d.metadata.hasPendingWrites
            ? StatoMessaggio.inInvio
            : StatoMessaggio.inviato,
      );
      if (m != null) messaggi.add(m);
    }
    return PaginaMessaggi(
      messaggi: messaggi,
      cursore: s.docs.isEmpty ? null : _CursoreFirestore(s.docs.last),
      daCache: s.metadata.isFromCache,
    );
  }

  Stream<T> _protetto<T>(String operazione, Stream<T> flusso) =>
      flusso.handleError((Object errore, StackTrace _) {
        throw EccezioneChat(_traduci(operazione, errore));
      });

  @override
  Stream<Chat?> ascoltaChat(String chatId) => _protetto(
    'ascoltaChat',
    _chat(chatId)
        .snapshots(includeMetadataChanges: true)
        // Un'assenza vista solo nella cache non è affidabile.
        .where((s) => s.exists || !s.metadata.isFromCache)
        .map((s) {
          final dati = s.data();
          if (!s.exists || dati == null) return null;
          return Chat.fromMap(s.id, convertiDateDaFirestore(dati));
        }),
  );

  @override
  Stream<PaginaMessaggi> ascoltaUltimi(String chatId) => _protetto(
    'ascoltaUltimi',
    // Con i cambi dei metadati arriva anche il passaggio "in invio" →
    // "inviato" quando il server conferma.
    _query(chatId).snapshots(includeMetadataChanges: true).map(_pagina),
  );

  @override
  Future<PaginaMessaggi> caricaPrecedenti(
    String chatId,
    CursoreMessaggi cursore,
  ) async {
    if (cursore is! _CursoreFirestore) {
      throw ArgumentError.value(cursore, 'cursore', 'cursore non valido');
    }
    try {
      final s = await _query(chatId)
          .startAfterDocument(cursore.documento)
          .get()
          .timeout(CostantiContatti.attesaMassimaAzioni);
      return _pagina(s);
    } catch (errore) {
      throw EccezioneChat(_traduci('caricaPrecedenti', errore));
    }
  }

  @override
  String nuovoIdMessaggio(String chatId) => _messaggi(chatId).doc().id;

  @override
  Future<void> invia({
    required Chat chat,
    required String me,
    required String id,
    required String testo,
  }) async {
    final strategia = _strategie[chat.tipo];
    if (strategia == null) throw StateError('Tipo di chat senza strategia');
    final oraServer = FieldValue.serverTimestamp();
    final batch = _db.batch()
      ..set(
        _messaggi(chat.id).doc(id),
        datiMessaggio(me: me, testo: testo, oraServer: oraServer),
      );
    strategia.aggiungiAlBatch(
      batch,
      chat: chat,
      me: me,
      messaggioId: id,
      testo: testo,
      oraServer: oraServer,
    );
    try {
      // Nessun timeout: offline il batch resta nella coda di Firestore e il
      // messaggio resta "In invio" finché torna la rete (§4.6).
      await batch.commit();
    } catch (errore) {
      throw EccezioneChat(_traduci('invia', errore));
    }
  }

  @override
  Future<void> azzeraNonLetti(String me, String chatId) async {
    try {
      await _riepilogo(
        me,
        chatId,
      ).update({RiepilogoConversazione.campoNonLetti: 0});
    } catch (errore) {
      throw EccezioneChat(_traduci('azzeraNonLetti', errore));
    }
  }

  @override
  Stream<PaginaRiepiloghi> ascoltaRiepiloghi(
    String me, {
    required int limite,
  }) => _protetto(
    'ascoltaRiepiloghi',
    _db
        .collection(collezioneUtenti)
        .doc(me)
        .collection(sottocollezioneConversazioni)
        .orderBy(RiepilogoConversazione.campoAggiornataIl, descending: true)
        .limit(limite)
        .snapshots(includeMetadataChanges: true)
        .map(
          (s) => PaginaRiepiloghi(
            riepiloghi: [
              for (final d in s.docs)
                ?RiepilogoConversazione.fromMap(
                  d.id,
                  convertiDateDaFirestore(d.data()),
                ),
            ],
            daCache: s.metadata.isFromCache,
            piena: s.docs.length >= limite,
          ),
        ),
  );

  @override
  Stream<RiepilogoConversazione?> ascoltaRiepilogo(String me, String chatId) =>
      _protetto(
        'ascoltaRiepilogo',
        _riepilogo(me, chatId).snapshots().map((s) {
          final dati = s.data();
          if (!s.exists || dati == null) return null;
          return RiepilogoConversazione.fromMap(
            s.id,
            convertiDateDaFirestore(dati),
          );
        }),
      );

  @override
  Future<void> preparaDiretta(String me, String altro) async {
    try {
      await _db
          .runTransaction<void>(
            (tx) async {
              final id = idCoppia(me, altro);
              if ((await tx.get(_chat(id))).exists) return;
              final contatto = await tx.get(
                _db.collection(collezioneContatti).doc(id),
              );
              if (contatto.data()?[DocumentoContatto.campoStato] !=
                  StatoContatto.accettata.codice) {
                throw const EccezioneChat(ErroreChat.nonPermesso);
              }
              aggiungiCreazioneChatDiretta(
                tx,
                _db,
                me,
                altro,
                FieldValue.serverTimestamp(),
              );
            },
            timeout: _timeoutPreparazione,
            maxAttempts: 3,
          )
          .timeout(_timeoutPreparazione);
    } on EccezioneChat catch (e) {
      registraErroreServizio(_canale, 'preparaDiretta', e, e.errore.name);
      rethrow;
    } catch (errore) {
      throw EccezioneChat(_traduci('preparaDiretta', errore));
    }
  }

  ErroreChat _traduci(String operazione, Object errore) {
    final tradotto = switch (classificaErrore(errore)) {
      CategoriaErrore.rete => ErroreChat.nessunaRete,
      CategoriaErrore.permesso => ErroreChat.nonPermesso,
      CategoriaErrore.altro => ErroreChat.sconosciuto,
    };
    registraErroreServizio(_canale, operazione, errore, tradotto.name);
    return tradotto;
  }
}

/// Crea il repository collegato all'istanza Firestore predefinita.
RepositoryChat creaRepositoryChatFirestore() =>
    FirestoreRepositoryChat(FirebaseFirestore.instance);
