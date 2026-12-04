// Papà vicini (papa-vicini.md §4, §6, §9): raggio, filtri, esclusioni,
// elenco paginato e scheda di un papà, esposti alle schermate.
//
// Schema:
//   luogoAttivoProvider   ─┐ (P5.0: punto di partenza = centro del luogo attivo)
//   raggioViciniProvider  ─┤
//   uidEsclusiProvider    ─┼─> elencoViciniProvider (query a pagine per fascia)
//   filtriViciniProvider  ─┘        │ i filtri NON rilanciano le query:
//                                   │ rifiltrano in memoria le pagine lette
//   schedaPapaProvider(uid)  rilettura `get` di un profilo per la scheda

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/geo/geohash.dart';
import '../core/geo/vicinanza.dart';
import '../models/area_ricerca.dart';
import '../models/costanti_vicini.dart';
import '../models/errore_profilo.dart';
import '../models/filtri_vicini.dart';
import '../models/papa_vicino.dart';
import '../models/relazione_contatto.dart';
import 'area_ricerca_provider.dart';
import 'citta_provider.dart';
import 'contatti_provider.dart' show documentoContattoProvider;
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'sicurezza_provider.dart';
import 'stato_accesso_provider.dart';

export 'sicurezza_provider.dart'
    show esclusioniPronteProvider, uidEsclusiProvider;

/// Nel log solo il tipo di errore: mai geohash, uid o filtri (§10.3).
void _registra(String operazione, Object errore) {
  final tipo = errore is EccezioneProfilo
      ? errore.errore.name
      : errore.runtimeType.toString();
  developer.log('$operazione fallita: $tipo', name: 'popi.vicini');
}

// ---------------------------------------------------------------------------
// Raggio
// ---------------------------------------------------------------------------

/// Raggio di ricerca in km: 5, 10 o 25 (§1, §8.2).
///
/// Uso:
/// ```dart
/// final km = ref.watch(raggioViciniProvider);              // 5, 10 o 25
/// ref.read(raggioViciniProvider.notifier).imposta(25);     // selettore
/// ```
/// Il valore iniziale è `utenti/{uid}.raggioKm` (10 se manca o non è
/// ammesso). Cambiandolo l'elenco riparte da capo e il nuovo valore si salva
/// in Firestore; se il salvataggio fallisce la ricerca usa comunque il nuovo
/// raggio, senza messaggi (§9).
class RaggioViciniNotifier extends Notifier<int> {
  /// Scelta fatta in questa sessione (vince sul valore salvato).
  int? _scelto;
  String? _uid;

  @override
  int build() {
    final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (uid != _uid) {
      _uid = uid;
      _scelto = null; // altro utente: si riparte dal suo valore salvato
    }
    final salvato = ref.watch(
      documentoUtenteProvider.select((a) => a.value?.raggioKmEffettivo),
    );
    return _scelto ?? salvato ?? CostantiVicini.raggioPredefinitoKm;
  }

  /// Imposta il raggio. Nessuna scrittura se il valore non cambia.
  /// Lancia [ArgumentError] se [km] non è 5, 10 o 25.
  Future<void> imposta(int km) async {
    if (!CostantiVicini.raggiAmmessiKm.contains(km)) {
      throw ArgumentError.value(km, 'km', 'ammessi: 5, 10, 25');
    }
    if (km == state) return;
    _scelto = km;
    state = km;
    final uid = _uid;
    if (uid == null) return;
    try {
      await ref.read(repositoryViciniProvider).salvaRaggio(uid, km);
    } on EccezioneProfilo catch (e) {
      // Nessun messaggio bloccante (§9): al prossimo avvio vale il salvato.
      _registra('salvaRaggio', e);
    }
  }
}

final raggioViciniProvider = NotifierProvider<RaggioViciniNotifier, int>(
  RaggioViciniNotifier.new,
);

// ---------------------------------------------------------------------------
// Filtri ed esclusioni
// ---------------------------------------------------------------------------

