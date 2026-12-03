// Vicinanza tra celle geohash di 5 caratteri (papa-vicini.md §4.2, §5).
//
// Funzioni pure, senza Firebase: si provano con i valori di §12.1.
//
// Idea: non conosciamo la posizione di nessuno, solo la cella di ~5 km in cui
// vive (il geohash del profilo). La "distanza" tra due papà è quindi la
// distanza tra i CENTRI delle due celle. Per cercare i vicini elenchiamo le
// celle intorno alla nostra il cui centro è entro il raggio scelto, e poi
// chiediamo a Firestore i profili con `geohash in [quelle celle]`.

import 'dart:math' as math;

import '../../models/costanti_vicini.dart';
import 'geohash.dart';

/// Fascia di distanza mostrata all'utente (§5.1). È l'UNICA informazione di
/// distanza che arriva all'interfaccia: mai il numero di chilometri.
enum FasciaDistanza {
  /// `d < 5` km, compresa la stessa cella: "Meno di 5 km".
  entro5,

  /// `5 ≤ d < 10` km: "Tra 5 e 10 km".
  da5a10,

  /// `10 ≤ d ≤ 25` km: "Tra 10 e 25 km".
  da10a25,
}

/// Lato di una cella di 5 caratteri in gradi: 180/4096 = 360/8192, uguale in
/// latitudine e in longitudine (12 bit di latitudine e 13 di longitudine).
const double latoCellaGradi = 180 / 4096;

double _radianti(double gradi) => gradi * math.pi / 180;

/// Distanza in km tra due punti con la formula dell'emisenoverso (haversine)
/// e raggio terrestre [CostantiVicini.raggioTerrestreKm].
///
/// Uso interno e test: il risultato non va MAI mostrato né passato ai widget.
double distanzaHaversineKm(Punto a, Punto b) {
  final dLat = _radianti(b.latitudine - a.latitudine);
  final dLon = _radianti(b.longitudine - a.longitudine);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(_radianti(a.latitudine)) *
          math.cos(_radianti(b.latitudine)) *
          math.pow(math.sin(dLon / 2), 2);
  return 2 *
      CostantiVicini.raggioTerrestreKm *
      math.asin(math.min(1.0, math.sqrt(h)));
}

/// Distanza in km tra i centri delle celle [cellaA] e [cellaB].
/// Lancia [FormatException] se una cella contiene caratteri non validi.
/// Uso interno e test (vedi [distanzaHaversineKm]).
double distanzaTraCelleKm(String cellaA, String cellaB) =>
    distanzaHaversineKm(centroGeohash(cellaA), centroGeohash(cellaB));

/// Fascia di una distanza [km] tra centri, oppure `null` se oltre 25 km.
FasciaDistanza? fasciaPerDistanza(double km) {
  final soglie = CostantiVicini.soglieFasceKm;
  if (km.isNaN || km < 0) return null;
  if (km < soglie[0]) return FasciaDistanza.entro5;
  if (km < soglie[1]) return FasciaDistanza.da5a10;
  if (km <= soglie[2]) return FasciaDistanza.da10a25;
  return null;
}

/// Fascia tra la mia cella e quella di un altro papà, oppure `null` se oltre
/// 25 km o se una delle due celle non è valida (dato rotto: meglio non
/// mostrare nessuna distanza che una sbagliata).
FasciaDistanza? fasciaTraCelle(String miaCella, String altraCella) {
  try {
    return fasciaPerDistanza(distanzaTraCelleKm(miaCella, altraCella));
  } on FormatException {
    return null;
  }
}

/// Fasce ammesse per un raggio: 5 → solo `entro5`; 10 → `entro5`, `da5a10`;
/// 25 → tutte. Un raggio non ammesso vale come il predefinito (10).
List<FasciaDistanza> fascePerRaggio(int raggioKm) =>
    switch (raggioNormalizzato(raggioKm)) {
      5 => const [FasciaDistanza.entro5],
      25 => FasciaDistanza.values,
      _ => const [FasciaDistanza.entro5, FasciaDistanza.da5a10],
    };

/// Riporta un valore qualsiasi (letto da Firestore) a un raggio ammesso:
/// `5`, `10` o `25`; ogni altro valore (anche `null`, `10.5`, `"10"`)
/// diventa [CostantiVicini.raggioPredefinitoKm] (§9).
int raggioNormalizzato(Object? valore) =>
    valore is int && CostantiVicini.raggiAmmessiKm.contains(valore)
    ? valore
    : CostantiVicini.raggioPredefinitoKm;

/// Riporta una longitudine in [-180, 180).
double _normalizzaLongitudine(double lon) {
  final x = (lon + 180) % 360;
  return (x < 0 ? x + 360 : x) - 180;
}

/// Celle di 5 caratteri il cui centro è entro [raggioKm] dal centro di
/// [miaCella], raggruppate per fascia e nell'ordine delle fasce (§4.2).
///
/// - Comprende sempre [miaCella] (in `entro5`).
/// - Ogni cella compare una sola volta; dentro una fascia l'ordine è per
///   distanza e poi per codice (stabile).
/// - Le fasce vuote non compaiono nella mappa.
///
/// Riferimento a Milano (`u0nd9`): 5 km → 5 celle, 10 km → 17, 25 km → 117.
/// Lancia [FormatException] se [miaCella] non è un geohash valido di 5
/// caratteri.
Map<FasciaDistanza, List<String>> celleEntroRaggio(
  String miaCella,
  int raggioKm,
) {
  if (!formatoGeohash(CostantiVicini.precisioneCelle).hasMatch(miaCella)) {
    throw FormatException('Cella non valida');
  }
  return celleEntroRaggioDa(centroGeohash(miaCella), raggioKm);
}

