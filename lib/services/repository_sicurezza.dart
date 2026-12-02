import '../models/blocco.dart';
import '../models/messaggio.dart';
import '../models/segnalazione.dart';

/// Contratto di blocchi e segnalazioni (sicurezza.md §4–§6).
///
/// - Blocco, sblocco e segnalazioni si fanno solo online (niente coda),
///   con conferma del server entro 10 s, altrimenti `nessunaRete`.
/// - Ogni errore è una `EccezioneSicurezza`.
/// - [me] è sempre l'uid dell'utente collegato.
abstract interface class RepositorySicurezza {
  /// Blocca [altro] (§4.1): crea `blocchi/{me}_{altro}` con [nome] e, nella
  /// stessa scrittura, chiude l'eventuale contatto o richiesta aperta.
  /// Se il blocco esiste già è trattato come riuscito (§7).
  Future<void> blocca(String me, String altro, String nome);

  /// Sblocca [altro] (§4.3): cancella `blocchi/{me}_{altro}`. Il contatto
  /// NON si riapre. Se il blocco non esiste non fa nulla.
  Future<void> sblocca(String me, String altro);

  /// I miei blocchi (chi ho bloccato), in tempo reale, in ordine qualsiasi.
  Stream<List<Blocco>> ascoltaBloccatiDaMe(String me);

  /// Chi mi ha bloccato, in tempo reale. SOLO per `uidEsclusi`: non va mai
  /// mostrato nell'interfaccia (§3.5, §8.1).
  Stream<List<Blocco>> ascoltaChiMiHaBloccato(String me);

  /// Segnala un papà (§3.3). [nota] già ripulita e valida.
  /// Errori: `nonDisponibile` (profilo eliminato), `nessunaRete`,
  /// `sconosciuto`.
  Future<void> segnalaUtente(
    String me,
    String altro,
    MotivoSegnalazione motivo,
    String nota,
  );

  /// Segnala un messaggio ricevuto (§3.4) con la copia esatta del testo.
  /// [motivo] non può essere `profiloFalso` (`ArgumentError`).
  Future<void> segnalaMessaggio(
    String me,
    String chatId,
    Messaggio messaggio,
    MotivoSegnalazione motivo,
    String nota,
  );
}
