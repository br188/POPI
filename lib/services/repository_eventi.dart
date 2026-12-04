import '../models/evento.dart';
import '../models/riepilogo_chat_evento.dart';
import '../models/segnalazione.dart';

/// Posizione da cui caricare la pagina successiva dell'elenco. "Opaca": la
/// crea il repository e chi la usa la ripassa soltanto a
/// [RepositoryEventi.cerca].
abstract class CursoreEventi {
  const CursoreEventi();
}

/// Una pagina dell'elenco "Vicino" (eventi.md §4.2).
class PaginaEventi {
  const PaginaEventi({
    required this.eventi,
    required this.cursore,
    required this.daCache,
    required this.piena,
  });

  /// Eventi in ordine di inizio, così come li restituisce la query (il
  /// filtro dei 25 km, dei blocchi e degli eventi iniziati lo fa il provider).
  final List<Evento> eventi;

  /// Cursore dopo l'ultimo evento della pagina, `null` se vuota.
  final CursoreEventi? cursore;

  /// `true` se i dati vengono dalla cache (nessuna rete).
  final bool daCache;

  /// `true` se la pagina ha raggiunto il limite: potrebbero essercene altre.
  final bool piena;
}

/// Accesso agli eventi (eventi.md §4–§5). Errori: sempre `EccezioneEventi`.
/// [me] è sempre l'uid dell'utente collegato.
///
/// Partecipa, Ritirati, Pubblica, Modifica e Annulla richiedono la rete
/// (transazioni con attesa massima 10 s, nessuna coda offline).
abstract interface class RepositoryEventi {
  /// Query di §4.2: `geohash4 in celle`, `stato == attivo`, `da <= inizio <
  /// a`, filtri facoltativi, `orderBy inizio, __name__`, `limit 20`.
  /// [celle] da 1 a 30.
  Future<PaginaEventi> cerca({
    required List<String> celle,
    required DateTime da,
    required DateTime a,
    bool soloGratuiti = false,
    bool? conBambini,
    CursoreEventi? dopo,
  });

  /// L'evento in tempo reale (dettaglio, §4.2). `null` se non esiste.
  /// Se le regole negano la lettura (blocco, rimosso): errore
  /// `nonDisponibile`.
  Stream<Evento?> ascoltaEvento(String id);

  /// Lettura una tantum (con la cache se offline), per "I miei" e Messaggi.
  /// `null` se non esiste o non è leggibile.
  Future<Evento?> leggiEvento(String id);

  /// La mia partecipazione in tempo reale (`null` = non partecipo).
  Stream<Partecipazione?> ascoltaMiaPartecipazione(String me, String id);

  /// I partecipanti (solo per chi partecipa, §7.2), in ordine d'iscrizione.
  Stream<List<Partecipazione>> ascoltaPartecipanti(String id);

  /// I miei riepiloghi `utenti/{me}/conversazioni` di tipo `evento` (indice
  /// di "I miei" e delle chat degli eventi in Messaggi), in tempo reale.
  Stream<List<RiepilogoChatEvento>> ascoltaMieiRiepiloghi(String me);

  /// T1: pubblica l'evento con partecipazione, chat, riepilogo e contatore.
  /// Restituisce l'id. Errori: `limiteGiornaliero`, `profiloNonVisibile`,
  /// `orarioNonValido`, `fuoriItalia`, `nessunaRete`, `nonPermesso`.
  Future<String> crea(String me, DatiEvento dati);

  /// T2. Errori: `completo`, `nonPiuPossibile`, `nonDisponibile`,
  /// `nessunaRete`. Se partecipo già non fa nulla.
  Future<void> partecipa(String me, String id);

  /// T3 (non per l'organizzatore). Errori: `nonPiuPossibile`,
  /// `nessunaRete`. Se non partecipo già più, pulisce solo il riepilogo.
  Future<void> ritirati(String me, String id);

  /// T4: modifica dall'organizzatore. `cambioImportanteIl` si aggiorna se
  /// cambiano inizio, fine o luogo rispetto all'evento letto sul server.
  /// Errori: `massimoSottoPartecipanti`, `nonPiuPossibile`,
  /// `orarioNonValido`, `nessunaRete`, `nonPermesso`.
  Future<void> modifica(String me, String id, DatiEvento dati);

  /// T5: annulla con [motivo] già ripulito (0–200).
  Future<void> annulla(String me, String id, String motivo);

  /// T8: porta `lettoFinoA` del mio riepilogo all'ora del server.
  Future<void> segnaLetto(String me, String eventoId);

  /// Cancella il mio riepilogo di un evento a cui non partecipo più (tolto
  /// con un blocco, §9). Nessun errore se non esiste.
  Future<void> togliRiepilogo(String me, String eventoId);

  /// "Segnala evento" (§7.4): [nota] già ripulita e valida; [motivo] tra
  /// `motiviSegnalazioneEvento`.
  Future<void> segnala(
    String me,
    Evento evento,
    MotivoSegnalazione motivo,
    String nota,
  );
}
