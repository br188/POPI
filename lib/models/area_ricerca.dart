// Area di ricerca (BUG-014) e limite ai suoi cambi (SEC-015).
//
// L'area di ricerca è la cella geohash di 5 caratteri (circa 5 km) del punto
// di partenza del luogo attivo, salvata nel documento PRIVATO
// `utenti/{uid}.areaRicerca`. Le regole ammettono le query dei papà vicini e
// degli eventi solo intorno a quella cella. Per non poter "spostare" l'area
// su tutta Italia in pochi minuti, i cambi sono al massimo 10 al giorno UTC,
// contati come le richieste di contatto (`areaGiorno` + `areeNelGiorno`).

/// Nomi dei campi di `utenti/{uid}` per l'area di ricerca e il contatore.
abstract final class CampiAreaRicerca {
  /// Cella di 5 caratteri del centro della ricerca.
  static const String campoAreaRicerca = 'areaRicerca';

  /// Giorno (mezzanotte UTC) a cui si riferisce [campoAreeNelGiorno].
  static const String campoAreaGiorno = 'areaGiorno';

  /// Cambi di area fatti nel giorno [campoAreaGiorno].
  static const String campoAreeNelGiorno = 'areeNelGiorno';
}

/// Limiti dell'area di ricerca (stessi valori di firestore.rules).
abstract final class CostantiAreaRicerca {
  /// Caratteri della cella dell'area (come CostantiVicini.precisioneCelle).
  static const int precisioneArea = 5;

  /// Cambi di `areaRicerca` ammessi per giorno UTC (SEC-015, decisione presa
  /// in vece di Bruno, docs/DECISIONI.md). Deve coincidere con
  /// `cambiAreaMassimiAlGiorno()` nelle regole.
  static const int cambiMassimiAlGiorno = 10;
}

/// Lanciata quando oggi l'area di ricerca è già stata cambiata 10 volte:
/// la nuova ricerca (in un'altra città o zona) non si può fare fino a
/// domani. Il designer mostra un messaggio del tipo: "Hai cambiato zona di
/// ricerca troppe volte oggi. Puoi cercare di nuovo in questa zona da
/// domani; intanto restano i risultati della zona precedente."
class EccezioneLimiteAreaRicerca implements Exception {
  const EccezioneLimiteAreaRicerca();

  /// Il limite giornaliero (per comporre il testo, es. "più di 10 volte").
  int get cambiMassimi => CostantiAreaRicerca.cambiMassimiAlGiorno;

  @override
  String toString() => 'EccezioneLimiteAreaRicerca';
}

/// Nuovo valore del contatore dopo un cambio di area, oppure `null` se oggi
/// (giorno UTC) i cambi sono già 10.
///
/// - Se [giorno] è oggi: [nelGiorno] + 1;
/// - altrimenti (ieri, assente): giorno = oggi e numero = 1.
({DateTime giorno, int numero})? contatoreDopoCambioArea({
  required DateTime? giorno,
  required int? nelGiorno,
  required DateTime ora,
}) {
  DateTime mezzanotte(DateTime d) {
    final u = d.toUtc();
    return DateTime.utc(u.year, u.month, u.day);
  }

  final oggi = mezzanotte(ora);
  final precedente = giorno != null && mezzanotte(giorno) == oggi
      ? (nelGiorno ?? 0)
      : 0;
  if (precedente >= CostantiAreaRicerca.cambiMassimiAlGiorno) return null;
  return (giorno: oggi, numero: precedente + 1);
}
