/// Costanti dei contatti (contatti.md §7) e della sicurezza tra utenti
/// (sicurezza.md §5).
///
/// `firestore.rules` riporta gli stessi numeri (200, 24 ore, 30 giorni, 20,
/// 500, 2–30): se ne cambi uno, cambialo in entrambi i posti.
abstract final class CostantiContatti {
  /// Lunghezza massima del saluto (in unità UTF-16: più severa delle regole).
  static const int salutoMassimo = 200;

  /// Chi ha chiuso (ritiro, rifiuto, rimozione, blocco) può riaprire dopo...
  static const Duration attesaRiaperturaChiHaChiuso = Duration(hours: 24);

  /// ...l'altro membro della coppia dopo 30 giorni (§4.3).
  static const Duration attesaRiaperturaAltro = Duration(days: 30);

  /// Nuove richieste (T1/T5) al giorno UTC per papà (§5.2).
  static const int richiesteMassimeAlGiorno = 20;

  /// Richieste ricevute mostrate in cima a Messaggi (§3.3).
  static const int ricevuteInAnteprima = 3;

  /// Attesa massima di un'azione su contatti e blocchi: oltre, "Nessuna
  /// connessione. Riprova." (§8). Le azioni non vanno mai in coda offline.
  static const Duration attesaMassimaAzioni = Duration(seconds: 10);
}

/// Costanti di blocchi e segnalazioni (sicurezza.md §5).
abstract final class CostantiSicurezza {
  /// Lunghezza minima e massima del nome salvato nel blocco (come il nome
  /// visualizzato del profilo).
  static const int nomeBloccatoMinimo = 2;
  static const int nomeBloccatoMassimo = 30;

  /// Lunghezza massima della nota di una segnalazione.
  static const int notaMassima = 500;
}
