import '../../models/errore_eventi.dart';
import '../../models/evento.dart';
import '../../models/filtri_eventi.dart';
import '../../models/bozza_evento.dart';
import 'testi_profilo.dart';

/// Testi della sezione Eventi (eventi.md §3 e §9), centralizzati e pronti per
/// la localizzazione.
class TestiEventi {
  const TestiEventi._();

  // --- Barra e schermata Eventi ---
  static const String barraEventi = 'Eventi';
  static const String titolo = 'Eventi';
  static const String creaEvento = 'Crea evento';
  static const String schedaVicino = 'Vicino';
  static const String schedaMiei = 'I miei';
  static const String vistaElenco = 'Elenco';
  static const String vistaMappa = 'Mappa';
  static const String filtriEtichetta = 'Filtri';
  static const String tutti = 'Tutti';
  static const String settimana = 'Questa settimana';
  static const String weekend = 'Weekend';
  static const String gratis = 'Gratis';
  static const String conBambini = 'Con bambini';
  static const String soloPapa = 'Solo papà';
  static String filtroAttivo(String nome, bool attivo) =>
      attivo ? '$nome, filtro attivo' : '$nome, filtro non attivo';

  static String periodo(PeriodoEventi p) => switch (p) {
    PeriodoEventi.tutti => tutti,
    PeriodoEventi.settimana => settimana,
    PeriodoEventi.weekend => weekend,
  };

  static String tipo(TipoEventi t) => switch (t) {
    TipoEventi.conBambini => conBambini,
    TipoEventi.soloPapa => soloPapa,
  };

  static String vuotoTitolo(String luogo) =>
      'Ancora nessun evento entro 25 km da $luogo.';
  static const String vuotoTesto = 'Proponine uno tu!';
  static const String filtriSenzaRisultati =
      'Nessun evento corrisponde ai filtri.';
  static const String azzeraFiltri = 'Azzera filtri';
  static const String doveCercareEventi = 'Dove vuoi cercare eventi?';
  static const String offline =
      'Sei offline: gli eventi potrebbero non essere aggiornati.';
  static const String erroreRete =
      'Non riesco a caricare gli eventi. Controlla la connessione.';
  static const String erroreGenerico =
      'Qualcosa è andato storto. Riprova tra poco.';
  static const String riprova = 'Riprova';
  static const String caricaAltri = 'Carica altri eventi';
  static const String caricamento = 'Caricamento degli eventi…';

  // --- Mappa ---
  static const String mappaNonDisponibile = 'Mappa non disponibile';
  static const String mappaCaricamento = 'Carico la mappa';
  static const String mappaRiprova = 'Riprova';
  static const String mappaEtichetta =
      'Mappa degli eventi. Nessun papà compare sulla mappa.';
  static const String mappaSuggerimento =
      'Tocca un segnaposto per vedere l\'evento. Sulla mappa non compare mai '
      'nessun papà.';
  static String segnaposto(String titolo, String quando) =>
      'Evento $titolo, $quando';

  // --- Card ---
  static const String cambiato = 'Cambiato';
  static const String annullato = 'Annullato';
  static const String completo = 'Completo';
  static const String ultimoPosto = 'Ultimo posto';
  static String postiLiberi(int n) =>
      n == 1 ? '1 posto libero' : '$n posti liberi';
  static String distanza(int km) =>
      km < 1 ? 'a meno di 1 km' : 'a circa $km km';

  static String conBambiniFasce(List<String> fasce) => fasce.isEmpty
      ? conBambini
      : '$conBambini · ${fasce.map(TestiProfilo.fascia).join(', ')}';

  static String luogoComune(Evento e) =>
      e.comune.isEmpty ? e.luogoNome : '${e.luogoNome} · ${e.comune}';

