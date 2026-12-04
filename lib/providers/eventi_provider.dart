// Provider degli eventi (eventi.md §3–§5, P5.2). Mappa:
//
//   filtriEventiProvider ─┐
//   luogoAttivoProvider ──┼─> elencoEventiProvider (scheda "Vicino" + mappa)
//   uidBloccatiProvider ──┘ (blocchi, senza il mio uid)
//   eventoProvider(id) (ascolto) + miaPartecipazioneProvider(id)
//        └─> dettaglioEventoProvider(id) (stato e azione principale)
//            partecipantiEventoProvider(id) (solo se partecipo)
//   azioniEventoProvider(id): partecipa, ritirati, annulla, segnala
//   mieiEventiProvider (scheda "I miei", dai riepiloghi privati)
//   moduloEventoProvider(null | id): crea / modifica in 5 passi
//   ricercaLuogoProvider: ricerca e indirizzo del segnaposto (passo Dove)
//   chatEventiProvider + chatEventiConPallinoProvider (righe in Messaggi)
//
// Nei log solo il tipo di errore: mai coordinate, geohash, uid o testi (§7.6).

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/geo/celle_eventi.dart';
import '../core/geo/geohash.dart';
import '../core/geo/vicinanza.dart' show distanzaHaversineKm;
import '../core/validazione/validatori_profilo.dart' show pulisciPresentazione;
import '../models/area_ricerca.dart';
import '../models/bozza_evento.dart';
import '../models/chat.dart';
import '../models/costanti_eventi.dart';
import '../models/errore_eventi.dart';
import '../models/evento.dart';
import '../models/filtri_eventi.dart';
import '../models/profilo.dart';
import '../models/riepilogo_chat_evento.dart';
import '../models/riepilogo_conversazione.dart' show UltimoMessaggio;
import '../models/segnalazione.dart';
import '../services/repository_eventi.dart';
import '../services/servizio_luogo.dart';
import 'area_ricerca_provider.dart';
import 'citta_provider.dart';
import 'contatti_provider.dart' show profiloPapaProvider;
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'sicurezza_provider.dart';
import 'stato_accesso_provider.dart';

void _registra(String operazione, Object errore) {
  final tipo = errore is EccezioneEventi
      ? errore.errore.name
      : errore.runtimeType.toString();
  developer.log('$operazione: $tipo', name: 'popi.eventi');
}

ErroreEventi _errore(Object e) =>
    e is EccezioneEventi ? e.errore : ErroreEventi.sconosciuto;

// ---------------------------------------------------------------------------
// Filtri ed elenco "Vicino"
// ---------------------------------------------------------------------------

/// Filtri rapidi (chip) della scheda "Vicino". Cambiandoli l'elenco riparte.
class FiltriEventiNotifier extends Notifier<FiltriEventi> {
  @override
  FiltriEventi build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return const FiltriEventi();
  }

  void imposta(FiltriEventi filtri) => state = filtri;
}

final filtriEventiProvider =
    NotifierProvider<FiltriEventiNotifier, FiltriEventi>(
      FiltriEventiNotifier.new,
    );

/// Una card dell'elenco: l'evento e la distanza dal punto di partenza.
class VoceEvento {
  const VoceEvento({required this.evento, required this.distanzaKm});

  final Evento evento;

  /// Distanza in km dal centro del luogo attivo, arrotondata all'intero e
  /// almeno 1: "a circa N km".
  final int distanzaKm;

  @override
  String toString() => 'VoceEvento()';
}

/// Stato della scheda "Vicino" (elenco e mappa usano gli stessi eventi).
class StatoElencoEventi {
  const StatoElencoEventi({
    this.voci = const [],
    this.luogo,
    this.senzaLuogo = false,
    this.caricamentoIniziale = true,
    this.caricandoAltri = false,
    this.finito = false,
    this.daCache = false,
    this.errore,
    this.limiteAreaRicerca = false,
  });

  /// SEC-015: oggi l'area di ricerca è già cambiata 10 volte e questa zona
  /// non si può cercare fino a domani (`EccezioneLimiteAreaRicerca`).
  /// Nessuna query è stata fatta; [errore] vale `sconosciuto` come ripiego,
  /// ma va mostrato un messaggio dedicato (vedi `StatoElencoVicini`).
  final bool limiteAreaRicerca;

  /// Eventi in ordine di inizio, già filtrati (25 km, blocchi, iniziati).
  final List<VoceEvento> voci;

  /// Luogo attivo da cui si cerca ("Eventi vicino a Milano").
  final LuogoAttivo? luogo;

  /// Nessun luogo attivo: "Dove vuoi cercare eventi?" (nessuna query).
  final bool senzaLuogo;

  /// Scheletri delle card.
  final bool caricamentoIniziale;

  /// Indicatore in fondo mentre arriva un'altra pagina.
  final bool caricandoAltri;

  /// Nessun'altra pagina da caricare.
  final bool finito;

  /// Banner "Sei offline: gli eventi potrebbero non essere aggiornati."
  final bool daCache;

  /// `nessunaRete` (nulla in cache) o `sconosciuto`: messaggio + "Riprova".
  final ErroreEventi? errore;

  /// Stato vuoto ("Nessun evento qui vicino" + "Crea evento").
  bool get vuoto =>
      !senzaLuogo &&
      !caricamentoIniziale &&
      finito &&
      voci.isEmpty &&
      errore == null;

