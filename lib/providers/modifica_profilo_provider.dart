// Modifica profilo (profilo.md §3.8): bozza precompilata e "Salva".

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/bozza_profilo.dart';
import '../models/costanti_profilo.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import '../services/firebase_repository_profili.dart'
    show identitaCambiata, modificheProfilo;
import '../services/repository_profili.dart';
import 'onboarding_provider.dart';
import 'operazione_profilo.dart';
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Stato della schermata Modifica profilo.
class StatoModificaProfilo {
  const StatoModificaProfilo({
    required this.originale,
    required this.cittaManualeOriginale,
    required this.bozza,
    required this.identitaBloccataFinoA,
    this.operazione = StatoOperazioneProfilo.iniziale,
  });

  /// Profilo non ancora letto: la schermata mostra un indicatore.
  const StatoModificaProfilo.caricamento()
      : originale = null,
        cittaManualeOriginale = false,
        bozza = const BozzaProfilo(),
        identitaBloccataFinoA = null,
        operazione = StatoOperazioneProfilo.iniziale;

  /// Profilo salvato (`null` = in caricamento).
  final Profilo? originale;

  /// `utenti/{uid}.cittaManuale` salvato.
  final bool cittaManualeOriginale;

  /// Valori modificati dal papà.
  final BozzaProfilo bozza;

  /// Se non è `null`, nome e zona sono bloccati fino a questa data:
  /// "Potrai cambiare nome e zona dopo il [data e ora]." (§7.8).
  final DateTime? identitaBloccataFinoA;

  /// Stato di "Salva" (in corso, errore, riuscita).
  final StatoOperazioneProfilo operazione;

  bool get caricato => originale != null;

  /// `true` se nome e zona si possono modificare adesso.
  bool get identitaModificabile => identitaBloccataFinoA == null;

  /// Cosa succede alla foto salvando.
  CambioFoto get cambioFoto {
    if (bozza.fotoNuova != null) return CambioFoto.nuova;
    if (bozza.rimuoviFoto && (originale?.haFoto ?? false)) {
      return CambioFoto.rimossa;
    }
    return CambioFoto.invariata;
  }

  /// `true` se la zona salvata cambierebbe origine (posizione ↔ a mano).
  bool get origineCambiata =>
      bozza.zona != null && bozza.zona!.manuale != cittaManualeOriginale;

  /// `true` se qualcosa è cambiato rispetto al profilo salvato.
  /// Se la bozza non è valida restituisce `true` (Salva resta comunque
  /// disattivato da [valido]).
  bool get cambiato {
    final p = originale;
    if (p == null) return false;
    final dati = bozza.dati();
    if (dati == null) return true;
    return modificheProfilo(p, dati, foto: cambioFoto).isNotEmpty ||
        origineCambiata;
  }

  /// `true` se tutti i campi sono validi.
  bool get valido => bozza.valida;

  /// `true` se il salvataggio cambierebbe nome o zona.
  bool get identitaCambiataNellaBozza {
    final p = originale;
    final dati = bozza.dati();
    return p != null && dati != null && identitaCambiata(p, dati);
  }

  /// "Salva" attivo: caricato, cambiato, valido, non in corso e senza
  /// cambi di nome/zona bloccati dal limite di 24 ore.
  bool get puoSalvare =>
      caricato &&
      cambiato &&
      valido &&
      !operazione.inCorso &&
      (identitaModificabile || !identitaCambiataNellaBozza);

  StatoModificaProfilo copia({
    BozzaProfilo? bozza,
    StatoOperazioneProfilo? operazione,
  }) =>
      StatoModificaProfilo(
        originale: originale,
        cittaManualeOriginale: cittaManualeOriginale,
        bozza: bozza ?? this.bozza,
        identitaBloccataFinoA: identitaBloccataFinoA,
        operazione: operazione ?? this.operazione,
      );
}

