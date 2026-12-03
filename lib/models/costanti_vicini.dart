/// Costanti di "Papà vicini" e del livello di affidabilità
/// (papa-vicini.md §8.3, affidabilita.md §3.1): un solo file usato da
/// funzioni pure, repository e provider.
///
/// `firestore.rules` riporta `raggiAmmessiKm` e `limiteQueryRegole`: se ne
/// cambi uno qui, cambialo anche nelle regole.
abstract final class CostantiVicini {
  // ---------- Raggio (§1, §8.2) ----------

  /// Raggi selezionabili, in km. Il 2 km della roadmap è stato tolto: è più
  /// stretto di una cella di 5 caratteri (§5.2).
  static const List<int> raggiAmmessiKm = [5, 10, 25];

  /// Raggio usato quando `utenti/{uid}.raggioKm` manca o non è ammesso.
  static const int raggioPredefinitoKm = 10;

  // ---------- Fasce e distanze (§4.2, §5) ----------

  /// Soglie superiori delle tre fasce: "meno di 5", "5–10", "10–25" km.
  static const List<int> soglieFasceKm = [5, 10, 25];

  /// Raggio terrestre per la formula dell'emisenoverso (haversine).
  static const double raggioTerrestreKm = 6371.0;

  /// Lunghezza del geohash su cui si cerca (lo stesso salvato nei profili).
  static const int precisioneCelle = 5;

  // ---------- Query e caricamento (§4.3–4.5) ----------

  /// Celle al massimo in una query (`geohash in [...]`).
  ///
  /// La specifica (§4.3) indicava 30, il limite dell'operatore `in`. Ma
  /// Firestore scompone la query in forma normale disgiuntiva: ogni cella
  /// diventa un ramo con le 3 uguaglianze, cioè 4 filtri per cella, e il
  /// totale di filtri + ordinamenti non può superare 100. Con `orderBy
  /// __name__`: 4 × 24 + 1 = 97 va bene, 4 × 25 + 1 = 101 è rifiutato
  /// (HTTP 400, provato sull'emulatore in P2.1). Quindi 24.
  static const int celleMassimePerQuery = 24;

  /// Documenti per pagina (`limit` della query).
  static const int paginaElenco = 20;

  /// Un caricamento prosegue in automatico finché mostra almeno queste
  /// schede nuove...
  static const int schedeMinimePerCaricamento = 10;

  /// ...oppure finché ha letto questi documenti: poi serve "Carica altri".
  static const int lettureMassimePerCaricamento = 100;

  /// `request.query.limit <= 50` nelle regole (RV5, RV6).
  static const int limiteQueryRegole = 50;

  /// Tempo massimo di una query o di una lettura (§9: come "Nessuna rete").
  static const Duration attesaMassima = Duration(seconds: 15);
}

/// Soglie del livello "Attivo" in M2–M4 (affidabilita.md §3.1). Provvisorie:
/// si cambiano solo qui, mai nei widget (P1.4-R1, AFF.2).
abstract final class CostantiAffidabilita {
  /// Anzianità minima del profilo (da `creatoIl`).
  static const Duration anzianitaMinimaAttivo = Duration(days: 14);

  /// Elementi minimi di completezza su 3 (foto, presentazione, figli).
  static const int completezzaMinimaAttivo = 2;

  /// Numero totale degli elementi di completezza.
  static const int elementiCompletezza = 3;
}