/// Filtri di fasce d'età e interessi (§6). Restano finché l'app è aperta,
/// non si salvano mai.
///
/// Uso:
/// ```dart
/// final filtri = ref.watch(filtriViciniProvider);   // filtri.numeroAttivi
/// final n = ref.read(filtriViciniProvider.notifier);
/// n.invertiFascia('0-2'); n.invertiInteresse('calcio');
/// n.selezionaMieiInteressi(); n.azzera();
/// ```
class FiltriViciniNotifier extends Notifier<FiltriVicini> {
  @override
  FiltriVicini build() {
    // Un altro utente sullo stesso telefono riparte senza filtri.
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return FiltriVicini.nessuno;
  }

  void invertiFascia(String codice) => state = state.conFasciaInvertita(codice);

  void invertiInteresse(String codice) =>
      state = state.conInteresseInvertito(codice);

  void impostaFasce(Iterable<String> codici) => state = state.conFasce(codici);

  void impostaInteressi(Iterable<String> codici) =>
      state = state.conInteressi(codici);

  /// Scorciatoia "I miei interessi": seleziona tutti gli interessi del
  /// proprio profilo (§6.2).
  void selezionaMieiInteressi() {
    final miei = ref.read(profiloUtenteProvider).value?.interessi ?? const [];
    state = state.conInteressi(miei);
  }

  /// "Azzera filtri".
  void azzera() => state = FiltriVicini.nessuno;
}

final filtriViciniProvider =
    NotifierProvider<FiltriViciniNotifier, FiltriVicini>(
      FiltriViciniNotifier.new,
    );

// `uidEsclusiProvider` (§6.4) da M3 è reale e vive in `sicurezza_provider.dart`
// (il mio uid + i bloccati in entrambe le direzioni): è riesportato qui per
// chi lo importava da questo file.

// ---------------------------------------------------------------------------
// Elenco
// ---------------------------------------------------------------------------

/// Stato dell'elenco dei papà vicini (Home).
class StatoElencoVicini {
  const StatoElencoVicini({
    required this.raggioKm,
    required this.filtri,
    this.papa = const [],
    this.letti = 0,
    this.caricamentoIniziale = true,
    this.caricandoAltri = false,
    this.finito = false,
    this.serveCaricaAltri = false,
    this.daCache = false,
    this.errore,
    this.profiloNascosto = false,
    this.luogo,
    this.senzaLuogo = false,
    this.limiteAreaRicerca = false,
  });

  /// SEC-015: oggi l'area di ricerca è già cambiata 10 volte e questa zona
  /// non si può cercare fino a domani (`EccezioneLimiteAreaRicerca` del
  /// repository). Nessuna query è stata fatta; [errore] vale `sconosciuto`
  /// come ripiego, ma al posto del testo generico va mostrato un messaggio
  /// dedicato, es. "Hai cambiato zona di ricerca troppe volte oggi
  /// (massimo 10). Riprova domani o torna alla zona di prima." ("Riprova"
  /// non serve: fallirebbe di nuovo fino a mezzanotte UTC).
  final bool limiteAreaRicerca;

  /// Raggio della ricerca in corso (5, 10, 25).
  final int raggioKm;

  /// Luogo attivo da cui sono calcolate le fasce (P5.0): serve alla riga
  /// "Distanze approssimate da [Milano · Brera / la tua posizione / il
  /// centro di Roma]. Nessuno vede dove abiti." (citta-ricerca.md §3.8).
  final LuogoAttivo? luogo;

  /// Nessun luogo attivo (citta-ricerca.md §3.3): al posto dell'elenco la
  /// scheda "Dove vuoi cercare papà?" con "Usa la mia posizione" e il campo
  /// "Cerca un comune". Nessuna query.
  final bool senzaLuogo;

  /// Filtri applicati a [papa].
  final FiltriVicini filtri;

  /// Papà da mostrare, già filtrati ed esclusi, ordinati per fascia (prima
  /// `entro5`, poi `da5a10`, poi `da10a25`); chiave della scheda = `uid`.
  final List<PapaVicino> papa;

