import 'costanti_profilo.dart';
import 'papa_vicino.dart';
import 'profilo.dart';

/// Filtri dell'elenco dei papà vicini (papa-vicini.md §6).
///
/// Si applicano SUL TELEFONO alle pagine già lette (non nella query) e
/// restano in memoria finché l'app è aperta: non si salvano mai in Firestore
/// (rivelerebbero preferenze).
class FiltriVicini {
  /// Crea i filtri tenendo solo codici ammessi (§6.1, §6.2).
  FiltriVicini({
    Set<String> fasceFigli = const {},
    Set<String> interessi = const {},
  }) : fasceFigli = Set.unmodifiable(
         fasceFigli.where(CostantiProfilo.fasceFigli.contains),
       ),
       interessi = Set.unmodifiable(
         interessi.where(CostantiProfilo.interessi.contains),
       );

  /// Nessun filtro attivo.
  static final FiltriVicini nessuno = FiltriVicini();

  /// Fasce d'età dei figli scelte (codici di [CostantiProfilo.fasceFigli]).
  final Set<String> fasceFigli;

  /// Interessi scelti (codici di [CostantiProfilo.interessi]).
  final Set<String> interessi;

  /// Numero da mostrare sul pulsante "Filtri" (un'unità per valore scelto).
  int get numeroAttivi => fasceFigli.length + interessi.length;

  /// `true` se almeno un filtro è attivo.
  bool get attivi => numeroAttivi > 0;

  /// Regola di §6.3: OR dentro ogni categoria, AND tra le categorie.
  /// Con il filtro sulle fasce attivo, chi non ha indicato fasce è escluso.
  bool passa(Profilo profilo) {
    final fasceOk =
        fasceFigli.isEmpty || profilo.figliFasce.any(fasceFigli.contains);
    final interessiOk =
        interessi.isEmpty || profilo.interessi.any(interessi.contains);
    return fasceOk && interessiOk;
  }

  /// Copia con la fascia [codice] aggiunta o tolta.
  FiltriVicini conFasciaInvertita(String codice) => FiltriVicini(
    fasceFigli: _inverti(fasceFigli, codice),
    interessi: interessi,
  );

  /// Copia con l'interesse [codice] aggiunto o tolto.
  FiltriVicini conInteresseInvertito(String codice) => FiltriVicini(
    fasceFigli: fasceFigli,
    interessi: _inverti(interessi, codice),
  );

  /// Copia con gli interessi sostituiti (es. "I miei interessi").
  FiltriVicini conInteressi(Iterable<String> codici) =>
      FiltriVicini(fasceFigli: fasceFigli, interessi: codici.toSet());

  /// Copia con le fasce sostituite.
  FiltriVicini conFasce(Iterable<String> codici) =>
      FiltriVicini(fasceFigli: codici.toSet(), interessi: interessi);

  static Set<String> _inverti(Set<String> insieme, String codice) =>
      insieme.contains(codice)
      ? ({...insieme}..remove(codice))
      : {...insieme, codice};

  @override
  bool operator ==(Object other) =>
      other is FiltriVicini &&
      other.fasceFigli.length == fasceFigli.length &&
      other.interessi.length == interessi.length &&
      other.fasceFigli.containsAll(fasceFigli) &&
      other.interessi.containsAll(interessi);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(fasceFigli),
    Object.hashAllUnordered(interessi),
  );

  /// Nessun dettaglio nel testo: i filtri scelti non vanno nei log (§10.3).
  @override
  String toString() => 'FiltriVicini($numeroAttivi attivi)';
}

/// Applica esclusioni e filtri (§6.3, §6.4) PRIMA di mostrare una pagina.
///
/// - [uidEsclusi]: il proprio uid e, da M3, i bloccati in entrambe le
///   direzioni. Chi è nell'insieme non compare mai.
/// - [filtri]: fasce d'età e interessi.
/// L'ordine di [papa] è conservato.
List<PapaVicino> filtraPapaVicini(
  Iterable<PapaVicino> papa, {
  required FiltriVicini filtri,
  required Set<String> uidEsclusi,
}) => [
  for (final p in papa)
    if (!uidEsclusi.contains(p.uid) && filtri.passa(p.profilo)) p,
];
