import '../models/documento_utente.dart';

/// Contratto per leggere e scrivere il documento privato `utenti/{uid}`.
///
/// Interfaccia astratta: l'app usa [FirestoreRepositoryUtenti], i test un
/// finto (override di `repositoryUtentiProvider`).
/// In caso di errore i metodi lanciano solo `EccezioneAccesso`.
abstract interface class RepositoryUtenti {
  /// Flusso del documento dell'utente [uid]: `null` se il documento non esiste.
  /// Gli errori arrivano nel flusso come `EccezioneAccesso`.
  Stream<DocumentoUtente?> osservaDocumento(String uid);

  /// Registra la dichiarazione 18+ e l'accettazione delle versioni CORRENTI
  /// di informativa e termini (`VersioniConsensi`), con l'ora del server.
  /// Crea il documento se manca, altrimenti lo aggiorna senza toccare `creatoIl`.
  Future<void> salvaConsensi(String uid);
}
