// Finto (fake) del repository dei papà vicini, in memoria.
//
// Uso (anche per designer e tester):
//   final vicini = RepositoryViciniFinto()..aggiungiDatiDiProva();
//   ProviderScope(overrides: [repositoryViciniProvider.overrideWithValue(vicini)])
//
// Si comporta come la query vera (papa-vicini.md §4.3): solo profili completi,
// visibili e non sospesi, `geohash in celle`, ordine per uid, `startAfter`,
// `limit`. Registra ogni query in [query] per contare letture e controllare
// i limiti (CV5, CV15).

import 'dart:async';

import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/services/firestore_repository_vicini.dart'
    show controllaRichiestaPagina;
import 'package:popi/services/repository_vicini.dart';

/// Una query ricevuta dal finto.
typedef QueryRicevuta = ({List<String> celle, int limite, String? dopoUid});

/// Profilo di prova nella cella [geohash].
Profilo profiloVicino({
  String nome = 'Papà',
  String geohash = 'u0nd9',
  List<String> interessi = const ['calcio'],
  List<String> figliFasce = const [],
  int? figliNumero,
  bool visibile = true,
  bool sospeso = false,
  bool completo = true,
  String presentazione = '',
  DateTime? creatoIl,
  DateTime? fotoAggiornataIl,
}) {
  final data = creatoIl ?? DateTime.utc(2026, 11, 1);
  return Profilo(
    nomeVisualizzato: nome,
    fotoAggiornataIl: fotoAggiornataIl,
    presentazione: presentazione,
    interessi: interessi,
    figliNumero: figliNumero,
    figliFasce: figliFasce,
    citta: 'Milano',
    quartiere: null,
    paese: 'IT',
    geohash: geohash,
    visibile: visibile,
    sospeso: sospeso,
    completo: completo,
    creatoIl: data,
    aggiornatoIl: data,
    identitaCambiataIl: data,
  );
}

class RepositoryViciniFinto implements RepositoryVicini {
  /// Profili presenti nel "database", per uid.
  final Map<String, Profilo> profili = {};

  /// Query ricevute, in ordine.
  final List<QueryRicevuta> query = [];

  /// Letture `get` della scheda ricevute (uid).
  final List<String> letture = [];

  /// M3: uid di profili NASCOSTI che `leggiProfilo` restituisce comunque
  /// (come le regole per un contatto o una richiesta in attesa, RC21).
  final Set<String> nascostiLeggibili = {};

  /// Raggi salvati, in ordine: (uid, km).
  final List<(String, int)> raggiSalvati = [];

  /// Se impostato, la prossima query (o lettura) lancia questo errore.
  ErroreProfilo? prossimoErrore;

  /// Se impostato, anche il salvataggio del raggio fallisce.
  ErroreProfilo? erroreSalvaRaggio;

  /// Se `true` le pagine risultano lette dalla cache (nessuna rete).
  bool daCache = false;

  /// Se impostato, ogni query aspetta questo completer prima di rispondere
  /// (per provare le risposte superate).
  Completer<void>? attesa;

  /// Carica i dati di prova di papa-vicini.md §12.1 (utente che cerca nella
  /// cella `u0nd9`) con uid uguali ai nomi: P0–P7, PN, PS, F1–F4.
  void aggiungiDatiDiProva() {
    const celle = {
      'P0': 'u0nd9',
      'P1': 'u0ndd',
      'P2': 'u0ndc',
      'P3': 'u0ndf',
      'P4': 'u0ne1',
      'P5': 'u0nds',
      'P6': 'u0nf8',
      'P7': 'u0nf9',
    };
    celle.forEach(
      (uid, cella) => profili[uid] = profiloVicino(nome: uid, geohash: cella),
    );
    profili['PN'] = profiloVicino(nome: 'PN', visibile: false);
    profili['PS'] = profiloVicino(nome: 'PS', sospeso: true);
    profili['F1'] = profiloVicino(
      nome: 'F1',
      geohash: 'u0ndd',
      figliFasce: ['0-2'],
      interessi: ['calcio'],
    );
    profili['F2'] = profiloVicino(
      nome: 'F2',
      geohash: 'u0ndd',
      figliFasce: ['3-5', '6-10'],
      interessi: ['cucina', 'parchi'],
    );
    profili['F3'] = profiloVicino(
      nome: 'F3',
      geohash: 'u0ndc',
      figliFasce: [],
      interessi: ['calcio', 'parchi'],
    );
    profili['F4'] = profiloVicino(
      nome: 'F4',
      geohash: 'u0ndc',
      figliFasce: ['0-2', '3-5'],
      interessi: ['lettura'],
    );
  }

  ErroreProfilo? _consumaErrore() {
    final e = prossimoErrore;
    prossimoErrore = null;
    return e;
  }

  @override
  Future<PaginaVicini> cercaPagina({
    required List<String> celle,
    required int limite,
    String? dopoUid,
  }) async {
    controllaRichiestaPagina(celle: celle, limite: limite);
    query.add((celle: List.of(celle), limite: limite, dopoUid: dopoUid));
    final a = attesa;
    if (a != null) await a.future;
    final errore = _consumaErrore();
    if (errore != null) throw EccezioneProfilo(errore);
    final uid = profili.keys.toList()..sort();
    final risultati = <({String uid, Profilo profilo})>[];
    for (final u in uid) {
      if (dopoUid != null && u.compareTo(dopoUid) <= 0) continue;
      final p = profili[u]!;
      if (!p.completo || !p.visibile || p.sospeso) continue;
      if (!celle.contains(p.geohash)) continue;
      risultati.add((uid: u, profilo: p));
      if (risultati.length == limite) break;
    }
    return PaginaVicini(
      documenti: risultati,
      daCache: daCache,
      letti: risultati.length,
      ultimoUid: risultati.isEmpty ? null : risultati.last.uid,
    );
  }

  @override
  Future<Profilo?> leggiProfilo(String uid) async {
    letture.add(uid);
    final errore = _consumaErrore();
    if (errore != null) throw EccezioneProfilo(errore);
    final p = profili[uid];
    // M3 (RC21): un profilo nascosto è leggibile solo da chi ha con lui una
    // relazione aperta: il test lo indica con [nascostiLeggibili].
    final visibile =
        p != null && (p.visibile || nascostiLeggibili.contains(uid));
    if (p == null || !p.completo || !visibile || p.sospeso) return null;
    return p;
  }

  @override
  Future<void> salvaRaggio(String uid, int raggioKm) async {
    final errore = erroreSalvaRaggio;
    if (errore != null) throw EccezioneProfilo(errore);
    raggiSalvati.add((uid, raggioKm));
  }

  /// BUG-014: aree di ricerca dichiarate (uid, cella), in ordine.
  final List<(String, String)> areeDichiarate = [];

  @override
  Future<void> impostaAreaRicerca(String uid, String cella) async {
    areeDichiarate.add((uid, cella));
  }
}
