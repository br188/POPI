// Contatti (contatti.md §2–§6): relazione con un papà, richieste ricevute e
// inviate, contatti accettati e azioni, esposti alle schermate.
//
// Schema:
//   documentoContattoProvider(uid) ─> relazioneProvider(uid)   (scheda)
//   richiesteRicevuteProvider / richiesteInviateProvider / contattiProvider
//     (tutti già filtrati con uidEsclusiProvider, con il profilo dell'altro)
//   numeroRichiesteRicevuteProvider                          (barra)
//   azioneContattoProvider(uid): chiedi, accetta, rifiuta, ritira, rimuovi
//   profiloPapaProvider(uid): profilo di un altro papà, in memoria per la sessione

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/errore_contatti.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import '../models/relazione_contatto.dart';
import '../models/validatori_contatti_chat.dart';
import 'servizi_provider.dart';
import 'sicurezza_provider.dart';
import 'stato_accesso_provider.dart';

/// Nel log solo il tipo di errore: mai uid o saluti (§9).
void _registra(String operazione, Object errore) {
  final tipo = switch (errore) {
    EccezioneContatti(:final errore) => errore.name,
    EccezioneProfilo(:final errore) => errore.name,
    _ => errore.runtimeType.toString(),
  };
  developer.log('$operazione fallita: $tipo', name: 'popi.contatti');
}

// ---------------------------------------------------------------------------
// Profili degli altri papà
// ---------------------------------------------------------------------------

/// Profilo di un altro papà letto con un `get` e tenuto in memoria per la
/// sessione (righe di richieste, contatti e conversazioni; chat.md §4.4).
///
/// `AsyncData(null)`: "Profilo non disponibile" (sospeso, eliminato, non più
/// leggibile): iniziale neutra, nessuna foto. `AsyncError` con
/// [EccezioneProfilo] (`nessunaRete`...): mostrare l'iniziale e riprovare
/// con `ref.invalidate(profiloPapaProvider(uid))`.
/// Un uid in [uidEsclusiProvider] dà sempre `null` senza leggere nulla.
final profiloPapaProvider = FutureProvider.family<Profilo?, String>(
  retry: (_, _) => null,
  (ref, uid) async {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    // `select`: si rilegge solo se cambia l'esclusione di QUESTO papà.
    if (ref.watch(uidEsclusiProvider.select((e) => e.contains(uid)))) {
      return null;
    }
    try {
      final profilo = await ref
          .read(repositoryViciniProvider)
          .leggiProfilo(uid);
      // Un profilo sospeso o incompleto non si mostra mai (RC22).
      if (profilo == null || profilo.sospeso || !profilo.completo) return null;
      return profilo;
    } on EccezioneProfilo catch (e) {
      _registra('profiloPapa', e);
      rethrow;
    }
  },
);

// ---------------------------------------------------------------------------
// Relazione con un papà (scheda)
// ---------------------------------------------------------------------------

/// Documento `contatti/{idCoppia}` con [uid], in tempo reale (`null` se
/// assente). Di solito si usa [relazioneProvider].
final documentoContattoProvider = StreamProvider.autoDispose
    .family<DocumentoContatto?, String>(retry: (_, _) => null, (ref, uid) {
      final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
      if (me == null || me == uid) return Stream.value(null);
      return ref.watch(repositoryContattiProvider).ascoltaRelazione(me, uid);
    });

