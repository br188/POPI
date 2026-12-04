// Chat (chat.md §3–§8): elenco delle conversazioni, totale da leggere e
// conversazione aperta, esposti alle schermate.
//
// Schema:
//   limiteConversazioniProvider ─> _riepiloghiProvider ─> conversazioniProvider
//                                                    └──> totaleDaLeggereProvider
//   conversazioneProvider(chatId) = accesso (_accessoChatProvider)
//                                 + messaggi (_motoreMessaggiProvider)
//                                 + profilo dell'altro, contatto, sospeso
//
// Il motore dei messaggi (ascoltatore, pagine, invii locali, azzeramento) è
// generico su chatId; la parte specifica della chat 1:1 (chi è l'altro, il
// contatto) sta solo in _accessoChatProvider e in conversazioneProvider.

import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/chat.dart';
import '../models/coppia.dart';
import '../models/costanti_chat.dart';
import '../models/errore_chat.dart';
import '../models/evento.dart';
import '../models/messaggio.dart';
import '../models/profilo.dart';
import '../models/relazione_contatto.dart';
import '../models/riepilogo_conversazione.dart';
import '../models/validatori_contatti_chat.dart';
import '../services/repository_chat.dart';
import 'contatti_provider.dart';
import 'eventi_provider.dart';
import 'servizi_provider.dart';
import 'sicurezza_provider.dart';
import 'stato_accesso_provider.dart';

/// Nel log solo il tipo di errore: mai testi o uid (CM18).
void _registra(String operazione, Object errore) {
  final tipo = errore is EccezioneChat
      ? errore.errore.name
      : errore.runtimeType.toString();
  developer.log('$operazione fallita: $tipo', name: 'popi.chat');
}

// ---------------------------------------------------------------------------
// Elenco delle conversazioni (Messaggi, §3.1)
// ---------------------------------------------------------------------------

/// Quanti riepiloghi ascoltare: 50, poi +50 con "Carica altre".
class LimiteConversazioniNotifier extends Notifier<int> {
  @override
  int build() {
    ref.watch(statoAccessoProvider.select((s) => s.uid));
    return CostantiChat.paginaConversazioni;
  }

  /// "Carica altre" in fondo all'elenco (solo se `haAltre`).
  void caricaAltre() => state = state + CostantiChat.paginaConversazioni;
}

final limiteConversazioniProvider =
    NotifierProvider<LimiteConversazioniNotifier, int>(
      LimiteConversazioniNotifier.new,
    );

final _riepiloghiProvider = StreamProvider<PaginaRiepiloghi>(
  retry: (_, _) => null,
  (ref) {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    if (me == null) {
      return Stream.value(
        const PaginaRiepiloghi(riepiloghi: [], daCache: false, piena: false),
      );
    }
    final limite = ref.watch(limiteConversazioniProvider);
    return ref
        .watch(repositoryChatProvider)
        .ascoltaRiepiloghi(me, limite: limite);
  },
);

/// Una riga di Messaggi.
class VoceConversazione {
  const VoceConversazione({
    required this.riepilogo,
    required this.profilo,
    required this.contattoAttivo,
  });

  /// `chatId` (per `Percorsi.chatDi`), `altro`, `ultimoMessaggio` (null =
  /// "Siete in contatto: scrivi il primo messaggio"; `ultimoMio(me)` →
  /// "Tu: "), `nonLetti` (grassetto e tondino; "99+" con
  /// `etichettaNumero`), `aggiornataIl` (ora "14:05" / "ieri" / "30 nov").
  final RiepilogoConversazione riepilogo;

  /// Profilo dell'altro: `AsyncData(null)` → iniziale neutra e "Profilo non
  /// disponibile".
  final AsyncValue<Profilo?> profilo;

  /// `false` se il contatto è chiuso: anteprima in tono attenuato.
  final bool contattoAttivo;

  String get chatId => riepilogo.chatId;

  @override
  String toString() => 'VoceConversazione(${riepilogo.nonLetti})';
}

/// Stato dell'elenco delle conversazioni.
class StatoConversazioni {
  const StatoConversazioni({
    this.voci = const [],
    this.caricamento = false,
    this.errore,
    this.daCache = false,
    this.haAltre = false,
  });

  /// Righe dalla più recente, senza i papà in `uidEsclusi`.
  final List<VoceConversazione> voci;

  /// Primo caricamento: scheletri delle righe.
  final bool caricamento;

  /// Errore di lettura (`nessunaRete` → "Nessuna connessione. Controlla la
  /// rete e riprova." + "Riprova" = `ref.invalidate(conversazioniProvider)`).
  final ErroreChat? errore;

  /// Dati dalla cache: banner "Sei offline: i messaggi potrebbero non
  /// essere aggiornati."
  final bool daCache;

  /// Ci possono essere altre conversazioni: "Carica altre" →
  /// `ref.read(limiteConversazioniProvider.notifier).caricaAltre()`.
  final bool haAltre;

