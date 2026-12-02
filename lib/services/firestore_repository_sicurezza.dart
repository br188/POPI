import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/blocco.dart';
import '../models/costanti_contatti.dart';
import '../models/coppia.dart';
import '../models/errore_sicurezza.dart';
import '../models/messaggio.dart';
import '../models/relazione_contatto.dart';
import '../models/segnalazione.dart';
import 'dati_contatti_firestore.dart';
import 'errori_firestore.dart';
import 'firestore_repository_utenti.dart' show convertiDateDaFirestore;
import 'repository_sicurezza.dart';

/// Canale del log di blocchi e segnalazioni.
const String _canale = 'popi.sicurezza';

/// Implementazione di [RepositorySicurezza] con Cloud Firestore.
///
/// Blocco, sblocco e segnalazioni sono transazioni: richiedono il server,
/// quindi offline falliscono invece di restare in coda (sicurezza.md §7).
class FirestoreRepositorySicurezza implements RepositorySicurezza {
  FirestoreRepositorySicurezza(
    this._db, {
    this._timeout = CostantiContatti.attesaMassimaAzioni,
  });

  final FirebaseFirestore _db;
  final Duration _timeout;

  DocumentReference<Map<String, dynamic>> _blocco(String da, String a) =>
      _db.collection(collezioneBlocchi).doc(idBlocco(da, a));

  @override
  Future<void> blocca(String me, String altro, String nome) =>
      _esegui('blocca', (tx) async {
        final blocco = _blocco(me, altro);
        // Già bloccato: trattato come riuscito, nessuna scrittura (§4.4, §7).
        if ((await tx.get(blocco)).exists) return;
        final contatto = _db
            .collection(collezioneContatti)
            .doc(idCoppia(me, altro));
        final documento = await tx.get(contatto);
        final stato = documento.data()?[DocumentoContatto.campoStato];
        final oraServer = FieldValue.serverTimestamp();
        // Il contatto aperto si chiude NELLA STESSA scrittura: le regole
        // rifiutano un blocco con il contatto ancora aperto (RB2).
        if (documento.exists &&
            (stato == StatoContatto.inAttesa.codice ||
                stato == StatoContatto.accettata.codice)) {
          tx.update(contatto, datiChiusura(me, oraServer));
        }
        tx.set(
          blocco,
          datiBlocco(me: me, altro: altro, nome: nome, oraServer: oraServer),
        );
      });

  @override
  Future<void> sblocca(String me, String altro) =>
      _esegui('sblocca', (tx) async {
        final blocco = _blocco(me, altro);
        if (!(await tx.get(blocco)).exists) return; // già sbloccato
        tx.delete(blocco);
      });

  Stream<List<Blocco>> _ascolta(String operazione, String campo, String me) =>
      _db
          .collection(collezioneBlocchi)
          .where(campo, isEqualTo: me)
          .snapshots()
          .map(
            (s) => [
              for (final d in s.docs)
                ?Blocco.fromMap(convertiDateDaFirestore(d.data())),
            ],
          )
          .handleError((Object errore, StackTrace _) {
            final tradotto = classificaErrore(errore) == CategoriaErrore.rete
                ? ErroreSicurezza.nessunaRete
                : ErroreSicurezza.sconosciuto;
            registraErroreServizio(_canale, operazione, errore, tradotto.name);
            throw EccezioneSicurezza(tradotto);
          });

  @override
  Stream<List<Blocco>> ascoltaBloccatiDaMe(String me) =>
      _ascolta('ascoltaBloccatiDaMe', Blocco.campoBloccante, me);

  @override
  Stream<List<Blocco>> ascoltaChiMiHaBloccato(String me) =>
      _ascolta('ascoltaChiMiHaBloccato', Blocco.campoBloccato, me);

  @override
  Future<void> segnalaUtente(
    String me,
    String altro,
    MotivoSegnalazione motivo,
    String nota,
  ) => _segnala(
    'segnalaUtente',
    Segnalazione.utente(
      autore: me,
      segnalato: altro,
      motivo: motivo,
      nota: nota,
    ),
  );

  @override
  Future<void> segnalaMessaggio(
    String me,
    String chatId,
    Messaggio messaggio,
    MotivoSegnalazione motivo,
    String nota,
  ) {
    if (motivo == MotivoSegnalazione.profiloFalso) {
      throw ArgumentError.value(
        motivo,
        'motivo',
        'non ammesso per un messaggio',
      );
    }
    return _segnala(
      'segnalaMessaggio',
      Segnalazione.messaggio(
        autore: me,
        segnalato: messaggio.autore,
        motivo: motivo,
        nota: nota,
        chatId: chatId,
        messaggioId: messaggio.id,
        testoMessaggio: messaggio.testo,
      ),
    );
  }

  /// Una sola scrittura in una transazione senza letture: così non va in
  /// coda offline (il pulsante disattivato evita il doppio invio).
  Future<void> _segnala(String operazione, Segnalazione segnalazione) =>
      _esegui(operazione, (tx) async {
        tx.set(
          _db.collection(collezioneSegnalazioni).doc(),
          segnalazione.toMap(FieldValue.serverTimestamp()),
        );
      }, permessoNegato: ErroreSicurezza.nonDisponibile);

  Future<void> _esegui(
    String operazione,
    Future<void> Function(Transaction tx) corpo, {
    ErroreSicurezza permessoNegato = ErroreSicurezza.sconosciuto,
  }) async {
    try {
      await _db
          .runTransaction<void>(corpo, timeout: _timeout, maxAttempts: 3)
          .timeout(_timeout);
    } catch (errore) {
      final tradotto = switch (classificaErrore(errore)) {
        CategoriaErrore.rete => ErroreSicurezza.nessunaRete,
        CategoriaErrore.permesso => permessoNegato,
        CategoriaErrore.altro => ErroreSicurezza.sconosciuto,
      };
      registraErroreServizio(_canale, operazione, errore, tradotto.name);
      throw EccezioneSicurezza(tradotto);
    }
  }
}

/// Crea il repository collegato all'istanza Firestore predefinita.
RepositorySicurezza creaRepositorySicurezzaFirestore() =>
    FirestoreRepositorySicurezza(FirebaseFirestore.instance);
