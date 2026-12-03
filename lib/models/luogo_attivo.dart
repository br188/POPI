// Il luogo attivo (citta-ricerca.md §4): dove il papà sta cercando papà ed
// eventi. Resta SOLO sul telefono: non va mai in Firestore né nei log.

import 'dart:convert';

import '../core/geo/geohash.dart';
import 'comune.dart';

/// I tre tipi di luogo attivo (§4.1).
enum TipoLuogo {
  /// "La mia zona di casa": centro della cella del proprio profilo.
  casa,

  /// "Usa la mia posizione": centro della cella geohash 5 della lettura.
  posizione,

  /// Comune scelto con la ricerca o dai recenti: centro del comune.
  comune,
}

/// Quello che si salva nelle preferenze (§4.3): solo tipo, codice ISTAT e,
/// per la posizione, il geohash di 5 caratteri. Mai coordinate.
class LuogoSalvato {
  const LuogoSalvato.casa() : tipo = TipoLuogo.casa, codice = null, geohash5 = null;

  const LuogoSalvato.comune(String this.codice)
    : tipo = TipoLuogo.comune,
      geohash5 = null;

  const LuogoSalvato.posizione({
    required String this.geohash5,
    required String this.codice,
  }) : tipo = TipoLuogo.posizione;

  final TipoLuogo tipo;

  /// Codice ISTAT del comune (tipi `comune` e `posizione`).
  final String? codice;

  /// Cella di 5 caratteri (solo tipo `posizione`).
  final String? geohash5;

  /// Testo JSON da salvare: `{"tipo":"comune","codice":"015146"}`.
  String inJson() => jsonEncode({
    'tipo': tipo.name,
    if (codice != null) 'codice': codice,
    if (geohash5 != null) 'geohash5': geohash5,
  });

  /// Legge il testo salvato; `null` se manca o non è valido (§4.3: si torna
  /// allo stato "Dove vuoi cercare papà?", senza errori).
  static LuogoSalvato? daJson(String? testo) {
    if (testo == null) return null;
    try {
      final m = jsonDecode(testo);
      if (m is! Map) return null;
      final codice = m['codice'];
      final cella = m['geohash5'];
      final codiceValido = codice is String && RegExp(r'^\d{6}$').hasMatch(codice);
      switch (m['tipo']) {
        case 'casa':
          return const LuogoSalvato.casa();
        case 'comune':
          return codiceValido ? LuogoSalvato.comune(codice) : null;
        case 'posizione':
          return codiceValido &&
                  cella is String &&
                  formatoGeohash(5).hasMatch(cella)
              ? LuogoSalvato.posizione(geohash5: cella, codice: codice)
              : null;
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is LuogoSalvato &&
      other.tipo == tipo &&
      other.codice == codice &&
      other.geohash5 == geohash5;

  @override
  int get hashCode => Object.hash(tipo, codice, geohash5);

  @override
  String toString() => 'LuogoSalvato(${tipo.name})';
}

/// Il luogo attivo "risolto", pronto per l'interfaccia e per le query.
///
/// Uso nel designer (barra della città, §3.1):
/// ```dart
/// switch (luogo) {
///   LuogoCasa(:final citta, :final quartiere) => ... // "Milano · Brera" + "La tua zona"
///   LuogoPosizione(:final comune) => ...             // "Vicino a te · Milano"
///   LuogoComune(:final etichetta) => ...             // "Roma" o "Calliano (TN)"
/// }
/// ```
sealed class LuogoAttivo {
  const LuogoAttivo();

  TipoLuogo get tipo;

  /// Centro della ricerca (§4.1): centro di una cella di 5 caratteri o
  /// centro di un comune, MAI una coordinata letta dal GPS. Non mostrarlo.
  Punto get puntoDiPartenza;

  /// Cosa salvare nelle preferenze.
  LuogoSalvato get salvato;
}

/// "La mia zona di casa" (dal profilo).
final class LuogoCasa extends LuogoAttivo {
  const LuogoCasa({
    required this.citta,
    required this.quartiere,
    required this.geohash5,
  });

  final String citta;

  /// `null` se il quartiere non è mostrato nel profilo.
  final String? quartiere;

  /// Cella del proprio profilo: solo per calcolare il punto di partenza.
  final String geohash5;

  @override
  TipoLuogo get tipo => TipoLuogo.casa;

  @override
  Punto get puntoDiPartenza => centroGeohash(geohash5);

  @override
  LuogoSalvato get salvato => const LuogoSalvato.casa();

  @override
  bool operator ==(Object other) =>
      other is LuogoCasa &&
      other.citta == citta &&
      other.quartiere == quartiere &&
      other.geohash5 == geohash5;

  @override
  int get hashCode => Object.hash(citta, quartiere, geohash5);

  @override
  String toString() => 'LuogoCasa($citta)';
}

/// "Usa la mia posizione": cella di 5 caratteri e comune più vicino.
final class LuogoPosizione extends LuogoAttivo {
  const LuogoPosizione({required this.geohash5, required this.comune});

  final String geohash5;

  /// Comune dell'elenco più vicino al centro della cella (§4.2).
  final Comune comune;

  @override
  TipoLuogo get tipo => TipoLuogo.posizione;

  @override
  Punto get puntoDiPartenza => centroGeohash(geohash5);

  @override
  LuogoSalvato get salvato =>
      LuogoSalvato.posizione(geohash5: geohash5, codice: comune.codice);

  @override
  bool operator ==(Object other) =>
      other is LuogoPosizione &&
      other.geohash5 == geohash5 &&
      other.comune == comune;

  @override
  int get hashCode => Object.hash(geohash5, comune);

  @override
  String toString() => 'LuogoPosizione(${comune.nome})';
}

/// Un comune scelto con la ricerca o dai recenti.
final class LuogoComune extends LuogoAttivo {
  const LuogoComune({required this.comune, required this.omonimo});

  final Comune comune;

  /// `true` se esiste un altro comune con lo stesso nome: la barra mostra la
  /// sigla della provincia (§3.1).
  final bool omonimo;

  /// Testo della barra: "Roma" oppure "Calliano (TN)".
  String get etichetta => omonimo ? comune.nomeConProvincia : comune.nome;

  @override
  TipoLuogo get tipo => TipoLuogo.comune;

  @override
  Punto get puntoDiPartenza => comune.punto;

  @override
  LuogoSalvato get salvato => LuogoSalvato.comune(comune.codice);

  @override
  bool operator ==(Object other) =>
      other is LuogoComune && other.comune == comune && other.omonimo == omonimo;

  @override
  int get hashCode => Object.hash(comune, omonimo);

  @override
  String toString() => 'LuogoComune(${comune.nome})';
}
