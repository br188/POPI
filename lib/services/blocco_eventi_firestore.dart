// Effetti di un blocco sugli eventi (T6, eventi.md §5.5 e §7.5).
//
// Quando blocco un papà:
// - dagli eventi FUTURI che lui organizza e a cui partecipo, mi ritiro (T3);
// - dagli eventi FUTURI che organizzo io e a cui lui partecipa, lo tolgo
//   (cancello `partecipanti/{lui}` e `numeroPartecipanti - 1`). Il suo
//   riepilogo resta: lo pulisce il suo telefono quando scopre di non
//   partecipare più.
//
// Le regole consentono di togliere un altro partecipante SOLO se esiste il
// blocco `blocchi/{me}_{lui}` dopo la scrittura (RE24): per questo i primi
// eventi viaggiano nella stessa transazione del blocco e gli altri subito
// dopo, a gruppi di [CostantiEventi.eventiPerBloccoInUnBatch].

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/costanti_eventi.dart';
import '../models/evento.dart';
import 'dati_contatti_firestore.dart' show sottocollezioneConversazioni;
import 'firestore_repository_eventi.dart';
import 'firestore_repository_utenti.dart' show collezioneUtenti;

/// Un evento toccato dal blocco.
class EventoDaSistemare {
  const EventoDaSistemare(this.id, {required this.organizzoIo});

  final String id;

  /// `true`: tolgo lui dal mio evento; `false`: mi ritiro dal suo.
  final bool organizzoIo;
}

/// Effetti del blocco sugli eventi, con Firestore.
class EffettiBloccoEventi {
  const EffettiBloccoEventi(this._db, {DateTime Function()? orologio})
    : _ora = orologio;

  final FirebaseFirestore _db;
  final DateTime Function()? _ora;

  DateTime get _adesso => (_ora ?? DateTime.now)();

  DocumentReference<Map<String, dynamic>> _evento(String id) =>
      _db.collection(collezioneEventi).doc(id);

  DocumentReference<Map<String, dynamic>> _partecipazione(
    String id,
    String uid,
  ) => _evento(id).collection(sottocollezionePartecipanti).doc(uid);

  /// Un evento che inizia entro il margine non si tocca: le regole
  /// rifiuterebbero il ritiro e con lui l'intero blocco.
  bool _futuro(Evento e) =>
      e.inizio.isAfter(_adesso.add(CostantiEventi.margineBlocco));

  /// Trova gli eventi da sistemare (letture normali, prima della
  /// transazione): parte dai miei riepiloghi di tipo `evento`, che esistono
  /// esattamente per gli eventi a cui partecipo o che organizzo.
  Future<List<EventoDaSistemare>> trova(String me, String altro) async {
    final riepiloghi = await _db
        .collection(collezioneUtenti)
        .doc(me)
        .collection(sottocollezioneConversazioni)
        .where('tipo', isEqualTo: 'evento')
        .limit(CostantiEventi.riepiloghiMassimi)
        .get();
    final risultato = <EventoDaSistemare>[];
    for (final r in riepiloghi.docs) {
      final id = r.data()['evento'];
      if (id is! String) continue;
      final Evento? evento;
      try {
        final s = await _evento(id).get();
        final dati = s.data();
        evento = dati == null ? null : eventoDaFirestore(id, dati);
      } on FirebaseException {
        continue; // evento non leggibile (es. già bloccato da lui): salto
      }
      if (evento == null || !_futuro(evento)) continue;
      if (evento.organizzatore == altro) {
        risultato.add(EventoDaSistemare(id, organizzoIo: false));
      } else if (evento.organizzatore == me) {
        final lui = await _partecipazione(id, altro).get();
        if (lui.exists) risultato.add(EventoDaSistemare(id, organizzoIo: true));
      }
    }
    return risultato;
  }

  /// Aggiunge alla transazione [tx] le scritture per [eventi] (al più
  /// [CostantiEventi.eventiPerBloccoInUnBatch]), rileggendo ogni evento
  /// dentro la transazione (il numero dei partecipanti può essere cambiato).
  /// Tutte le letture vanno fatte PRIMA delle scritture: chi chiama deve
  /// chiamare questo metodo prima di scrivere.
  Future<List<void Function()>> prepara(
    Transaction tx,
    String me,
    String altro,
    List<EventoDaSistemare> eventi,
  ) async {
    final scritture = <void Function()>[];
    for (final da in eventi) {
      final s = await tx.get(_evento(da.id));
      final dati = s.data();
      final evento = dati == null ? null : eventoDaFirestore(da.id, dati);
      if (evento == null || !_futuro(evento)) continue;
      final chi = da.organizzoIo ? altro : me;
      final partecipazione = await tx.get(_partecipazione(da.id, chi));
      if (!partecipazione.exists) continue;
      scritture.add(() {
        tx
          ..delete(_partecipazione(da.id, chi))
          ..update(_evento(da.id), {
            Evento.campoNumeroPartecipanti: evento.numeroPartecipanti - 1,
            // BUG-015: se tolgo lui dal mio evento dico alle regole chi.
            if (da.organizzoIo) Evento.campoUltimoRimosso: altro,
          });
        // Mi ritiro: cancello anche il MIO riepilogo (T3).
        if (!da.organizzoIo) {
          tx.delete(
            _db
                .collection(collezioneUtenti)
                .doc(me)
                .collection(sottocollezioneConversazioni)
                .doc(idChatEvento(da.id)),
          );
        }
      });
    }
    return scritture;
  }
}