  static const List<String> _giorniBrevi = [
    'Lun',
    'Mar',
    'Mer',
    'Gio',
    'Ven',
    'Sab',
    'Dom',
  ];
  static const List<String> _mesiBrevi = [
    'gen',
    'feb',
    'mar',
    'apr',
    'mag',
    'giu',
    'lug',
    'ago',
    'set',
    'ott',
    'nov',
    'dic',
  ];

  static String _due(int n) => n.toString().padLeft(2, '0');

  /// "14 dic" (con l'anno se non è quello corrente non serve: max 90 giorni).
  static String giornoBreve(DateTime d) {
    final l = d.toLocal();
    return '${_giorniBrevi[l.weekday - 1]} ${l.day} ${_mesiBrevi[l.month - 1]}';
  }

  static String oraDi(DateTime d) {
    final l = d.toLocal();
    return '${_due(l.hour)}:${_due(l.minute)}';
  }

  /// "Sab 14 dic · 10:00".
  static String quandoCard(DateTime inizio) =>
      '${giornoBreve(inizio)} · ${oraDi(inizio)}';

  /// "Sab 14 dic, 10:00–12:00".
  static String quandoDettaglio(DateTime inizio, DateTime fine) =>
      '${giornoBreve(inizio)}, ${oraDi(inizio)}–${oraDi(fine)}';

  /// "14 dic" per i banner.
  static String giornoMeseBreve(DateTime d) {
    final l = d.toLocal();
    return '${l.day} ${_mesiBrevi[l.month - 1]}';
  }

  static String cardEtichetta({
    required Evento e,
    required int? distanzaKm,
    required String stato,
  }) =>
      '${e.titolo}. ${quandoCard(e.inizio)}. ${luogoComune(e)}'
      '${distanzaKm == null ? '' : ', ${distanza(distanzaKm)}'}. '
      '${e.conBambini ? conBambiniFasce(e.fasceBambini) : soloPapa}. '
      '${e.gratuito ? '$gratis. ' : ''}$stato';

  // --- I miei ---
  static const String sezioneOrganizzo = 'Organizzo';
  static const String sezionePartecipo = 'Partecipo';
  static const String sezionePassati = 'Passati e annullati';
  static const String mieiVuotoTitolo = 'Non hai ancora eventi in programma.';
  static const String cercaEventi = 'Cerca eventi';

  // --- Dettaglio ---
  static const String dettaglioTitolo = 'Evento';
  static const String menu = 'Altre azioni';
  static const String segnalaEvento = 'Segnala evento';
  static String bloccaOrganizzatore(String nome) => 'Blocca $nome';
  static const String organizzatore = 'Organizzato da';
  static const String organizzatoreNonDisponibile =
      'Organizzatore non disponibile';
  static const String organizza = 'Organizza';
  static const String quando = 'Quando';
  static const String dove = 'Dove';
  static const String apriInMappe = 'Apri in Mappe';
  static const String mappeNonApribili =
      'Non riesco ad aprire l\'app di mappe.';
  static const String mappaLuogoEtichetta =
      'Mappa con il luogo pubblico dell\'evento';
  static const String descrizione = 'Descrizione';
  static const String partecipanti = 'Partecipanti';
  static const String partecipaPerVedere = 'Partecipa per vedere chi viene.';
  static const String profiloNonDisponibile = 'Profilo non disponibile';
  static String postiOccupati(int n, int max) => '$n di $max partecipanti';
  static String bannerCambiato(DateTime? data) =>
      'Data o luogo sono cambiati${data == null ? '' : ' il ${giornoMeseBreve(data)}'}. '
      'Controlla i dettagli.';
  static const String eventoAnnullato = 'Evento annullato.';
  static const String nonDisponibile = 'Questo evento non è disponibile.';
  static const String nonPartecipiPiu = 'Non partecipi più a questo evento.';
  static const String tornaEventi = 'Torna agli eventi';
  static const String pubblicato = 'Evento pubblicato.';
  static const String aggiornato = 'Evento aggiornato.';
  static const String aggiornatoCambiato =
      'I partecipanti vedranno che data o luogo sono cambiati. '
      'Scrivilo anche nella chat.';
  static const String costoNota = 'Costo';
  static const String caricamentoDettaglio = 'Caricamento dell\'evento…';