  /// Nessuna conversazione (lo stato vuoto di Messaggi va mostrato solo se
  /// sono vuote ANCHE le richieste ricevute).
  bool get vuoto => voci.isEmpty && !caricamento && errore == null;

  @override
  String toString() =>
      'StatoConversazioni(${voci.length}, caricamento: $caricamento, '
      'errore: ${errore?.name})';
}

/// Conversazioni di Messaggi (§3.1), dalla più recente, già filtrate con
/// `uidEsclusiProvider` e con il profilo dell'altro.
final conversazioniProvider = Provider<StatoConversazioni>((ref) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return const StatoConversazioni();
  if (!ref.watch(esclusioniPronteProvider)) {
    return const StatoConversazioni(caricamento: true);
  }
  final esclusi = ref.watch(uidEsclusiProvider);
  final attivi = ref.watch(uidContattiAttiviProvider);
  final pagina = ref.watch(_riepiloghiProvider);
  return switch (pagina) {
    AsyncData(:final value) => StatoConversazioni(
      voci: [
        for (final r in ordinaRiepiloghi(value.riepiloghi))
          if (!esclusi.contains(r.altro))
            VoceConversazione(
              riepilogo: r,
              profilo: ref.watch(profiloPapaProvider(r.altro)),
              contattoAttivo: attivi == null || attivi.contains(r.altro),
            ),
      ],
      daCache: value.daCache,
      haAltre: value.piena,
    ),
    AsyncError(:final error) => StatoConversazioni(
      errore: error is EccezioneChat ? error.errore : ErroreChat.sconosciuto,
    ),
    _ => const StatoConversazioni(caricamento: true),
  };
});

/// Numero sulla voce "Messaggi" della barra (§3.1): non letti delle
/// conversazioni mostrate + richieste ricevute in attesa. Testo con
/// `etichettaNumero(n)` (nascosto a 0, "99+" oltre 99); lettore di schermo
/// "Messaggi, 3 da leggere".
///
/// P5.2: ogni chat di evento con il pallino "nuovi messaggi" conta 1
/// (eventi.md §3.8); le righe sono in `chatEventiProvider`.
final totaleDaLeggereProvider = Provider<int>((ref) {
  final voci = ref.watch(conversazioniProvider).voci;
  return totaleDaLeggere([
        for (final v in voci) v.riepilogo,
      ], ref.watch(numeroRichiesteRicevuteProvider)) +
      ref.watch(chatEventiConPallinoProvider);
});

/// Id della chat 1:1 con il papà [uid], per "Scrivi a Luca":
/// `context.push(Percorsi.chatDi(ref.read(chatDirettaConProvider(uid))!))`.
/// `null` senza utente o per il proprio uid. Se la chat non esiste ancora
/// la prepara la conversazione all'apertura (contatto accettato).
final chatDirettaConProvider = Provider.family<String?, String>((ref, uid) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null || me == uid) return null;
  return idCoppia(me, uid);
});

// ---------------------------------------------------------------------------
// Accesso a una conversazione
// ---------------------------------------------------------------------------

/// Si può aprire la conversazione? Deciso PRIMA di leggere i messaggi.
enum AccessoChat {
  /// Ancora in verifica (blocchi, documento della chat).
  attesa,

  /// Membro, nessun blocco, chat presente: si leggono i messaggi.
  consentito,

  /// Chat 1:1 non ancora creata (si prepara se il contatto è accettato).
  chatAssente,

  /// Non membro, papà escluso, chat illeggibile: "Questa conversazione non
  /// è più disponibile." senza leggere i messaggi.
  negato,
}

final _documentoChatProvider = StreamProvider.autoDispose.family<Chat?, String>(
  retry: (_, _) => null,
  (ref, chatId) => ref.watch(repositoryChatProvider).ascoltaChat(chatId),
);

final _accessoChatProvider = Provider.autoDispose.family<AccessoChat, String>((
  ref,
  chatId,
) {
  final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (me == null) return AccessoChat.negato;
  // Chat dell'evento (P5.2): leggono solo i partecipanti attuali. Prima
  // di leggere i messaggi si controlla la mia partecipazione.
  final eventoId = idEventoDaChat(chatId);
  if (eventoId != null) {
    return switch (ref.watch(miaPartecipazioneProvider(eventoId))) {
      AsyncData(value: null) => AccessoChat.negato,
      AsyncData() => switch (ref.watch(_documentoChatProvider(chatId))) {
        AsyncData(value: final chat?) when chat.tipo == TipoChat.evento =>
          AccessoChat.consentito,
        AsyncData() || AsyncError() => AccessoChat.negato,
        _ => AccessoChat.attesa,
      },
      AsyncError() => AccessoChat.negato,
      _ => AccessoChat.attesa,
    };
  }
  // Chat 1:1: l'altro si ricava dall'id; un id di cui non sono membro
  // (link vecchio, chat altrui) è negato senza nessuna lettura.
  final altro = altroDellaCoppia(chatId, me);
  if (altro == null) return AccessoChat.negato;
  if (!ref.watch(esclusioniPronteProvider)) return AccessoChat.attesa;
  if (ref.watch(uidEsclusiProvider.select((e) => e.contains(altro)))) {
    return AccessoChat.negato;
  }
  return switch (ref.watch(_documentoChatProvider(chatId))) {
    AsyncData(value: final chat?) =>
      chat.haMembro(me) ? AccessoChat.consentito : AccessoChat.negato,
    AsyncData() => AccessoChat.chatAssente,
    AsyncError() => AccessoChat.negato,
    _ => AccessoChat.attesa,
  };
});