  /// Documenti ricevuti finora in questa ricerca (prima dei filtri).
  final int letti;

  /// Primo caricamento in corso: mostrare 3–5 scheletri.
  final bool caricamentoIniziale;

  /// Caricamento di altre pagine in corso: indicatore in coda.
  final bool caricandoAltri;

  /// Non ci sono altre pagine da leggere.
  final bool finito;

  /// Il caricamento si è fermato al tetto di 100 letture: in coda mostrare
  /// "Carica altri" (tocco esplicito → `caricaAltri()`), non caricare da soli.
  final bool serveCaricaAltri;

  /// Almeno una pagina viene dalla cache: banner "Sei offline: l'elenco
  /// potrebbe non essere aggiornato."
  final bool daCache;

  /// Errore dell'ultimo caricamento (`nessunaRete` o `sconosciuto`).
  /// Vedi [erroreSchermoIntero] e [erroreInCoda].
  final ErroreProfilo? errore;

  /// Il proprio profilo è nascosto: banner "Il tuo profilo è nascosto: gli
  /// altri papà non ti vedono." con link a Modifica profilo.
  final bool profiloNascosto;

  /// Sezioni non vuote, nell'ordine delle fasce (CV4).
  Map<FasciaDistanza, List<PapaVicino>> get sezioni {
    final mappa = <FasciaDistanza, List<PapaVicino>>{};
    for (final fascia in FasciaDistanza.values) {
      final lista = [
        for (final p in papa)
          if (p.fascia == fascia) p,
      ];
      if (lista.isNotEmpty) mappa[fascia] = lista;
    }
    return mappa;
  }

  /// Errore da mostrare al posto dell'elenco (nessuna scheda mostrata).
  /// `nessunaRete`: "Nessuna connessione. Controlla la rete e riprova.";
  /// altrimenti "Qualcosa è andato storto. Riprova.". Pulsante → `riprova()`.
  bool get erroreSchermoIntero => errore != null && papa.isEmpty;

  /// Errore in coda all'elenco: "Non riusciamo a caricare altri papà." +
  /// "Riprova" (→ `riprova()`); le schede già mostrate restano.
  bool get erroreInCoda => errore != null && papa.isNotEmpty;

  /// Ricerca terminata senza nessuna scheda da mostrare.
  bool get vuoto =>
      !senzaLuogo &&
      papa.isEmpty &&
      finito &&
      errore == null &&
      !caricamentoIniziale;

  /// Vuoto senza filtri: "Ancora nessun papà entro {raggio} km." (con
  /// "Cerca entro 25 km" se [puoAllargare]).
  bool get vuotoSenzaFiltri => vuoto && !filtri.attivi;

  /// Vuoto con filtri: "Nessun papà corrisponde ai filtri." + "Azzera filtri".
  bool get vuotoConFiltri => vuoto && filtri.attivi;

  /// `true` se il raggio è minore di 25 (si può proporre "Cerca entro 25 km").
  bool get puoAllargare => raggioKm < CostantiVicini.raggiAmmessiKm.last;

  StatoElencoVicini copia({
    FiltriVicini? filtri,
    List<PapaVicino>? papa,
    int? letti,
    bool? caricamentoIniziale,
    bool? caricandoAltri,
    bool? finito,
    bool? serveCaricaAltri,
    bool? daCache,
    ErroreProfilo? errore,
    bool togliErrore = false,
    bool? profiloNascosto,
    bool? limiteAreaRicerca,
  }) => StatoElencoVicini(
    raggioKm: raggioKm,
    filtri: filtri ?? this.filtri,
    papa: papa ?? this.papa,
    letti: letti ?? this.letti,
    caricamentoIniziale: caricamentoIniziale ?? this.caricamentoIniziale,
    caricandoAltri: caricandoAltri ?? this.caricandoAltri,
    finito: finito ?? this.finito,
    serveCaricaAltri: serveCaricaAltri ?? this.serveCaricaAltri,
    daCache: daCache ?? this.daCache,
    errore: togliErrore ? null : (errore ?? this.errore),
    profiloNascosto: profiloNascosto ?? this.profiloNascosto,
    luogo: luogo,
    senzaLuogo: senzaLuogo,
    limiteAreaRicerca: limiteAreaRicerca ?? this.limiteAreaRicerca,
  );

