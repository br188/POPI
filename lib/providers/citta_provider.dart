// Barra della città (citta-ricerca.md §3.1–§4): luogo attivo unico per Papà
// vicini ed Eventi, comuni recenti, ricerca nell'elenco dei comuni e "Usa la
// mia posizione". Tutto resta sul telefono: nessuna scrittura in Firestore.
//
// Schema:
//   elencoComuniProvider ─┐
//   luogoCasaProvider    ─┼─> luogoAttivoProvider ──> elencoViciniProvider
//   preferenze locali    ─┘          ▲                 schedaPapaProvider
//   ricercaComuniProvider (suggerimenti)  │                (eventi in M5)
//   posizioneBarraProvider ───────────────┘

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/comune.dart';
import '../models/costanti_citta.dart';
import '../models/errore_luogo.dart';
import '../models/luogo_attivo.dart';
import '../services/elenco_comuni.dart';
import '../services/preferenze_locali.dart';
import '../services/servizio_posizione.dart';
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

export '../models/luogo_attivo.dart';
export '../models/errore_luogo.dart';
export '../models/comune.dart';

/// Nel log solo il tipo di errore: mai codici di comune, geohash o
/// coordinate (CR30).
void _registra(String operazione, Object errore) {
  developer.log('$operazione fallita: ${errore.runtimeType}',
      name: 'popi.citta');
}

// ---------------------------------------------------------------------------
// Zona di casa vista come luogo
// ---------------------------------------------------------------------------

/// La zona di casa del proprio profilo come [LuogoCasa], oppure `null` se
/// il profilo non ha zona (o non esiste). Cambia solo quando cambiano città,
/// quartiere o cella del profilo.
final luogoCasaProvider = FutureProvider<LuogoCasa?>((ref) async {
  try {
    final zona = await ref.watch(
      profiloUtenteProvider.selectAsync(
        (p) => p == null || p.cittaCasa == null || p.geohash == null
            ? null
            : (citta: p.cittaCasa!, quartiere: p.quartiere, cella: p.geohash!),
      ),
    );
    if (zona == null) return null;
    return LuogoCasa(
      citta: zona.citta,
      quartiere: zona.quartiere,
      geohash5: zona.cella,
    );
  } catch (e) {
    // Profilo non leggibile: la barra funziona lo stesso senza "casa".
    _registra('luogoCasa', e);
    return null;
  }
});

/// Trasforma il luogo salvato nel luogo da usare (§4.3, CR9). Funzione pura:
/// - niente di salvato → la zona di casa, se c'è (§3.3: chi era già iscritto
///   non vede differenze), altrimenti `null`;
/// - `casa` senza zona di casa, codice sconosciuto → `null` (stato "Dove
///   vuoi cercare papà?", senza errori).
/// [elenco] `null` (non caricato) vale come elenco vuoto: serve solo ai tipi
/// `comune` e `posizione`.
LuogoAttivo? risolviLuogo(
  LuogoSalvato? salvato, {
  required LuogoCasa? casa,
  required ElencoComuni? elenco,
}) {
  if (salvato == null) return casa;
  if (salvato.tipo == TipoLuogo.casa) return casa;
  if (elenco == null) return null;
  switch (salvato.tipo) {
    case TipoLuogo.casa:
      return casa;
    case TipoLuogo.comune:
      final comune = elenco.perCodice(salvato.codice!);
      return comune == null
          ? null
          : LuogoComune(comune: comune, omonimo: elenco.haOmonimi(comune));
    case TipoLuogo.posizione:
      final comune = elenco.perCodice(salvato.codice!);
      return comune == null
          ? null
          : LuogoPosizione(geohash5: salvato.geohash5!, comune: comune);
  }
}

/// Aggiunge [codice] in testa ai recenti, senza doppioni, al massimo 5 (CR6).
List<String> aggiungiRecente(List<String> recenti, String codice) => [
      codice,
      ...recenti.where((c) => c != codice),
    ].take(CostantiCitta.recentiMassimi).toList(growable: false);