/// Relazione con il papà [uid] vista da me, per l'area azioni della scheda
/// (contatti.md §2, §3.1), in tempo reale: se l'altro accetta mentre la
/// scheda è aperta il pulsante diventa "Scrivi a Luca" da solo (CC6).
///
/// `AsyncValue<RelazioneContatto>`:
/// - `AsyncLoading`: area azioni con un indicatore (o vuota);
/// - `AsyncError` con [EccezioneContatti] `nessunaRete`/`sconosciuto`;
/// - `AsyncData(r)` con `r.stato`:
///   - `nessuno` → "Chiedi il contatto" (+ "Potrete scrivervi solo se accetta.");
///   - `inviata` → "Richiesta inviata" + "Ritira";
///   - `ricevuta` → `r.saluto` + "Accetta" / "Rifiuta";
///   - `contatto` → "Scrivi a Luca" (+ menu "Rimuovi contatto");
///   - `inAttesaDiRiaprire` → pulsante non attivo "Potrai inviare una nuova
///     richiesta dal {r.riapribileDal in data locale}." (alla scadenza lo
///     stato torna `nessuno` da solo);
///   - `nonDisponibile` → "Questo profilo non è più disponibile.".
/// Il proprio profilo nascosto o sospeso NON cambia lo stato: lo controlla
/// la scheda con `profiloUtenteProvider` / [profiloSospesoProvider].
final relazioneProvider = Provider.autoDispose
    .family<AsyncValue<RelazioneContatto>, String>((ref, uid) {
      final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
      if (me == null || me == uid) {
        return const AsyncData(RelazioneContatto.nonDisponibile);
      }
      if (!ref.watch(esclusioniPronteProvider)) return const AsyncLoading();
      if (ref.watch(uidEsclusiProvider).contains(uid)) {
        return const AsyncData(RelazioneContatto.nonDisponibile);
      }
      final ora = ref.watch(orologioProvider)();
      final valore = ref
          .watch(documentoContattoProvider(uid))
          .whenData((d) => calcolaRelazione(documento: d, me: me, ora: ora));
      // Alla fine dell'attesa (entro un giorno) si ricalcola da solo.
      final dal = valore.value?.riapribileDal;
      if (dal != null) {
        final mancano = dal.difference(ora);
        if (mancano <= const Duration(hours: 25)) {
          final timer = Timer(
            mancano.isNegative ? Duration.zero : mancano,
            ref.invalidateSelf,
          );
          ref.onDispose(timer.cancel);
        }
      }
      return valore;
    });

// ---------------------------------------------------------------------------
// Elenchi
// ---------------------------------------------------------------------------

/// Una riga di richieste o contatti: il documento della coppia, l'uid
/// dell'altro papà e il suo profilo.
class VoceContatto {
  const VoceContatto({
    required this.uid,
    required this.documento,
    required this.profilo,
  });

  /// Uid dell'altro papà (chiave della riga, per `Percorsi.papaDi(uid)` e
  /// per le azioni; non mostrarlo).
  final String uid;

  /// Documento della coppia: `saluto` (richieste ricevute), `creataIl`
  /// ("Inviata il 2 dicembre").
  final DocumentoContatto documento;

  /// Profilo dell'altro: `AsyncLoading` (scheletro), `AsyncData(null)`
  /// ("Profilo non disponibile", senza foto, solo "Rimuovi contatto"),
  /// `AsyncData(p)` (foto o iniziale, nome, città · quartiere).
  final AsyncValue<Profilo?> profilo;

  /// `true` se il profilo è stato letto e non è disponibile.
  bool get nonDisponibile => profilo.hasValue && profilo.value == null;

  @override
  String toString() => 'VoceContatto(${documento.stato.name})';
}

/// Costruisce le righe da un elenco di documenti: toglie gli esclusi PRIMA
/// di mostrare (nessun lampeggio) e aggiunge il profilo di ciascuno.
AsyncValue<List<VoceContatto>> _voci(
  Ref ref,
  AsyncValue<List<DocumentoContatto>> documenti,
) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return const AsyncData([]);
  if (!ref.watch(esclusioniPronteProvider)) return const AsyncLoading();
  final esclusi = ref.watch(uidEsclusiProvider);
  return documenti.whenData(
    (lista) => [
      for (final d in lista)
        if (!esclusi.contains(d.altro(me)))
          VoceContatto(
            uid: d.altro(me),
            documento: d,
            profilo: ref.watch(profiloPapaProvider(d.altro(me))),
          ),
    ],
  );
}

final _ricevuteProvider = StreamProvider<List<DocumentoContatto>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositoryContattiProvider).ascoltaRicevute(me);
  },
);

