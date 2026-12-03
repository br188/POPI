// Zona di casa (profilo.md §3.2, §4; citta-ricerca.md §3.5): lettura dalla
// posizione, ricerca del comune nell'elenco incluso nell'app, impostazione e
// rimozione con il limite di 24 ore.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import '../models/zona.dart';
import '../services/servizio_posizione.dart';
import 'citta_provider.dart';
import 'operazione_profilo.dart';
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// "Usa la mia posizione" / "Aggiorna dalla posizione".
///
/// Uso:
/// ```dart
/// final zona = await ref.read(letturaZonaProvider.notifier).leggi();
/// if (zona != null) { /* schermata di conferma */ }
/// else { final errore = ref.read(letturaZonaProvider).errore; ... }
/// ```
class LetturaZonaNotifier extends OperazioneProfiloNotifier {
  /// Legge UNA volta la posizione (chiede il permesso del sistema se serve)
  /// e restituisce la zona già arrotondata, oppure `null` con l'errore nello
  /// stato. Da chiamare SOLO al tocco del papà, dopo la spiegazione di §3.2.
  Future<Zona?> leggi() async {
    Zona? zona;
    final ok = await esegui('leggiZona', () async {
      zona = await ref.read(servizioZonaProvider).zonaDallaPosizione();
    });
    return ok ? zona : null;
  }

  /// Stato del permesso, senza chiedere nulla: serve alla Modifica per
  /// decidere se mostrare la spiegazione (solo se non è [PermessoPosizione.concesso]).
  Future<PermessoPosizione> statoPermesso() async {
    try {
      return await ref.read(servizioPosizioneProvider).statoPermesso();
    } catch (_) {
      return PermessoPosizione.daChiedere;
    }
  }

  /// "Apri impostazioni" (permesso negato per sempre, foto negate).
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

final letturaZonaProvider =
    NotifierProvider.autoDispose<LetturaZonaNotifier, StatoOperazioneProfilo>(
  LetturaZonaNotifier.new,
);

/// Stato della ricerca della città a mano.
class StatoRicercaCitta {
  const StatoRicercaCitta({
    this.testo = '',
    this.inCorso = false,
    this.risultati = const [],
    this.errore,
    this.cercato = false,
  });

  /// Testo digitato.
  final String testo;

  /// `true` mentre si carica l'elenco dei comuni (solo la prima volta).
  final bool inCorso;

  /// Fino a 8 comuni dell'elenco (solo italiani). Mostrarli come
  /// "Comune (Sigla)" con `zona.citta` e `zona.provincia`.
  final List<Zona> risultati;

  /// Errore dell'ultima ricerca (`sconosciuto`: elenco non caricato), oppure `null`.
  final ErroreProfilo? errore;

  /// `true` se la ricerca per [testo] è terminata: con [risultati] vuoti
  /// mostrare "Nessuna città trovata. Controlla il nome."
  final bool cercato;

  bool get nessunRisultato => cercato && errore == null && risultati.isEmpty;
}

/// Ricerca del comune per la zona di casa ("Cerca il tuo comune",
/// citta-ricerca.md §3.5): dopo almeno 2 caratteri, subito (l'elenco è sul
/// telefono, nessuna rete). Per la barra della città usare invece
/// `ricercaComuniProvider` (restituisce `Comune`).
///
/// Uso: nel campo di testo `onChanged: ref.read(ricercaCittaProvider.notifier).aggiornaTesto`.
/// Il papà sceglie uno dei `risultati` (non si conferma testo libero).
class RicercaCittaNotifier extends Notifier<StatoRicercaCitta> {
  Timer? _pausa;
  int _numeroRicerca = 0;

  @override
  StatoRicercaCitta build() {
    ref.onDispose(() => _pausa?.cancel());
    return const StatoRicercaCitta();
  }

  /// Da chiamare a ogni modifica del testo. Avvia la ricerca dopo la pausa.
  void aggiornaTesto(String testo) {
    _pausa?.cancel();
    _numeroRicerca++; // invalida le ricerche ancora in volo
    if (testo.trim().runes.length < CostantiProfilo.ricercaCaratteriMinimi) {
      state = StatoRicercaCitta(testo: testo);
      return;
    }
    _cerca(testo);
  }

