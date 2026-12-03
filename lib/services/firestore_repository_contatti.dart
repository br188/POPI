import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/costanti_contatti.dart';
import '../models/coppia.dart';
import '../models/errore_contatti.dart';
import '../models/profilo.dart';
import '../models/relazione_contatto.dart';
import 'dati_contatti_firestore.dart';
import 'errori_firestore.dart';
import 'firebase_repository_profili.dart' show collezioneProfili;
import 'firestore_repository_utenti.dart'
    show collezioneUtenti, convertiDateDaFirestore;
import 'repository_contatti.dart';

/// Canale del log dei contatti.
const String _canale = 'popi.contatti';

/// Implementazione di [RepositoryContatti] con Cloud Firestore.
///
/// Ogni azione è una TRANSAZIONE: legge lo stato attuale (per dare l'errore
/// giusto: richiesta incrociata, non più valida, attesa...) e scrive tutto
/// insieme. Le transazioni richiedono il server: offline falliscono invece
/// di restare in coda, come chiede contatti.md §8.
class FirestoreRepositoryContatti implements RepositoryContatti {
  FirestoreRepositoryContatti(
    this._db, {
    DateTime Function()? orologio,
    this._timeout = CostantiContatti.attesaMassimaAzioni,
  }) : _ora = orologio ?? DateTime.now;

  final FirebaseFirestore _db;
  final DateTime Function() _ora;
  final Duration _timeout;

  DocumentReference<Map<String, dynamic>> _contatto(String me, String altro) =>
      _db.collection(collezioneContatti).doc(idCoppia(me, altro));

  // ---------------------------------------------------------------------------
  // Ascolto
  // ---------------------------------------------------------------------------

  /// Converte un documento. Le date in attesa del server (scrittura appena
  /// fatta) valgono `null` finché il server non le assegna.
  static DocumentoContatto? _documento(
    DocumentSnapshot<Map<String, dynamic>> s,
  ) {
    final dati = s.data();
    if (!s.exists || dati == null) return null;
    return DocumentoContatto.fromMap(s.id, convertiDateDaFirestore(dati));
  }

  Stream<T> _protetto<T>(String operazione, Stream<T> flusso) =>
      flusso.handleError((Object errore, StackTrace _) {
        throw EccezioneContatti(_traduci(operazione, errore));
      });

  Stream<List<DocumentoContatto>> _elenco(
    String operazione,
    Query<Map<String, dynamic>> query,
  ) => _protetto(
    operazione,
    query.snapshots().map((s) => [for (final d in s.docs) ?_documento(d)]),
  );

  @override
  Stream<DocumentoContatto?> ascoltaRelazione(String me, String altro) =>
      _protetto(
        'ascoltaRelazione',
        _contatto(me, altro).snapshots().map(_documento),
      );

  @override
  Stream<List<DocumentoContatto>> ascoltaRicevute(String me) => _elenco(
    'ascoltaRicevute',
    _db
        .collection(collezioneContatti)
        .where(DocumentoContatto.campoDestinatario, isEqualTo: me)
        .where(
          DocumentoContatto.campoStato,
          isEqualTo: StatoContatto.inAttesa.codice,
        )
        .orderBy(DocumentoContatto.campoCreataIl, descending: true),
  );

  @override
  Stream<List<DocumentoContatto>> ascoltaInviate(String me) => _elenco(
    'ascoltaInviate',
    _db
        .collection(collezioneContatti)
        .where(DocumentoContatto.campoMittente, isEqualTo: me)
        .where(
          DocumentoContatto.campoStato,
          isEqualTo: StatoContatto.inAttesa.codice,
        )
        .orderBy(DocumentoContatto.campoCreataIl, descending: true),
  );

  @override
  Stream<List<DocumentoContatto>> ascoltaContatti(String me) => _elenco(
    'ascoltaContatti',
    _db
        .collection(collezioneContatti)
        .where(DocumentoContatto.campoMembri, arrayContains: me)
        .where(
          DocumentoContatto.campoStato,
          isEqualTo: StatoContatto.accettata.codice,
        ),
  );

