import '../../models/errore_sicurezza.dart';
import '../../models/segnalazione.dart';
import 'formati_data.dart';
import 'testi_errori.dart';

/// Testi di sicurezza.md §3 e §7 (contenuto vincolante).
///
/// Nessun testo rivolto a chi è bloccato: il blocco non si rivela (CS5).
class TestiSicurezza {
  const TestiSicurezza._();

  // Blocca (§3.1)
  static String bloccaTitolo(String nome) => 'Bloccare $nome?';
  static String bloccaTesto(String nome) =>
      "Non vi vedrete più nell'app: né nell'elenco, né nei contatti, né in "
      'chat. Le richieste e la conversazione si chiudono. $nome non riceve '
      'avvisi. Puoi sbloccarlo quando vuoi da Il mio profilo. Se partecipate '
      'allo stesso evento potreste vedervi. Chi conosce la zona di un evento '
      'che organizzi potrebbe vederlo anche se lo hai bloccato.';
  static const String blocca = 'Blocca';
  static const String annulla = 'Annulla';
  static String haiBloccato(String nome) => 'Hai bloccato $nome.';

  // Papà bloccati (§3.2)
  static const String bloccatiTitolo = 'Papà bloccati';
  static const String bloccatiRiga =
      "Chi blocchi non lo sa e non ti vede più nell'app.";
  static String bloccatoIl(DateTime? data) =>
      data == null ? 'Bloccato' : 'Bloccato il ${FormatiData.giornoMese(data)}';
  static const String sblocca = 'Sblocca';
  static String sbloccaTitolo(String nome) => 'Sbloccare $nome?';
  static const String sbloccaTesto =
      "Tornerete a vedervi nell'app. Il contatto non torna da solo: per "
      'riprendere a scrivervi serve una nuova richiesta.';
  static String haiSbloccato(String nome) => 'Hai sbloccato $nome.';
  static const String bloccatiVuoto = 'Non hai bloccato nessuno.';
  static const String menuRiga = 'Altre azioni';
  static const String nomeSegnaposto = 'Papà';

  // Segnala (§3.3, §3.4)
  static String segnalaTitolo(String nome) => 'Perché vuoi segnalare $nome?';
  static const String segnalaMessaggioTitolo =
      'Perché vuoi segnalare questo messaggio?';
  static const String riga112 =
      'Se qualcuno è in pericolo, chiama subito il 112.';
  static const String notaEtichetta = 'Vuoi aggiungere qualcosa? (facoltativo)';
  static const String notaEtichettaObbligatoria = 'Vuoi aggiungere qualcosa?';
  static const String notaObbligatoria = 'Scrivi almeno qualche parola.';
  static String segnalaNota(String nome) =>
      "$nome non saprà chi l'ha segnalato. Esamineremo la segnalazione al "
      'più presto.';
  static const String segnalaNotaMessaggio =
      "L'autore non saprà chi l'ha segnalato. Esamineremo la segnalazione "
      'al più presto.';
  static const String inviaSegnalazione = 'Invia segnalazione';
  static const String segnalazioneInviata = 'Segnalazione inviata. Grazie.';
  static String ancheBloccaTitolo(String nome) => 'Vuoi anche bloccare $nome?';
  static const String nonOra = 'Non ora';
  static String contatore(int n, int max) => '$n/$max';

  static String motivo(MotivoSegnalazione m) => switch (m) {
    MotivoSegnalazione.profiloFalso => 'Profilo falso',
    MotivoSegnalazione.molestie => 'Linguaggio offensivo o molestie',
    MotivoSegnalazione.spam => 'Spam, pubblicità o truffa',
    MotivoSegnalazione.inappropriato => 'Contenuti sessuali o inappropriati',
    MotivoSegnalazione.minori => 'Comportamento preoccupante verso i bambini',
    MotivoSegnalazione.altro => 'Altro',
    MotivoSegnalazione.luogoNonPubblico =>
      'Il luogo non è pubblico (per esempio una casa)',
  };

  // Profilo sospeso (§3.6). L'indirizzo di supporto lo fornisce Bruno (§13):
  // finché è vuoto il testo termina dopo "messaggi.".
  static const String indirizzoSupporto = ''; // TODO: indirizzo di Bruno
  static const String sospesoBase =
      'Il tuo profilo è sospeso: gli altri papà non lo vedono e non puoi '
      'inviare richieste né messaggi.';
  static String get sospeso => indirizzoSupporto.isEmpty
      ? sospesoBase
      : '$sospesoBase Se pensi che sia un errore scrivi a $indirizzoSupporto.';

  // Errori (§7)
  static String perErrore(ErroreSicurezza errore) => switch (errore) {
    ErroreSicurezza.nessunaRete => 'Nessuna connessione. Riprova.',
    ErroreSicurezza.giaBloccato => 'Hai bloccato questo papà.',
    ErroreSicurezza.nonDisponibile => 'Questo profilo non è più disponibile.',
    ErroreSicurezza.sconosciuto => TestiErrori.sconosciuto,
  };
}