  /// Ripete subito la ricerca del testo attuale (es. "Riprova" senza rete).
  Future<void> riprova() async {
    _pausa?.cancel();
    if (state.testo.trim().runes.length >= CostantiProfilo.ricercaCaratteriMinimi) {
      await _cerca(state.testo);
    }
  }

  Future<void> _cerca(String testo) async {
    final numero = ++_numeroRicerca;
    state = StatoRicercaCitta(
        testo: testo, inCorso: true, risultati: state.risultati);
    try {
      final risultati = await ref.read(servizioZonaProvider).cercaCitta(testo);
      if (!ref.mounted || numero != _numeroRicerca) return; // risposta vecchia
      state = StatoRicercaCitta(testo: testo, risultati: risultati, cercato: true);
    } on EccezioneProfilo catch (e) {
      if (!ref.mounted || numero != _numeroRicerca) return;
      state = StatoRicercaCitta(testo: testo, errore: e.errore, cercato: true);
    } catch (_) {
      if (!ref.mounted || numero != _numeroRicerca) return;
      state = StatoRicercaCitta(
        testo: testo,
        errore: ErroreProfilo.sconosciuto,
        cercato: true,
      );
    }
  }
}

final ricercaCittaProvider =
    NotifierProvider.autoDispose<RicercaCittaNotifier, StatoRicercaCitta>(
  RicercaCittaNotifier.new,
);

// ---------------------------------------------------------------------------
// Zona di casa (/zona-casa)
// ---------------------------------------------------------------------------

/// Stato della schermata "Zona di casa" (citta-ricerca.md §3.5).
class StatoZonaCasa {
  const StatoZonaCasa({
    required this.caricato,
    this.attuale,
    this.bloccataFinoA,
    this.operazione = StatoOperazioneProfilo.iniziale,
  });

  /// Profilo e documento privato letti (prima: indicatore).
  final bool caricato;

  /// Zona di casa salvata, oppure `null` = "Non indicata". `attuale.manuale`
  /// distingue "Milano, scelta da te" da "Milano · Brera, dalla posizione".
  final Zona? attuale;

  /// Se non è `null`, impostare o cambiare la zona è bloccato fino a questa
  /// data: pulsanti disattivati con "Potrai cambiare la zona dopo il [data
  /// e ora]." (CR21). Togliere resta possibile.
  final DateTime? bloccataFinoA;

  /// Stato dell'ultima scrittura (imposta o togli). Errori:
  /// `limiteCambioIdentita` (24 ore), `scrittureRavvicinate` (10 s),
  /// `nessunaRete`, `sconosciuto` ("Qualcosa è andato storto. Riprova.").
  final StatoOperazioneProfilo operazione;

  /// "Usa la mia posizione" e "Cerca il tuo comune" attivi.
  bool get puoImpostare =>
      caricato && bloccataFinoA == null && !operazione.inCorso;

  /// "Togli la zona di casa" visibile e attivo (sempre, se c'è una zona).
  bool get puoTogliere => caricato && attuale != null && !operazione.inCorso;

  StatoZonaCasa copia({StatoOperazioneProfilo? operazione}) => StatoZonaCasa(
        caricato: caricato,
        attuale: attuale,
        bloccataFinoA: bloccataFinoA,
        operazione: operazione ?? this.operazione,
      );
}

/// Zona di casa: lettura, impostazione e rimozione.
///
/// Uso nella schermata `/zona-casa`:
/// ```dart
/// final stato = ref.watch(zonaCasaProvider);
/// // "Usa la mia posizione": letturaZonaProvider.leggi() → conferma con
/// // l'interruttore "Mostra il mio quartiere" → imposta(zona, mostraQuartiere: ...)
/// // "Cerca il tuo comune": ricercaCittaProvider → imposta(zona)
/// final ok = await ref.read(zonaCasaProvider.notifier).imposta(zona);
/// final ok2 = await ref.read(zonaCasaProvider.notifier).togli(); // dopo la conferma
/// // ok: "Zona di casa aggiornata." e ritorno alla schermata di provenienza
/// ```
/// Togliere la zona aggiorna anche il luogo attivo se era "casa" (§8).
class ZonaCasaNotifier extends Notifier<StatoZonaCasa> {
  @override
  StatoZonaCasa build() {
    final profilo = ref.watch(profiloUtenteProvider);
    final documento = ref.watch(documentoUtenteProvider);
    final p = profilo.value;
    if (p == null || !documento.hasValue) {
      return const StatoZonaCasa(caricato: false);
    }
    return StatoZonaCasa(
      caricato: true,
      attuale: _zonaDi(p, manuale: documento.value?.cittaManuale ?? false),
      bloccataFinoA: p.zonaBloccataFinoA(ref.read(orologioProvider)()),
    );
  }