  StatoElencoEventi copia({
    List<VoceEvento>? voci,
    bool? caricamentoIniziale,
    bool? caricandoAltri,
    bool? finito,
    bool? daCache,
    ErroreEventi? errore,
    bool togliErrore = false,
    bool? limiteAreaRicerca,
  }) => StatoElencoEventi(
    voci: voci ?? this.voci,
    luogo: luogo,
    senzaLuogo: senzaLuogo,
    caricamentoIniziale: caricamentoIniziale ?? this.caricamentoIniziale,
    caricandoAltri: caricandoAltri ?? this.caricandoAltri,
    finito: finito ?? this.finito,
    daCache: daCache ?? this.daCache,
    errore: togliErrore ? null : (errore ?? this.errore),
    limiteAreaRicerca: limiteAreaRicerca ?? this.limiteAreaRicerca,
  );

  @override
  String toString() =>
      'StatoElencoEventi(${voci.length} eventi, finito: $finito, '
      'errore: ${errore?.name})';
}

/// Tiene gli eventi da mostrare (§4.2): entro 25 km dal punto di partenza,
/// non di organizzatori esclusi (blocchi in entrambe le direzioni), non
/// ancora iniziati. Funzione pura (si prova senza Firestore).
List<VoceEvento> filtraEventiVicini({
  required Iterable<Evento> eventi,
  required Punto partenza,
  required Set<String> uidEsclusi,
  required DateTime adesso,
}) {
  final voci = <VoceEvento>[];
  for (final e in eventi) {
    if (e.stato != StatoEvento.attivo) continue;
    if (uidEsclusi.contains(e.organizzatore)) continue;
    if (e.iniziato(adesso)) continue;
    final km = distanzaHaversineKm(partenza, e.luogo);
    if (km > CostantiEventi.raggioKm) continue;
    voci.add(VoceEvento(evento: e, distanzaKm: km.round().clamp(1, 999)));
  }
  return voci;
}

/// Elenco "Vicino" a pagine (nessun ascolto in tempo reale, §4.2).
///
/// Uso: `ref.watch(elencoEventiProvider)`; `caricaAltri()` a fine
/// scorrimento; `riprova()` dopo un errore; `aggiorna()` (trascina giù).
class ElencoEventiNotifier extends Notifier<StatoElencoEventi> {
  CursoreEventi? _cursore;
  final List<Evento> _ricevuti = [];
  int _generazione = 0;
  bool _occupato = false;
  Punto? _partenza;
  List<String> _celle = const [];
  String? _uid;

  @override
  StatoElencoEventi build() {
    final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
    final luogoAttivo = ref.watch(luogoAttivoProvider);
    ref.watch(filtriEventiProvider);
    ref.listen(uidBloccatiProvider, (_, _) => _aggiornaVisibili());
    _generazione++;
    _cursore = null;
    _ricevuti.clear();
    _occupato = false;
    final luogo = luogoAttivo.value?.luogo;
    if (uid == null || !luogoAttivo.hasValue) {
      return StatoElencoEventi(luogo: luogo);
    }
    if (luogo == null) {
      return const StatoElencoEventi(
        senzaLuogo: true,
        caricamentoIniziale: false,
        finito: true,
      );
    }
    _uid = uid;
    _partenza = luogo.puntoDiPartenza;
    _celle = celleEventiEntroRaggio(_partenza!, CostantiEventi.raggioKm);
    final generazione = _generazione;
    Future.microtask(() => _carica(generazione));
    return StatoElencoEventi(luogo: luogo);
  }

  void _aggiornaVisibili() {
    final partenza = _partenza;
    if (partenza == null) return;
    state = state.copia(
      voci: filtraEventiVicini(
        eventi: _ricevuti,
        partenza: partenza,
        uidEsclusi: ref.read(uidBloccatiProvider),
        adesso: ref.read(orologioProvider)(),
      ),
    );
  }

  Future<void> _carica(int generazione) async {
    if (generazione != _generazione || _occupato || state.finito) return;
    final partenza = _partenza;
    if (partenza == null || _celle.isEmpty) return;
    _occupato = true;
    state = state.copia(
      caricandoAltri: !state.caricamentoIniziale,
      togliErrore: true,
    );
    final filtri = ref.read(filtriEventiProvider);
    final adesso = ref.read(orologioProvider)();
    final intervallo = intervalloEventi(filtri.periodo, adesso);
    try {
      // SEC-014: le regole ammettono la query solo con celle vicine a
      // `utenti/{me}.areaRicerca`: prima si dichiara l'area (la stessa
      // cella di 5 caratteri dei papà vicini, scritta una volta sola).
      await _dichiaraArea(partenza);
      if (generazione != _generazione || !ref.mounted) return;
      final pagina = await ref
          .read(repositoryEventiProvider)
          .cerca(
            celle: _celle,
            da: intervallo.da,
            a: intervallo.a,
            soloGratuiti: filtri.gratis,
            conBambini: filtri.conBambini,
            dopo: _cursore,
          );
      if (generazione != _generazione || !ref.mounted) return;
      _ricevuti.addAll(pagina.eventi);
      _cursore = pagina.cursore ?? _cursore;
      state = state.copia(
        voci: filtraEventiVicini(
          eventi: _ricevuti,
          partenza: partenza,
          uidEsclusi: ref.read(uidBloccatiProvider),
          adesso: adesso,
        ),
        caricamentoIniziale: false,
        caricandoAltri: false,
        finito: !pagina.piena,
        daCache: pagina.daCache,
      );
    } on EccezioneLimiteAreaRicerca catch (e) {
      _registra('cercaEventi', e);
      if (generazione != _generazione || !ref.mounted) return;
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        finito: true,
        errore: ErroreEventi.sconosciuto,
        limiteAreaRicerca: true,
      );
    } catch (e) {
      _registra('cercaEventi', e);
      if (generazione != _generazione || !ref.mounted) return;
      state = state.copia(
        caricamentoIniziale: false,
        caricandoAltri: false,
        errore: _errore(e) == ErroreEventi.nessunaRete
            ? ErroreEventi.nessunaRete
            : ErroreEventi.sconosciuto,
      );
    } finally {
      if (generazione == _generazione) _occupato = false;
    }
  }

  /// Dichiara l'area di ricerca. Un errore diverso dal limite (es. offline)
  /// si registra e la query si prova comunque: offline risponde la cache,
  /// online un rifiuto finisce nell'errore con "Riprova".
  Future<void> _dichiaraArea(Punto partenza) async {
    final uid = _uid;
    if (uid == null) return;
    try {
      await ref
          .read(dichiaratoreAreaRicercaProvider)
          .dichiara(
            uid,
            codificaGeohash(partenza, CostantiAreaRicerca.precisioneArea),
          );
    } on EccezioneLimiteAreaRicerca {
      rethrow;
    } catch (e) {
      _registra('impostaAreaRicerca', e);
    }
  }

  /// Pagina successiva (a fine scorrimento).
  Future<void> caricaAltri() => _carica(_generazione);

  /// "Riprova": dalla pagina fallita, o da capo se non c'è nulla.
  Future<void> riprova() async {
    if (state.voci.isEmpty) {
      aggiorna();
    } else {
      await caricaAltri();
    }
  }

  /// Ricomincia da capo (trascina giù, ritorno sulla scheda).
  void aggiorna() => ref.invalidateSelf();
}