/// Cancella luogo attivo e recenti di [uid] dal telefono (§4.3): da
/// chiamare all'uscita dall'account e all'eliminazione dell'account.
/// Non lancia mai: un errore viene solo registrato.
Future<void> cancellaPreferenzeCitta(PreferenzeLocali p, String uid) async {
  try {
    await p.rimuovi(CostantiCitta.chiaveLuogoAttivo(uid));
    await p.rimuovi(CostantiCitta.chiaveComuniRecenti(uid));
  } catch (e) {
    _registra('cancellaPreferenzeCitta', e);
  }
}

// ---------------------------------------------------------------------------
// Luogo attivo
// ---------------------------------------------------------------------------

/// Stato della barra della città.
class StatoLuogoAttivo {
  const StatoLuogoAttivo({this.luogo, this.recenti = const [], this.casa});

  /// Luogo in cui si cerca; `null` = nessun luogo: Papà vicini mostra "Dove
  /// vuoi cercare papà?" (§3.3) e la barra "Scegli una città".
  final LuogoAttivo? luogo;

  /// Fino a 5 comuni scelti con la ricerca, dal più recente (§3.2).
  final List<Comune> recenti;

  /// La zona di casa, se impostata: voce "La mia zona di casa · Milano ·
  /// Brera" del foglio "Dove cerchi?" (solo se non è `null`).
  final LuogoCasa? casa;

  /// `true` se non c'è un luogo attivo (§3.3).
  bool get senzaLuogo => luogo == null;

  @override
  String toString() =>
      'StatoLuogoAttivo(${luogo?.tipo.name}, ${recenti.length} recenti)';
}

/// Luogo attivo, UNICO per tutta l'app (Papà vicini ed Eventi, CR7).
///
/// Uso:
/// ```dart
/// final stato = ref.watch(luogoAttivoProvider);   // AsyncValue<StatoLuogoAttivo>
/// stato.value?.luogo   // LuogoCasa / LuogoPosizione / LuogoComune / null
/// final n = ref.read(luogoAttivoProvider.notifier);
/// await n.scegliComune(comune);   // suggerimento o recente
/// await n.scegliZonaCasa();       // "La mia zona di casa"
/// await n.togliRecente(codice);   // "x" o tocco lungo
/// await n.cancellaRecenti();      // "Cancella recenti"
/// // "Usa la mia posizione": posizioneBarraProvider
/// ```
/// In caricamento (`AsyncLoading`) la barra mostra uno scheletro. Un errore
/// (`AsyncError`) capita solo se l'elenco dei comuni è rotto: "Qualcosa è
/// andato storto. Riprova." con `ref.invalidate(elencoComuniProvider)`.
class LuogoAttivoNotifier extends AsyncNotifier<StatoLuogoAttivo> {
  String? _uid;

  /// Scelte fatte in questa sessione: vincono sulle preferenze lette (che
  /// potrebbero non essere ancora scritte).
  LuogoSalvato? _scelta;
  bool _sceltaFatta = false;
  List<String>? _recenti;

  LuogoCasa? _casa;
  ElencoComuni? _elenco;

  /// Aumenta a ogni scelta: una lettura della posizione partita prima di
  /// un'altra scelta viene scartata ("vale l'ultima scelta", §8).
  int _versione = 0;
  int get versione => _versione;