  // ---------------------------------------------------------------------------
  // Azioni
  // ---------------------------------------------------------------------------

  @override
  Future<void> chiedi(String me, String altro, String saluto) {
    // Se le regole negano dopo aver visto una relazione chiusa, la causa più
    // probabile è l'attesa non ancora finita (orologio del telefono avanti).
    var eraChiusa = false;
    return _esegui(
      'chiedi',
      permessoNegato: () => eraChiusa
          ? ErroreContatti.attesaInCorso
          : ErroreContatti.nonDisponibile,
      corpo: (tx) async {
        final ora = _ora();
        // 1. Il profilo dell'altro deve essere leggibile e disponibile
        //    (se nascosto, sospeso o con un blocco le regole negano il get).
        final profilo = await tx.get(
          _db.collection(collezioneProfili).doc(altro),
        );
        final dati = profilo.data();
        if (!profilo.exists ||
            dati == null ||
            dati[Profilo.campoCompleto] != true ||
            dati[Profilo.campoVisibile] != true ||
            dati[Profilo.campoSospeso] != false) {
          throw const EccezioneContatti(ErroreContatti.nonDisponibile);
        }
        // 2. Lo stato attuale della coppia.
        final riferimento = _contatto(me, altro);
        final attuale = _documento(await tx.get(riferimento));
        if (attuale != null) {
          switch (attuale.stato) {
            case StatoContatto.inAttesa:
              if (attuale.mittente == me) return false; // già inviata
              throw const EccezioneContatti(ErroreContatti.richiestaIncrociata);
            case StatoContatto.accettata:
              throw const EccezioneContatti(ErroreContatti.nonPiuValida);
            case StatoContatto.chiusa:
              eraChiusa = true;
              if (!puoRiaprire(attuale, me, ora).puo) {
                throw const EccezioneContatti(ErroreContatti.attesaInCorso);
              }
          }
        }
        // 3. Il contatore giornaliero (§5.2).
        final utente = await tx.get(_db.collection(collezioneUtenti).doc(me));
        final datiUtente = convertiDateDaFirestore(utente.data() ?? {});
        final prossimo = contatoreDopoRichiesta(
          giorno: datiUtente['richiesteGiorno'] is DateTime
              ? datiUtente['richiesteGiorno'] as DateTime
              : null,
          nelGiorno: datiUtente['richiesteNelGiorno'] is int
              ? datiUtente['richiesteNelGiorno'] as int
              : null,
          ora: ora,
        );
        if (prossimo == null) {
          throw const EccezioneContatti(ErroreContatti.limiteGiornaliero);
        }
        // 4. Le due scritture insieme (le regole controllano con getAfter).
        final oraServer = FieldValue.serverTimestamp();
        tx.set(
          riferimento,
          datiNuovaRichiesta(
            me: me,
            altro: altro,
            saluto: saluto,
            oraServer: oraServer,
          ),
        );
        tx.update(
          _db.collection(collezioneUtenti).doc(me),
          datiContatore(
            giorno: Timestamp.fromDate(prossimo.giorno),
            numero: prossimo.numero,
            idRichiesta: riferimento.id,
            oraServer: oraServer,
          ),
        );
        return true;
      },
    );
  }

  @override
  Future<void> accetta(String me, String altro) => _esegui(
    'accetta',
    permessoNegato: () => ErroreContatti.nonPiuValida,
    corpo: (tx) async {
      final riferimento = _contatto(me, altro);
      final attuale = _documento(await tx.get(riferimento));
      _richiedi(
        attuale,
        (d) => d.stato == StatoContatto.inAttesa && d.destinatario == me,
      );
      final chat = _db.collection(collezioneChat).doc(riferimento.id);
      final chatEsiste = (await tx.get(chat)).exists;
      final oraServer = FieldValue.serverTimestamp();
      tx.update(riferimento, datiAccettazione(oraServer));
      if (!chatEsiste) {
        aggiungiCreazioneChatDiretta(tx, _db, me, altro, oraServer);
      }
      return true;
    },
  );