final elencoEventiProvider =
    NotifierProvider<ElencoEventiNotifier, StatoElencoEventi>(
      ElencoEventiNotifier.new,
    );

// ---------------------------------------------------------------------------
// Dettaglio
// ---------------------------------------------------------------------------

/// L'evento in tempo reale (§4.2). `AsyncData(null)`: non esiste;
/// `AsyncError` con `EccezioneEventi(nonDisponibile)`: "Questo evento non è
/// disponibile." (blocco, rimosso).
final eventoProvider = StreamProvider.autoDispose.family<Evento?, String>(
  retry: (_, _) => null,
  (ref, id) {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return ref.watch(repositoryEventiProvider).ascoltaEvento(id);
  },
);

/// La mia partecipazione in tempo reale (`null` = non partecipo).
final miaPartecipazioneProvider = StreamProvider.autoDispose
    .family<Partecipazione?, String>(retry: (_, _) => null, (ref, id) {
      final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
      if (me == null) return Stream.value(null);
      return ref
          .watch(repositoryEventiProvider)
          .ascoltaMiaPartecipazione(me, id);
    });

/// Un partecipante nell'elenco del dettaglio.
class VocePartecipante {
  const VocePartecipante({
    required this.uid,
    required this.profilo,
    required this.organizzatore,
  });

  /// → `Percorsi.papaDi(uid)`. Non mostrarlo.
  final String uid;

  /// Foto, nome, chip del livello; `AsyncData(null)`: "Profilo non
  /// disponibile".
  final AsyncValue<Profilo?> profilo;

  /// Etichetta "Organizza" (sempre il primo dell'elenco).
  final bool organizzatore;

  @override
  String toString() => 'VocePartecipante(organizzatore: $organizzatore)';
}

/// Partecipanti (§3.4): SOLO se partecipo (o organizzo); altrimenti lista
/// vuota senza nessuna lettura ("Partecipa per vedere chi viene.").
/// Organizzatore per primo; i papà esclusi (blocchi) non compaiono (§7.5).
final partecipantiEventoProvider = Provider.autoDispose
    .family<AsyncValue<List<VocePartecipante>>, String>((ref, id) {
      final partecipo = ref.watch(miaPartecipazioneProvider(id)).value;
      final evento = ref.watch(eventoProvider(id)).value;
      if (partecipo == null || evento == null) return const AsyncData([]);
      final esclusi = ref.watch(uidBloccatiProvider);
      final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
      final elenco = ref.watch(_partecipantiProvider(id));
      return elenco.whenData((lista) {
        final voci = <VocePartecipante>[];
        final uidOrdinati = [
          evento.organizzatore,
          for (final p in lista)
            if (p.uid != evento.organizzatore) p.uid,
        ];
        for (final uid in uidOrdinati) {
          if (esclusi.contains(uid)) continue;
          voci.add(
            VocePartecipante(
              uid: uid,
              profilo: _profiloDi(ref, uid, me),
              organizzatore: uid == evento.organizzatore,
            ),
          );
        }
        return voci;
      });
    });

/// Profilo di [uid] per eventi e partecipanti: il MIO dal mio profilo
/// ([profiloUtenteProvider]), perché `profiloPapaProvider` esclude me.
AsyncValue<Profilo?> _profiloDi(Ref ref, String uid, String? me) => uid == me
    ? ref.watch(profiloUtenteProvider)
    : ref.watch(profiloPapaProvider(uid));

final _partecipantiProvider = StreamProvider.autoDispose
    .family<List<Partecipazione>, String>(
      retry: (_, _) => null,
      (ref, id) => ref.watch(repositoryEventiProvider).ascoltaPartecipanti(id),
    );

/// Azione principale in fondo al dettaglio (§3.4).
enum AzioneEvento {
  /// Ancora in lettura.
  attesa,

  /// "Partecipa".
  partecipa,

  /// "Evento completo" (disattivato).
  completo,

  /// Partecipo: "Apri la chat" e "Non vengo più".
  partecipo,

  /// Organizzo: "Apri la chat", "Modifica", "Annulla evento".
  organizzo,

  /// "Evento in corso": nessuna partecipazione né ritiro (chat se partecipo).
  inCorso,