  // --- Azioni ---
  static const String partecipa = 'Partecipa';
  static const String eventoCompleto = 'Evento completo';
  static const String eventoInCorso = 'Evento in corso';
  static const String eventoConcluso = 'Evento concluso';
  static const String eventoAnnullatoPulsante = 'Evento annullato';
  static const String apriChat = 'Apri la chat';
  static const String apriChatEvento = 'Apri la chat dell\'evento';
  static const String leggiChat = 'Leggi la chat';
  static const String nonVengoPiu = 'Non vengo più';
  static const String modifica = 'Modifica';
  static const String annullaEvento = 'Annulla evento';

  static const String confermaTitolo = 'Vuoi partecipare?';
  static const String confermaRicorda =
      'Ricorda: è un incontro in un luogo pubblico; se qualcosa non va puoi '
      'segnalarlo.';
  static const String partecipo = 'Partecipo';
  static const String sonoDentro =
      'Ci sei! Trovi gli altri nella chat '
      'dell\'evento.';
  static const String ultimoPostoPreso =
      'Ci dispiace, l\'ultimo posto è appena stato preso.';
  static const String ritiroTitolo = 'Ti ritiri dall\'evento?';
  static const String ritiroTesto = 'Non potrai più leggere la chat.';
  static const String resta = 'Resta';
  static const String tiSeiRitirato = 'Ti sei ritirato dall\'evento.';
  static const String annullaTesto =
      'L\'evento verrà annullato per tutti. Non si può tornare indietro.';
  static const String motivoAnnullamento = 'Motivo (facoltativo)';
  static const String motivoSuggerimento = 'Es. maltempo';

  static String perErrore(ErroreEventi e, {bool partecipazione = false}) =>
      switch (e) {
        ErroreEventi.nessunaRete =>
          partecipazione
              ? 'Serve la connessione per partecipare.'
              : 'Serve la connessione per completare l\'operazione.',
        ErroreEventi.completo => ultimoPostoPreso,
        ErroreEventi.nonPiuPossibile =>
          'L\'evento è già iniziato o è stato annullato.',
        ErroreEventi.limiteGiornaliero =>
          'Hai già creato 3 eventi oggi. Riprova domani.',
        ErroreEventi.profiloNonVisibile => profiloNascosto,
        ErroreEventi.orarioNonValido => orarioNonValido,
        ErroreEventi.massimoSottoPartecipanti =>
          'Il numero massimo è inferiore ai partecipanti attuali.',
        ErroreEventi.fuoriItalia => fuoriItalia,
        ErroreEventi.nonDisponibile => nonDisponibile,
        ErroreEventi.nonPermesso || ErroreEventi.sconosciuto => erroreGenerico,
      };

  static const String serveRetePubblicare =
      'Serve la connessione per pubblicare l\'evento.';

  // --- Segnalazione ---
  static const String segnalaTitolo = 'Perché vuoi segnalare questo evento?';
  static const String segnalaInvia = 'Invia segnalazione';
  static const String segnalaGrazie = 'Grazie, la controlleremo.';
  static const String segnalaNota = 'Vuoi aggiungere qualcosa? (facoltativo)';
  static const String segnalaNotaObbligatoria = 'Vuoi aggiungere qualcosa?';
  static const String segnalaNotaServe = 'Scrivi almeno qualche parola.';
  static String ancheBlocca(String nome) => 'Vuoi anche bloccare $nome?';
  static const String nonOra = 'Non ora';
  static const String blocca = 'Blocca';

