import 'dart:typed_data';

import '../models/bozza_profilo.dart';
import '../models/profilo.dart';
import '../models/zona.dart';

/// Cosa succede alla foto in un aggiornamento del profilo.
enum CambioFoto {
  /// Nessun cambio.
  invariata,

  /// È stata caricata una nuova foto (`fotoAggiornataIl` = ora del server).
  nuova,

  /// La foto è stata rimossa (`fotoAggiornataIl` = `null`).
  rimossa,
}

/// Contratto per il profilo pubblico `profili/{uid}` e la sua foto in Storage
/// (`profili/{uid}/foto.jpg`).
///
/// Interfaccia astratta: l'app usa `FirebaseRepositoryProfili`, i test un
/// finto (override di `repositoryProfiliProvider`).
/// In caso di errore i metodi lanciano solo `EccezioneProfilo`.
abstract interface class RepositoryProfili {
  /// Flusso del profilo di [uid]: `null` se il documento non esiste
  /// SUL SERVER. Un "documento assente" letto solo dalla cache locale
  /// (es. senza rete) non viene emesso: così un utente che ha già un
  /// profilo non finisce in onboarding per una lettura fallita (§2).
  /// Gli errori arrivano nel flusso come `EccezioneProfilo`.
  Stream<Profilo?> osservaProfilo(String uid);

  /// Carica la foto già elaborata (JPEG) sostituendo la precedente.
  Future<void> caricaFoto(String uid, Uint8List jpeg);

  /// Cancella la foto (nessun errore se non c'era).
  Future<void> eliminaFoto(String uid);

  /// URL di download della foto, oppure `null` se non esiste.
  Future<String?> urlFoto(String uid);

  /// Crea il profilo a fine onboarding, SENZA zona di casa (P5.0,
  /// citta-ricerca.md §3.6). [conFoto] = `true` se la foto è già stata
  /// caricata.
  Future<void> creaProfilo(
    String uid,
    DatiProfilo dati, {
    required bool conFoto,
  });

  /// Aggiorna solo i campi cambiati rispetto a [originale] (§3.8). La zona
  /// non passa da qui: vedi [impostaZona] e [togliZona].
  Future<void> aggiornaProfilo(
    String uid, {
    required Profilo originale,
    required DatiProfilo nuovi,
    CambioFoto foto = CambioFoto.invariata,
  });

  /// Imposta o cambia la zona di casa (citta-ricerca.md §3.5, RR4): in un
  /// batch il profilo (zona, quartiere se mostrato, `zonaCambiataIl`) e
  /// `utenti/{uid}.cittaManuale` (origine della zona).
  Future<void> impostaZona(
    String uid,
    Zona zona, {
    required bool mostraQuartiere,
  });

  /// Toglie la zona di casa (RR6, RR14): profilo con la zona a `null`
  /// (`zonaCambiataIl` invariato) e `cittaManuale` cancellato, in un batch.
  Future<void> togliZona(String uid);
}