  @override
  String toString() =>
      'StatoElencoVicini(${papa.length} papà, '
      'raggio $raggioKm, iniziale: $caricamentoIniziale, '
      'finito: $finito, errore: ${errore?.name})';
}

/// Elenco dei papà vicini (Home, §3.1, §4).
///
/// Uso:
/// ```dart
/// final stato = ref.watch(elencoViciniProvider);
/// final elenco = ref.read(elencoViciniProvider.notifier);
/// // a ~5 schede dalla fine, se !stato.finito && !stato.serveCaricaAltri:
/// elenco.caricaAltri();
/// elenco.riprova();      // pulsanti "Riprova"
/// elenco.ricomincia();   // trascinamento verso il basso
/// ```
/// L'elenco riparte da capo da solo quando cambiano utente, luogo attivo
/// (barra della città, P5.0), raggio o esclusioni; i filtri invece rifiltrano le
/// pagine già lette senza nuove query (CV15) e, se le schede visibili sono
/// poche, proseguono dal punto raggiunto.
class ElencoViciniNotifier extends Notifier<StatoElencoVicini> {
  /// Gruppi di celle da interrogare, in ordine di fascia.
  List<GruppoCelle> _piano = const [];

  /// BUG-014: centro dell'area di ricerca (cella di 5 caratteri del punto
  /// di partenza) da dichiarare in `utenti/{me}.areaRicerca` prima della
  /// prima query (con `dichiaratoreAreaRicercaProvider`, che ricorda
  /// l'ultima area scritta).
  String? _areaDaDichiarare;
  String? _uidArea;

  /// Gruppo in corso e cursore (`startAfter`) dentro il gruppo.
  int _gruppo = 0;
  String? _cursore;

  /// Tutti i papà ricevuti in questa ricerca, prima di filtri ed esclusioni.
  final List<PapaVicino> _ricevuti = [];

  /// Uid già ricevuti (nessun duplicato) o tolti (scheda non disponibile).
  final Set<String> _uidVisti = {};
  final Set<String> _rimossi = {};

  /// Tutte le pagine finora vengono dalla cache?
  bool _soloCache = true;

  /// Identificativo della ricerca: le risposte di ricerche superate (cambio
  /// rapido di raggio...) si scartano (§9).
  int _generazione = 0;
  bool _occupato = false;