// ---------------------------------------------------------------------------
// Motore dei messaggi (generico su chatId)
// ---------------------------------------------------------------------------

/// Stato del motore dei messaggi.
class StatoMessaggi {
  const StatoMessaggi({
    this.messaggi = const [],
    this.caricamentoIniziale = true,
    this.haAltri = true,
    this.caricandoPrecedenti = false,
    this.errorePrecedenti = false,
    this.daCache = false,
    this.errore,
  });

  final List<Messaggio> messaggi;
  final bool caricamentoIniziale;
  final bool haAltri;
  final bool caricandoPrecedenti;
  final bool errorePrecedenti;
  final bool daCache;
  final ErroreChat? errore;

  StatoMessaggi copia({
    List<Messaggio>? messaggi,
    bool? caricamentoIniziale,
    bool? haAltri,
    bool? caricandoPrecedenti,
    bool? errorePrecedenti,
    bool? daCache,
    ErroreChat? errore,
    bool togliErrore = false,
  }) => StatoMessaggi(
    messaggi: messaggi ?? this.messaggi,
    caricamentoIniziale: caricamentoIniziale ?? this.caricamentoIniziale,
    haAltri: haAltri ?? this.haAltri,
    caricandoPrecedenti: caricandoPrecedenti ?? this.caricandoPrecedenti,
    errorePrecedenti: errorePrecedenti ?? this.errorePrecedenti,
    daCache: daCache ?? this.daCache,
    errore: togliErrore ? null : (errore ?? this.errore),
  );
}

/// Ascoltatore delle ultime 30 + pagine precedenti + messaggi scritti da
/// questo telefono, uniti per id senza duplicati (chat.md §4.4).
class MotoreMessaggiNotifier extends Notifier<StatoMessaggi> {
  MotoreMessaggiNotifier(this.chatId);

  final String chatId;

  /// Messaggi ricevuti (ascoltatore e pagine), per id.
  final Map<String, Messaggio> _ricevuti = {};

  /// Messaggi scritti qui: stato locale e ora d'invio (per ordinare quelli
  /// che il server non ha ancora datato). Restano anche se il server li
  /// rifiuta (diventano "Non inviato").
  final Map<String, Messaggio> _locali = {};

  CursoreMessaggi? _cursore;
  bool _primaPaginaArrivata = false;
  DateTime? _ultimoAzzeramento;
  Timer? _azzeramentoRinviato;

  /// `false` quando l'app è in secondo piano: niente azzeramento dei non
  /// letti (§4.3).
  bool _inPrimoPiano = true;
  bool _daAzzerare = false;

  @override
  StatoMessaggi build() {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    final accesso = ref.watch(_accessoChatProvider(chatId));
    _ricevuti.clear();
    _cursore = null;
    _primaPaginaArrivata = false;
    if (me == null || accesso != AccessoChat.consentito) {
      // Nessuna lettura: anche i messaggi in memoria spariscono (blocco).
      _locali.clear();
      return const StatoMessaggi();
    }
    final repository = ref.watch(repositoryChatProvider);
    final ultimi = repository
        .ascoltaUltimi(chatId)
        .listen(
          _paginaUltimi,
          onError: (Object e) {
            _registra('ascoltaUltimi', e);
            state = state.copia(
              caricamentoIniziale: false,
              errore: e is EccezioneChat ? e.errore : ErroreChat.sconosciuto,
            );
          },
        );
    final riepilogo = repository.ascoltaRiepilogo(me, chatId).listen((r) {
      if (r != null && r.nonLetti > 0) {
        _daAzzerare = true;
        _azzeraSePossibile();
      }
    }, onError: (Object e) => _registra('ascoltaRiepilogo', e));
    ref.onDispose(() {
      ultimi.cancel();
      riepilogo.cancel();
      _azzeramentoRinviato?.cancel();
    });
    return StatoMessaggi(messaggi: _elenco());
  }