  /// "Evento concluso" (chat se partecipo, finché non è chiusa).
  concluso,

  /// "Annullato" in evidenza, con il motivo.
  annullato,

  /// Organizzatore non disponibile (nascosto, sospeso, eliminato):
  /// Partecipa disattivato.
  organizzatoreNonDisponibile,

  /// "Questo evento non è disponibile." (blocco, rimosso, inesistente).
  nonDisponibile,
}

/// Stato del dettaglio `/evento/:id`.
class StatoDettaglioEvento {
  const StatoDettaglioEvento({
    required this.azione,
    this.evento,
    this.partecipo = false,
    this.organizzo = false,
    this.cambiato = false,
    this.tolto = false,
    this.chatAperta = false,
    this.chatChiusa = false,
    this.distanzaKm,
    this.profiloOrganizzatore = const AsyncLoading(),
    this.errore,
  });

  final AzioneEvento azione;
  final Evento? evento;
  final bool partecipo;
  final bool organizzo;

  /// Banner "Data o luogo sono cambiati il [data]. Controlla i dettagli." e
  /// etichetta "Cambiato" (data in `evento.cambioImportanteIl`).
  final bool cambiato;

  /// "Non partecipi più a questo evento." (tolto con un blocco, §9): il
  /// mio riepilogo si cancella da solo.
  final bool tolto;

  /// Si può aprire la chat (`Percorsi.chatDi(evento.idChat)`).
  final bool chatAperta;

  /// La chat è di sola lettura ("La chat è chiusa.").
  final bool chatChiusa;

  /// Distanza dal luogo attivo ("a circa N km"), `null` senza luogo.
  final int? distanzaKm;

  /// Foto, nome e chip dell'organizzatore (tocco → `/papa/:uid`).
  final AsyncValue<Profilo?> profiloOrganizzatore;

  /// Errore di lettura (`nessunaRete`...), con [AzioneEvento.attesa].
  final ErroreEventi? errore;

  /// Mostrare "Segnala evento" nel menu (non all'organizzatore).
  bool get puoSegnalare => evento != null && !organizzo;

  @override
  String toString() => 'StatoDettaglioEvento(${azione.name})';
}

/// Calcola l'azione principale (funzione pura, §3.4).
AzioneEvento azioneEvento({
  required Evento evento,
  required bool partecipo,
  required bool organizzo,
  required bool organizzatoreDisponibile,
  required DateTime adesso,
}) {
  if (evento.stato == StatoEvento.rimosso) return AzioneEvento.nonDisponibile;
  if (evento.stato == StatoEvento.annullato) return AzioneEvento.annullato;
  if (evento.finito(adesso)) return AzioneEvento.concluso;
  if (evento.iniziato(adesso)) return AzioneEvento.inCorso;
  if (organizzo) return AzioneEvento.organizzo;
  if (partecipo) return AzioneEvento.partecipo;
  if (!organizzatoreDisponibile) {
    return AzioneEvento.organizzatoreNonDisponibile;
  }
  if (evento.completo) return AzioneEvento.completo;
  return AzioneEvento.partecipa;
}

final dettaglioEventoProvider = Provider.autoDispose
    .family<StatoDettaglioEvento, String>((ref, id) {
      final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
      final letto = ref.watch(eventoProvider(id));
      if (letto.hasError) {
        final errore = _errore(letto.error!);
        return StatoDettaglioEvento(
          azione: errore == ErroreEventi.nonDisponibile
              ? AzioneEvento.nonDisponibile
              : AzioneEvento.attesa,
          errore: errore == ErroreEventi.nonDisponibile ? null : errore,
        );
      }
      if (!letto.hasValue) {
        return const StatoDettaglioEvento(azione: AzioneEvento.attesa);
      }
      final evento = letto.value;
      if (evento == null || me == null) {
        return const StatoDettaglioEvento(azione: AzioneEvento.nonDisponibile);
      }
      // Organizzatore escluso (blocco appena fatto): come non disponibile.
      if (ref.watch(
        uidBloccatiProvider.select((e) => e.contains(evento.organizzatore)),
      )) {
        return const StatoDettaglioEvento(azione: AzioneEvento.nonDisponibile);
      }
      final mia = ref.watch(miaPartecipazioneProvider(id));
      if (!mia.hasValue && !mia.hasError) {
        return StatoDettaglioEvento(
          azione: AzioneEvento.attesa,
          evento: evento,
        );
      }
      final partecipazione = mia.value;
      final organizzo = evento.organizzatore == me;
      final partecipo = partecipazione != null || organizzo;
      final profilo = _profiloDi(ref, evento.organizzatore, me);
      final adesso = ref.watch(orologioProvider)();
      // Tolto con un blocco: ho ancora il riepilogo ma non la partecipazione.
      final riepiloghi = ref.watch(_mieiRiepiloghiProvider).value ?? const [];
      final tolto =
          !partecipo && riepiloghi.any((r) => r.eventoId == evento.id);
      if (tolto && me.isNotEmpty) {
        Future.microtask(() async {
          try {
            await ref
                .read(repositoryEventiProvider)
                .togliRiepilogo(me, evento.id);
          } catch (e) {
            _registra('togliRiepilogo', e);
          }
        });
      }
      final luogo = ref.watch(luogoAttivoProvider).value?.luogo;
      return StatoDettaglioEvento(
        azione: azioneEvento(
          evento: evento,
          partecipo: partecipo,
          organizzo: organizzo,
          organizzatoreDisponibile:
              !profilo.hasValue || profilo.value != null || organizzo,
          adesso: adesso,
        ),
        evento: evento,
        partecipo: partecipo,
        organizzo: organizzo,
        cambiato: partecipo && evento.cambiatoDopo(partecipazione?.iscrittoIl),
        tolto: tolto,
        chatAperta: partecipo,
        chatChiusa: evento.chatChiusa(adesso),
        distanzaKm: luogo == null
            ? null
            : distanzaHaversineKm(
                luogo.puntoDiPartenza,
                evento.luogo,
              ).round().clamp(1, 999),
        profiloOrganizzatore: profilo,
      );
    });