  @override
  Future<StatoLuogoAttivo> build() async {
    final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (uid != _uid) {
      // Altro account sullo stesso telefono: si riparte dalle SUE preferenze.
      _uid = uid;
      _scelta = null;
      _sceltaFatta = false;
      _recenti = null;
      _versione++;
    }
    if (uid == null) return const StatoLuogoAttivo();
    // Tutti i watch prima delle attese.
    final casaFutura = ref.watch(luogoCasaProvider.future);
    final elencoFuturo = ref.watch(elencoComuniProvider.future);

    final casa = await casaFutura;
    // L'elenco serve ai comuni e ai recenti, non alla zona di casa: se non
    // si carica (file rotto) la zona di casa funziona lo stesso.
    Object? erroreElenco;
    try {
      _elenco = await elencoFuturo;
    } catch (e) {
      _registra('elencoComuni', e);
      _elenco = null;
      erroreElenco = e;
    }
    _casa = casa;

    if (!_sceltaFatta || _recenti == null) {
      LuogoSalvato? salvato;
      var recenti = const <String>[];
      try {
        final preferenze = ref.read(preferenzeLocaliProvider);
        salvato = LuogoSalvato.daJson(
          await preferenze.leggiTesto(CostantiCitta.chiaveLuogoAttivo(uid)),
        );
        recenti = await preferenze
                .leggiLista(CostantiCitta.chiaveComuniRecenti(uid)) ??
            const [];
      } catch (e) {
        _registra('leggiPreferenzeCitta', e);
      }
      if (!_sceltaFatta) _scelta = salvato;
      _recenti ??= recenti;
    }
    final scelta = _scelta;
    if (erroreElenco != null &&
        scelta != null &&
        scelta.tipo != TipoLuogo.casa) {
      // Il luogo salvato esiste ma senza elenco non si può mostrare.
      throw erroreElenco;
    }
    return _stato();
  }

  StatoLuogoAttivo _stato() {
    final elenco = _elenco;
    // Comuni soppressi o rinominati: si tolgono in silenzio dai recenti (§8).
    final recenti = [
      if (elenco != null)
        for (final c in _recenti ?? const <String>[]) ?elenco.perCodice(c),
    ];
    return StatoLuogoAttivo(
      luogo: risolviLuogo(_scelta, casa: _casa, elenco: elenco),
      recenti: List.unmodifiable(recenti.take(CostantiCitta.recentiMassimi)),
      casa: _casa,
    );
  }

  /// Aspetta che il primo caricamento sia finito (le azioni possono
  /// arrivare prima). `false` se non c'è un utente o, con [serveElenco],
  /// se l'elenco dei comuni non c'è.
  Future<bool> _pronto({bool serveElenco = true}) async {
    try {
      await future;
    } catch (_) {
      // Anche dopo un errore si può scegliere un luogo (es. la zona di casa).
    }
    return _uid != null && (!serveElenco || _elenco != null);
  }

  Future<void> _applica(LuogoSalvato? scelta, {List<String>? recenti}) async {
    _versione++;
    _scelta = scelta;
    _sceltaFatta = true;
    if (recenti != null) _recenti = recenti;
    state = AsyncData(_stato());
    await _salva();
  }

  Future<void> _salva() async {
    final uid = _uid;
    if (uid == null) return;
    try {
      final p = ref.read(preferenzeLocaliProvider);
      final scelta = _scelta;
      if (scelta == null) {
        await p.rimuovi(CostantiCitta.chiaveLuogoAttivo(uid));
      } else {
        await p.scriviTesto(
            CostantiCitta.chiaveLuogoAttivo(uid), scelta.inJson());
      }
      await p.scriviLista(
          CostantiCitta.chiaveComuniRecenti(uid), _recenti ?? const []);
    } catch (e) {
      // Nessun messaggio: al prossimo avvio si riparte da quanto salvato.
      _registra('salvaPreferenzeCitta', e);
    }
  }

  /// Un comune scelto dalla ricerca o dai recenti: diventa il luogo attivo
  /// e va in testa ai recenti (§3.2 punto 3).
  Future<void> scegliComune(Comune comune) async {
    if (!await _pronto()) return;
    await _applica(
      LuogoSalvato.comune(comune.codice),
      recenti: aggiungiRecente(_recenti ?? const [], comune.codice),
    );
  }

  /// "La mia zona di casa". Non fa nulla se la zona non c'è.
  Future<void> scegliZonaCasa() async {
    if (!await _pronto(serveElenco: false) || _casa == null) return;
    await _applica(const LuogoSalvato.casa());
  }

