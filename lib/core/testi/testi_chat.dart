import '../../models/errore_chat.dart';
import '../../models/validatori_contatti_chat.dart';
import 'formati_data.dart';
import 'testi_errori.dart';

/// Testi di chat.md §3 e §8 (contenuto vincolante).
class TestiChat {
  const TestiChat._();

  // Messaggi (§3.1)
  static const String messaggiTitolo = 'Messaggi';
  static const String contatti = 'Contatti';
  static const String messaggiRiga =
      'Puoi scrivere solo ai papà che hanno accettato il tuo contatto. Solo '
      'testo, niente foto.';
  static const String conversazioniTitolo = 'Conversazioni';
  static const String primoMessaggio =
      'Siete in contatto: scrivi il primo messaggio';
  static const String tu = 'Tu: ';
  static const String vuotoTitolo = 'Nessuna conversazione, per ora.';
  static const String vuotoTesto =
      'Chiedi il contatto a un papà dalla sua scheda: quando accetta, potete '
      'scrivervi qui.';
  static const String cercaPapa = 'Cerca papà vicini';
  static const String caricaAltre = 'Carica altre';
  static const String profiloNonDisponibile = 'Profilo non disponibile';

  /// Riga dell'elenco per il lettore di schermo (§8).
  static String rigaVoce({
    required String nome,
    required int nonLetti,
    required String anteprima,
    required String quando,
  }) {
    final letti = nonLetti == 0
        ? ''
        : nonLetti == 1
        ? ', 1 messaggio non letto'
        : ', $nonLetti messaggi non letti';
    return '$nome$letti, ultimo messaggio: $anteprima, $quando';
  }

  // Conversazione (§3.2, §3.3)
  static String intestazioneApri(String nome) => 'Apri la scheda di $nome';
  static const String vediScheda = 'Vedi scheda';
  static const String menu = 'Altre azioni';
  static String vuotaTitolo(String nome) =>
      'Siete in contatto. Scrivi tu il primo messaggio a $nome.';
  static const String vuotaConsiglio =
      'Per il primo incontro scegli un luogo pubblico.';
  static const String inizio = 'Inizio della conversazione';
  static const String inInvio = 'In invio';
  static const String nonInviato = 'Non inviato · Tocca per riprovare';
  static const String elimina = 'Elimina';
  static const String riprova = 'Riprova';
  static const String segnalaMessaggio = 'Segnala messaggio';
  static const String nuoviMessaggi = 'Nuovi messaggi';
  static const String invia = 'Invia';
  static const String scritturaSegnaposto = 'Scrivi un messaggio';
  static String contatore(int n, int max) => '$n/$max';
  static const String troncato =
      'Il messaggio può avere al massimo 1000 caratteri.';
  static const String nonPiuInContatto = 'Non siete più in contatto.';
  static const String chiediDiNuovo = 'Chiedi di nuovo il contatto';
  static const String nonDisponibile =
      'Questa conversazione non è più disponibile.';
  static const String tornaMessaggi = 'Torna ai messaggi';
  static const String caricamento = 'Caricamento della conversazione';

  // Stati di rete e errori (§8)
  static const String nessunaRete =
      'Nessuna connessione. Controlla la rete e riprova.';
  static const String offline =
      'Sei offline: i messaggi potrebbero non essere aggiornati.';
  static const String precedentiErrore =
      'Non riusciamo a caricare i messaggi precedenti.';
  static const String caricandoPrecedenti =
      'Caricamento dei messaggi precedenti';

  static String perErrore(ErroreChat errore) => switch (errore) {
    ErroreChat.nessunaRete => nessunaRete,
    ErroreChat.nonPermesso => nonDisponibile,
    ErroreChat.sconosciuto => TestiErrori.sconosciuto,
  };

  static String perErroreTesto(ErroreTestoMessaggio errore) => switch (errore) {
    ErroreTestoMessaggio.vuoto => 'Scrivi qualcosa prima di inviare.',
    ErroreTestoMessaggio.troppoLungo => troncato,
  };

  /// Bolla per il lettore di schermo (§8): "Luca, 14:05: testo" o
  /// "Tu, 14:05: testo, in invio".
  static String bolla({
    required String autore,
    required String ora,
    required String testo,
    String? stato,
  }) {
    final quando = ora.isEmpty ? '' : ', $ora';
    final fine = stato == null ? '' : ', $stato';
    return '$autore$quando: $testo$fine';
  }

  static String oraMessaggio(DateTime? data) =>
      data == null ? '' : FormatiData.ora(data);
}