// ---------------------------------------------------------------------------
// Azioni sul dettaglio
// ---------------------------------------------------------------------------

/// Stato delle azioni: pulsante disattivato con indicatore durante
/// l'operazione (doppio tocco, §9).
class StatoAzioniEvento {
  const StatoAzioniEvento({this.inCorso = false, this.ultimoErrore});

  final bool inCorso;
  final ErroreEventi? ultimoErrore;
}

/// Azioni del dettaglio. Ogni metodo restituisce `null` se riuscito,
/// altrimenti l'[ErroreEventi] (testi di §3.5, §3.6, §9):
/// - `completo`: "Ci dispiace, l'ultimo posto è appena stato preso.";
/// - `nessunaRete`: "Serve la connessione per partecipare.";
/// - `nonPiuPossibile`: l'evento è iniziato/annullato (il dettaglio si
///   aggiorna da solo).
class AzioniEventoNotifier extends Notifier<StatoAzioniEvento> {
  AzioniEventoNotifier(this.id);

  final String id;

  @override
  StatoAzioniEvento build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return const StatoAzioniEvento();
  }

  Future<ErroreEventi?> _esegui(
    String nome,
    Future<void> Function(RepositoryEventi r, String me) azione,
  ) async {
    final me = ref.read(statoAccessoProvider).uid;
    if (me == null || state.inCorso) return null;
    state = const StatoAzioniEvento(inCorso: true);
    try {
      await azione(ref.read(repositoryEventiProvider), me);
      if (ref.mounted) state = const StatoAzioniEvento();
      return null;
    } catch (e) {
      _registra(nome, e);
      final errore = _errore(e);
      if (ref.mounted) state = StatoAzioniEvento(ultimoErrore: errore);
      return errore;
    }
  }

  /// "Partecipo" nel foglio di conferma (T2). Riuscito: "Ci sei! Trovi gli
  /// altri nella chat dell'evento."
  Future<ErroreEventi?> partecipa() =>
      _esegui('partecipa', (r, me) => r.partecipa(me, id));

  /// "Non vengo più" confermato (T3).
  Future<ErroreEventi?> ritirati() =>
      _esegui('ritirati', (r, me) => r.ritirati(me, id));

  /// "Annulla evento" con il motivo facoltativo (T5). Il motivo si ripulisce
  /// qui; se non è valido (oltre 200 caratteri, HTML) restituisce
  /// `nonPermesso` senza scrivere (il pulsante non doveva essere attivo).
  Future<ErroreEventi?> annulla(String motivo) {
    final pulito = pulisciPresentazione(motivo);
    if (validaMotivoAnnullamento(pulito) != null) {
      return Future.value(ErroreEventi.nonPermesso);
    }
    return _esegui('annulla', (r, me) => r.annulla(me, id, pulito));
  }

  /// "Segnala evento" (§7.4) con nota già validata dal foglio. Dopo:
  /// "Grazie, la controlleremo." e la proposta di bloccare l'organizzatore.
  Future<ErroreEventi?> segnala(MotivoSegnalazione motivo, String nota) {
    final evento = ref.read(eventoProvider(id)).value;
    if (evento == null) return Future.value(ErroreEventi.nonDisponibile);
    final pulita = pulisciNotaSegnalazione(nota);
    if (validaNotaSegnalazione(pulita, motivo) != null) {
      return Future.value(ErroreEventi.nonPermesso);
    }
    return _esegui('segnala', (r, me) => r.segnala(me, evento, motivo, pulita));
  }
}

final azioniEventoProvider = NotifierProvider.autoDispose
    .family<AzioniEventoNotifier, StatoAzioniEvento, String>(
      AzioniEventoNotifier.new,
    );

// ---------------------------------------------------------------------------
// I miei eventi
// ---------------------------------------------------------------------------

final _mieiRiepiloghiProvider = StreamProvider<List<RiepilogoChatEvento>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositoryEventiProvider).ascoltaMieiRiepiloghi(me);
  },
);

/// Lettura una tantum di un evento (con cache), per "I miei" e Messaggi.
/// `null` se non esiste o non è leggibile.
final eventoUnaTantumProvider = FutureProvider.family<Evento?, String>(
  retry: (_, _) => null,
  (ref, id) {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return ref.watch(repositoryEventiProvider).leggiEvento(id);
  },
);

/// Le tre sezioni di "I miei" (§3.7).
class StatoMieiEventi {
  const StatoMieiEventi({
    this.organizzo = const [],
    this.partecipo = const [],
    this.passati = const [],
    this.caricamento = true,
    this.errore,
  });

  /// "Organizzo": futuri o in corso, per data.
  final List<Evento> organizzo;

  /// "Partecipo": futuri o in corso, per data.
  final List<Evento> partecipo;

  /// "Passati e annullati" degli ultimi 30 giorni (gli annullati per 7
  /// giorni dalla fine prevista), i più recenti prima.
  final List<Evento> passati;
  final bool caricamento;

  /// Errore di lettura dell'indice: "Nessuna connessione..." + "Riprova"
  /// (`ref.invalidate(mieiEventiProvider)`).
  final ErroreEventi? errore;

