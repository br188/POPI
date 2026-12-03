// Blocchi, esclusioni, segnalazioni e profilo sospeso (sicurezza.md §5.3,
// §6), esposti alle schermate.
//
// Schema:
//   _bloccatiDaMeProvider ──┐
//   _chiMiHaBloccatoProvider┴─> uidEsclusiProvider (tempo reale) ─> vicini,
//                                esclusioniPronteProvider           contatti,
//   bloccatiProvider (/bloccati)                                   chat
//   azioniSicurezzaProvider: blocca, sblocca, segnala

import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/blocco.dart';
import '../models/errore_sicurezza.dart';
import '../models/messaggio.dart';
import '../models/segnalazione.dart';
import '../services/repository_sicurezza.dart';
import 'profilo_provider.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Nel log solo il tipo di errore: mai uid, motivi o note (§8.4).
void _registra(String operazione, Object errore) {
  final tipo = errore is EccezioneSicurezza
      ? errore.errore.name
      : errore.runtimeType.toString();
  developer.log('$operazione fallita: $tipo', name: 'popi.sicurezza');
}

/// Blocchi creati da me, in tempo reale (vuoto senza utente).
final _bloccatiDaMeProvider = StreamProvider<List<Blocco>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositorySicurezzaProvider).ascoltaBloccatiDaMe(me);
  },
);

/// Blocchi che mi riguardano come bloccato. PRIVATO: serve solo a
/// [uidEsclusiProvider] e non va mai mostrato (§3.5, §8.1).
final _chiMiHaBloccatoProvider = StreamProvider<List<Blocco>>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) return Stream.value(const []);
    return ref.watch(repositorySicurezzaProvider).ascoltaChiMiHaBloccato(me);
  },
);

/// Uid da non mostrare MAI (sicurezza.md §5.3): il mio, chi ho bloccato e
/// chi mi ha bloccato, in tempo reale. Sostituisce quello di M2 (che
/// conteneva solo il mio uid) senza cambiare tipo: elenco dei vicini,
/// scheda, richieste, contatti, conversazioni e contatore si rifiltrano in
/// memoria quando cambia (CS4).
///
/// Mentre i blocchi si stanno ancora leggendo contiene solo il mio uid: per
/// non mostrare nessuno "per un istante" (nessun lampeggio) chi mostra un
/// elenco aspetta anche [esclusioniPronteProvider].
/// Nei test: `uidEsclusiProvider.overrideWithValue({...})`.
final uidEsclusiProvider = Provider<Set<String>>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return const {};
  return calcolaUidEsclusi(
    me: me,
    bloccatiDaMe: ref.watch(_bloccatiDaMeProvider).value ?? const [],
    chiMiHaBloccato: ref.watch(_chiMiHaBloccatoProvider).value ?? const [],
  );
});

/// Solo i papà in un blocco con me (in entrambe le direzioni), SENZA il
/// mio uid: per eventi, partecipanti e chat dell'evento, dove io devo
/// sempre vedere me stesso (il mio evento, la mia riga tra i partecipanti,
/// il mio ultimo messaggio). [uidEsclusiProvider] contiene anche me perché
/// negli elenchi dei papà (vicini, contatti) non devo comparire.
/// Nei test: segue `uidEsclusiProvider` (basta sovrascrivere quello).
final uidBloccatiProvider = Provider<Set<String>>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  final esclusi = ref.watch(uidEsclusiProvider);
  return me == null ? esclusi : esclusi.difference({me});
});

/// `true` quando entrambi gli elenchi di blocchi sono arrivati (dal server
/// o dalla cache) oppure sono falliti (in quel caso l'errore è nel log e si
/// procede: le regole restano comunque l'autorità su profili e chat).
/// Nei test: `esclusioniPronteProvider.overrideWithValue(true)`.
final esclusioniPronteProvider = Provider<bool>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return true;
  bool pronto(AsyncValue<List<Blocco>> a, String nome) {
    if (a.hasError) _registra(nome, a.error!);
    return a.hasValue || a.hasError;
  }

  return pronto(ref.watch(_bloccatiDaMeProvider), 'ascoltaBloccatiDaMe') &&
      pronto(ref.watch(_chiMiHaBloccatoProvider), 'ascoltaChiMiHaBloccato');
});

/// Elenco di "Papà bloccati" (`/bloccati`, §3.2): i MIEI blocchi dal più
/// recente. Ogni [Blocco] ha `bloccato` (uid, per sblocca e segnala),
/// `nomeBloccato` (iniziale e nome) e `creatoIl` ("Bloccato il 2 dicembre").
/// `AsyncError` con [EccezioneSicurezza] se la lettura fallisce.
final bloccatiProvider = Provider<AsyncValue<List<Blocco>>>(
  (ref) => ref.watch(_bloccatiDaMeProvider).whenData(ordinaBlocchiRecenti),
);

/// `true` se il MIO profilo è sospeso (`profili/{me}.sospeso`, messo da
/// Bruno in console): banner di §3.6, niente "Chiedi il contatto" né barra
/// di scrittura. Blocca, sblocca e segnala restano possibili.
final profiloSospesoProvider = Provider<bool>(
  (ref) =>
      ref.watch(profiloUtenteProvider.select((a) => a.value?.sospeso)) == true,
);

// ---------------------------------------------------------------------------
// Azioni
// ---------------------------------------------------------------------------

/// Quale azione di sicurezza è in corso o è riuscita per ultima.
enum AzioneSicurezza { blocca, sblocca, segnalaUtente, segnalaMessaggio }

/// Stato delle azioni di sicurezza: un'azione alla volta (pulsanti
/// disattivati durante l'invio, nessun doppio documento).
class StatoAzioniSicurezza {
  const StatoAzioniSicurezza({this.inCorso, this.errore, this.riuscita});