/// Come [celleEntroRaggio], ma a partire da un punto qualsiasi [centro]
/// (P5.0, citta-ricerca.md §4.1: il centro di un comune dell'elenco o il
/// centro di una cella). Le distanze sono tra [centro] e i CENTRI delle celle.
/// La cella che contiene [centro] c'è sempre: il suo centro dista al massimo
/// mezza diagonale (circa 3,5 km), quindi è nella fascia `entro5`.
///
/// [centro] non deve MAI essere una posizione letta dal GPS: solo il centro
/// di una cella o di un comune.
Map<FasciaDistanza, List<String>> celleEntroRaggioDa(
  Punto centro,
  int raggioKm,
) {
  final raggio = raggioNormalizzato(raggioKm);
  final ammesse = fascePerRaggio(raggio);

  // Quante righe (latitudine) al massimo: una riga è lunga ~4,9 km ovunque.
  // Una riga in più perché [centro] può stare ovunque dentro la sua cella.
  final kmPerRiga =
      CostantiVicini.raggioTerrestreKm * _radianti(latoCellaGradi);
  final righeMassime = (raggio / kmPerRiga).ceil() + 2;
  // Colonne al massimo: mezzo giro del mondo (oltre si ripete).
  const colonneMassime = 4096;
  // Mezza diagonale di una cella (km, per eccesso): il centro della cella
  // che contiene un punto campionato dista da quel punto al massimo così.
  final mezzaDiagonale = kmPerRiga * math.sqrt2 / 2 + 0.1;

  final trovate = <String, double>{};
  for (var i = -righeMassime; i <= righeMassime; i++) {
    final lat = centro.latitudine + i * latoCellaGradi;
    // Celle oltre i poli: non esistono (§4.2 punto 3).
    if (lat < -90 || lat > 90) continue;
    // Lungo una riga la distanza cresce allontanandosi dalla colonna 0:
    // ci fermiamo quando anche il centro più vicino possibile è fuori raggio.
    for (final verso in const [1, -1]) {
      for (var j = verso == 1 ? 0 : 1; j <= colonneMassime; j++) {
        final lon = _normalizzaLongitudine(
          centro.longitudine + verso * j * latoCellaGradi,
        );
        final punto = Punto(lat, lon);
        if (distanzaHaversineKm(centro, punto) - mezzaDiagonale > raggio) {
          break;
        }
        final codice = codificaGeohash(punto, CostantiVicini.precisioneCelle);
        final d = distanzaHaversineKm(centro, centroGeohash(codice));
        if (d > raggio) continue;
        final fascia = fasciaPerDistanza(d);
        if (fascia == null || !ammesse.contains(fascia)) continue;
        trovate.putIfAbsent(codice, () => d);
      }
    }
  }

  final perFascia = <FasciaDistanza, List<String>>{};
  for (final fascia in FasciaDistanza.values) {
    final celle =
        trovate.entries
            .where((e) => fasciaPerDistanza(e.value) == fascia)
            .toList()
          ..sort((a, b) {
            final c = a.value.compareTo(b.value);
            return c != 0 ? c : a.key.compareTo(b.key);
          });
    if (celle.isNotEmpty) perFascia[fascia] = [for (final e in celle) e.key];
  }
  return perFascia;
}

/// Fascia tra un punto di partenza [origine] (centro del luogo attivo) e la
/// cella di un altro papà, oppure `null` se oltre 25 km o se la cella non è
/// valida (P5.0, citta-ricerca.md §3.8).
FasciaDistanza? fasciaDaPunto(Punto origine, String altraCella) {
  try {
    return fasciaPerDistanza(
      distanzaHaversineKm(origine, centroGeohash(altraCella)),
    );
  } on FormatException {
    return null;
  }
}

/// Un gruppo di celle interrogato con UNA query: al più
/// [CostantiVicini.celleMassimePerQuery] celle (24), tutte della stessa fascia.
class GruppoCelle {
  const GruppoCelle(this.fascia, this.celle);

  final FasciaDistanza fascia;
  final List<String> celle;

  @override
  String toString() => 'GruppoCelle(${fascia.name}, ${celle.length} celle)';
}

/// Piano delle query di una ricerca (§4.3): le fasce in ordine e, dentro
/// ogni fascia, gruppi di al massimo [CostantiVicini.celleMassimePerQuery]
/// celle (24).
/// Esempio a 25 km da Milano: 1 + 1 + 5 gruppi (5, 12, 24, 24, 24, 24, 4 celle).
List<GruppoCelle> pianoQuery(String miaCella, int raggioKm) =>
    _piano(celleEntroRaggio(miaCella, raggioKm));

/// Come [pianoQuery], ma dal punto di partenza del luogo attivo (P5.0).
List<GruppoCelle> pianoQueryDa(Punto centro, int raggioKm) =>
    _piano(celleEntroRaggioDa(centro, raggioKm));

List<GruppoCelle> _piano(Map<FasciaDistanza, List<String>> celle) {
  final piano = <GruppoCelle>[];
  const passo = CostantiVicini.celleMassimePerQuery;
  celle.forEach((fascia, lista) {
    for (var i = 0; i < lista.length; i += passo) {
      final fine = math.min(i + passo, lista.length);
      piano.add(GruppoCelle(fascia, List.unmodifiable(lista.sublist(i, fine))));
    }
  });
  return piano;
}