/// Modifica profilo. Uso:
/// ```dart
/// final stato = ref.watch(modificaProfiloProvider);
/// if (!stato.caricato) return indicatore;
/// ref.read(modificaProfiloProvider.notifier).impostaPresentazione(testo);
/// final ok = await ref.read(modificaProfiloProvider.notifier).salva();
/// if (ok) { /* torna a Il mio profilo con "Profilo aggiornato." */ }
/// ```
/// Errori in `stato.operazione.errore`: `scrittureRavvicinate`,
/// `limiteCambioIdentita`, `caricamentoFotoFallito`, `nessunaRete`, `sconosciuto`.
/// "Vuoi uscire senza salvare?" quando `stato.cambiato` è `true`.
class ModificaProfiloNotifier extends Notifier<StatoModificaProfilo>
    with MetodiBozza {
  @override
  StatoModificaProfilo build() {
    // Il profilo o il documento possono arrivare dopo: inizializziamo la
    // bozza una sola volta, appena ci sono entrambi.
    ref.listen(profiloUtenteProvider, (_, _) => _provaAInizializzare());
    ref.listen(documentoUtenteProvider, (_, _) => _provaAInizializzare());
    return _statoIniziale() ?? const StatoModificaProfilo.caricamento();
  }

  StatoModificaProfilo? _statoIniziale() {
    final profilo = ref.read(profiloUtenteProvider).value;
    final documento = ref.read(documentoUtenteProvider);
    if (profilo == null || !documento.hasValue) return null;
    final cittaManuale = documento.value?.cittaManuale ?? false;
    return StatoModificaProfilo(
      originale: profilo,
      cittaManualeOriginale: cittaManuale,
      bozza: BozzaProfilo.daProfilo(profilo, cittaManuale: cittaManuale),
      identitaBloccataFinoA:
          profilo.identitaBloccataFinoA(ref.read(orologioProvider)()),
    );
  }

  void _provaAInizializzare() {
    if (state.caricato) return;
    final iniziale = _statoIniziale();
    if (iniziale != null) state = iniziale;
  }

  @override
  BozzaProfilo get bozzaCorrente => state.bozza;

  @override
  void sostituisciBozza(BozzaProfilo bozza) =>
      state = state.copia(bozza: bozza);

  /// Nasconde l'errore mostrato.
  void reimpostaErrore() =>
      state = state.copia(operazione: StatoOperazioneProfilo.iniziale);

  /// "Salva": carica/cancella la foto se serve e scrive solo i campi
  /// cambiati. Restituisce `true` se è riuscito.
  Future<bool> salva() async {
    final iniziale = state;
    final originale = iniziale.originale;
    final dati = iniziale.bozza.dati();
    if (originale == null || dati == null || !iniziale.cambiato) return false;
    if (iniziale.operazione.inCorso) return false; // doppio tocco

    // Controlli preventivi: le regole rifiuterebbero comunque, ma così il
    // messaggio è quello giusto (§6).
    final adesso = ref.read(orologioProvider)();
    final ultimaScrittura = originale.aggiornatoIl;
    if (ultimaScrittura != null &&
        adesso.difference(ultimaScrittura) <
            CostantiProfilo.intervalloScritture) {
      state = state.copia(
        operazione: const StatoOperazioneProfilo(
            errore: ErroreProfilo.scrittureRavvicinate),
      );
      return false;
    }
    if (identitaCambiata(originale, dati) &&
        originale.identitaBloccataFinoA(adesso) != null) {
      state = state.copia(
        operazione: const StatoOperazioneProfilo(
            errore: ErroreProfilo.limiteCambioIdentita),
      );
      return false;
    }

    final uid = ref.read(statoAccessoProvider).uid;
    final repository = ref.read(repositoryProfiliProvider);
    final foto = iniziale.cambioFoto;
    final zona = iniziale.bozza.zona!;
    final zonaCambiata = originale.citta != dati.citta ||
        originale.paese != dati.paese ||
        originale.geohash != dati.geohash;

    return eseguiOperazioneProfilo(
      nome: 'salvaModifiche',
      ref: ref,
      leggi: () => state.operazione,
      scrivi: (s) => state = state.copia(operazione: s),
      operazione: () async {
        if (uid == null) {
          throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
        }
        if (foto == CambioFoto.nuova) {
          try {
            await repository.caricaFoto(uid, iniziale.bozza.fotoNuova!);
          } on EccezioneProfilo {
            throw const EccezioneProfilo(ErroreProfilo.caricamentoFotoFallito);
          }
        } else if (foto == CambioFoto.rimossa) {
          await repository.eliminaFoto(uid);
        }
        await repository.aggiornaProfilo(
          uid,
          originale: originale,
          nuovi: dati,
          foto: foto,
          cittaManuale: (zonaCambiata || iniziale.origineCambiata)
              ? zona.manuale
              : null,
        );
      },
    );
  }
}

final modificaProfiloProvider =
    NotifierProvider.autoDispose<ModificaProfiloNotifier, StatoModificaProfilo>(
  ModificaProfiloNotifier.new,
);
