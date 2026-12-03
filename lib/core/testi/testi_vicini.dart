import '../geo/vicinanza.dart';
import '../../models/affidabilita.dart';

/// Testi di "Papà vicini" (papa-vicini.md §3, §9, §10.5), in un posto solo
/// per la futura localizzazione.
class TestiVicini {
  const TestiVicini._();

  // Intestazione (§3.1)
  static const String titolo = 'Papà vicino a te';
  static String zona(String citta, String? quartiere) => citta.isEmpty
      ? ''
      : quartiere == null || quartiere.isEmpty
      ? citta
      : '$citta · $quartiere';
  static const String da = 'Da ';
  static const String centroCitta = ' (centro città)';
  static const String cambiaZona = 'Cambia zona';
  static const String ilMioProfilo = 'Il mio profilo';
  static const String raggio = 'Raggio di ricerca';
  static String kmEtichetta(int km) => '$km km';
  static const String distanzeApprossimate =
      'Le distanze sono approssimate: nessuno vede dove abiti.';
  static const String comeCalcoliamo = 'Come calcoliamo le distanze';
  static const String comeCalcoliamoTesto =
      'Non conosciamo la tua posizione esatta e non la salviamo. Dividiamo la '
      'mappa in zone di circa 5 km e calcoliamo la distanza tra il centro '
      "della tua zona e quello della zona dell'altro papà. Per questo le "
      'distanze sono indicative: chi è "a meno di 5 km" può essere anche un '
      "po' più lontano, o molto più vicino.";
  static const String hoCapito = 'Ho capito';
  static const String profiloNascosto =
      'Il tuo profilo è nascosto: gli altri papà non ti vedono.';
  static const String modificaProfilo = 'Modifica profilo';
  static const String primoAccesso =
      'Qui trovi i papà entro il raggio che scegli. Vedi solo città, '
      'quartiere e una distanza approssimata, e gli altri vedono lo stesso '
      'di te.';

  // Filtri (§6)
  static const String filtri = 'Filtri';
  static String filtriConNumero(int n) => n == 0 ? filtri : '$filtri · $n';
  static const String filtriFigli = 'Età dei figli';
  static const String filtriFigliAiuto =
      'Vedrai solo i papà che hanno indicato le età dei figli.';
  static const String filtriInteressi = 'Interessi';
  static const String mieiInteressi = 'I miei interessi';
  static const String applica = 'Applica';
  static const String azzera = 'Azzera';
  static String figliChip(String fasciaBreve) => 'Figli $fasciaBreve';
  static String togliFiltro(String nome) => 'Togli il filtro $nome';

  // Fasce e sezioni (§5.1)
  static String sezione(FasciaDistanza f) => switch (f) {
    FasciaDistanza.entro5 => 'Meno di 5 km',
    FasciaDistanza.da5a10 => 'Tra 5 e 10 km',
    FasciaDistanza.da10a25 => 'Tra 10 e 25 km',
  };
  static String distanzaScheda(FasciaDistanza f) => switch (f) {
    FasciaDistanza.entro5 => 'a meno di 5 km da te',
    FasciaDistanza.da5a10 => 'tra 5 e 10 km da te',
    FasciaDistanza.da10a25 => 'tra 10 e 25 km da te',
  };
  static String distanzaLettore(FasciaDistanza f) => switch (f) {
    FasciaDistanza.entro5 => 'meno di 5 chilometri',
    FasciaDistanza.da5a10 => 'tra 5 e 10 chilometri',
    FasciaDistanza.da10a25 => 'tra 10 e 25 chilometri',
  };

  // Scheda nell'elenco
  static String interessiInComune(int n) =>
      n == 1 ? '1 interesse in comune' : '$n interessi in comune';
  static String altriInteressi(int n) => '+$n';

  /// "3–5", "in arrivo": etichetta breve di una fascia d'età dei figli.
  static String fasciaFiglioBreve(String codice) =>
      codice == 'inArrivo' ? 'in arrivo' : codice.replaceAll('-', '–');
  static String figli(List<String> fasce) =>
      'figli ${fasce.map(fasciaFiglioBreve).join(', ')}';
  static String livello(LivelloAffidabilita l) =>
      l == LivelloAffidabilita.attivo ? 'Attivo' : 'Nuovo';

  /// "Luca, Attivo, Milano Brera, meno di 5 chilometri, 2 interessi in comune".
  static String lettoreScheda({
    required String nome,
    required LivelloAffidabilita livello,
    required String zona,
    required FasciaDistanza? fascia,
    required int inComune,
  }) {
    final parti = <String>[
      nome,
      TestiVicini.livello(livello),
      zona.replaceAll(' · ', ' '),
      if (fascia != null) distanzaLettore(fascia),
      if (inComune > 0) interessiInComune(inComune),
    ];
    return parti.join(', ');
  }

  // Caricamento e fine elenco
  static const String caricamento = 'Sto cercando i papà vicino a te…';
  static String fineElenco(int km) => 'Hai visto tutti i papà entro $km km.';
  static const String caricaAltri = 'Carica altri';
  static const String erroreInCoda = 'Non riusciamo a caricare altri papà.';
  static const String riprova = 'Riprova';

  // Stati vuoti ed errori (§9)
  static String vuotoSenzaFiltri(int km) => 'Ancora nessun papà entro $km km.';
  static const String vuotoA25 =
      'POPI è appena nato: invita un papà che conosci!';
  static const String cerca25 = 'Cerca entro 25 km';
  static const String vuotoConFiltri = 'Nessun papà corrisponde ai filtri.';
  static const String azzeraFiltri = 'Azzera filtri';
  static const String nessunaRete =
      'Nessuna connessione. Controlla la rete e riprova.';
  static const String erroreGenerico = 'Qualcosa è andato storto. Riprova.';
  static const String offline =
      "Sei offline: l'elenco potrebbe non essere aggiornato.";

  // Scheda di un papà (§3.2)
  static const String schedaTitolo = 'Scheda del papà';
  static const String nonDisponibile = 'Questo profilo non è più disponibile.';
  static const String tornaElenco = "Torna all'elenco";
  static const String chiSono = 'Chi sono';
  static const String interessi = 'Interessi';
  static const String figliTitolo = 'Figli';
  static String interessiConTe(int n) => '${interessiInComune(n)} con te.';
  static String livelloInfo(String livello) =>
      "$livello: come funziona l'affidabilità";

  // Come funziona l'affidabilità (§3.3)
  static const String affidabilitaTitolo = "Come funziona l'affidabilità";
  static const String affidabilitaIntro =
      'Accanto al nome di ogni papà trovi un livello. Serve a capire a colpo '
      "d'occhio se un profilo è appena nato o se è curato da un po'.";
  static const String livelloNuovoTitolo = 'Nuovo';
  static const String livelloNuovoTesto =
      'Il profilo è appena nato oppure è ancora poco completo.';
  static const String livelloAttivoTitolo = 'Attivo';
  static const String livelloAttivoTesto =
      'Il profilo è completo da almeno 14 giorni, con almeno 2 elementi su 3 '
      'tra foto, presentazione e figli indicati.';
  static const List<String> affidabilitaNote = [
    "Non è una verifica d'identità: POPI non controlla chi sei.",
    'Non è un giudizio sulla persona: dice solo quanto è curato il profilo.',
    'In futuro conteranno anche le uscite agli eventi.',
  ];
}