  /// "Non hai ancora eventi in programma." + "Cerca eventi" / "Crea evento".
  bool get vuoto =>
      !caricamento &&
      errore == null &&
      organizzo.isEmpty &&
      partecipo.isEmpty &&
      passati.isEmpty;
}

/// Divide gli eventi nelle tre sezioni (funzione pura).
StatoMieiEventi sezioniMieiEventi({
  required Iterable<Evento> eventi,
  required String me,
  required DateTime adesso,
}) {
  final organizzo = <Evento>[], partecipo = <Evento>[], passati = <Evento>[];
  for (final e in eventi) {
    if (e.stato == StatoEvento.rimosso) continue;
    if (e.stato == StatoEvento.annullato) {
      if (adesso.isBefore(e.fine.add(CostantiEventi.chatApertaDopoFine))) {
        passati.add(e);
      }
    } else if (e.finito(adesso)) {
      if (adesso.isBefore(e.fine.add(CostantiEventi.passatiMostrati))) {
        passati.add(e);
      }
    } else if (e.organizzatore == me) {
      organizzo.add(e);
    } else {
      partecipo.add(e);
    }
  }
  int perInizio(Evento a, Evento b) => a.inizio.compareTo(b.inizio);
  organizzo.sort(perInizio);
  partecipo.sort(perInizio);
  passati.sort((a, b) => b.inizio.compareTo(a.inizio));
  return StatoMieiEventi(
    organizzo: organizzo,
    partecipo: partecipo,
    passati: passati,
    caricamento: false,
  );
}

final mieiEventiProvider = Provider<StatoMieiEventi>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  final riepiloghi = ref.watch(_mieiRiepiloghiProvider);
  if (me == null) return const StatoMieiEventi(caricamento: false);
  if (riepiloghi.hasError) {
    return StatoMieiEventi(
      caricamento: false,
      errore: _errore(riepiloghi.error!),
    );
  }
  final lista = riepiloghi.value;
  if (lista == null) return const StatoMieiEventi();
  final eventi = <Evento>[];
  var inLettura = false;
  for (final r in lista) {
    final e = ref.watch(eventoUnaTantumProvider(r.eventoId));
    if (e.isLoading && !e.hasValue) inLettura = true;
    final evento = e.value;
    if (evento != null) eventi.add(evento);
  }
  final sezioni = sezioniMieiEventi(
    eventi: eventi,
    me: me,
    adesso: ref.watch(orologioProvider)(),
  );
  return StatoMieiEventi(
    organizzo: sezioni.organizzo,
    partecipo: sezioni.partecipo,
    passati: sezioni.passati,
    caricamento: inLettura && eventi.isEmpty,
  );
});

// ---------------------------------------------------------------------------
// Modulo crea / modifica in 5 passi
// ---------------------------------------------------------------------------

/// Stato del modulo (§3.3, §3.6).
class StatoModuloEvento {
  const StatoModuloEvento({
    required this.bozza,
    this.passo = PassoEvento.cosa,
    this.modifica = false,
    this.pronto = true,
    this.inInvio = false,
    this.errore,
    this.profiloNonVisibile = false,
  });

  final BozzaEvento bozza;

  /// Passo mostrato ("Passo 2 di 5": `passo.index + 1`).
  final PassoEvento passo;

  /// `true` per `/evento/:id/modifica` (precompilato).
  final bool modifica;

  /// In modifica: falso finché l'evento non è letto.
  final bool pronto;

  /// "Pubblica evento"/"Salva" disattivato con indicatore.
  final bool inInvio;

  /// Ultimo errore di invio (testi di §9; `limiteGiornaliero`: "Hai già
  /// creato 3 eventi oggi. Riprova domani.").
  final ErroreEventi? errore;

  /// Crea con il profilo nascosto/sospeso/incompleto: messaggio di §3.3 con
  /// "Rendi visibile" (→ Modifica profilo); il modulo non si apre.
  final bool profiloNonVisibile;

  StatoModuloEvento copia({
    BozzaEvento? bozza,
    PassoEvento? passo,
    bool? pronto,
    bool? inInvio,
    ErroreEventi? errore,
    bool togliErrore = false,
    bool? profiloNonVisibile,
  }) => StatoModuloEvento(
    bozza: bozza ?? this.bozza,
    passo: passo ?? this.passo,
    modifica: modifica,
    pronto: pronto ?? this.pronto,
    inInvio: inInvio ?? this.inInvio,
    errore: togliErrore ? null : (errore ?? this.errore),
    profiloNonVisibile: profiloNonVisibile ?? this.profiloNonVisibile,
  );
}

/// Il modulo: `moduloEventoProvider(null)` per creare,
/// `moduloEventoProvider(id)` per modificare.
///
/// - `aggiorna((b) => b.copia(titolo: t))` a ogni modifica di un campo;
/// - `errori` = `stato.bozza.errori(stato.passo, adesso)` (in linea);
///   "Avanti" attivo se `puoAvanzare`;
/// - `avanti()`, `indietro()`, `vaiA(passo)` ("Modifica" nel riepilogo);
/// - uscendo con `stato.bozza.haDati`: "Vuoi uscire? L'evento non verrà
///   salvato.";
/// - `pubblica()` → id dell'evento (crea) o l'id stesso (modifica), `null`
///   se fallito (errore nello stato).
class ModuloEventoNotifier extends Notifier<StatoModuloEvento> {
  ModuloEventoNotifier(this.id);

  /// `null` = crea.
  final String? id;