  void _paginaUltimi(PaginaMessaggi pagina) {
    for (final m in pagina.messaggi) {
      _ricevuti[m.id] = m;
      // Confermato dal server: non serve più la copia locale.
      if (m.stato == StatoMessaggio.inviato) _locali.remove(m.id);
    }
    if (!_primaPaginaArrivata) {
      _primaPaginaArrivata = true;
      _cursore = pagina.cursore;
    }
    final vuotaDallaCache = pagina.daCache && _ricevuti.isEmpty;
    state = state.copia(
      messaggi: _elenco(),
      caricamentoIniziale: false,
      // Meno di 30 alla prima pagina: è tutta la conversazione.
      haAltri: state.caricamentoIniziale
          ? pagina.messaggi.length >= CostantiChat.paginaMessaggi
          : null,
      daCache: pagina.daCache,
      // Offline e nulla in cache: "Nessuna connessione..." (§8).
      errore: vuotaDallaCache ? ErroreChat.nessunaRete : null,
      togliErrore: !vuotaDallaCache,
    );
  }

  /// Unione ordinata: i ricevuti, più i locali non ancora confermati (con
  /// l'ora di invio locale se il server non l'ha ancora data).
  List<Messaggio> _elenco() {
    final locali = <Messaggio>[];
    for (final l in _locali.values) {
      final r = _ricevuti[l.id];
      if (l.stato == StatoMessaggio.nonInviato) {
        locali.add(l);
      } else if (r != null) {
        locali.add(
          Messaggio(
            id: r.id,
            autore: r.autore,
            testo: r.testo,
            inviatoIl: r.inviatoIl ?? l.inviatoIl,
            stato: StatoMessaggio.inInvio,
          ),
        );
      } else {
        locali.add(l);
      }
    }
    return unisciMessaggi(_ricevuti.values, locali);
  }

  /// Pagine precedenti (a 5 messaggi dalla cima). Non fa nulla se una
  /// pagina è già in caricamento o la conversazione è iniziata (`!haAltri`).
  Future<void> caricaPrecedenti() async {
    final cursore = _cursore;
    if (state.caricandoPrecedenti || !state.haAltri || cursore == null) return;
    state = state.copia(caricandoPrecedenti: true, errorePrecedenti: false);
    try {
      final pagina = await ref
          .read(repositoryChatProvider)
          .caricaPrecedenti(chatId, cursore);
      if (!ref.mounted) return;
      for (final m in pagina.messaggi) {
        _ricevuti[m.id] = m;
      }
      _cursore = pagina.cursore ?? _cursore;
      state = state.copia(
        messaggi: _elenco(),
        caricandoPrecedenti: false,
        haAltri: pagina.messaggi.length >= CostantiChat.paginaMessaggi,
      );
    } catch (e) {
      _registra('caricaPrecedenti', e);
      if (!ref.mounted) return;
      // "Non riusciamo a caricare i messaggi precedenti." + "Riprova".
      state = state.copia(caricandoPrecedenti: false, errorePrecedenti: true);
    }
  }

  /// Invia un testo già ripulito e valido nella [chat].
  Future<ErroreChat?> invia(Chat chat, String me, String testo) {
    final repository = ref.read(repositoryChatProvider);
    final id = repository.nuovoIdMessaggio(chatId);
    return _spedisci(
      chat,
      Messaggio(
        id: id,
        autore: me,
        testo: testo,
        inviatoIl: ref.read(orologioProvider)(),
        stato: StatoMessaggio.inInvio,
      ),
    );
  }

  /// "Tocca per riprovare": reinvia lo stesso testo con un NUOVO id (quello
  /// vecchio è stato rifiutato) e toglie il messaggio non inviato.
  Future<ErroreChat?> riprova(Chat chat, String id) {
    final vecchio = _locali[id];
    if (vecchio == null || vecchio.stato != StatoMessaggio.nonInviato) {
      return Future.value();
    }
    _locali.remove(id);
    return invia(chat, vecchio.autore, vecchio.testo);
  }

  /// "Elimina": toglie dalla schermata un messaggio non inviato.
  void elimina(String id) {
    if (_locali[id]?.stato != StatoMessaggio.nonInviato) return;
    _locali.remove(id);
    state = state.copia(messaggi: _elenco());
  }

  Future<ErroreChat?> _spedisci(Chat chat, Messaggio messaggio) async {
    _locali[messaggio.id] = messaggio;
    state = state.copia(messaggi: _elenco());
    try {
      await ref
          .read(repositoryChatProvider)
          .invia(
            chat: chat,
            me: messaggio.autore,
            id: messaggio.id,
            testo: messaggio.testo,
          );
      if (!ref.mounted) return null;
      final locale = _locali.remove(messaggio.id);
      if (locale != null && !_ricevuti.containsKey(messaggio.id)) {
        // Confermato ma non ancora arrivato dall'ascoltatore.
        _ricevuti[messaggio.id] = messaggio.conStato(StatoMessaggio.inviato);
      }
      state = state.copia(messaggi: _elenco());
      return null;
    } catch (e) {
      _registra('invia', e);
      final errore = e is EccezioneChat ? e.errore : ErroreChat.sconosciuto;
      if (!ref.mounted) return errore;
      _ricevuti.remove(messaggio.id);
      _locali[messaggio.id] = messaggio.conStato(StatoMessaggio.nonInviato);
      state = state.copia(messaggi: _elenco());
      return errore;
    }
  }

