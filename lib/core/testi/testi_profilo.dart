import '../../models/errore_campo_profilo.dart';
import '../../models/errore_profilo.dart';

/// Testi di onboarding, Il mio profilo e Modifica profilo (profilo.md §3 e §6).
///
/// Centralizzati qui, pronti per la localizzazione. I messaggi di errore di
/// §6 sono vincolanti nel contenuto.
class TestiProfilo {
  const TestiProfilo._();

  // Comuni
  static const String avanti = 'Avanti';
  static const String indietro = 'Indietro';
  static const String esci = 'Esci';
  static const String menu = 'Menu';
  static const String annulla = 'Annulla';
  static const String riprova = 'Riprova';
  static const String salta = 'Salta';
  static const String caricamento = 'Caricamento…';

  // Onboarding
  static String passoDi(int n) => 'Passo $n di 5';
  static const String onboardingTitolo = 'Completa il tuo profilo';
  static const String esciTitolo = 'Vuoi uscire da POPI?';

  // Passo 1
  static const String nomeTitolo = 'Come ti chiami?';
  static const String nomeAiuto =
      'Come vuoi che ti chiamino gli altri papà? Basta il nome o un soprannome.';
  static const String campoNome = 'Il tuo nome';
  static String contatore(int n, int massimo) => '$n/$massimo';
  static const String aggiungiFoto = 'Aggiungi foto';
  static const String cambiaFoto = 'Cambia foto';
  static const String rimuoviFoto = 'Rimuovi foto';
  static const String scattaFoto = 'Scatta una foto';
  static const String scegliGalleria = 'Scegli dalla galleria';
  static const String notaFoto =
      'Metti una foto di te. Non pubblicare foto dei tuoi figli.';
  static const String apriImpostazioni = 'Apri impostazioni';

  // Passo 2: zona
  static const String zonaTitolo = 'Trova i papà vicino a te';
  static const String zonaSpiegazione =
      'Usiamo la posizione del telefono una sola volta, adesso, per capire in '
      'che città e quartiere vivi. Non salviamo mai la tua posizione esatta: '
      'teniamo solo una zona di circa 5 km. Gli altri papà vedranno solo '
      'città, quartiere e una distanza approssimata.';
  static const String usaPosizione = 'Usa la mia posizione';
  static const String aggiornaDallaPosizione = 'Aggiorna dalla posizione';
  static const String cittaAMano = 'Inserisco la città a mano';
  static const String cittaAManoModifica = 'Inserisci la città a mano';
  static const String informativa = 'Informativa privacy';
  static const String cercoZona = 'Sto cercando la tua zona…';
  static const String seiA = 'Sei a ';
  static const String zonaSeparatore = ', zona ';
  static const String mostraQuartiere = 'Mostra il mio quartiere';
  static const String conferma = 'Conferma';
  static const String nonEGiusto = 'Non è giusto, la inserisco a mano';
  static const String laTuaCitta = 'La tua città';
  static const String aiutoCitta = 'Per ora puoi cercare solo città italiane.';
  static const String nessunaCitta = 'Nessuna città trovata. Controlla il nome.';
  static const String zonaDallaPosizione = 'dalla posizione';
  static const String zonaAMano = 'inserita a mano';
  static const String zonaEtichetta = 'La tua zona';
  static const String modificaZonaTitolo = 'Cambia zona';
  static String cittaProvincia(String citta, String? provincia) =>
      (provincia == null || provincia.isEmpty) ? citta : '$citta ($provincia)';
  static String cittaQuartiere(String citta, String? quartiere) =>
      quartiere == null ? citta : '$citta · $quartiere';

  // Passo 3: interessi
  static const String interessiTitolo = 'Cosa ti piace fare?';
  static String interessiContatore(int n, int massimo) => '$n di $massimo';
  static const String interessiTroppi =
      'Puoi scegliere al massimo 10 interessi.';
  static const String interessiNessuno = 'Scegli almeno un interesse.';

  // Passo 4: figli
  static const String figliTitolo = 'I tuoi figli';
  static const String figliAiuto =
      'Se vuoi, dicci quanti figli hai e di che età. Non chiediamo mai nomi né foto.';
  static const String figliQuanti = 'Quanti figli hai?';
  static const String preferiscoNonDirlo = 'Preferisco non dirlo';
  static const String figliFasce = "Fasce d'età";

