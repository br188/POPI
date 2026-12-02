/// Costanti del profilo (profilo.md §5.7): un solo file usato da validatori,
/// servizi e interfaccia. `firestore.rules` e `storage.rules` riportano gli
/// stessi valori: se ne cambi uno qui, cambialo anche nelle regole.
abstract final class CostantiProfilo {
  // ---------- Interessi (§5.3) ----------

  /// Codici degli interessi, nell'ordine della tabella di §5.3.
  /// Le etichette ("Calcio e calcetto"...) sono testi del designer.
  static const List<String> interessi = [
    'calcio',
    'corsa',
    'bici',
    'escursioni',
    'nuoto',
    'palestra',
    'parchi',
    'natura',
    'cucina',
    'viaggi',
    'lettura',
    'musica',
    'cinemaSerie',
    'giochiDaTavolo',
    'videogiochi',
    'faiDaTe',
    'tecnologia',
    'fotografia',
    'museiCultura',
    'sportInTv',
  ];
  static const int interessiMinimo = 1;
  static const int interessiMassimo = 10;

  // ---------- Figli (§5.4) ----------

  /// Codici delle fasce d'età dei figli (insieme, non una per figlio).
  static const List<String> fasceFigli = [
    'inArrivo',
    '0-2',
    '3-5',
    '6-10',
    '11-14',
    '15-17',
  ];
  static const int figliMinimo = 0;
  static const int figliMassimo = 10;

  // ---------- Testi (§5.1, §5.5) ----------

  static const int nomeMinimo = 2;
  static const int nomeMassimo = 30;
  static const int presentazioneMassimo = 300;
  static const int cittaMassimo = 60;
  static const int quartiereMassimo = 60;

  // ---------- Posizione (§4) ----------

  /// Precisione del geohash SALVATO in `profili/{uid}.geohash` (~5 km).
  static const int precisioneGeohash = 5;

  /// Precisione del geohash intermedio (~1 km): solo in memoria, serve a
  /// ricavare la città dal centro della cella. Mai salvato.
  static const int precisioneGeohashIntermedio = 6;

  /// Tempo massimo per leggere la posizione (§3.2, §6).
  static const Duration attesaPosizione = Duration(seconds: 15);

  /// Paesi in cui cerca la "città a mano".
  /// LIMITE TEMPORANEO (decisione di Bruno, §3.3): si toglie aprendo all'estero.
  /// Modello e regole accettano già qualsiasi paese.
  static const List<String> paesiRicercaManuale = ['IT'];

  /// Ricerca della città: caratteri minimi, pausa di digitazione, risultati.
  static const int ricercaCaratteriMinimi = 2;
  static const Duration ricercaPausa = Duration(milliseconds: 500);
  static const int ricercaRisultatiMassimi = 5;

  // ---------- Limiti anti-profilo-falso (§7.8) ----------

  /// Intervallo minimo tra due cambi di nome o zona.
  static const Duration intervalloCambioIdentita = Duration(hours: 24);

  /// Distanza minima tra due scritture del profilo.
  static const Duration intervalloScritture = Duration(seconds: 10);

  // ---------- Foto (§5.2) ----------

  /// Lato della foto elaborata (quadrata), in pixel.
  static const int fotoLato = 512;

  /// Qualità JPEG della ricodifica.
  static const int fotoQualita = 85;

  /// Dimensione massima del file SCELTO (prima dell'elaborazione).
  static const int fotoSorgenteMassimaByte = 20 * 1024 * 1024;

  /// Dimensione massima del file CARICATO (regole Storage: meno di 1 MB).
  static const int fotoCaricataMassimaByte = 1024 * 1024;
}