  /// Luogo da "Usa la mia posizione" (lo chiama [posizioneBarraProvider]).
  /// Non va nei recenti (§4.2 punto 4). Ignorato se nel frattempo è stata
  /// fatta un'altra scelta ([versioneAttesa] diversa).
  Future<void> impostaPosizione(LuogoPosizione luogo,
      {required int versioneAttesa}) async {
    if (!await _pronto() || versioneAttesa != _versione) return;
    await _applica(luogo.salvato);
  }

  /// Toglie un comune dai recenti ("x" o tocco lungo).
  Future<void> togliRecente(String codice) async {
    if (!await _pronto()) return;
    _recenti = (_recenti ?? const []).where((c) => c != codice).toList();
    state = AsyncData(_stato());
    await _salva();
  }

  /// "Cancella recenti".
  Future<void> cancellaRecenti() async {
    if (!await _pronto()) return;
    _recenti = const [];
    state = AsyncData(_stato());
    await _salva();
  }

  /// Da chiamare quando la zona di casa è stata tolta (§8): se il luogo
  /// attivo era la zona di casa diventa il comune della zona tolta (se
  /// trovato nell'elenco), altrimenti nessun luogo (§3.3).
  Future<void> dopoZonaTolta(LuogoCasa zonaTolta) async {
    if (!await _pronto(serveElenco: false)) return;
    if (state.value?.luogo is! LuogoCasa) return;
    final comune = _elenco?.perNome(
      zonaTolta.citta,
      vicinoA: zonaTolta.puntoDiPartenza,
    );
    await _applica(comune == null ? null : LuogoSalvato.comune(comune.codice));
  }
}

final luogoAttivoProvider =
    AsyncNotifierProvider<LuogoAttivoNotifier, StatoLuogoAttivo>(
  LuogoAttivoNotifier.new,
);

// ---------------------------------------------------------------------------
// Ricerca dei comuni
// ---------------------------------------------------------------------------

/// Stato della ricerca nel foglio "Dove cerchi?" (e in "Cerca il tuo comune"
/// di Zona di casa, tramite `ricercaCittaProvider`).
class StatoRicercaComuni {
  const StatoRicercaComuni({
    this.testo = '',
    this.risultati = const [],
    this.cercato = false,
    this.errore = false,
  });

  /// Testo digitato.
  final String testo;

  /// Fino a 8 comuni da mostrare come "Nome (Sigla)" (`comune.nomeConProvincia`).
  final List<Comune> risultati;

  /// `true` se il testo ha almeno 2 caratteri e la ricerca è stata fatta.
  /// Con meno di 2 caratteri si mostrano posizione, zona di casa e recenti.
  final bool cercato;

  /// L'elenco dei comuni non si è caricato: "Qualcosa è andato storto. Riprova."
  final bool errore;

  /// "Nessun comune trovato. Controlla il nome." (§8).
  bool get nessunRisultato => cercato && !errore && risultati.isEmpty;
}

/// Ricerca dei comuni, istantanea (l'elenco è sul telefono, §3.2).
///
/// Uso: nel campo `onChanged: ref.read(ricercaComuniProvider.notifier).aggiornaTesto`;
/// al tocco di un risultato `ref.read(luogoAttivoProvider.notifier).scegliComune(c)`.
class RicercaComuniNotifier extends Notifier<StatoRicercaComuni> {
  int _numero = 0;

  @override
  StatoRicercaComuni build() => const StatoRicercaComuni();

  Future<void> aggiornaTesto(String testo) async {
    final numero = ++_numero;
    if (testo.trim().runes.length < CostantiCitta.caratteriMinimiRicerca) {
      state = StatoRicercaComuni(testo: testo);
      return;
    }
    try {
      final elenco = await ref.read(elencoComuniProvider.future);
      if (!ref.mounted || numero != _numero) return; // testo già cambiato
      state = StatoRicercaComuni(
        testo: testo,
        risultati: elenco.cerca(testo,
            massimo: CostantiCitta.suggerimentiMassimi),
        cercato: true,
      );
    } catch (e) {
      _registra('cercaComuni', e);
      if (!ref.mounted || numero != _numero) return;
      state = StatoRicercaComuni(testo: testo, cercato: true, errore: true);
    }
  }