  // --- Modulo ---
  static const String modificaTitolo = 'Modifica evento';
  static const String esci = 'Esci';
  static const String chiudi = 'Chiudi';
  static const String uscireTitolo = 'Vuoi uscire?';
  static const String uscireTesto = 'L\'evento non verrà salvato.';
  static const String uscireModificaTesto =
      'Le modifiche non verranno salvate.';
  static String passo(int n) => 'Passo $n di 5';
  static const String indietro = 'Indietro';
  static const String avanti = 'Avanti';
  static const String pubblica = 'Pubblica evento';
  static const String salvaModifiche = 'Salva modifiche';
  static const String profiloNascosto =
      'Per creare un evento il tuo profilo deve essere visibile: gli altri '
      'devono sapere chi organizza.';
  static const String rendiVisibile = 'Rendi visibile';

  static String nomePasso(PassoEvento p) => switch (p) {
    PassoEvento.cosa => 'Cosa',
    PassoEvento.quando => 'Quando',
    PassoEvento.dove => 'Dove',
    PassoEvento.partecipanti => 'Partecipanti e costi',
    PassoEvento.riepilogo => 'Riepilogo',
  };

  // Passo 1
  static const String campoTitolo = 'Titolo';
  static const String titoloSuggerimento = 'Calcetto e merenda al parco';
  static const String campoDescrizione = 'Descrizione';
  static const String descrizioneAiuto =
      'Racconta cosa farete. Non scrivere nomi o dettagli dei bambini.';
  static const String campoTipo = 'Per chi è?';
  static const String fasceDomanda = 'Per che età?';
  static const String fasceAiuto = 'Nessuna scelta = tutte le età.';
  static String contatore(int n, int max) => '$n/$max';

  // Passo 2
  static const String campoData = 'Data';
  static const String scegliData = 'Scegli la data';
  static const String campoOra = 'Ora di inizio';
  static const String scegliOra = 'Scegli l\'ora';
  static const String campoDurata = 'Quanto dura?';
  static const String durataAltro = 'Altro';
  static String durata(Duration d) {
    if (d == const Duration(hours: 4)) return 'Mezza giornata (4 ore)';
    final ore = d.inHours;
    final minuti = d.inMinutes % 60;
    if (ore == 0) return '$minuti minuti';
    final o = ore == 1 ? '1 ora' : '$ore ore';
    return minuti == 0 ? o : '$o e $minuti minuti';
  }

  static const String durataMeno = 'Riduci di mezz\'ora';
  static const String durataPiu = 'Aumenta di mezz\'ora';
  static const String orarioNonValido =
      'Scegli un orario tra un\'ora e 90 giorni da adesso.';

  // Passo 3
  static const String avvisoLuogoPubblico =
      'Indica un luogo pubblico: parco, campo, locale. Non la tua casa né '
      'quella di altri.';
  // SEC-016: conferma in più se il geocoder dà un civico senza nome di luogo.
  static const String civicoTitolo = 'Questo è un indirizzo, non un luogo?';
  static const String civicoTesto =
      'Il risultato è un numero civico senza il nome di un luogo. Usalo solo '
      "se è un posto pubblico: l'indirizzo sarà visibile ai papà della zona. "
      'Non indicare la tua casa né quella di altri.';
  static const String civicoConferma = 'È un luogo pubblico';
  static const String civicoAnnulla = 'Scelgo un altro luogo';
  // SEC-013: nell'ultimo passo di Crea evento.
  static const String avvisoVisibilitaEvento =
      "L'evento è visibile ai papà della zona, anche a chi hai bloccato se "
      'conosce la zona. Non indicare luoghi privati.';
  static const String cercaLuogo = 'Cerca un indirizzo o un luogo';
  static const String cerca = 'Cerca';
  static const String nessunLuogo =
      'Nessun luogo trovato. Sposta il segnaposto sulla mappa.';
  static const String erroreRicercaLuogo =
      'Non riesco a cercare il luogo. Controlla la connessione.';
  static const String toccaMappa =
      'Tocca la mappa per mettere il segnaposto sul luogo.';
  static const String campoLuogoNome = 'Nome del luogo';
  static const String luogoNomeSuggerimento =
      'Es. Parco Sempione, ingresso Arco della Pace';
  static const String campoIndirizzo = 'Indirizzo (facoltativo)';
  static const String confermoPubblico =
      'Confermo che è un luogo pubblico (parco, piazza, bar, ludoteca...) e '
      'non l\'abitazione di qualcuno.';
  static const String fuoriItalia =
      'Per ora gli eventi si possono creare solo in Italia.';
  static const String mappaSelezione =
      'Mappa per scegliere il luogo: tocca per spostare il segnaposto';
  static const String luogoScelto = 'Luogo scelto';

