import '../core/geo/geohash.dart';

/// Stato del permesso di posizione, semplificato.
enum PermessoPosizione {
  /// Mai chiesto, oppure negato "questa volta": si può chiedere (di nuovo).
  /// Nota: Android non distingue "mai chiesto" da "negato una volta".
  daChiedere,

  /// Negato per sempre: si può solo aprire le impostazioni.
  negatoPerSempre,

  /// Concesso (anche solo posizione approssimativa e solo "mentre usi l'app").
  concesso,
}

/// Accesso alla posizione del telefono (profilo.md §4.1, §7.2).
///
/// Interfaccia astratta: l'app usa [GeolocatorServizioPosizione], i test un
/// finto (override di `servizioPosizioneProvider`).
///
/// REGOLE DI PRIVACY per chi lo usa:
/// - si chiama SOLO dopo un tocco esplicito del papà, mai all'avvio, mai da
///   timer o in background, una sola lettura per tocco;
/// - il [Punto] restituito va subito arrotondato (vedi `ServizioZona`) e mai
///   salvato, registrato nei log o passato ad altri servizi.
abstract interface class ServizioPosizione {
  /// `true` se la localizzazione del telefono è accesa.
  Future<bool> serviziAttivi();

  /// Stato attuale del permesso (non mostra nulla all'utente).
  Future<PermessoPosizione> statoPermesso();

  /// Mostra la richiesta di permesso del sistema e restituisce l'esito.
  Future<PermessoPosizione> richiediPermesso();

  /// Una sola lettura con precisione bassa. Lancia `TimeoutException` se non
  /// arriva entro [attesa].
  Future<Punto> leggiUnaVolta({required Duration attesa});

  /// Apre le impostazioni dell'app (permesso negato per sempre, ma anche
  /// fotocamera/galleria negate). Restituisce `false` se non è riuscito.
  Future<bool> apriImpostazioniApp();

  /// Apre le impostazioni di localizzazione del telefono (servizi spenti).
  Future<bool> apriImpostazioniPosizione();
}