  /// Svuota il campo (chiusura del foglio).
  void svuota() {
    _numero++;
    state = const StatoRicercaComuni();
  }
}

final ricercaComuniProvider =
    NotifierProvider.autoDispose<RicercaComuniNotifier, StatoRicercaComuni>(
  RicercaComuniNotifier.new,
);

// ---------------------------------------------------------------------------
// "Usa la mia posizione" nella barra
// ---------------------------------------------------------------------------

/// Stato di "Usa la mia posizione" della barra.
class StatoPosizioneBarra {
  const StatoPosizioneBarra({this.inCorso = false, this.errore});

  /// Lettura in corso (al massimo 15 s): indicatore sulla voce.
  final bool inCorso;

  /// Errore dell'ultima lettura (testi di §8), oppure `null`. Con qualsiasi
  /// errore il campo di ricerca resta utilizzabile (CR12).
  final ErroreLuogo? errore;
}

/// "Usa la mia posizione" (§4.2).
///
/// Uso:
/// ```dart
/// final n = ref.read(posizioneBarraProvider.notifier);
/// if (await n.statoPermesso() != PermessoPosizione.concesso) {
///   // spiegazione: "Usiamo la posizione solo adesso, per cercare vicino a
///   // te. Non la salviamo e nessuno la vede." e poi:
/// }
/// final ok = await n.usa();   // true: foglio chiuso, barra aggiornata
/// // false: ref.read(posizioneBarraProvider).errore
/// ```
class PosizioneBarraNotifier extends Notifier<StatoPosizioneBarra> {
  @override
  StatoPosizioneBarra build() => const StatoPosizioneBarra();

  /// Una lettura; se riesce il luogo attivo diventa `posizione`. Da chiamare
  /// SOLO al tocco del papà. Doppio tocco ignorato.
  Future<bool> usa() async {
    if (state.inCorso) return false;
    final luogo = ref.read(luogoAttivoProvider.notifier);
    final versione = luogo.versione;
    state = const StatoPosizioneBarra(inCorso: true);
    try {
      final trovato =
          await ref.read(servizioPosizioneBarraProvider).luogoDallaPosizione();
      await luogo.impostaPosizione(trovato, versioneAttesa: versione);
      if (ref.mounted) state = const StatoPosizioneBarra();
      return true;
    } on EccezioneLuogo catch (e) {
      if (ref.mounted) state = StatoPosizioneBarra(errore: e.errore);
      return false;
    } catch (e) {
      _registra('posizioneBarra', e);
      if (ref.mounted) {
        state = const StatoPosizioneBarra(errore: ErroreLuogo.sconosciuto);
      }
      return false;
    }
  }

  /// Nasconde l'errore mostrato.
  void reimposta() => state = const StatoPosizioneBarra();

  /// Stato del permesso senza chiedere nulla (per decidere se mostrare la
  /// spiegazione prima della richiesta del sistema).
  Future<PermessoPosizione> statoPermesso() async {
    try {
      return await ref.read(servizioPosizioneProvider).statoPermesso();
    } catch (_) {
      return PermessoPosizione.daChiedere;
    }
  }

  /// "Apri impostazioni" (permesso negato per sempre).
  Future<bool> apriImpostazioniApp() async {
    try {
      return await ref.read(servizioPosizioneProvider).apriImpostazioniApp();
    } catch (_) {
      return false;
    }
  }

  /// "Apri impostazioni" con la localizzazione spenta.
  Future<bool> apriImpostazioniPosizione() async {
    try {
      return await ref
          .read(servizioPosizioneProvider)
          .apriImpostazioniPosizione();
    } catch (_) {
      return false;
    }
  }
}

final posizioneBarraProvider =
    NotifierProvider.autoDispose<PosizioneBarraNotifier, StatoPosizioneBarra>(
  PosizioneBarraNotifier.new,
);
