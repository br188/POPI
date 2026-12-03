/// Il documento `blocchi/{bloccante}_{bloccato}` (sicurezza.md §5.1).
///
/// Chi blocca non può più leggere il profilo dell'altro: per l'elenco
/// "Papà bloccati" si salva il nome visualizzato al momento del blocco.
class Blocco {
  const Blocco({
    required this.bloccante,
    required this.bloccato,
    required this.nomeBloccato,
    required this.creatoIl,
  });

  static const String campoBloccante = 'bloccante';
  static const String campoBloccato = 'bloccato';
  static const String campoNomeBloccato = 'nomeBloccato';
  static const String campoCreatoIl = 'creatoIl';

  /// Tutti e soli i campi ammessi dalle regole.
  static const List<String> campi = [
    campoBloccante,
    campoBloccato,
    campoNomeBloccato,
    campoCreatoIl,
  ];

  final String bloccante;
  final String bloccato;

  /// 2–30 caratteri: il nome dell'altro quando l'ho bloccato.
  final String nomeBloccato;

  /// Ora del server; `null` subito dopo la scrittura.
  final DateTime? creatoIl;

  /// Id del documento: `{bloccante}_{bloccato}` (direzione importante:
  /// `A_B` e `B_A` sono due blocchi distinti, §4.4).
  String get id => idBlocco(bloccante, bloccato);

  /// Da una mappa con le date già convertite; `null` se il documento è rotto.
  static Blocco? fromMap(Map<String, dynamic> mappa) {
    final bloccante = mappa[campoBloccante];
    final bloccato = mappa[campoBloccato];
    if (bloccante is! String || bloccato is! String) return null;
    final nome = mappa[campoNomeBloccato];
    final creato = mappa[campoCreatoIl];
    return Blocco(
      bloccante: bloccante,
      bloccato: bloccato,
      nomeBloccato: nome is String ? nome : '',
      creatoIl: creato is DateTime ? creato : null,
    );
  }

  Map<String, Object?> toMap() => {
    campoBloccante: bloccante,
    campoBloccato: bloccato,
    campoNomeBloccato: nomeBloccato,
    campoCreatoIl: creatoIl,
  };

  @override
  bool operator ==(Object other) =>
      other is Blocco &&
      other.bloccante == bloccante &&
      other.bloccato == bloccato &&
      other.nomeBloccato == nomeBloccato &&
      other.creatoIl == creatoIl;

  @override
  int get hashCode => Object.hash(bloccante, bloccato, nomeBloccato, creatoIl);

  /// Niente uid né nome nei log (§8.4).
  @override
  String toString() => 'Blocco()';
}

/// Id di `blocchi/{bloccante}_{bloccato}`.
String idBlocco(String bloccante, String bloccato) => '${bloccante}_$bloccato';

/// Ordina i blocchi dal più recente (elenco "Papà bloccati", §3.2); quelli
/// appena scritti (data non ancora arrivata dal server) vanno in cima.
List<Blocco> ordinaBlocchiRecenti(Iterable<Blocco> blocchi) {
  final lista = List.of(blocchi);
  lista.sort((a, b) {
    final da = a.creatoIl, db = b.creatoIl;
    if (da == null && db == null) return a.bloccato.compareTo(b.bloccato);
    if (da == null) return -1;
    if (db == null) return 1;
    final c = db.compareTo(da);
    return c != 0 ? c : a.bloccato.compareTo(b.bloccato);
  });
  return lista;
}

/// Insieme degli uid da non mostrare mai (sicurezza.md §5.3):
/// `{me} ∪ {chi ho bloccato} ∪ {chi mi ha bloccato}`.
Set<String> calcolaUidEsclusi({
  required String me,
  required Iterable<Blocco> bloccatiDaMe,
  required Iterable<Blocco> chiMiHaBloccato,
}) => {
  me,
  for (final b in bloccatiDaMe)
    if (b.bloccante == me) b.bloccato,
  for (final b in chiMiHaBloccato)
    if (b.bloccato == me) b.bloccante,
};
