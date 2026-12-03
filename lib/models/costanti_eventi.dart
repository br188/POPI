/// Costanti degli eventi (eventi.md §3–§5, §12).
///
/// `firestore.rules` riporta gli stessi numeri (lunghezze, 1 ora, 90 giorni,
/// 30 minuti–12 ore, 2–30 partecipanti, 3 eventi al giorno, 7 giorni, limit
/// 50): se ne cambi uno, cambialo in entrambi i posti.
abstract final class CostantiEventi {
  // --- Testi (caratteri Unicode, come `size()` nelle regole) ---
  static const int titoloMinimo = 5;
  static const int titoloMassimo = 80;
  static const int descrizioneMinimo = 10;
  static const int descrizioneMassimo = 1000;
  static const int luogoNomeMinimo = 2;
  static const int luogoNomeMassimo = 80;
  static const int indirizzoMassimo = 150;
  static const int comuneMassimo = 60;
  static const int notaCostoMassimo = 80;
  static const int motivoAnnullamentoMassimo = 200;

  /// Da quanti caratteri della descrizione si mostra il contatore.
  static const int contatoreDescrizioneDa = 900;

  // --- Date ---
  /// L'inizio deve essere almeno 1 ora dopo adesso...
  static const Duration anticipoMinimo = Duration(hours: 1);

  /// ...e al massimo 90 giorni dopo.
  static const Duration anticipoMassimo = Duration(days: 90);

  /// Durata: da 30 minuti a 12 ore, con passi di 30 minuti per "Altro".
  static const Duration durataMinima = Duration(minutes: 30);
  static const Duration durataMassima = Duration(hours: 12);
  static const Duration passoDurata = Duration(minutes: 30);

  /// Passo dell'ora di inizio (minuti).
  static const int passoOraMinuti = 15;

  /// Durate proposte nel passo "Quando" ("Altro" a parte).
  static const List<Duration> durateProposte = [
    Duration(hours: 1),
    Duration(hours: 2),
    Duration(hours: 3),
    Duration(hours: 4), // "Mezza giornata (4 ore)"
  ];

  /// La chat resta scrivibile fino a 7 giorni dopo la fine; un evento
  /// annullato resta in "I miei" per 7 giorni dalla fine prevista.
  static const Duration chatApertaDopoFine = Duration(days: 7);

  /// "Passati e annullati" degli ultimi 30 giorni.
  static const Duration passatiMostrati = Duration(days: 30);

  // --- Partecipanti e limiti ---
  static const int partecipantiMinimo = 2;
  static const int partecipantiMassimo = 30;
  static const int partecipantiPredefinito = 8;

  /// Eventi creati al giorno UTC per papà (contatore in `utenti/{uid}`).
  static const int eventiMassimiAlGiorno = 3;

  // --- Ricerca ---
  /// Raggio fisso della ricerca (nessun selettore, §4.1).
  static const int raggioKm = 25;

  /// Precisione del geohash del luogo e delle celle della query.
  static const int precisioneCelle = 4;

  /// Limite di `whereIn` (alle latitudini italiane le celle sono al più 16).
  static const int celleMassime = 30;

  /// Eventi per pagina dell'elenco.
  static const int paginaEventi = 20;

  /// `request.query.limit <= 50` nelle regole (RE8).
  static const int limiteQueryRegole = 50;

  /// Decimali delle coordinate del luogo (5 ≈ 1 m).
  static const int decimaliLuogo = 5;

  /// Risultati massimi della ricerca del luogo nella creazione.
  static const int risultatiLuogoMassimi = 5;

  /// Paese in cui si possono creare eventi.
  static const String paeseAmmesso = 'IT';

  /// Chat di eventi ascoltate per il pallino in Messaggi (§5.4).
  static const int chatEventiAscoltate = 20;

  /// Eventi per batch nell'estensione del blocco (T6).
  static const int eventiPerBloccoInUnBatch = 5;

  /// Attesa massima di Pubblica, Partecipa, Non vengo più, Modifica,
  /// Annulla: oltre, "Serve la connessione..." (nessuna coda offline).
  static const Duration attesaMassimaAzioni = Duration(seconds: 10);
}