  static const StatoAzioniSicurezza iniziale = StatoAzioniSicurezza();

  /// Azione in esecuzione (disattivare i pulsanti), oppure `null`.
  final AzioneSicurezza? inCorso;

  /// Errore dell'ultima azione, oppure `null`.
  final ErroreSicurezza? errore;

  /// Ultima azione riuscita, oppure `null`.
  final AzioneSicurezza? riuscita;

  @override
  bool operator ==(Object other) =>
      other is StatoAzioniSicurezza &&
      other.inCorso == inCorso &&
      other.errore == errore &&
      other.riuscita == riuscita;

  @override
  int get hashCode => Object.hash(inCorso, errore, riuscita);

  @override
  String toString() =>
      'StatoAzioniSicurezza(${inCorso?.name}, ${errore?.name}, ${riuscita?.name})';
}

/// Blocca, sblocca e segnala (sicurezza.md §3).
///
/// Uso:
/// ```dart
/// final azioni = ref.read(azioniSicurezzaProvider.notifier);
/// final errore = await azioni.blocca(uid, 'Luca');   // null = riuscito
/// if (errore == null) snackbar('Hai bloccato Luca.');
/// ```
/// Ogni metodo restituisce `null` se riuscito, altrimenti l'[ErroreSicurezza]
/// (`nessunaRete` → "Nessuna connessione. Riprova.", `nonDisponibile` →
/// "Questo profilo non è più disponibile.", `sconosciuto` → "Qualcosa è
/// andato storto. Riprova."). Una seconda chiamata mentre un'azione è in
/// corso è ignorata e restituisce `null` senza fare nulla: usare
/// `stato.inCorso` per disattivare i pulsanti.
class AzioniSicurezzaNotifier extends Notifier<StatoAzioniSicurezza> {
  @override
  StatoAzioniSicurezza build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return StatoAzioniSicurezza.iniziale;
  }

  /// Blocca [uid] salvando [nome] (il nome visualizzato attuale). Chiude
  /// contatto e richieste nella stessa scrittura. Già bloccato = riuscito.
  Future<ErroreSicurezza?> blocca(String uid, String nome) =>
      _esegui(AzioneSicurezza.blocca, (repo, me) => repo.blocca(me, uid, nome));

  /// Sblocca [uid] (il contatto non torna da solo).
  Future<ErroreSicurezza?> sblocca(String uid) =>
      _esegui(AzioneSicurezza.sblocca, (repo, me) => repo.sblocca(me, uid));

  /// Segnala un papà. [nota] viene ripulita; deve essere valida per
  /// [motivo] (`validaNotaSegnalazione`), altrimenti `ArgumentError`.
  Future<ErroreSicurezza?> segnalaUtente(
    String uid,
    MotivoSegnalazione motivo,
    String nota,
  ) {
    final pulita = _notaValida(nota, motivo);
    return _esegui(
      AzioneSicurezza.segnalaUtente,
      (repo, me) => repo.segnalaUtente(me, uid, motivo, pulita),
    );
  }

  /// Segnala un messaggio RICEVUTO (mai i propri: `ArgumentError`), con
  /// motivi senza "Profilo falso" ([motiviSegnalazioneMessaggio]).
  Future<ErroreSicurezza?> segnalaMessaggio(
    String chatId,
    Messaggio messaggio,
    MotivoSegnalazione motivo,
    String nota,
  ) {
    final pulita = _notaValida(nota, motivo);
    if (messaggio.autore == ref.read(statoAccessoProvider).uid) {
      throw ArgumentError('Non si segnala un proprio messaggio');
    }
    return _esegui(
      AzioneSicurezza.segnalaMessaggio,
      (repo, me) =>
          repo.segnalaMessaggio(me, chatId, messaggio, motivo, pulita),
    );
  }

  /// Nasconde l'ultimo errore o esito (es. dopo la snackbar).
  void reimposta() => state = StatoAzioniSicurezza.iniziale;

  String _notaValida(String nota, MotivoSegnalazione motivo) {
    // BUG-010: via anche i caratteri di controllo, di direzione e invisibili.
    final pulita = pulisciNotaSegnalazione(nota);
    final errore = validaNotaSegnalazione(pulita, motivo);
    if (errore != null) {
      throw ArgumentError.value(errore.name, 'nota', 'nota non valida');
    }
    return pulita;
  }

  Future<ErroreSicurezza?> _esegui(
    AzioneSicurezza azione,
    Future<void> Function(RepositorySicurezza repo, String me) operazione,
  ) async {
    if (state.inCorso != null) return null; // doppio tocco: ignorato
    final me = ref.read(statoAccessoProvider).uid;
    if (me == null) return ErroreSicurezza.sconosciuto;
    state = StatoAzioniSicurezza(inCorso: azione);
    try {
      await operazione(ref.read(repositorySicurezzaProvider), me);
      if (ref.mounted) state = StatoAzioniSicurezza(riuscita: azione);
      return null;
    } on EccezioneSicurezza catch (e) {
      _registra(azione.name, e);
      if (ref.mounted) state = StatoAzioniSicurezza(errore: e.errore);
      return e.errore;
    } catch (e) {
      _registra(azione.name, e);
      if (ref.mounted) {
        state = const StatoAzioniSicurezza(errore: ErroreSicurezza.sconosciuto);
      }
      return ErroreSicurezza.sconosciuto;
    }
  }
}

final azioniSicurezzaProvider =
    NotifierProvider<AzioniSicurezzaNotifier, StatoAzioniSicurezza>(
      AzioniSicurezzaNotifier.new,
    );