  @override
  StatoElencoVicini build() {
    final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
    // P5.0: il punto di partenza è il centro del luogo attivo, non più la
    // cella del proprio profilo (citta-ricerca.md §3.8, §4.1).
    final luogoPronto = ref.watch(
      luogoAttivoProvider.select((a) => a.hasValue || a.hasError),
    );
    final luogo = ref.watch(luogoAttivoProvider.select((a) => a.value?.luogo));
    // Aspettiamo il documento privato (raggio salvato) per non fare una
    // prima ricerca a 10 km subito superata da quella al raggio salvato.
    final documentoPronto = ref.watch(
      documentoUtenteProvider.select((a) => a.hasValue || a.hasError),
    );
    final raggio = ref.watch(raggioViciniProvider);
    // M3: prima di mostrare la prima pagina servono i blocchi (CS4: nessun
    // papà bloccato deve comparire nemmeno per un istante).
    final esclusioniPronte = ref.watch(esclusioniPronteProvider);
    ref.listen(filtriViciniProvider, (_, _) => _filtriCambiati());
    ref.listen(uidEsclusiProvider, (_, _) => _aggiornaVisibili());
    ref.listen(
      profiloUtenteProvider.select((a) => a.value?.visibile),
      (_, visibile) => state = state.copia(profiloNascosto: visibile == false),
    );

    // Nuova ricerca: si azzera tutto.
    _generazione++;
    _occupato = false;
    _gruppo = 0;
    _cursore = null;
    _ricevuti.clear();
    _uidVisti.clear();
    _rimossi.clear();
    _soloCache = true;
    _piano = const [];

    final iniziale = StatoElencoVicini(
      raggioKm: raggio,
      filtri: ref.read(filtriViciniProvider),
      profiloNascosto: ref.read(profiloUtenteProvider).value?.visibile == false,
      luogo: luogo,
    );
    // Senza utente o con luogo e documenti ancora in lettura non si interroga.
    if (uid == null || !luogoPronto || !documentoPronto || !esclusioniPronte) {
      return iniziale;
    }
    if (luogo == null) {
      // "Dove vuoi cercare papà?" (§3.3): nessuna query.
      return StatoElencoVicini(
        raggioKm: raggio,
        filtri: iniziale.filtri,
        profiloNascosto: iniziale.profiloNascosto,
        caricamentoIniziale: false,
        finito: true,
        senzaLuogo: true,
      );
    }
    try {
      _piano = pianoQueryDa(luogo.puntoDiPartenza, raggio);
      _areaDaDichiarare = codificaGeohash(
        luogo.puntoDiPartenza,
        CostantiVicini.precisioneCelle,
      );
      _uidArea = uid;
    } on FormatException catch (e) {
      _registra('pianoQuery', e);
      return iniziale.copia(
        caricamentoIniziale: false,
        finito: true,
        errore: ErroreProfilo.sconosciuto,
      );
    }
    final generazione = _generazione;
    // Si parte dopo `build` (non si può cambiare lo stato durante build).
    Future.microtask(() => _carica(generazione));
    return iniziale;
  }

  /// BUG-014: le regole ammettono la query solo con celle entro l'area
  /// dichiarata in `utenti/{me}.areaRicerca`. Si scrive solo quando cambia.
  /// Se la scrittura fallisce (es. offline) si prova comunque la query:
  /// offline risponde la cache; online, se il server la nega, l'elenco
  /// mostra l'errore con "Riprova", che ritenta anche la dichiarazione.
  /// SEC-015: `EccezioneLimiteAreaRicerca` (10 cambi oggi) invece NON si
  /// assorbe: la query verrebbe negata, quindi si ferma il caricamento.
  Future<void> _dichiaraArea() async {
    final area = _areaDaDichiarare;
    final uid = _uidArea;
    if (area == null || uid == null) return;
    try {
      await ref.read(dichiaratoreAreaRicercaProvider).dichiara(uid, area);
    } on EccezioneLimiteAreaRicerca {
      rethrow;
    } catch (e) {
      _registra('impostaAreaRicerca', e);
    }
  }

  /// Carica altre pagine (scorrimento o "Carica altri").
  /// Non fa nulla se un caricamento è in corso o non c'è altro da leggere.
  Future<void> caricaAltri() => _carica(_generazione);

  /// Pulsanti "Riprova": da capo se non c'è nulla da mostrare o se la
  /// ricerca era finita (es. offline), altrimenti dalla pagina fallita.
  Future<void> riprova() async {
    if (state.papa.isEmpty || state.finito) {
      ricomincia();
    } else {
      await caricaAltri();
    }
  }

  /// Ricerca da capo (trascinamento verso il basso).
  void ricomincia() => ref.invalidateSelf();

  /// Toglie un papà dall'elenco in memoria (scheda "non più disponibile",
  /// §9, CV22). Non torna nemmeno ricaricando altre pagine.
  void rimuovi(String uid) {
    _rimossi.add(uid);
    _ricevuti.removeWhere((p) => p.uid == uid);
    _aggiornaVisibili();
  }

  List<PapaVicino> _visibili() => filtraPapaVicini(
    _ricevuti,
    filtri: ref.read(filtriViciniProvider),
    uidEsclusi: ref.read(uidEsclusiProvider),
  );