  @override
  Future<void> rifiuta(String me, String altro) => _chiudi(
    'rifiuta',
    me,
    altro,
    (d) => d.stato == StatoContatto.inAttesa && d.destinatario == me,
  );

  @override
  Future<void> ritira(String me, String altro) => _chiudi(
    'ritira',
    me,
    altro,
    (d) => d.stato == StatoContatto.inAttesa && d.mittente == me,
  );

  @override
  Future<void> rimuovi(String me, String altro) =>
      _chiudi('rimuovi', me, altro, (d) => d.stato == StatoContatto.accettata);

  Future<void> _chiudi(
    String operazione,
    String me,
    String altro,
    bool Function(DocumentoContatto) ammesso,
  ) => _esegui(
    operazione,
    permessoNegato: () => ErroreContatti.nonPiuValida,
    corpo: (tx) async {
      final riferimento = _contatto(me, altro);
      _richiedi(_documento(await tx.get(riferimento)), ammesso);
      tx.update(riferimento, datiChiusura(me, FieldValue.serverTimestamp()));
      return true;
    },
  );

  /// Il documento deve esistere e trovarsi nello stato atteso, altrimenti
  /// "Questa richiesta non è più valida."
  void _richiedi(
    DocumentoContatto? documento,
    bool Function(DocumentoContatto) ammesso,
  ) {
    if (documento == null || !ammesso(documento)) {
      throw const EccezioneContatti(ErroreContatti.nonPiuValida);
    }
  }

  /// Esegue una transazione con l'attesa massima di 10 s e traduce gli
  /// errori. [corpo] restituisce `false` se non c'era nulla da scrivere.
  Future<void> _esegui(
    String operazione, {
    required ErroreContatti Function() permessoNegato,
    required Future<bool> Function(Transaction tx) corpo,
  }) async {
    try {
      await _db
          .runTransaction<bool>(corpo, timeout: _timeout, maxAttempts: 3)
          .timeout(_timeout);
    } on EccezioneContatti catch (e) {
      // Errori "di stato" decisi da noi: nel log solo il codice.
      registraErroreServizio(_canale, operazione, e, e.errore.name);
      rethrow;
    } catch (errore) {
      final tradotto = switch (classificaErrore(errore)) {
        CategoriaErrore.rete => ErroreContatti.nessunaRete,
        CategoriaErrore.permesso => permessoNegato(),
        CategoriaErrore.altro => ErroreContatti.sconosciuto,
      };
      registraErroreServizio(_canale, operazione, errore, tradotto.name);
      throw EccezioneContatti(tradotto);
    }
  }

  ErroreContatti _traduci(String operazione, Object errore) {
    final tradotto = switch (classificaErrore(errore)) {
      CategoriaErrore.rete => ErroreContatti.nessunaRete,
      _ => ErroreContatti.sconosciuto,
    };
    registraErroreServizio(_canale, operazione, errore, tradotto.name);
    return tradotto;
  }
}

/// Aggiunge a una transazione la creazione della chat 1:1 tra [uidA] e
/// [uidB] con i due riepiloghi vuoti (chat.md §4.1, RM13): le tre scritture
/// devono stare insieme, altrimenti le regole le rifiutano.
void aggiungiCreazioneChatDiretta(
  Transaction tx,
  FirebaseFirestore db,
  String uidA,
  String uidB,
  Object oraServer,
) {
  final id = idCoppia(uidA, uidB);
  tx.set(
    db.collection(collezioneChat).doc(id),
    datiChatDiretta(uidA: uidA, uidB: uidB, oraServer: oraServer),
  );
  for (final (proprietario, altro) in [(uidA, uidB), (uidB, uidA)]) {
    tx.set(
      db
          .collection(collezioneUtenti)
          .doc(proprietario)
          .collection(sottocollezioneConversazioni)
          .doc(id),
      datiRiepilogoNuovo(altro: altro, oraServer: oraServer),
    );
  }
}

/// Crea il repository collegato all'istanza Firestore predefinita.
RepositoryContatti creaRepositoryContattiFirestore() =>
    FirestoreRepositoryContatti(FirebaseFirestore.instance);
