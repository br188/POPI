/// Versioni correnti dei testi legali (autenticazione.md §5, modello-dati.md §3).
///
/// Quando l'informativa o i termini cambiano, si aggiorna qui la versione:
/// gli utenti che hanno accettato una versione diversa vengono riportati
/// alla schermata Consensi (stato S3) e devono accettare di nuovo.
abstract final class VersioniConsensi {
  /// Versione corrente dell'informativa privacy (testo provvisorio).
  /// M1 (profilo.md §7.4): nuova versione per profilo, zona e foto; gli
  /// utenti di M0 tornano alla schermata Consensi.
  /// M2 (papa-vicini.md §8.4): nuova versione per livello di affidabilità,
  /// raggio salvato e visibilità nel raggio degli altri papà.
  /// M3–M4 (sicurezza.md §8.3): versione unica per contatti, saluti,
  /// blocchi, segnalazioni, chat e contatore giornaliero delle richieste.
  /// P5.0 (citta-ricerca.md §7, §10): luogo attivo e recenti solo sul
  /// telefono, comune più vicino calcolato sul telefono, zona di casa
  /// facoltativa e rimovibile, attribuzione ISTAT e GeoNames.
  /// P5 (informativa-P5.md): area di ricerca sul server, eventi, mappe
  /// OpenFreeMap.
  static const String informativa = '2027-02-eventi-mappe-provvisoria-2';

  /// Versione corrente dei termini d'uso (testo provvisorio).
  static const String termini = '2026-12-provvisori';
}