  // Passo 4
  static const String quantiPapa = 'Quanti papà al massimo, te compreso?';
  static const String meno = 'Meno';
  static const String piu = 'Più';
  static const String campoCosto = 'Costo';
  static const String costoGratis = 'Gratis';
  static const String costoPaga = 'Ognuno paga qualcosa';
  static const String campoNotaCosto = 'Nota sul costo (facoltativa)';
  static const String notaCostoSuggerimento = 'Es. ingresso in piscina 5 €';
  static String minimoPartecipanti(int n) =>
      'Ci sono già $n partecipanti: il minimo è $n.';
  static String numeroPartecipanti(int n) => '$n papà';

  // Passo 5
  static const String comeApparira = 'Così apparirà nell\'elenco';
  static String modificaSezione(String sezione) => 'Modifica $sezione';

  // Errori dei campi
  static String errore(ErroreCampoEvento e, {int min = 0, int max = 0}) =>
      switch (e) {
        ErroreCampoEvento.troppoCorto => 'Scrivi almeno $min caratteri.',
        ErroreCampoEvento.troppoLungo => 'Al massimo $max caratteri.',
        ErroreCampoEvento.contenutoVietato =>
          'Non puoi scrivere email, link o numeri di telefono: i contatti '
              'passano dalla chat dell\'app.',
        ErroreCampoEvento.mancante => 'Questo campo è obbligatorio.',
        ErroreCampoEvento.nonValido => 'Valore non valido.',
        ErroreCampoEvento.orarioFuoriIntervallo => orarioNonValido,
        ErroreCampoEvento.durataNonValida =>
          'La durata va da 30 minuti a 12 ore.',
        ErroreCampoEvento.nonConfermato => 'Serve la tua conferma.',
        ErroreCampoEvento.fuoriIntervallo => 'Scegli da 2 a 30 papà.',
        ErroreCampoEvento.sottoPartecipanti =>
          'Il massimo non può scendere sotto i partecipanti attuali.',
      };

  // --- Chat dell'evento ---
  static const String chatChiusa = 'La chat è chiusa.';
  static const String chatEventoRiga =
      'Chat dell\'evento: la leggono solo i partecipanti. Solo testo.';
  static const String chatAvvisoContatti =
      'Non condividere telefono o indirizzo.';
  static const String chatTestoVietato =
      'Il messaggio sembra contenere un telefono o un\'email: toglili per '
      'inviarlo. Accordatevi sul luogo dall\'evento, non in chat.';
  static const String vediEvento = 'Vedi l\'evento';
  static const String chatVuotaTitolo = 'Nessun messaggio, per ora.';
  static const String chatVuotaTesto =
      'Scrivi tu per primo: accordatevi su dove trovarvi e su cosa portare.';
  static String intestazioneChat(String titolo, String quando) =>
      'Chat dell\'evento $titolo, $quando. Tocca per aprire l\'evento.';
  static const String chatEventoNonAnteprima = 'Chat dell\'evento';
  static String rigaChatEvento({
    required String titolo,
    required bool nuovi,
    required String anteprima,
    required String quando,
  }) =>
      'Evento: $titolo${nuovi ? ', ci sono messaggi nuovi' : ''}. '
      '$anteprima. $quando';
  static const String messaggiNuovi = 'messaggi nuovi';
}
