// Utilità geohash (profilo.md §4).
//
// Un geohash trasforma latitudine e longitudine in una stringa: ogni carattere
// in più restringe la cella. Con 5 caratteri la cella è di circa 5 km, con 6
// di circa 1 km. Funzioni pure, senza dipendenze: si testano facilmente.
//
// Come funziona: si dimezza a turno l'intervallo della longitudine
// (-180..180) e quello della latitudine (-90..90). Ogni dimezzamento produce
// un bit (1 = metà superiore, 0 = inferiore); ogni 5 bit diventano un
// carattere dell'alfabeto "base32 geohash" (senza a, i, l, o).

/// Alfabeto del geohash (32 caratteri: niente `a`, `i`, `l`, `o`).
const String alfabetoGeohash = '0123456789bcdefghjkmnpqrstuvwxyz';

/// Espressione regolare di un geohash valido di [lunghezza] caratteri.
/// Le regole Firestore usano lo stesso alfabeto.
RegExp formatoGeohash(int lunghezza) =>
    RegExp('^[0-9b-hjkmnp-z]{$lunghezza}\$');

/// Un punto geografico (latitudine e longitudine in gradi).
///
/// Usato solo in memoria: un [Punto] letto dal GPS non va MAI salvato,
/// registrato nei log o passato ad altri servizi (§4.2).
class Punto {
  const Punto(this.latitudine, this.longitudine);

  final double latitudine;
  final double longitudine;

  /// Non stampiamo le coordinate per non farle finire nei log per sbaglio.
  @override
  String toString() => 'Punto(nascosto)';
}

/// I limiti di una cella geohash.
class CellaGeohash {
  const CellaGeohash({
    required this.latMin,
    required this.latMax,
    required this.lngMin,
    required this.lngMax,
  });

  final double latMin;
  final double latMax;
  final double lngMin;
  final double lngMax;

  /// Centro della cella.
  Punto get centro => Punto((latMin + latMax) / 2, (lngMin + lngMax) / 2);

  /// `true` se [punto] è dentro la cella (bordi inclusi).
  bool contiene(Punto punto) =>
      punto.latitudine >= latMin &&
      punto.latitudine <= latMax &&
      punto.longitudine >= lngMin &&
      punto.longitudine <= lngMax;
}

/// Codifica [punto] in un geohash di [precisione] caratteri (1–12).
String codificaGeohash(Punto punto, int precisione) {
  if (precisione < 1 || precisione > 12) {
    throw ArgumentError.value(precisione, 'precisione', 'deve essere 1–12');
  }
  final lat = punto.latitudine;
  final lng = punto.longitudine;
  if (lat.isNaN ||
      lng.isNaN ||
      lat < -90 ||
      lat > 90 ||
      lng < -180 ||
      lng > 180) {
    throw ArgumentError('Coordinate fuori intervallo');
  }

  var latMin = -90.0, latMax = 90.0;
  var lngMin = -180.0, lngMax = 180.0;
  final risultato = StringBuffer();
  var bitPari = true; // il primo bit è della longitudine
  var bit = 0;
  var valore = 0;

  while (risultato.length < precisione) {
    if (bitPari) {
      final meta = (lngMin + lngMax) / 2;
      if (lng >= meta) {
        valore = (valore << 1) | 1;
        lngMin = meta;
      } else {
        valore = valore << 1;
        lngMax = meta;
      }
    } else {
      final meta = (latMin + latMax) / 2;
      if (lat >= meta) {
        valore = (valore << 1) | 1;
        latMin = meta;
      } else {
        valore = valore << 1;
        latMax = meta;
      }
    }
    bitPari = !bitPari;
    bit++;
    if (bit == 5) {
      risultato.write(alfabetoGeohash[valore]);
      bit = 0;
      valore = 0;
    }
  }
  return risultato.toString();
}

/// Restituisce i limiti della cella di [geohash].
/// Lancia [FormatException] se contiene caratteri fuori alfabeto.
CellaGeohash cellaGeohash(String geohash) {
  var latMin = -90.0, latMax = 90.0;
  var lngMin = -180.0, lngMax = 180.0;
  var bitPari = true;
  for (final carattere in geohash.split('')) {
    final valore = alfabetoGeohash.indexOf(carattere);
    if (valore < 0) {
      throw FormatException('Carattere geohash non valido', geohash);
    }
    for (var i = 4; i >= 0; i--) {
      final uno = (valore >> i) & 1 == 1;
      if (bitPari) {
        final meta = (lngMin + lngMax) / 2;
        if (uno) {
          lngMin = meta;
        } else {
          lngMax = meta;
        }
      } else {
        final meta = (latMin + latMax) / 2;
        if (uno) {
          latMin = meta;
        } else {
          latMax = meta;
        }
      }
      bitPari = !bitPari;
    }
  }
  return CellaGeohash(
    latMin: latMin,
    latMax: latMax,
    lngMin: lngMin,
    lngMax: lngMax,
  );
}

/// Centro della cella di [geohash].
Punto centroGeohash(String geohash) => cellaGeohash(geohash).centro;