  // Passo 5: presentazione e anteprima
  static const String presentazioneTitolo = 'Raccontati';
  static const String presentazioneCampo = 'Raccontati in poche righe';
  static const String anteprimaTitolo = 'Così ti vedranno gli altri papà';
  static const String notaNascondi =
      'Potrai nascondere il tuo profilo quando vuoi da Modifica profilo.';
  static const String completa = 'Completa il profilo';
  static const String fotoNonCaricata = 'Non siamo riusciti a caricare la foto.';
  static const String continuaSenzaFoto = 'Continua senza foto';

  // Il mio profilo
  static const String profiloTitolo = 'Il mio profilo';
  static const String privacySicurezza = 'Privacy e sicurezza';
  static const String cosiTiVedono = 'Così ti vedono gli altri papà';
  static const String profiloNascosto =
      'Il tuo profilo è nascosto: non compare a nessun altro papà.';
  static const String modificaProfilo = 'Modifica profilo';
  static const String nessunaPresentazione = 'Nessuna presentazione.';

  // Modifica profilo
  static const String modificaTitolo = 'Modifica profilo';
  static const String salva = 'Salva';
  static const String profiloAggiornato = 'Profilo aggiornato.';
  static const String uscireSenzaSalvare = 'Vuoi uscire senza salvare?';
  static const String resta = 'Resta';
  static const String visibilitaTitolo = 'Visibilità';
  static const String mostraProfilo = 'Mostra il mio profilo agli altri papà';
  static const String mostraProfiloAiuto =
      'Se lo spegni, nessuno potrà vedere il tuo profilo. Tu continui a '
      'vedere quello degli altri.';
  static String identitaBloccata(String dataOra) =>
      'Potrai cambiare nome e zona dopo il $dataOra.';

  // Home
  static String saluto(String nome) => 'Ciao, $nome!';
  static const String vaiAlProfilo = 'Il mio profilo';

  // Etichette (§5.3, §5.4)
  static const Map<String, String> etichetteInteressi = {
    'calcio': 'Calcio e calcetto',
    'corsa': 'Corsa',
    'bici': 'Bici',
    'escursioni': 'Escursioni e montagna',
    'nuoto': 'Nuoto',
    'palestra': 'Palestra e fitness',
    'parchi': "Parchi e giochi all'aperto",
    'natura': 'Natura e animali',
    'cucina': 'Cucina e grigliate',
    'viaggi': 'Viaggi e gite',
    'lettura': 'Lettura',
    'musica': 'Musica',
    'cinemaSerie': 'Cinema e serie TV',
    'giochiDaTavolo': 'Giochi da tavolo',
    'videogiochi': 'Videogiochi',
    'faiDaTe': 'Fai da te',
    'tecnologia': 'Tecnologia',
    'fotografia': 'Fotografia',
    'museiCultura': 'Musei e cultura',
    'sportInTv': 'Sport in TV',
  };

  static const Map<String, String> etichetteFasce = {
    'inArrivo': 'In arrivo',
    '0-2': '0–2 anni',
    '3-5': '3–5 anni',
    '6-10': '6–10 anni',
    '11-14': '11–14 anni',
    '15-17': '15–17 anni',
  };

  static String interesse(String codice) =>
      etichetteInteressi[codice] ?? codice;
  static String fascia(String codice) => etichetteFasce[codice] ?? codice;

  /// "2 figli · 3–5 anni, 6–10 anni"; `null` se non c'è nulla da mostrare.
  static String? riepilogoFigli(int? numero, List<String> fasce) {
    final parteNumero = switch (numero) {
      null => null,
      0 => 'Nessun figlio',
      1 => '1 figlio',
      final n => '$n figli',
    };
    final parteFasce = fasce.isEmpty ? null : fasce.map(fascia).join(', ');
    final parti = <String>[
      ?parteNumero,
      ?parteFasce,
    ];
    return parti.isEmpty ? null : parti.join(' · ');
  }

  // Errori di campo (§6)
  static const String nomeTroppoCorto = 'Il nome deve avere almeno 2 caratteri.';
  static const String nomeTroppoLungo =
      'Il nome può avere al massimo 30 caratteri.';
  static const String nomeNonAmmesso =
      'Nel nome usa solo il tuo nome o un soprannome, senza link, email o numeri di telefono.';
  static const String presentazioneTroppoLunga =
      'La presentazione può avere al massimo 300 caratteri.';
  static const String presentazioneNonAmmessa =
      'Non inserire link, email o numeri di telefono.';
  static const String interessiNonValidi = 'Scegli gli interessi dalla lista.';
  static const String figliNonValidi = 'Il numero di figli non è valido.';
  static const String fasceNonValide = "Scegli le fasce d'età dalla lista.";
  static const String zonaNonValida = 'Scegli una città dalla lista.';

