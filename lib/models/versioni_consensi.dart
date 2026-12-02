/// Versioni correnti dei testi legali (autenticazione.md §5, modello-dati.md §3).
///
/// Quando l'informativa o i termini cambiano, si aggiorna qui la versione:
/// gli utenti che hanno accettato una versione diversa vengono riportati
/// alla schermata Consensi (stato S3) e devono accettare di nuovo.
abstract final class VersioniConsensi {
  /// Versione corrente dell'informativa privacy (testo provvisorio).
  static const String informativa = '2026-12-provvisoria';

  /// Versione corrente dei termini d'uso (testo provvisorio).
  static const String termini = '2026-12-provvisori';
}
