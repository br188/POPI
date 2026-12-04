import '../../models/errore_luogo.dart';
import '../../models/luogo_attivo.dart';
import '../geo/vicinanza.dart';

/// Testi della barra della città, del foglio "Dove cerchi?" e della zona di
/// casa (citta-ricerca.md §3 e §8), in un posto solo per la localizzazione.
class TestiCitta {
  const TestiCitta._();

  // Barra (§3.1)
  static const String scegliCitta = 'Scegli una città';
  static const String latuaZona = 'La tua zona';
  static const String vicinoATe = 'Vicino a te';
  static String barraEtichetta(String luogo) =>
      'Città: $luogo. Tocca per cambiare.';

  /// Nome del luogo: "Milano · Brera" / "Vicino a te · Milano" / "Roma".
  static String nomeLuogo(LuogoAttivo luogo) => switch (luogo) {
    LuogoCasa(:final citta, :final quartiere) =>
      quartiere == null || quartiere.isEmpty ? citta : '$citta · $quartiere',
    LuogoPosizione(:final comune) => '$vicinoATe · ${comune.nome}',
    LuogoComune(:final etichetta) => etichetta,
  };

  // Foglio (§3.2)
  static const String doveCerchi = 'Dove cerchi?';
  static const String cercaComune = 'Cerca un comune';
  static const String soloItalia = 'Per ora puoi cercare solo comuni italiani.';
  static const String nessunComune =
      'Nessun comune trovato. Controlla il nome.';
  static const String usaPosizione = 'Usa la mia posizione';
  static const String leggoPosizione = 'Sto cercando dove sei…';
  static const String spiegazionePosizione =
      'Usiamo la posizione solo adesso, per cercare vicino a te. Non la '
      'salviamo e nessuno la vede.';
  static const String laMiaZona = 'La mia zona di casa';
  static const String recenti = 'Recenti';
  static String togliRecente(String nome) => 'Togli $nome dai recenti';
  static const String cancellaRecenti = 'Cancella recenti';
  static const String chiudi = 'Chiudi';

  /// SEC-015: troppi cambi di zona in un giorno (nessun "Riprova").
  static const String limiteAreaRicerca =
      'Hai cambiato zona molte volte oggi. Potrai cambiarla di nuovo domani.';
  static const String erroreGenerico = 'Qualcosa è andato storto. Riprova.';
  static const String riprova = 'Riprova';
  static const String apriImpostazioni = 'Apri impostazioni';

  static String perErrore(ErroreLuogo e) => switch (e) {
    ErroreLuogo.permessoNegato => 'Va bene, cerca il comune per nome.',
    ErroreLuogo.permessoNegatoPerSempre || ErroreLuogo.localizzazioneSpenta =>
      'La posizione è disattivata per POPI. Puoi attivarla nelle '
          'impostazioni o cercare il comune per nome.',
    ErroreLuogo.posizioneNonTrovata =>
      'Non riusciamo a trovare la tua posizione. Riprova o cerca il comune '
          'per nome.',
    ErroreLuogo.fuoriItalia =>
      'Per ora POPI funziona solo in Italia. Cerca un comune italiano.',
    ErroreLuogo.sconosciuto => erroreGenerico,
  };

  // Papà vicini (§3.3, §3.4, §3.8)
  static const String doveVuoiCercare = 'Dove vuoi cercare papà?';
  static const String invitoZona = 'Non compari ancora tra i papà vicini.';
  static const String invitoZonaAzione = 'Imposta la tua zona di casa';

  /// "Distanze approssimate da Milano · Brera. Nessuno vede dove abiti."
  static String distanzeDa(LuogoAttivo? luogo) {
    final da = switch (luogo) {
      LuogoCasa() => 'da ${nomeLuogo(luogo)}',
      LuogoPosizione() => 'dalla tua posizione',
      LuogoComune(:final etichetta) => 'dal centro di $etichetta',
      null => 'dal luogo scelto',
    };
    return 'Distanze approssimate $da. Nessuno vede dove abiti.';
  }

  /// "a meno di 5 km da te" / "a meno di 5 km dal centro di Roma".
  static String distanzaScheda(FasciaDistanza f, LuogoAttivo? luogo) {
    final base = switch (f) {
      FasciaDistanza.entro5 => 'a meno di 5 km',
      FasciaDistanza.da5a10 => 'tra 5 e 10 km',
      FasciaDistanza.da10a25 => 'tra 10 e 25 km',
    };
    return switch (luogo) {
      LuogoComune(:final etichetta) => '$base dal centro di $etichetta',
      _ => '$base da te',
    };
  }

  // Zona di casa (§3.5)
  static const String zonaTitolo = 'Zona di casa';
  static const String zonaNonIndicata = 'Non indicata';
  static const String zonaSpiegazione =
      'La zona di casa serve agli altri papà per trovarti. Vedranno solo la '
      'città, il quartiere se vuoi e una distanza approssimata. Non '
      'salviamo mai la tua posizione esatta. Puoi toglierla quando vuoi.';
  static const String informativa = 'Informativa privacy';
  static String zonaDallaPosizione(String nome) => '$nome, dalla posizione';
  static String zonaScelta(String nome) => '$nome, scelta da te';
  static const String cercaTuoComune = 'Cerca il tuo comune';
  static const String cercoZona = 'Sto cercando la tua zona…';
  static const String seiA = 'Sei a ';
  static const String zonaSeparatore = ', zona ';
  static const String mostraQuartiere = 'Mostra il mio quartiere';
  static const String conferma = 'Conferma';
  static const String nonEGiusto = 'Non è giusto, cerco il comune';
  static const String togliZona = 'Togli la zona di casa';
  static const String togliTitolo = 'Togliere la zona di casa?';
  static const String togliTesto =
      'Non comparirai più tra i papà vicini. Potrai rimetterla quando vuoi.';
  static const String togli = 'Togli';
  static const String annulla = 'Annulla';
  static const String zonaAggiornata = 'Zona di casa aggiornata.';
  static const String zonaTolta = 'Zona di casa tolta.';
  static String bloccataFinoA(String dataOra) =>
      'Potrai cambiare la zona dopo il $dataOra.';
  static const String caricamento = 'Caricamento…';
}
