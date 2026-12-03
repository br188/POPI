import '../models/relazione_contatto.dart';

/// Contratto dei contatti (contatti.md §4–§6).
///
/// Interfaccia astratta: l'app usa `FirestoreRepositoryContatti`, i test il
/// finto `RepositoryContattiFinto` (override di `repositoryContattiProvider`).
///
/// - Le azioni (`chiedi`, `accetta`, `rifiuta`, `ritira`, `rimuovi`) si
///   fanno solo online: niente coda offline, conferma del server entro 10 s
///   (`CostantiContatti.attesaMassimaAzioni`), altrimenti `nessunaRete`.
/// - Ogni errore è una `EccezioneContatti` (mai codici di Firebase).
/// - [me] è sempre l'uid dell'utente collegato.
abstract interface class RepositoryContatti {
  /// Il documento della coppia con [altro], in tempo reale (`null` se
  /// non esiste ancora). Serve alla scheda (§3.1).
  Stream<DocumentoContatto?> ascoltaRelazione(String me, String altro);

  /// Richieste ricevute in attesa, dalla più recente.
  Stream<List<DocumentoContatto>> ascoltaRicevute(String me);

  /// Richieste inviate in attesa, dalla più recente.
  Stream<List<DocumentoContatto>> ascoltaInviate(String me);

  /// Contatti accettati (in ordine qualsiasi: l'ordine alfabetico per nome
  /// lo fa il provider, che conosce i profili).
  Stream<List<DocumentoContatto>> ascoltaContatti(String me);

  /// T1/T5: nuova richiesta con [saluto] (già ripulito e valido), insieme al
  /// contatore giornaliero in `utenti/{me}` nella stessa scrittura.
  /// Errori: `limiteGiornaliero`, `nonDisponibile`, `attesaInCorso`,
  /// `richiestaIncrociata`, `nonPiuValida`, `nessunaRete`, `sconosciuto`.
  /// Se la stessa richiesta è già in attesa non fa nulla (doppio tocco).
  Future<void> chiedi(String me, String altro, String saluto);

  /// T2: accetta la richiesta ricevuta da [altro] e, nella stessa
  /// scrittura, prepara la chat 1:1 se non esiste (chat.md §4.1).
  /// Errori: `nonPiuValida`, `nessunaRete`, `sconosciuto`.
  Future<void> accetta(String me, String altro);

  /// T3: rifiuta la richiesta ricevuta. Errori come [accetta].
  Future<void> rifiuta(String me, String altro);

  /// T3: ritira la richiesta inviata. Errori come [accetta].
  Future<void> ritira(String me, String altro);

  /// T4: rimuove un contatto accettato. Errori come [accetta].
  Future<void> rimuovi(String me, String altro);
}