  void _aggiornaVisibili() {
    state = state.copia(
      papa: _visibili(),
      filtri: ref.read(filtriViciniProvider),
    );
  }

  void _filtriCambiati() {
    _aggiornaVisibili();
    // Con filtri più stretti le schede possono essere poche: si prosegue dal
    // punto raggiunto (nuove pagine, mai quelle già lette).
    final s = state;
    if (!s.caricamentoIniziale &&
        !s.finito &&
        s.errore == null &&
        s.papa.length < CostantiVicini.schedeMinimePerCaricamento) {
      _carica(_generazione);
    }
  }

  /// Un "caricamento" (§4.4): pagine successive finché si mostrano almeno
  /// 10 nuove schede o si sono letti 100 documenti o le celle sono finite.
  Future<void> _carica(int generazione) async {
    if (generazione != _generazione || _occupato) return;
    if (_gruppo >= _piano.length) return;
    _occupato = true;
    final primeVisibili = state.papa.length;
    var lettiQui = 0;
    // Tutto il caricamento sta dentro il `try`: anche un errore prima della
    // prima lettura (es. il repository non si crea) finisce nello stato di
    // errore e non sfugge come eccezione non gestita.
    try {
      state = state.copia(
        caricandoAltri: !state.caricamentoIniziale,
        serveCaricaAltri: false,
        togliErrore: true,
      );
      final repository = ref.read(repositoryViciniProvider);
      await _dichiaraArea();
      if (generazione != _generazione) return;
      while (_gruppo < _piano.length &&
          state.papa.length - primeVisibili <
              CostantiVicini.schedeMinimePerCaricamento &&
          lettiQui < CostantiVicini.lettureMassimePerCaricamento) {
        final gruppo = _piano[_gruppo];
        final pagina = await repository.cercaPagina(
          celle: gruppo.celle,
          limite: CostantiVicini.paginaElenco,
          dopoUid: _cursore,
        );
        if (generazione != _generazione) return; // ricerca superata
        lettiQui += pagina.letti;
        _soloCache = _soloCache && pagina.daCache;
        for (final d in pagina.documenti) {
          if (_rimossi.contains(d.uid) || !_uidVisti.add(d.uid)) continue;
          _ricevuti.add(
            PapaVicino(uid: d.uid, profilo: d.profilo, fascia: gruppo.fascia),
          );
        }
        if (pagina.letti < CostantiVicini.paginaElenco ||
            pagina.ultimoUid == null) {
          _gruppo++; // gruppo esaurito: si passa al successivo
          _cursore = null;
        } else {
          _cursore = pagina.ultimoUid;
        }
        // Filtro ed esclusioni PRIMA di mostrare la pagina (niente lampeggi).
        state = state.copia(
          papa: _visibili(),
          letti: state.letti + pagina.letti,
          daCache: state.daCache || pagina.daCache,
        );
      }
      final finito = _gruppo >= _piano.length;
      // Nessuna rete e niente in cache: l'elenco "vuoto" non è affidabile.
      final esclusi = ref.read(uidEsclusiProvider);
      final offlineSenzaDati =
          finito &&
          _soloCache &&
          _ricevuti.every((p) => esclusi.contains(p.uid));
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        finito: finito,
        serveCaricaAltri:
            !finito &&
            state.papa.length - primeVisibili <
                CostantiVicini.schedeMinimePerCaricamento,
        errore: offlineSenzaDati ? ErroreProfilo.nessunaRete : null,
        daCache: offlineSenzaDati ? false : null,
      );
    } on EccezioneLimiteAreaRicerca catch (e) {
      if (generazione != _generazione) return;
      _registra('cercaVicini', e);
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        finito: true,
        errore: ErroreProfilo.sconosciuto,
        limiteAreaRicerca: true,
      );
    } on EccezioneProfilo catch (e) {
      if (generazione != _generazione) return;
      _registra('cercaVicini', e);
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        errore: e.errore,
      );
    } catch (e) {
      // Errore inatteso (es. un limite violato): mai silenzioso.
      if (generazione != _generazione) return;
      _registra('cercaVicini', e);
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        errore: ErroreProfilo.sconosciuto,
      );
    } finally {
      if (generazione == _generazione) _occupato = false;
    }
  }
}

