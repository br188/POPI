import '../core/geo/vicinanza.dart';
import 'affidabilita.dart';
import 'costanti_profilo.dart';
import 'profilo.dart';

/// Un papà mostrato nell'elenco o nella scheda (papa-vicini.md §3, §10.1).
///
/// Privacy per costruzione: il [profilo] che arriva all'interfaccia ha il
/// `geohash` SVUOTATO (stringa vuota) e la distanza è solo la [fascia].
/// Così nessun widget può mostrare per sbaglio la cella o i chilometri.
class PapaVicino {
  /// Crea il papà togliendo il geohash da [profilo].
  PapaVicino({
    required this.uid,
    required Profilo profilo,
    required this.fascia,
  }) : profilo = _senzaGeohash(profilo);

  static Profilo _senzaGeohash(Profilo p) => p.geohash.isEmpty
      ? p
      : Profilo.fromMap({...p.toMap(), Profilo.campoGeohash: ''});

  /// Identificativo del papà: chiave stabile della scheda (niente
  /// duplicati) e parametro del percorso `/papa/:uid`. Non mostrarlo.
  final String uid;

  /// Dati pubblici (nome, foto, città, quartiere, presentazione, interessi,
  /// figli). Le date servono solo a calcolare il livello: non mostrarle.
  final Profilo profilo;

  /// Fascia di distanza. Nell'elenco non è mai `null`; nella scheda di
  /// dettaglio è `null` se il papà ora è oltre 25 km (es. dopo un cambio di
  /// zona): in quel caso non si mostra nessuna distanza.
  final FasciaDistanza? fascia;

  /// Livello Nuovo/Attivo a [ora] (di solito `ref.read(orologioProvider)()`).
  LivelloAffidabilita livello(DateTime ora) =>
      livelloAffidabilita(profilo, ora);

  /// Interessi in comune con [miei], nell'ordine di [CostantiProfilo.interessi]
  /// (per evidenziarli e per "2 interessi in comune").
  List<String> interessiInComune(Iterable<String> miei) {
    final mieiInsieme = miei.toSet();
    return [
      for (final i in CostantiProfilo.interessi)
        if (mieiInsieme.contains(i) && profilo.interessi.contains(i)) i,
    ];
  }

  @override
  bool operator ==(Object other) =>
      other is PapaVicino &&
      other.uid == uid &&
      other.fascia == fascia &&
      other.profilo == profilo;

  @override
  int get hashCode => Object.hash(uid, fascia, profilo);

  /// Niente uid nel testo: evita che finisca nei log (§10.3).
  @override
  String toString() =>
      'PapaVicino(${profilo.nomeVisualizzato}, ${fascia?.name})';
}