  /// L'app torna in primo piano o va in secondo piano.
  void impostaPrimoPiano(bool inPrimoPiano) {
    _inPrimoPiano = inPrimoPiano;
    if (inPrimoPiano) _azzeraSePossibile();
  }

  /// Al più un azzeramento al secondo (§4.3).
  void _azzeraSePossibile() {
    if (!_daAzzerare || !_inPrimoPiano || !ref.mounted) return;
    final me = ref.read(statoAccessoProvider).uid;
    if (me == null) return;
    final ora = DateTime.now();
    final ultimo = _ultimoAzzeramento;
    if (ultimo != null &&
        ora.difference(ultimo) < CostantiChat.intervalloAzzeramento) {
      _azzeramentoRinviato ??= Timer(
        CostantiChat.intervalloAzzeramento - ora.difference(ultimo),
        () {
          _azzeramentoRinviato = null;
          _azzeraSePossibile();
        },
      );
      return;
    }
    _daAzzerare = false;
    _ultimoAzzeramento = ora;
    ref
        .read(repositoryChatProvider)
        .azzeraNonLetti(me, chatId)
        .catchError((Object e) => _registra('azzeraNonLetti', e));
  }
}

final _motoreMessaggiProvider = NotifierProvider.autoDispose
    .family<MotoreMessaggiNotifier, StatoMessaggi, String>(
      MotoreMessaggiNotifier.new,
    );

// ---------------------------------------------------------------------------
// Conversazione aperta (§3.2)
// ---------------------------------------------------------------------------

/// Perché non si può scrivere (al posto della barra di scrittura, §3.2).
enum MotivoSolaLettura {
  /// "Non siete più in contatto." (+ "Chiedi di nuovo il contatto" se
  /// `puoChiedereDiNuovo`).
  contattoChiuso,

  /// Profilo dell'altro sospeso o eliminato: "Questa conversazione non è
  /// più disponibile."
  altroNonDisponibile,

  /// Il mio profilo è sospeso: banner di sicurezza.md §3.6.
  profiloSospeso,
}

/// Disponibilità della conversazione.
enum DisponibilitaConversazione {
  /// Scheletri delle bolle.
  caricamento,

  /// Si mostrano i messaggi.
  disponibile,

  /// "Questa conversazione non è più disponibile." + "Torna ai messaggi"
  /// (non membro, papà escluso, chat illeggibile): nessun messaggio letto.
  nonDisponibile,
}

/// Stato della conversazione aperta.
class StatoConversazione {
  const StatoConversazione({
    required this.disponibilita,
    this.altro,
    this.profiloAltro = const AsyncLoading(),
    this.messaggi = const [],
    this.haAltri = false,
    this.caricandoPrecedenti = false,
    this.errorePrecedenti = false,
    this.daCache = false,
    this.errore,
    this.motivoSolaLettura,
    this.puoChiedereDiNuovo = false,
  });

  final DisponibilitaConversazione disponibilita;

  /// Uid dell'altro (intestazione → `Percorsi.papaDi(altro)`, Segnala,
  /// Blocca, Rimuovi). Non mostrarlo.
  final String? altro;

  /// Profilo dell'altro (foto, nome, città · quartiere). `AsyncData(null)`:
  /// iniziale neutra e "Profilo non disponibile".
  final AsyncValue<Profilo?> profiloAltro;

  /// Messaggi in ordine cronologico (i più recenti in fondo), con lo stato:
  /// `inInvio` (orologio), `inviato`, `nonInviato` ("Non inviato · Tocca per
  /// riprovare" → `riprova(id)`, "Elimina" → `elimina(id)`).
  final List<Messaggio> messaggi;

  /// Ci sono messaggi più vecchi da caricare; se `false` (e non in
  /// caricamento) in cima "Inizio della conversazione".
  final bool haAltri;

  /// Indicatore in cima mentre arriva una pagina precedente.
  final bool caricandoPrecedenti;

  /// "Non riusciamo a caricare i messaggi precedenti." + "Riprova" →
  /// `caricaPrecedenti()`.
  final bool errorePrecedenti;

  /// Banner "Sei offline: i messaggi potrebbero non essere aggiornati."
  final bool daCache;

  /// `nessunaRete` senza nulla in cache: "Nessuna connessione. Controlla la
  /// rete e riprova." (si riprende da sola al ritorno della rete).
  final ErroreChat? errore;

  /// `null` = si può scrivere (barra di scrittura); altrimenti il motivo.
  final MotivoSolaLettura? motivoSolaLettura;

  /// Con [MotivoSolaLettura.contattoChiuso]: si può già chiedere di nuovo
  /// il contatto ("Chiedi di nuovo il contatto" → scheda).
  final bool puoChiedereDiNuovo;

  bool get puoScrivere =>
      disponibilita == DisponibilitaConversazione.disponibile &&
      motivoSolaLettura == null;

