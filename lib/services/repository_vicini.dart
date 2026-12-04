import '../models/profilo.dart';

/// Una pagina restituita dalla query dei papà vicini (papa-vicini.md §4.3).
class PaginaVicini {
  const PaginaVicini({
    required this.documenti,
    required this.daCache,
    required this.letti,
    required this.ultimoUid,
  });

  /// Coppie (uid, profilo) nell'ordine di `__name__` (cioè per uid), già
  /// ripulite da eventuali documenti non visibili arrivati dalla cache.
  final List<({String uid, Profilo profilo})> documenti;

  /// Documenti restituiti da Firestore (letture consumate), PRIMA della
  /// pulizia: se è uguale al `limit` la query può avere altre pagine.
  final int letti;

  /// Uid dell'ultimo documento restituito (cursore per `startAfter`), oppure
  /// `null` se la pagina è vuota.
  final String? ultimoUid;

  /// `true` se la risposta viene dalla cache locale (nessuna rete): si
  /// mostra il banner "Sei offline..." (§4.5, §9).
  final bool daCache;
}

/// Contratto per l'elenco dei papà vicini e per la scheda di un papà.
///
/// Interfaccia astratta: l'app usa `FirestoreRepositoryVicini`, i test un
/// finto (override di `repositoryViciniProvider`).
/// In caso di errore i metodi lanciano solo `EccezioneProfilo` con
/// `nessunaRete` (anche per il tempo scaduto di 15 s) o `sconosciuto`
/// (anche per `permission-denied`).
abstract interface class RepositoryVicini {
  /// Una pagina di profili visibili (completo, visibile, non sospeso) con
  /// `geohash in` [celle], ordinata per uid, al più [limite] documenti,
  /// a partire dal documento successivo a [dopoUid] (`startAfter`).
  ///
  /// Lettura una tantum (`get`), mai un ascoltatore in tempo reale.
  /// Precondizioni (altrimenti `ArgumentError`): 1–24 celle
  /// (`CostantiVicini.celleMassimePerQuery`), limite 1–50.
  Future<PaginaVicini> cercaPagina({
    required List<String> celle,
    required int limite,
    String? dopoUid,
  });

  /// Rilegge `profili/{uid}` per la scheda di dettaglio (§3.2).
  /// Restituisce `null` se il profilo non esiste o non è più leggibile
  /// (nascosto, sospeso, incompleto: le regole negano il `get`).
  Future<Profilo?> leggiProfilo(String uid);

  /// Salva il raggio scelto in `utenti/{uid}.raggioKm` (solo 5, 10, 25)
  /// insieme ad `aggiornatoIl` = ora del server (§8.2, RV11).
  Future<void> salvaRaggio(String uid, int raggioKm);

  /// BUG-014: dichiara in `utenti/{uid}.areaRicerca` la cella di 5
  /// caratteri del centro della ricerca (il punto di partenza del luogo
  /// attivo, mai una posizione GPS). Le regole ammettono la query dei
  /// vicini solo con celle entro 29 km da questa cella (e quella degli
  /// eventi entro 33 km, SEC-014). Solo online, con attesa massima; lancia
  /// `EccezioneProfilo` come le altre operazioni.
  /// SEC-015: se la cella è già quella salvata non scrive nulla; se oggi
  /// l'area è già cambiata 10 volte lancia `EccezioneLimiteAreaRicerca`
  /// (lib/models/area_ricerca.dart) e l'area resta quella di prima.
  Future<void> impostaAreaRicerca(String uid, String cella);
}