final elencoViciniProvider =
    NotifierProvider<ElencoViciniNotifier, StatoElencoVicini>(
      ElencoViciniNotifier.new,
    );

// ---------------------------------------------------------------------------
// Scheda di un papà
// ---------------------------------------------------------------------------

/// Scheda di un papà (`/papa/:uid`, §3.2): rilegge il profilo con un `get`
/// (1 lettura) per essere sicuri che sia ancora visibile.
///
/// Uso: `ref.watch(schedaPapaProvider(uid))` → `AsyncValue<PapaVicino?>`:
/// - `AsyncData(null)`: "Questo profilo non è più disponibile." + "Torna
///   all'elenco" (il papà viene tolto anche dall'elenco in memoria);
/// - `AsyncError` con [EccezioneProfilo] `nessunaRete` o `sconosciuto`;
/// - `AsyncData(papa)`: `papa.fascia` è calcolata dal luogo attivo (lo
///   stesso dell'elenco, P5.0) ed è `null` se oltre 25 km o senza luogo.
///   Il testo dice da dove: "a meno di 5 km dal centro di Roma" / "da te"
///   (`luogoAttivoProvider`).
/// Il proprio uid va reindirizzato a `/profilo` dal router prima di qui.
final schedaPapaProvider = FutureProvider.autoDispose
    .family<PapaVicino?, String>(
      // Nessun nuovo tentativo automatico di Riverpod: l'errore resta a schermo
      // finché il papà tocca "Riprova" (`ref.invalidate(schedaPapaProvider(uid))`),
      // così non si consumano letture in silenzio.
      retry: (_, _) => null,
      (ref, uid) async {
        final origine = ref
            .watch(luogoAttivoProvider.select((a) => a.value?.luogo))
            ?.puntoDiPartenza;
        // M3: si aspetta di conoscere i blocchi; un papà escluso (bloccato
        // in una delle due direzioni) è "non disponibile" senza leggere nulla.
        if (!ref.watch(esclusioniPronteProvider)) {
          return Completer<PapaVicino?>().future; // resta in caricamento
        }
        final escluso = ref.watch(
          uidEsclusiProvider.select((e) => e.contains(uid)),
        );
        if (escluso) return null;
        try {
          final profilo = await ref
              .read(repositoryViciniProvider)
              .leggiProfilo(uid);
          // M3 (contatti.md §4.5, RC21): un profilo NASCOSTO resta visibile
          // a chi ha con lui una richiesta in attesa o un contatto accettato.
          final nascostoMaInRelazione =
              profilo != null &&
              !profilo.visibile &&
              await _relazioneAperta(ref, uid);
          if (profilo == null ||
              !profilo.completo ||
              (!profilo.visibile && !nascostoMaInRelazione) ||
              profilo.sospeso) {
            ref.read(elencoViciniProvider.notifier).rimuovi(uid);
            return null;
          }
          return PapaVicino(
            uid: uid,
            profilo: profilo,
            fascia: origine == null || profilo.geohash == null
                ? null
                : fasciaDaPunto(origine, profilo.geohash!),
          );
        } on EccezioneProfilo catch (e) {
          _registra('leggiProfiloVicino', e);
          rethrow;
        }
      },
    );

/// C'è una richiesta in attesa o un contatto accettato con [uid]? Se il
/// documento non si riesce a leggere si risponde `false` (prudenza: il
/// profilo nascosto non si mostra).
Future<bool> _relazioneAperta(Ref ref, String uid) async {
  try {
    final documento = await ref.read(documentoContattoProvider(uid).future);
    return documento != null && documento.stato != StatoContatto.chiusa;
  } catch (e) {
    _registra('relazioneScheda', e);
    return false;
  }
}