final _inviateProvider = StreamProvider<List<DocumentoContatto>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositoryContattiProvider).ascoltaInviate(me);
  },
);

final _contattiProvider = StreamProvider<List<DocumentoContatto>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositoryContattiProvider).ascoltaContatti(me);
  },
);

/// Richieste ricevute in attesa, dalla più recente, senza i bloccati
/// (Messaggi §3.3 ne mostra `CostantiContatti.ricevuteInAnteprima` = 3 con
/// "Vedi tutte"; `/contatti` le mostra tutte). `AsyncError` con
/// [EccezioneContatti].
final richiesteRicevuteProvider = Provider<AsyncValue<List<VoceContatto>>>(
  (ref) => _voci(ref, ref.watch(_ricevuteProvider)),
);

/// Richieste inviate in attesa, dalla più recente (pulsante "Ritira").
final richiesteInviateProvider = Provider<AsyncValue<List<VoceContatto>>>(
  (ref) => _voci(ref, ref.watch(_inviateProvider)),
);

/// Contatti accettati in ordine alfabetico di nome visualizzato; quelli con
/// il profilo non disponibile o ancora in lettura in fondo.
final contattiProvider = Provider<AsyncValue<List<VoceContatto>>>((ref) {
  return _voci(
    ref,
    ref.watch(_contattiProvider),
  ).whenData((lista) => ordinaContattiPerNome(lista));
});

/// Ordine alfabetico (senza distinguere maiuscole) per nome visualizzato;
/// senza profilo in fondo, poi per uid (ordine stabile).
List<VoceContatto> ordinaContattiPerNome(Iterable<VoceContatto> voci) {
  final lista = List.of(voci);
  lista.sort((a, b) {
    final na = a.profilo.value?.nomeVisualizzato.toLowerCase();
    final nb = b.profilo.value?.nomeVisualizzato.toLowerCase();
    if (na == null && nb == null) return a.uid.compareTo(b.uid);
    if (na == null) return 1;
    if (nb == null) return -1;
    final c = na.compareTo(nb);
    return c != 0 ? c : a.uid.compareTo(b.uid);
  });
  return lista;
}

/// Uid dei miei contatti accettati (senza leggere profili): serve a
/// Messaggi per attenuare le conversazioni con un contatto chiuso.
final uidContattiAttiviProvider = Provider<Set<String>?>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  final lista = ref.watch(_contattiProvider).value;
  if (me == null || lista == null) return null;
  return {for (final d in lista) d.altro(me)};
});

/// Numero di richieste ricevute in attesa (senza i bloccati), per la barra
/// e il titolo "Richieste di contatto · 2". 0 mentre carica o in errore.
final numeroRichiesteRicevuteProvider = Provider<int>(
  (ref) => ref.watch(richiesteRicevuteProvider).value?.length ?? 0,
);

// ---------------------------------------------------------------------------
// Azioni
// ---------------------------------------------------------------------------

/// Azioni sui contatti (contatti.md §4.2).
enum AzioneContatto { chiedi, accetta, rifiuta, ritira, rimuovi }

/// Stato delle azioni verso un papà.
class StatoAzioneContatto {
  const StatoAzioneContatto({this.inCorso, this.errore, this.riuscita});

  static const StatoAzioneContatto iniziale = StatoAzioneContatto();

  /// Azione in corso (disattivare TUTTI i pulsanti di quel papà), o `null`.
  final AzioneContatto? inCorso;

  /// Errore dell'ultima azione, o `null`.
  final ErroreContatti? errore;

  /// Ultima azione riuscita, o `null`.
  final AzioneContatto? riuscita;

  @override
  bool operator ==(Object other) =>
      other is StatoAzioneContatto &&
      other.inCorso == inCorso &&
      other.errore == errore &&
      other.riuscita == riuscita;

  @override
  int get hashCode => Object.hash(inCorso, errore, riuscita);

  @override
  String toString() =>
      'StatoAzioneContatto(${inCorso?.name}, ${errore?.name}, ${riuscita?.name})';
}

