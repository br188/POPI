/// Stato locale di un messaggio (chat.md §3.2): non è salvato in Firestore.
enum StatoMessaggio {
  /// Scritto ma non ancora confermato dal server (icona orologio): anche
  /// offline, finché la coda di Firestore non lo invia.
  inInvio,

  /// Salvato sul server.
  inviato,

  /// Rifiutato dal server o fallito: "Non inviato · Tocca per riprovare".
  nonInviato,
}

/// Un messaggio `chat/{chatId}/messaggi/{id}` (chat.md §5.2).
///
/// Non contiene nulla di specifico della chat 1:1 (CM16): lo stesso modello
/// serve alla chat dell'evento in M5.
class Messaggio {
  const Messaggio({
    required this.id,
    required this.autore,
    required this.testo,
    required this.inviatoIl,
    this.stato = StatoMessaggio.inviato,
  });

  static const String campoAutore = 'autore';
  static const String campoTesto = 'testo';
  static const String campoInviatoIl = 'inviatoIl';

  /// Tutti e soli i campi (niente allegati, niente "letto").
  static const List<String> campi = [campoAutore, campoTesto, campoInviatoIl];

  final String id;
  final String autore;
  final String testo;

  /// Ora del server; `null` per i messaggi in invio non ancora confermati
  /// (cloud_firestore 7 non offre la stima negli snapshot: il provider usa
  /// l'ora locale d'invio per ordinarli).
  final DateTime? inviatoIl;
  final StatoMessaggio stato;

  /// `true` se l'ho scritto io (bolla a destra).
  bool mio(String me) => autore == me;

  Messaggio conStato(StatoMessaggio nuovo) => Messaggio(
    id: id,
    autore: autore,
    testo: testo,
    inviatoIl: inviatoIl,
    stato: nuovo,
  );

  /// Da una mappa con le date già convertite; `null` se il documento è rotto.
  static Messaggio? fromMap(
    String id,
    Map<String, dynamic> mappa, {
    StatoMessaggio stato = StatoMessaggio.inviato,
  }) {
    final autore = mappa[campoAutore];
    final testo = mappa[campoTesto];
    if (autore is! String || testo is! String) return null;
    final ora = mappa[campoInviatoIl];
    return Messaggio(
      id: id,
      autore: autore,
      testo: testo,
      inviatoIl: ora is DateTime ? ora : null,
      stato: stato,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Messaggio &&
      other.id == id &&
      other.autore == autore &&
      other.testo == testo &&
      other.inviatoIl == inviatoIl &&
      other.stato == stato;

  @override
  int get hashCode => Object.hash(id, autore, testo, inviatoIl, stato);

  /// Mai il testo né l'autore nei log (§9).
  @override
  String toString() => 'Messaggio(${stato.name})';
}

/// Ordine cronologico (dal più vecchio): per `inviatoIl`, poi per id come
/// la query (`orderBy inviatoIl, __name__`). Senza data vanno in fondo
/// (sono appena scritti).
int confrontaMessaggi(Messaggio a, Messaggio b) {
  final da = a.inviatoIl, db = b.inviatoIl;
  if (da != null && db != null) {
    final c = da.compareTo(db);
    if (c != 0) return c;
  } else if (da == null && db != null) {
    return 1;
  } else if (da != null && db == null) {
    return -1;
  }
  return a.id.compareTo(b.id);
}

/// Unisce per id i messaggi già in memoria con quelli arrivati (pagine
/// vecchie o ascoltatore delle ultime 30), senza duplicati.
///
/// I messaggi sono immutabili, quindi a parità di id vince semplicemente
/// l'ultima versione ricevuta (cambia solo lo stato o la data stimata →
/// definitiva). Un messaggio uscito dalla finestra delle ultime 30 resta in
/// memoria (chat.md §4.4). Restituisce l'elenco in ordine cronologico.
List<Messaggio> unisciMessaggi(
  Iterable<Messaggio> esistenti,
  Iterable<Messaggio> arrivati,
) {
  final perId = <String, Messaggio>{for (final m in esistenti) m.id: m};
  for (final m in arrivati) {
    perId[m.id] = m;
  }
  return perId.values.toList()..sort(confrontaMessaggi);
}