  static Zona? _zonaDi(Profilo p, {required bool manuale}) {
    final citta = p.cittaCasa;
    final paese = p.paese;
    final geohash = p.geohash;
    if (citta == null || paese == null || geohash == null) return null;
    return Zona(
      citta: citta,
      quartiere: p.quartiere,
      paese: paese,
      geohash: geohash,
      origine: manuale ? OrigineZona.manuale : OrigineZona.posizione,
    );
  }

  /// Nasconde l'errore mostrato.
  void reimpostaErrore() =>
      state = state.copia(operazione: StatoOperazioneProfilo.iniziale);

  /// Controllo comune: 10 s dall'ultima scrittura del profilo (le regole
  /// rifiuterebbero comunque; così il messaggio è quello giusto).
  ErroreProfilo? _controlloScrittura(Profilo p, DateTime adesso) {
    final ultima = p.aggiornatoIl;
    if (ultima != null &&
        adesso.difference(ultima) < CostantiProfilo.intervalloScritture) {
      return ErroreProfilo.scrittureRavvicinate;
    }
    return null;
  }

  /// Imposta o cambia la zona di casa (RR4, RR5). Con una zona dalla
  /// posizione, [mostraQuartiere] decide se salvare il quartiere; con una
  /// zona dall'elenco il quartiere non c'è. `true` se è riuscito.
  Future<bool> imposta(Zona zona, {bool mostraQuartiere = true}) async {
    final p = ref.read(profiloUtenteProvider).value;
    final uid = ref.read(statoAccessoProvider).uid;
    if (p == null || uid == null || state.operazione.inCorso) return false;
    final adesso = ref.read(orologioProvider)();
    final errore = p.zonaBloccataFinoA(adesso) != null
        ? ErroreProfilo.limiteCambioIdentita
        : _controlloScrittura(p, adesso);
    if (errore != null) {
      state = state.copia(operazione: StatoOperazioneProfilo(errore: errore));
      return false;
    }
    return eseguiOperazioneProfilo(
      nome: 'impostaZona',
      ref: ref,
      leggi: () => state.operazione,
      scrivi: (s) => state = state.copia(operazione: s),
      operazione: () => ref
          .read(repositoryProfiliProvider)
          .impostaZona(uid, zona, mostraQuartiere: mostraQuartiere),
    );
  }

  /// "Togli la zona di casa" (dopo la conferma): sempre consentito, anche
  /// entro 24 ore (RR6). `true` se è riuscito.
  Future<bool> togli() async {
    final p = ref.read(profiloUtenteProvider).value;
    final uid = ref.read(statoAccessoProvider).uid;
    if (p == null || uid == null || state.operazione.inCorso) return false;
    final citta = p.cittaCasa;
    final cella = p.geohash;
    if (citta == null || cella == null) return true; // già senza zona
    final errore = _controlloScrittura(p, ref.read(orologioProvider)());
    if (errore != null) {
      state = state.copia(operazione: StatoOperazioneProfilo(errore: errore));
      return false;
    }
    final ok = await eseguiOperazioneProfilo(
      nome: 'togliZona',
      ref: ref,
      leggi: () => state.operazione,
      scrivi: (s) => state = state.copia(operazione: s),
      operazione: () => ref.read(repositoryProfiliProvider).togliZona(uid),
    );
    if (ok) {
      await ref.read(luogoAttivoProvider.notifier).dopoZonaTolta(
            LuogoCasa(citta: citta, quartiere: p.quartiere, geohash5: cella),
          );
    }
    return ok;
  }
}

final zonaCasaProvider = NotifierProvider<ZonaCasaNotifier, StatoZonaCasa>(
  ZonaCasaNotifier.new,
);