  @override
  StatoModuloEvento build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    final id = this.id;
    if (id == null) {
      // Il profilo si ascolta con `listen` (non `watch`): un suo
      // aggiornamento cambia solo l'avviso, non cancella la bozza.
      bool nonVisibile(Profilo? p) =>
          p != null && !(p.completo && p.visibile && !p.sospeso);
      ref.listen(profiloUtenteProvider, (_, letto) {
        final flag = nonVisibile(letto.value);
        if (flag != state.profiloNonVisibile) {
          state = state.copia(profiloNonVisibile: flag);
        }
      });
      return StatoModuloEvento(
        bozza: const BozzaEvento(),
        profiloNonVisibile: nonVisibile(ref.read(profiloUtenteProvider).value),
      );
    }
    // Modifica: precompilato dall'evento (letto una volta, non in ascolto,
    // così i campi non cambiano sotto le dita).
    final evento = ref.read(eventoProvider(id)).value;
    if (evento != null) {
      return StatoModuloEvento(
        bozza: BozzaEvento.daEvento(evento),
        modifica: true,
      );
    }
    ref.listen(eventoProvider(id), (_, letto) {
      final e = letto.value;
      if (e != null && !state.pronto) {
        state = state.copia(bozza: BozzaEvento.daEvento(e), pronto: true);
      }
    });
    return const StatoModuloEvento(
      bozza: BozzaEvento(),
      modifica: true,
      pronto: false,
    );
  }

  DateTime get _adesso => ref.read(orologioProvider)();

  void aggiorna(BozzaEvento Function(BozzaEvento b) cambia) =>
      state = state.copia(bozza: cambia(state.bozza), togliErrore: true);

  /// Errori in linea del passo corrente.
  Map<CampoEvento, ErroreCampoEvento> get errori =>
      state.bozza.errori(state.passo, _adesso);

  bool get puoAvanzare => state.bozza.passoValido(state.passo, _adesso);

  void avanti() {
    if (!puoAvanzare || state.passo == PassoEvento.riepilogo) return;
    state = state.copia(passo: PassoEvento.values[state.passo.index + 1]);
  }

  void indietro() {
    if (state.passo == PassoEvento.cosa) return;
    state = state.copia(passo: PassoEvento.values[state.passo.index - 1]);
  }

  void vaiA(PassoEvento passo) => state = state.copia(passo: passo);

  Future<String?> pubblica() async {
    final me = ref.read(statoAccessoProvider).uid;
    if (me == null || state.inInvio) return null;
    final dati = state.bozza.dati(_adesso);
    if (dati == null) {
      state = state.copia(errore: ErroreEventi.orarioNonValido);
      return null;
    }
    state = state.copia(inInvio: true, togliErrore: true);
    try {
      final repository = ref.read(repositoryEventiProvider);
      final id = this.id;
      final String risultato;
      if (id == null) {
        risultato = await repository.crea(me, dati);
      } else {
        await repository.modifica(me, id, dati);
        risultato = id;
      }
      if (ref.mounted) state = state.copia(inInvio: false);
      return risultato;
    } catch (e) {
      _registra(id == null ? 'crea' : 'modifica', e);
      if (ref.mounted) state = state.copia(inInvio: false, errore: _errore(e));
      return null;
    }
  }
}

final moduloEventoProvider = NotifierProvider.autoDispose
    .family<ModuloEventoNotifier, StatoModuloEvento, String?>(
      ModuloEventoNotifier.new,
    );

// ---------------------------------------------------------------------------
// Ricerca del luogo (passo Dove)
// ---------------------------------------------------------------------------

class StatoRicercaLuogo {
  const StatoRicercaLuogo({
    this.risultati = const [],
    this.cercando = false,
    this.cercato = false,
    this.errore,
  });

  /// Fino a 5 luoghi in Italia.
  final List<LuogoTrovato> risultati;
  final bool cercando;
  final bool cercato;

  /// `nessunaRete` / `sconosciuto`.
  final ErroreEventi? errore;

  /// "Nessun luogo trovato. Sposta il segnaposto sulla mappa."
  bool get nessunRisultato =>
      cercato && !cercando && errore == null && risultati.isEmpty;
}

/// Ricerca al tocco di "Cerca" (non a ogni lettera) e geocodifica inversa
/// del segnaposto. Non legge MAI la posizione del telefono (§4.4, CE6).
class RicercaLuogoNotifier extends Notifier<StatoRicercaLuogo> {
  @override
  StatoRicercaLuogo build() => const StatoRicercaLuogo();

  Future<void> cerca(String testo) async {
    final t = testo.trim();
    if (t.isEmpty) return;
    state = const StatoRicercaLuogo(cercando: true);
    try {
      final risultati = await ref.read(servizioLuogoProvider).cerca(t);
      if (ref.mounted) {
        state = StatoRicercaLuogo(risultati: risultati, cercato: true);
      }
    } catch (e) {
      _registra('cercaLuogo', e);
      if (ref.mounted) {
        state = StatoRicercaLuogo(cercato: true, errore: _errore(e));
      }
    }
  }

  void svuota() => state = const StatoRicercaLuogo();