/// Azioni verso il papà [uid] (scheda, Messaggi, `/contatti`).
///
/// Uso:
/// ```dart
/// final stato = ref.watch(azioneContattoProvider(uid));   // stato.inCorso
/// final errore = await ref.read(azioneContattoProvider(uid).notifier)
///     .chiedi(testoDelCampo);                              // null = riuscita
/// ```
/// Ogni metodo restituisce `null` se riuscito, altrimenti l'[ErroreContatti]
/// da mostrare con i testi di §8. Un secondo tocco durante un'azione è
/// ignorato (restituisce `null` senza scrivere): usare `stato.inCorso`.
/// Nessuna coda offline: senza rete l'errore arriva entro 10 s.
class AzioneContattoNotifier extends Notifier<StatoAzioneContatto> {
  AzioneContattoNotifier(this.uid);

  /// Uid dell'altro papà.
  final String uid;

  @override
  StatoAzioneContatto build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return StatoAzioneContatto.iniziale;
  }

  /// T1/T5 con [saluto] così come scritto: viene ripulito qui
  /// ([pulisciSaluto]) e deve essere valido ([validaSaluto]), altrimenti
  /// `ArgumentError` (il pulsante non doveva essere attivo).
  Future<ErroreContatti?> chiedi(String saluto) {
    final pulito = pulisciSaluto(saluto);
    final errore = validaSaluto(pulito);
    if (errore != null) {
      throw ArgumentError.value(errore.name, 'saluto', 'saluto non valido');
    }
    return _esegui(
      AzioneContatto.chiedi,
      (me) => ref.read(repositoryContattiProvider).chiedi(me, uid, pulito),
    );
  }

  /// T2 (e preparazione della chat).
  Future<ErroreContatti?> accetta() => _esegui(
    AzioneContatto.accetta,
    (me) => ref.read(repositoryContattiProvider).accetta(me, uid),
  );

  /// T3 da destinatario, senza conferma.
  Future<ErroreContatti?> rifiuta() => _esegui(
    AzioneContatto.rifiuta,
    (me) => ref.read(repositoryContattiProvider).rifiuta(me, uid),
  );

  /// T3 da mittente (dopo il dialogo "Ritirare la richiesta a Luca?").
  Future<ErroreContatti?> ritira() => _esegui(
    AzioneContatto.ritira,
    (me) => ref.read(repositoryContattiProvider).ritira(me, uid),
  );

  /// T4 (dopo il dialogo "Rimuovere Luca dai contatti?").
  Future<ErroreContatti?> rimuovi() => _esegui(
    AzioneContatto.rimuovi,
    (me) => ref.read(repositoryContattiProvider).rimuovi(me, uid),
  );

  /// Nasconde l'ultimo errore o esito.
  void reimposta() => state = StatoAzioneContatto.iniziale;

  Future<ErroreContatti?> _esegui(
    AzioneContatto azione,
    Future<void> Function(String me) operazione,
  ) async {
    if (state.inCorso != null) return null; // doppio tocco: ignorato
    final me = ref.read(statoAccessoProvider).uid;
    if (me == null) return ErroreContatti.sconosciuto;
    // Il provider resta vivo fino alla fine anche se la schermata si chiude.
    final vivo = ref.keepAlive();
    state = StatoAzioneContatto(inCorso: azione);
    try {
      await operazione(me);
      if (ref.mounted) state = StatoAzioneContatto(riuscita: azione);
      return null;
    } on EccezioneContatti catch (e) {
      _registra(azione.name, e);
      if (ref.mounted) state = StatoAzioneContatto(errore: e.errore);
      return e.errore;
    } catch (e) {
      _registra(azione.name, e);
      if (ref.mounted) {
        state = const StatoAzioneContatto(errore: ErroreContatti.sconosciuto);
      }
      return ErroreContatti.sconosciuto;
    } finally {
      vivo.close();
    }
  }
}

final azioneContattoProvider = NotifierProvider.autoDispose
    .family<AzioneContattoNotifier, StatoAzioneContatto, String>(
      AzioneContattoNotifier.new,
    );
