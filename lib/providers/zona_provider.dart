// Azioni della zona: lettura dalla posizione e ricerca della città a mano
// (profilo.md §3.2, §3.3, §4).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/zona.dart';
import '../services/servizio_posizione.dart';
import 'operazione_profilo.dart';
import 'servizi_provider.dart';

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

  /// `true` mentre si aspetta il geocoder.
  final bool inCorso;

  /// Fino a 5 città (solo italiane in questa fase). Mostrarle come
  /// "Comune (Provincia)" con `zona.citta` e `zona.provincia`.
  final List<Zona> risultati;

  /// Errore dell'ultima ricerca (`nessunaRete`, `sconosciuto`), oppure `null`.
  final ErroreProfilo? errore;

  /// `true` se la ricerca per [testo] è terminata: con [risultati] vuoti
  /// mostrare "Nessuna città trovata. Controlla il nome."
  final bool cercato;

  bool get nessunRisultato => cercato && errore == null && risultati.isEmpty;
}

/// Ricerca della città: dopo almeno 2 caratteri e 500 ms di pausa (§3.3).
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
    state = StatoRicercaCitta(testo: testo, risultati: state.risultati);
    _pausa = Timer(CostantiProfilo.ricercaPausa, () => _cerca(testo));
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
    state = StatoRicercaCitta(testo: testo, inCorso: true);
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