  /// Sposta il segnaposto in [punto] nel modulo [moduloId] e propone
  /// indirizzo e comune dalla geocodifica inversa. Senza risposta: indirizzo
  /// vuoto e comune più vicino dell'elenco (§9). Restituisce
  /// `ErroreEventi.fuoriItalia` se il punto non è in Italia ("Per ora gli
  /// eventi si possono creare solo in Italia."); in quel caso il luogo si
  /// toglie dalla bozza.
  Future<ErroreEventi?> scegliPunto(String? moduloId, Punto punto) async {
    final modulo = ref.read(moduloEventoProvider(moduloId).notifier);
    final arrotondato = arrotondaLuogo(punto);
    LuogoTrovato? trovato;
    try {
      trovato = await ref.read(servizioLuogoProvider).indirizzoDi(arrotondato);
    } catch (e) {
      _registra('indirizzoDi', e);
    }
    if (trovato != null && !trovato.inItalia) {
      modulo.aggiorna((b) => _senzaLuogo(b));
      return ErroreEventi.fuoriItalia;
    }
    var comune = trovato?.comune ?? '';
    if (comune.isEmpty) {
      try {
        final elenco = await ref.read(elencoComuniProvider.future);
        comune = elenco.piuVicino(arrotondato)?.comune.nome ?? '';
      } catch (e) {
        _registra('comunePiuVicino', e);
      }
    }
    modulo.aggiorna(
      (b) => b.copia(
        luogo: arrotondato,
        indirizzo: trovato?.indirizzo ?? '',
        comune: comune,
        luogoNome: b.luogoNome.trim().isEmpty && (trovato?.nome ?? '') != ''
            ? trovato!.nome
            : null,
      ),
    );
    return null;
  }

  BozzaEvento _senzaLuogo(BozzaEvento b) => BozzaEvento(
    titolo: b.titolo,
    descrizione: b.descrizione,
    conBambini: b.conBambini,
    fasceBambini: b.fasceBambini,
    inizio: b.inizio,
    durata: b.durata,
    luogoNome: b.luogoNome,
    indirizzo: b.indirizzo,
    luogoPubblicoConfermato: b.luogoPubblicoConfermato,
    maxPartecipanti: b.maxPartecipanti,
    gratuito: b.gratuito,
    notaCosto: b.notaCosto,
    partecipantiAttuali: b.partecipantiAttuali,
  );
}

final ricercaLuogoProvider =
    NotifierProvider.autoDispose<RicercaLuogoNotifier, StatoRicercaLuogo>(
      RicercaLuogoNotifier.new,
    );

// ---------------------------------------------------------------------------
// Chat degli eventi in Messaggi (pallino, §3.8 e §5.4)
// ---------------------------------------------------------------------------

/// Una riga "evento" nell'elenco Messaggi.
class VoceChatEvento {
  const VoceChatEvento({
    required this.chatId,
    required this.evento,
    required this.ultimoMessaggio,
    required this.pallino,
  });

  /// `evento_{id}` → `Percorsi.chatDi(chatId)`.
  final String chatId;

  /// Titolo, data e icona del tipo.
  final Evento evento;

  /// Anteprima (primi 100 caratteri) e ora; `null` se nessuno ha scritto.
  final UltimoMessaggio? ultimoMessaggio;

  /// Pallino "nuovi messaggi" (non un numero).
  final bool pallino;

  @override
  String toString() => 'VoceChatEvento(pallino: $pallino)';
}

final _chatEventoProvider = StreamProvider.family<Chat?, String>(
  retry: (_, _) => null,
  (ref, chatId) {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return ref.watch(repositoryChatProvider).ascoltaChat(chatId);
  },
);

/// Le chat degli eventi a cui partecipo, futuri o finiti da meno di 7
/// giorni (al massimo 20 in ascolto), dalla più recente.
final chatEventiProvider = Provider<List<VoceChatEvento>>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return const [];
  final riepiloghi = ref.watch(_mieiRiepiloghiProvider).value ?? const [];
  final adesso = ref.watch(orologioProvider)();
  final esclusi = ref.watch(uidBloccatiProvider);
  final candidati = <(RiepilogoChatEvento, Evento)>[];
  for (final r in riepiloghi) {
    final e = ref.watch(eventoUnaTantumProvider(r.eventoId)).value;
    if (e == null || e.stato == StatoEvento.rimosso) continue;
    if (esclusi.contains(e.organizzatore)) continue;
    if (!adesso.isBefore(e.fine.add(CostantiEventi.chatApertaDopoFine))) {
      continue;
    }
    candidati.add((r, e));
  }
  candidati.sort((a, b) => a.$2.inizio.compareTo(b.$2.inizio));
  final voci = <VoceChatEvento>[];
  for (final (r, e) in candidati.take(CostantiEventi.chatEventiAscoltate)) {
    final chat = ref.watch(_chatEventoProvider(r.chatId)).value;
    final ultimo = chat?.ultimoMessaggio;
    // Un messaggio di un papà escluso non accende il pallino (§7.5).
    final visibile = ultimo != null && !esclusi.contains(ultimo.autore);
    voci.add(
      VoceChatEvento(
        chatId: r.chatId,
        evento: e,
        ultimoMessaggio: visibile ? ultimo : null,
        pallino:
            visibile &&
            haPallino(ultimo: ultimo, lettoFinoA: r.lettoFinoA, me: me),
      ),
    );
  }
  voci.sort((a, b) {
    final x = a.ultimoMessaggio?.inviatoIl ?? a.evento.creatoIl;
    final y = b.ultimoMessaggio?.inviatoIl ?? b.evento.creatoIl;
    if (x == null || y == null) return x == null ? -1 : 1;
    return y.compareTo(x);
  });
  return voci;
});

/// Nel numero della barra in basso ogni chat di evento con il pallino
/// conta 1 (§3.8). Già sommato in `totaleDaLeggereProvider`.
final chatEventiConPallinoProvider = Provider<int>(
  (ref) => ref.watch(chatEventiProvider).where((v) => v.pallino).length,
);

/// T8: segna come letta la chat dell'evento (all'apertura e mentre è
/// aperta). Errori solo nel log.
Future<void> segnaLettaChatEvento(Ref ref, String eventoId) async {
  final me = ref.read(statoAccessoProvider).uid;
  if (me == null) return;
  try {
    await ref.read(repositoryEventiProvider).segnaLetto(me, eventoId);
  } catch (e) {
    _registra('segnaLetto', e);
  }
}
