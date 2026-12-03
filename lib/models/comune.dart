import '../core/geo/geohash.dart';

/// Un comune dell'elenco incluso nell'app (citta-ricerca.md §5.3).
///
/// Il centro ([punto]) è un dato pubblico (il centro del paese), non la
/// posizione di qualcuno: si può usare come punto di partenza delle ricerche.
class Comune {
  const Comune({
    required this.codice,
    required this.nome,
    required this.provincia,
    required this.punto,
    required this.abitanti,
  });

  /// Codice ISTAT di 6 cifre (testo, es. `015146` per Milano).
  final String codice;

  /// Nome ufficiale; per i bilingui la forma italiana e quella straniera
  /// ("Bolzano/Bozen").
  final String nome;

  /// Sigla della provincia (es. `MI`).
  final String provincia;

  /// Centro del comune (4 decimali, ~10 m).
  final Punto punto;

  /// Abitanti: servono solo a ordinare i suggerimenti.
  final int abitanti;

  /// Il paese è implicito: per ora l'elenco contiene solo comuni italiani
  /// (citta-ricerca.md §5.4).
  String get paese => 'IT';

  /// Testo dei suggerimenti: "Calliano (TN)" (§3.2, la sigla c'è sempre).
  String get nomeConProvincia => '$nome ($provincia)';

  /// Crea il comune da una voce del file JSON (`c`, `n`, `p`, `lat`, `lng`,
  /// `ab`). Lancia [FormatException] se manca un campo o il codice non è di
  /// 6 cifre.
  factory Comune.daVoce(Map<String, dynamic> voce) {
    final codice = voce['c'];
    final nome = voce['n'];
    final provincia = voce['p'];
    final lat = voce['lat'];
    final lng = voce['lng'];
    final ab = voce['ab'];
    if (codice is! String ||
        !RegExp(r'^\d{6}$').hasMatch(codice) ||
        nome is! String ||
        nome.isEmpty ||
        provincia is! String ||
        lat is! num ||
        lng is! num) {
      throw const FormatException('Voce del comune non valida');
    }
    return Comune(
      codice: codice,
      nome: nome,
      provincia: provincia,
      punto: Punto(lat.toDouble(), lng.toDouble()),
      abitanti: ab is int ? ab : 0,
    );
  }

  @override
  bool operator ==(Object other) => other is Comune && other.codice == codice;

  @override
  int get hashCode => codice.hashCode;

  @override
  String toString() => 'Comune($nomeConProvincia)';
}