  /// Conversazione vuota: "Siete in contatto. Scrivi tu il primo messaggio
  /// a Luca." + "Per il primo incontro scegli un luogo pubblico."
  bool get vuota =>
      disponibilita == DisponibilitaConversazione.disponibile &&
      messaggi.isEmpty &&
      errore == null;

  /// "Inizio della conversazione" in cima.
  bool get inizioConversazione =>
      disponibilita == DisponibilitaConversazione.disponibile &&
      !haAltri &&
      messaggi.isNotEmpty;

  @override
  String toString() =>
      'StatoConversazione(${disponibilita.name}, ${messaggi.length} messaggi, '
      'solaLettura: ${motivoSolaLettura?.name})';
}

/// Conversazione `/chat/:chatId` (chat.md §3.2–3.3, §4).
///
/// Uso:
/// ```dart
/// final stato = ref.watch(conversazioneProvider(chatId));
/// final c = ref.read(conversazioneProvider(chatId).notifier);
/// final errore = c.invia(testoDelCampo);   // ErroreTestoMessaggio? (vuoto/lungo)
/// c.riprova(id); c.elimina(id); c.caricaPrecedenti();
/// c.impostaPrimoPiano(false);              // AppLifecycleState.paused
/// ```
/// I non letti si azzerano da soli mentre la conversazione è aperta e l'app
/// è in primo piano (al più una scrittura al secondo).
class ConversazioneNotifier extends Notifier<StatoConversazione> {
  ConversazioneNotifier(this.chatId);

  final String chatId;
  bool _preparazioneTentata = false;
  bool _preparazioneFallita = false;

  @override
  StatoConversazione build() {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    final altro = me == null ? null : altroDellaCoppia(chatId, me);
    if (me == null || altro == null) {
      return const StatoConversazione(
        disponibilita: DisponibilitaConversazione.nonDisponibile,
      );
    }
    final accesso = ref.watch(_accessoChatProvider(chatId));
    if (accesso == AccessoChat.negato || _preparazioneFallita) {
      return StatoConversazione(
        disponibilita: DisponibilitaConversazione.nonDisponibile,
        altro: altro,
      );
    }
    final contatto = ref.watch(documentoContattoProvider(altro));
    if (accesso == AccessoChat.chatAssente) {
      // Contatto accettato prima che esistesse la chat (§4.1): si prepara.
      final documento = contatto.value;
      if (contatto.isLoading) {
        return StatoConversazione(
          disponibilita: DisponibilitaConversazione.caricamento,
          altro: altro,
        );
      }
      if (documento?.stato != StatoContatto.accettata) {
        return StatoConversazione(
          disponibilita: DisponibilitaConversazione.nonDisponibile,
          altro: altro,
        );
      }
      if (!_preparazioneTentata) {
        _preparazioneTentata = true;
        Future.microtask(() => _prepara(me, altro));
      }
    }
    if (accesso != AccessoChat.consentito) {
      return StatoConversazione(
        disponibilita: DisponibilitaConversazione.caricamento,
        altro: altro,
      );
    }
    final messaggi = ref.watch(_motoreMessaggiProvider(chatId));
    final profilo = ref.watch(profiloPapaProvider(altro));
    final sospeso = ref.watch(profiloSospesoProvider);
    final documento = contatto.value;
    final MotivoSolaLettura? motivo;
    if (sospeso) {
      motivo = MotivoSolaLettura.profiloSospeso;
    } else if (profilo.hasValue && profilo.value == null) {
      motivo = MotivoSolaLettura.altroNonDisponibile;
    } else if (contatto.hasValue &&
        documento?.stato != StatoContatto.accettata) {
      motivo = MotivoSolaLettura.contattoChiuso;
    } else if (!contatto.hasValue) {
      // Contatto ancora in lettura o illeggibile: prudenza, niente barra.
      motivo = MotivoSolaLettura.contattoChiuso;
    } else {
      motivo = null;
    }
    final puoChiedere =
        motivo == MotivoSolaLettura.contattoChiuso &&
        contatto.hasValue &&
        calcolaRelazione(
              documento: documento,
              me: me,
              ora: ref.watch(orologioProvider)(),
            ).stato ==
            StatoRelazione.nessuno;
    return StatoConversazione(
      disponibilita: messaggi.caricamentoIniziale
          ? DisponibilitaConversazione.caricamento
          : DisponibilitaConversazione.disponibile,
      altro: altro,
      profiloAltro: profilo,
      messaggi: messaggi.messaggi,
      haAltri: messaggi.haAltri,
      caricandoPrecedenti: messaggi.caricandoPrecedenti,
      errorePrecedenti: messaggi.errorePrecedenti,
      daCache: messaggi.daCache,
      errore: messaggi.errore,
      motivoSolaLettura: motivo,
      puoChiedereDiNuovo: puoChiedere,
    );
  }

  Future<void> _prepara(String me, String altro) async {
    try {
      await ref.read(repositoryChatProvider).preparaDiretta(me, altro);
    } catch (e) {
      _registra('preparaDiretta', e);
      if (!ref.mounted) return;
      _preparazioneFallita = true;
      ref.invalidateSelf();
    }
  }