  static String perCampo(ErroreCampoProfilo errore) => switch (errore) {
        ErroreCampoProfilo.nomeTroppoCorto => nomeTroppoCorto,
        ErroreCampoProfilo.nomeTroppoLungo => nomeTroppoLungo,
        ErroreCampoProfilo.nomeNonAmmesso => nomeNonAmmesso,
        ErroreCampoProfilo.presentazioneTroppoLunga => presentazioneTroppoLunga,
        ErroreCampoProfilo.presentazioneNonAmmessa => presentazioneNonAmmessa,
        ErroreCampoProfilo.interessiNessuno => interessiNessuno,
        ErroreCampoProfilo.interessiTroppi => interessiTroppi,
        ErroreCampoProfilo.interessiNonValidi => interessiNonValidi,
        ErroreCampoProfilo.figliNonValidi => figliNonValidi,
        ErroreCampoProfilo.fasceNonValide => fasceNonValide,
        ErroreCampoProfilo.zonaNonValida => zonaNonValida,
      };

  // Errori di operazione (§6)
  static const String vaiAMano = 'Va bene, inserisci la tua città a mano.';
  static const String posizioneNegataPerSempre =
      'La posizione è disattivata per POPI. Puoi attivarla nelle impostazioni '
      'o inserire la città a mano.';
  static const String localizzazioneSpenta =
      'La localizzazione del telefono è spenta. Accendila o inserisci la città a mano.';
  static const String posizioneNonTrovata =
      'Non riusciamo a trovare la tua posizione. Riprova o inserisci la città a mano.';
  static const String cittaNonRiconosciuta =
      'Non riusciamo a capire in che città sei. Inserisci la città a mano.';
  static const String permessoFotoNegato =
      "Per aggiungere una foto consenti l'accesso a fotocamera o galleria nelle impostazioni.";
  static const String immagineNonValida =
      "Non riusciamo a usare questa immagine. Prova con un'altra.";
  static const String scrittureRavvicinate =
      'Attendi qualche secondo e riprova.';
  static const String nessunaRete =
      'Nessuna connessione. Controlla la rete e riprova.';
  static const String sconosciuto = 'Qualcosa è andato storto. Riprova.';

  static String perErrore(ErroreProfilo errore) => switch (errore) {
        ErroreProfilo.permessoPosizioneNegato => vaiAMano,
        ErroreProfilo.permessoPosizioneNegatoPerSempre =>
          posizioneNegataPerSempre,
        ErroreProfilo.localizzazioneSpenta => localizzazioneSpenta,
        ErroreProfilo.posizioneNonTrovata => posizioneNonTrovata,
        ErroreProfilo.cittaNonRiconosciuta => cittaNonRiconosciuta,
        ErroreProfilo.permessoFotoNegato => permessoFotoNegato,
        ErroreProfilo.immagineNonValida => immagineNonValida,
        ErroreProfilo.caricamentoFotoFallito => fotoNonCaricata,
        ErroreProfilo.limiteCambioIdentita => sconosciuto,
        ErroreProfilo.scrittureRavvicinate => scrittureRavvicinate,
        ErroreProfilo.nessunaRete => nessunaRete,
        ErroreProfilo.sconosciuto => sconosciuto,
      };
}

/// Testi della scheda privata "Come crescere" (affidabilita.md §6.3, M1).
class TestiCrescere {
  const TestiCrescere._();

  static const String titolo = 'Come crescere';
  static const String nota =
      'Solo per te: gli altri papà non vedono nulla di questa scheda.';
  static const String anzianitaTitolo = 'Anzianità del profilo';
  static const String oggi = 'Il tuo profilo è nato oggi.';
  static String giorni(int n) =>
      n == 1 ? 'Profilo creato 1 giorno fa.' : 'Profilo creato $n giorni fa.';
  static const String anzianitaSoglia =
      'Dopo 14 giorni il profilo conta come "Attivo", dopo 60 come consolidato.';
  static const String completezzaTitolo = 'Completezza del profilo';
  static String completezza(int fatti) =>
      '$fatti su 3 elementi: '
      'foto, presentazione e figli (ne bastano 2).';
  static const String completezzaOk = 'Profilo completo a sufficienza.';
  static const String elementoFoto = 'Foto';
  static const String elementoPresentazione = 'Presentazione';
  static const String elementoFigli = 'Figli (facoltativo)';
  static const String livelloNuovo = 'Per ora il tuo livello è "Nuovo".';
}
