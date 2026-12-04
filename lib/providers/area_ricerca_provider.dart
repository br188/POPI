// Dichiarazione dell'area di ricerca (BUG-014, SEC-014, SEC-015).
//
// Prima di interrogare i papà vicini o gli eventi, il telefono scrive in
// `utenti/{me}.areaRicerca` la cella di 5 caratteri del punto di partenza
// del luogo attivo: le regole ammettono le query solo intorno a quella cella.
// Elenco dei vicini ed elenco degli eventi usano lo STESSO luogo attivo,
// quindi la stessa cella: qui la scrittura si fa una volta sola e le due
// richieste contemporanee aspettano la stessa operazione (un solo cambio
// contato nel limite di 10 al giorno).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/repository_vicini.dart';
import 'servizi_provider.dart';

/// Ricorda l'ultima area dichiarata con successo e l'operazione in corso.
///
/// `dichiara` lancia `EccezioneLimiteAreaRicerca` (10 cambi oggi) oppure
/// `EccezioneProfilo` (rete, permessi): chi chiama decide cosa fare.
class DichiaratoreAreaRicerca {
  DichiaratoreAreaRicerca(this._repository);

  final RepositoryVicini _repository;

  /// Ultima coppia (uid, cella) scritta con successo in questa sessione.
  String? _uidDichiarato;
  String? _cellaDichiarata;

  /// Operazione in corso e la coppia a cui si riferisce.
  Future<void>? _inCorso;
  String? _uidInCorso;
  String? _cellaInCorso;

  /// Scrive [cella] come area di ricerca di [uid], se non è già quella.
  Future<void> dichiara(String uid, String cella) {
    if (uid == _uidDichiarato && cella == _cellaDichiarata) {
      return Future.value();
    }
    final inCorso = _inCorso;
    if (inCorso != null && uid == _uidInCorso && cella == _cellaInCorso) {
      return inCorso;
    }
    final operazione = _esegui(uid, cella);
    _inCorso = operazione;
    _uidInCorso = uid;
    _cellaInCorso = cella;
    return operazione;
  }

  Future<void> _esegui(String uid, String cella) async {
    try {
      await _repository.impostaAreaRicerca(uid, cella);
      _uidDichiarato = uid;
      _cellaDichiarata = cella;
    } finally {
      // Solo se nel frattempo non è partita un'altra dichiarazione.
      if (_uidInCorso == uid && _cellaInCorso == cella) {
        _inCorso = null;
        _uidInCorso = null;
        _cellaInCorso = null;
      }
    }
  }
}

/// Unico dichiaratore dell'app (ricreato se cambia il repository dei vicini).
/// Usato da `elencoViciniProvider` ed `elencoEventiProvider`: le schermate
/// non lo chiamano direttamente.
final dichiaratoreAreaRicercaProvider = Provider<DichiaratoreAreaRicerca>(
  (ref) => DichiaratoreAreaRicerca(ref.watch(repositoryViciniProvider)),
);