  Chat? get _chat => ref.read(_documentoChatProvider(chatId)).value;

  /// Invia il testo del campo: lo ripulisce e lo valida. Restituisce
  /// l'errore di validazione (il pulsante non doveva essere attivo) oppure
  /// `null` se il messaggio è partito (stato "In invio"; se il server lo
  /// rifiuta diventa "Non inviato" da solo).
  ErroreTestoMessaggio? invia(String testo) {
    final pulito = pulisciTestoMessaggio(testo);
    final errore = validaTestoMessaggio(pulito);
    if (errore != null) return errore;
    final me = ref.read(statoAccessoProvider).uid;
    final chat = _chat;
    if (me == null || chat == null || !state.puoScrivere) {
      return null; // niente barra di scrittura in questi casi
    }
    unawaited(
      ref
          .read(_motoreMessaggiProvider(chatId).notifier)
          .invia(chat, me, pulito),
    );
    return null;
  }

  /// Reinvia un messaggio "Non inviato" con lo stesso testo.
  void riprova(String id) {
    final chat = _chat;
    if (chat == null || !state.puoScrivere) return;
    unawaited(
      ref.read(_motoreMessaggiProvider(chatId).notifier).riprova(chat, id),
    );
  }

  /// Toglie dalla schermata un messaggio "Non inviato".
  void elimina(String id) =>
      ref.read(_motoreMessaggiProvider(chatId).notifier).elimina(id);

  /// Carica la pagina precedente (anche per "Riprova" dopo un errore).
  Future<void> caricaPrecedenti() =>
      ref.read(_motoreMessaggiProvider(chatId).notifier).caricaPrecedenti();

  /// App in primo piano (`true`) o no: i non letti si azzerano solo in
  /// primo piano.
  void impostaPrimoPiano(bool inPrimoPiano) => ref
      .read(_motoreMessaggiProvider(chatId).notifier)
      .impostaPrimoPiano(inPrimoPiano);
}

final conversazioneProvider = NotifierProvider.autoDispose
    .family<ConversazioneNotifier, StatoConversazione, String>(
      ConversazioneNotifier.new,
    );

// ---------------------------------------------------------------------------
// Chat dell'evento `/chat/evento_{id}` (P5.2, eventi.md §3.8)
// ---------------------------------------------------------------------------

/// Perché la chat dell'evento è di sola lettura.
enum MotivoSolaLetturaEvento {
  /// "La chat è chiusa." (evento annullato, rimosso o finito da più di 7
  /// giorni).
  chiusa,

  /// Il mio profilo è sospeso: banner di sicurezza.md §3.6.
  profiloSospeso,
}

/// Stato della chat dell'evento: stessa schermata della chat 1:1, con il
/// titolo dell'evento nell'intestazione e il nome dell'autore sopra ogni
/// gruppo di bolle degli altri (`profiloPapaProvider(messaggio.autore)`).
class StatoConversazioneEvento {
  const StatoConversazioneEvento({
    required this.disponibilita,
    this.evento,
    this.messaggi = const [],
    this.haAltri = false,
    this.caricandoPrecedenti = false,
    this.errorePrecedenti = false,
    this.daCache = false,
    this.errore,
    this.motivoSolaLettura,
  });

  /// `nonDisponibile`: "Non partecipi più a questo evento." / chat negata
  /// (nessun messaggio letto).
  final DisponibilitaConversazione disponibilita;

  /// Titolo e data nell'intestazione (tocco → `Percorsi.eventoDi(id)`).
  final Evento? evento;

  /// Messaggi in ordine cronologico, SENZA quelli dei papà esclusi (blocchi
  /// in entrambe le direzioni, §7.5): al loro posto nulla.
  final List<Messaggio> messaggi;
  final bool haAltri;
  final bool caricandoPrecedenti;
  final bool errorePrecedenti;
  final bool daCache;
  final ErroreChat? errore;

  /// `null` = barra di scrittura.
  final MotivoSolaLetturaEvento? motivoSolaLettura;

  bool get puoScrivere =>
      disponibilita == DisponibilitaConversazione.disponibile &&
      motivoSolaLettura == null;

  @override
  String toString() =>
      'StatoConversazioneEvento(${disponibilita.name}, '
      '${messaggi.length} messaggi)';
}

/// Chat dell'evento. Uso come `conversazioneProvider`:
/// ```dart
/// final stato = ref.watch(conversazioneEventoProvider(chatId));
/// final c = ref.read(conversazioneEventoProvider(chatId).notifier);
/// c.invia(testo); c.riprova(id); c.elimina(id); c.caricaPrecedenti();
/// c.impostaPrimoPiano(false);
/// ```
/// Mentre è aperta (in primo piano) segna la chat come letta (T8, al più
/// ogni 2 secondi), così il pallino in Messaggi si spegne.
class ConversazioneEventoNotifier extends Notifier<StatoConversazioneEvento> {
  ConversazioneEventoNotifier(this.chatId);

