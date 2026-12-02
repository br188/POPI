import '../../models/errore_contatti.dart';
import 'formati_data.dart';
import 'testi_errori.dart';

/// Testi di contatti.md §3 e §8 (contenuto vincolante), in un posto solo
/// per la futura localizzazione.
class TestiContatti {
  const TestiContatti._();

  // Barra di navigazione
  static const String barraVicini = 'Papà vicini';
  static const String barraMessaggi = 'Messaggi';
  static const String barraProfilo = 'Profilo';
  static String barraMessaggiDaLeggere(int n) =>
      n == 1 ? 'Messaggi, 1 da leggere' : 'Messaggi, $n da leggere';

  // Area azioni della scheda (§3.1)
  static const String chiediContatto = 'Chiedi il contatto';
  static const String chiediContattoNota = 'Potrete scrivervi solo se accetta.';
  static const String richiestaInviata = 'Richiesta inviata';
  static const String ritira = 'Ritira';
  static const String accetta = 'Accetta';
  static const String rifiuta = 'Rifiuta';
  static String scrivi(String nome) => 'Scrivi a $nome';
  static const String scriviBreve = 'Scrivi';
  static String vorrebbeContatto(String nome) =>
      '$nome vorrebbe entrare in contatto';
  static String saluto(String testo) => '“$testo”';
  static String riapriDal(DateTime data) =>
      'Potrai inviare una nuova richiesta dal ${FormatiData.giornoMese(data)}.';
  static const String nonDisponibile = 'Questo profilo non è più disponibile.';
  static const String menuAzioni = 'Altre azioni';
  static const String rimuoviContatto = 'Rimuovi contatto';
  static String segnala(String nome) => 'Segnala $nome';
  static String blocca(String nome) => 'Blocca $nome';

  // Profilo nascosto (§3.1)
  static const String profiloNascostoTitolo =
      'Per chiedere un contatto il tuo profilo deve essere visibile.';
  static const String rendiVisibile = 'Rendilo visibile';

  // Foglio "Chiedi il contatto" (§3.2)
  static String foglioTitolo(String nome) => 'Chiedi il contatto a $nome';
  static const String salutoEtichetta = 'Saluto (facoltativo)';
  static const String salutoSegnaposto =
      'Presentati in due righe: ad esempio quanti anni hanno i tuoi figli o '
      'cosa ti piace fare.';
  static String salutoNota(String nome) =>
      '$nome vedrà il tuo profilo e il saluto. Non scrivere numeri di '
      'telefono, email o link: potrete scambiarli in chat, se vorrete.';
  static const String invia = 'Invia richiesta';
  static const String annulla = 'Annulla';
  static String contatore(int n, int max) => '$n/$max';
  static const String salutoVietato =
      'Niente email, link o numeri di telefono nel saluto.';

  // Dialoghi (§3.1, §3.5)
  static String ritiraTitolo(String nome) => 'Ritirare la richiesta a $nome?';
  static String rimuoviTitolo(String nome) => 'Rimuovere $nome dai contatti?';
  static String rimuoviTesto(String nome) =>
      'Non potrete più scrivervi. La conversazione resta leggibile per '
      'entrambi. $nome non riceve avvisi.';
  static const String rimuovi = 'Rimuovi';

  // Esiti (snackbar)
  static String richiestaInviataA(String nome) => 'Richiesta inviata a $nome.';
  static String ora(String nome) => '$nome è ora tra i tuoi contatti.';
  static const String richiestaRifiutata = 'Richiesta rifiutata.';
  static const String richiestaRitirata = 'Richiesta ritirata.';
  static String rimosso(String nome) => '$nome non è più tra i tuoi contatti.';

  // Messaggi (richieste, §3.3) e I miei contatti (§3.4)
  static String richiesteTitolo(int n) => 'Richieste di contatto · $n';
  static const String vediTutte = 'Vedi tutte';
  static const String contattiTitolo = 'I miei contatti';
  static const String contattiRiga = "Solo tu vedi l'elenco dei tuoi contatti.";
  static const String sezioneRicevute = 'Richieste ricevute';
  static const String sezioneInviate = 'Richieste inviate';
  static const String sezioneContatti = 'Contatti';
  static String inviataIl(DateTime? data) =>
      data == null ? 'Inviata' : 'Inviata il ${FormatiData.giornoMese(data)}';
  static const String contattiVuoto =
      'Non hai ancora contatti. Trova un papà vicino e chiedigli il contatto '
      'dalla sua scheda.';
  static const String cercaPapa = 'Cerca papà vicini';
  static const String profiloNonDisponibile = 'Profilo non disponibile';
  static String richiestaDa(String nome, String zona, String saluto) {
    final base = 'Richiesta di contatto da $nome, $zona.';
    return saluto.trim().isEmpty ? base : '$base Saluto: $saluto';
  }

  // Errori (§8)
  static const String erroreNessunaRete = 'Nessuna connessione. Riprova.';
  static const String erroreLimite =
      'Hai inviato molte richieste oggi. Potrai inviarne altre domani.';
  static const String erroreNonDisponibile =
      'Non è possibile inviare la richiesta: questo profilo non è più '
      'disponibile.';
  static const String erroreNonPiuValida = 'Questa richiesta non è più valida.';

  /// Testo dell'errore di un'azione sui contatti (§8).
  static String perErrore(ErroreContatti errore, {String? nomeAltro}) =>
      switch (errore) {
        ErroreContatti.nessunaRete => erroreNessunaRete,
        ErroreContatti.limiteGiornaliero => erroreLimite,
        ErroreContatti.nonDisponibile => erroreNonDisponibile,
        ErroreContatti.attesaInCorso => nonDisponibile,
        ErroreContatti.richiestaIncrociata =>
          '${nomeAltro ?? 'Questo papà'} ti ha appena chiesto il contatto.',
        ErroreContatti.nonPiuValida => erroreNonPiuValida,
        ErroreContatti.sconosciuto => TestiErrori.sconosciuto,
      };
}