  final String chatId;
  bool _inPrimoPiano = true;
  String? _ultimoLetto;
  DateTime? _ultimaLettura;
  Timer? _letturaRinviata;

  String? get _eventoId => idEventoDaChat(chatId);

  @override
  StatoConversazioneEvento build() {
    final me = ref.watch(statoAccessoProvider.select((s) => s.uid));
    final eventoId = _eventoId;
    ref.onDispose(() => _letturaRinviata?.cancel());
    if (me == null || eventoId == null) {
      return const StatoConversazioneEvento(
        disponibilita: DisponibilitaConversazione.nonDisponibile,
      );
    }
    final accesso = ref.watch(_accessoChatProvider(chatId));
    final evento = ref.watch(eventoProvider(eventoId)).value;
    if (accesso == AccessoChat.negato) {
      return StatoConversazioneEvento(
        disponibilita: DisponibilitaConversazione.nonDisponibile,
        evento: evento,
      );
    }
    if (accesso != AccessoChat.consentito) {
      return StatoConversazioneEvento(
        disponibilita: DisponibilitaConversazione.caricamento,
        evento: evento,
      );
    }
    final motore = ref.watch(_motoreMessaggiProvider(chatId));
    final esclusi = ref.watch(uidEsclusiProvider);
    final messaggi = [
      for (final m in motore.messaggi)
        if (m.autore == me || !esclusi.contains(m.autore)) m,
    ];
    final adesso = ref.watch(orologioProvider)();
    final MotivoSolaLetturaEvento? motivo;
    if (ref.watch(profiloSospesoProvider)) {
      motivo = MotivoSolaLetturaEvento.profiloSospeso;
    } else if (evento == null || evento.chatChiusa(adesso)) {
      motivo = MotivoSolaLetturaEvento.chiusa;
    } else {
      motivo = null;
    }
    // Ultimo messaggio arrivato: se è nuovo, segna letto.
    final ultimo = motore.messaggi.isEmpty ? null : motore.messaggi.last.id;
    if (ultimo != _ultimoLetto || _ultimaLettura == null) {
      _ultimoLetto = ultimo;
      Future.microtask(_segnaLetto);
    }
    return StatoConversazioneEvento(
      disponibilita: motore.caricamentoIniziale
          ? DisponibilitaConversazione.caricamento
          : DisponibilitaConversazione.disponibile,
      evento: evento,
      messaggi: messaggi,
      haAltri: motore.haAltri,
      caricandoPrecedenti: motore.caricandoPrecedenti,
      errorePrecedenti: motore.errorePrecedenti,
      daCache: motore.daCache,
      errore: motore.errore,
      motivoSolaLettura: motivo,
    );
  }

  void _segnaLetto() {
    final eventoId = _eventoId;
    if (!ref.mounted || !_inPrimoPiano || eventoId == null) return;
    final ora = DateTime.now();
    final prima = _ultimaLettura;
    const intervallo = Duration(seconds: 2);
    if (prima != null && ora.difference(prima) < intervallo) {
      _letturaRinviata ??= Timer(intervallo - ora.difference(prima), () {
        _letturaRinviata = null;
        _segnaLetto();
      });
      return;
    }
    _ultimaLettura = ora;
    unawaited(segnaLettaChatEvento(ref, eventoId));
  }

  Chat? get _chat => ref.read(_documentoChatProvider(chatId)).value;

  /// Come `ConversazioneNotifier.invia`: errore di validazione o `null`.
  ErroreTestoMessaggio? invia(String testo) {
    final pulito = pulisciTestoMessaggio(testo);
    final errore = validaTestoMessaggio(pulito);
    if (errore != null) return errore;
    final me = ref.read(statoAccessoProvider).uid;
    final chat = _chat;
    if (me == null || chat == null || !state.puoScrivere) return null;
    unawaited(
      ref
          .read(_motoreMessaggiProvider(chatId).notifier)
          .invia(chat, me, pulito),
    );
    return null;
  }

  void riprova(String id) {
    final chat = _chat;
    if (chat == null || !state.puoScrivere) return;
    unawaited(
      ref.read(_motoreMessaggiProvider(chatId).notifier).riprova(chat, id),
    );
  }

  void elimina(String id) =>
      ref.read(_motoreMessaggiProvider(chatId).notifier).elimina(id);

  Future<void> caricaPrecedenti() =>
      ref.read(_motoreMessaggiProvider(chatId).notifier).caricaPrecedenti();

  /// In primo piano la chat si segna letta; in secondo piano no.
  void impostaPrimoPiano(bool inPrimoPiano) {
    _inPrimoPiano = inPrimoPiano;
    if (inPrimoPiano) _segnaLetto();
  }
}

final conversazioneEventoProvider = NotifierProvider.autoDispose
    .family<ConversazioneEventoNotifier, StatoConversazioneEvento, String>(
      ConversazioneEventoNotifier.new,
    );
