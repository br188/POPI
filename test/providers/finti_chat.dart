// Finto (fake) in memoria del repository della chat (M4).
//
// Uso (anche per designer e tester):
//   final chat = RepositoryChatFinto();
//   chat.aggiungiDiretta('aaa', 'bbb', messaggi: 40, ultimoDi: 'bbb', nonLettiPer: {'aaa': 3});
//   ProviderScope(overrides: [repositoryChatProvider.overrideWithValue(chat)])
//
// Programmabile:
// - `prossimoErroreInvio`: il prossimo invio fallisce ("Non inviato");
// - `invioInAttesa`: gli invii restano "In invio" finché il Completer non
//   si completa (simula la coda offline di Firestore);
// - `erroreAscolto` / `errorePrecedenti`: errori di lettura;
// - `ritardo`: attesa prima di rispondere a precedenti e preparazione;
// - `scritture`: registro (invii, azzeramenti, preparazioni).
// Nessuna rete: tutto in memoria.

import 'dart:async';

import 'package:popi/models/chat.dart';
import 'package:popi/models/coppia.dart';
import 'package:popi/models/costanti_chat.dart';
import 'package:popi/models/errore_chat.dart';
import 'package:popi/models/messaggio.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/riepilogo_conversazione.dart';
import 'package:popi/services/repository_chat.dart';

import 'finti_contatti.dart';

class _CursoreFinto extends CursoreMessaggi {
  const _CursoreFinto(this.posizione);

  /// Quanti messaggi (dal più recente) sono già stati consegnati.
  final int posizione;
}

class RepositoryChatFinto implements RepositoryChat {
  RepositoryChatFinto({this.contatti, DateTime Function()? orologio})
    : ora = orologio ?? (() => DateTime.utc(2026, 12, 2, 10));

  /// Se presente, `preparaDiretta` controlla che il contatto sia accettato.
  final RepositoryContattiFinto? contatti;

  DateTime Function() ora;

  /// Documenti `chat/{chatId}`.
  final Map<String, Chat> chat = {};

  /// Messaggi per chat, in ordine cronologico.
  final Map<String, List<Messaggio>> messaggi = {};

  /// Riepiloghi per proprietario e chatId.
  final Map<String, Map<String, RiepilogoConversazione>> riepiloghi = {};

  final List<String> scritture = [];

  /// Se impostato, ogni nuovo ascolto termina subito con questo errore.
  Object? erroreAscolto;

  /// Se `true`, gli ascolti dei messaggi dicono "dalla cache".
  bool daCache = false;

  ErroreChat? prossimoErroreInvio;
  ErroreChat? errorePrecedenti;
  ErroreChat? erroreAzzeramento;
  ErroreChat? errorePreparazione;
  Completer<void>? invioInAttesa;
  Duration? ritardo;

  int _prossimoId = 0;
  final StreamController<void> _cambi = StreamController<void>.broadcast();

  void notifica() => _cambi.add(null);

  Stream<T> _osserva<T>(T Function() calcola) {
    StreamSubscription<void>? sottoscrizione;
    late final StreamController<T> uscita;
    uscita = StreamController<T>(
      onListen: () {
        final errore = erroreAscolto;
        if (errore != null) {
          uscita.addError(errore);
          return;
        }
        uscita.add(calcola());
        sottoscrizione = _cambi.stream.listen((_) => uscita.add(calcola()));
      },
      onCancel: () => sottoscrizione?.cancel(),
    );
    return uscita.stream;
  }

  /// Crea la chat 1:1 tra [a] e [b] con [messaggiDiProva] messaggi alternati
  /// (uno al minuto, l'ultimo di [ultimoDi]) e i non letti indicati.
  Chat aggiungiDiretta(
    String a,
    String b, {
    int messaggiDiProva = 0,
    String? ultimoDi,
    Map<String, int> nonLettiPer = const {},
    DateTime? inizio,
  }) {
    final id = idCoppia(a, b);
    final membri = membriDiCoppia(id)!;
    final creata = inizio ?? DateTime.utc(2026, 12, 1, 8);
    final c = Chat(
      id: id,
      tipo: TipoChat.diretta,
      membri: [membri.$1, membri.$2],
      creataIl: creata,
    );
    chat[id] = c;
    final ultimo = ultimoDi ?? b;
    final altroDiUltimo = ultimo == a ? b : a;
    final lista = messaggi[id] = [
      for (var i = 0; i < messaggiDiProva; i++)
        Messaggio(
          id: 'm${i.toString().padLeft(4, '0')}',
          autore: (messaggiDiProva - 1 - i).isEven ? ultimo : altroDiUltimo,
          testo: 'Messaggio ${i + 1}',
          inviatoIl: creata.add(Duration(minutes: i + 1)),
        ),
    ];
    for (final (io, altro) in [(a, b), (b, a)]) {
      _riepiloghiDi(io)[id] = RiepilogoConversazione(
        chatId: id,
        tipo: TipoChat.diretta,
        altro: altro,
        ultimoMessaggio: lista.isEmpty ? null : _ultimo(lista.last),
        nonLetti: nonLettiPer[io] ?? 0,
        creataIl: creata,
        aggiornataIl: lista.isEmpty ? creata : lista.last.inviatoIl,
      );
    }
    notifica();
    return c;
  }

  /// Un messaggio che "arriva" dall'altro (come l'ascoltatore vero).
  void riceviMessaggio(String chatId, String autore, String testo) {
    final c = chat[chatId]!;
    final m = Messaggio(
      id: 'r${_prossimoId++}',
      autore: autore,
      testo: testo,
      inviatoIl: ora(),
    );
    messaggi.putIfAbsent(chatId, () => []).add(m);
    _aggiornaRiepiloghi(c, m);
    notifica();
  }

  Map<String, RiepilogoConversazione> _riepiloghiDi(String uid) =>
      riepiloghi.putIfAbsent(uid, () => {});

  UltimoMessaggio _ultimo(Messaggio m) => UltimoMessaggio(
    id: m.id,
    autore: m.autore,
    testo: m.testo,
    inviatoIl: m.inviatoIl,
  );

  void _aggiornaRiepiloghi(Chat c, Messaggio m) {
    // P5.2 (adattamento dello sviluppatore): la chat dell'evento aggiorna
    // solo il suo `ultimoMessaggio` (strategia RiepilogoEvento).
    if (c.tipo == TipoChat.evento) {
      chat[c.id] = Chat(
        id: c.id,
        tipo: c.tipo,
        membri: const [],
        creataIl: c.creataIl,
        evento: c.evento,
        ultimoMessaggio: _ultimo(m),
      );
      return;
    }
    for (final membro in c.membri) {
      final r = _riepiloghiDi(membro)[c.id];
      if (r == null) continue;
      _riepiloghiDi(membro)[c.id] = RiepilogoConversazione(
        chatId: r.chatId,
        tipo: r.tipo,
        altro: r.altro,
        ultimoMessaggio: _ultimo(m),
        nonLetti: membro == m.autore ? r.nonLetti : r.nonLetti + 1,
        creataIl: r.creataIl,
        aggiornataIl: m.inviatoIl,
      );
    }
  }

  // ---------------------------------------------------------------------------

  @override
  Stream<Chat?> ascoltaChat(String chatId) => _osserva(() => chat[chatId]);

  PaginaMessaggi _paginaDa(String chatId, int da) {
    final tutti = messaggi[chatId] ?? const <Messaggio>[];
    final dalPiuRecente = tutti.reversed.toList();
    final fine = (da + CostantiChat.paginaMessaggi).clamp(0, tutti.length);
    final pagina = da >= tutti.length
        ? <Messaggio>[]
        : dalPiuRecente.sublist(da, fine);
    return PaginaMessaggi(
      messaggi: pagina,
      cursore: pagina.isEmpty ? null : _CursoreFinto(fine),
      daCache: daCache,
    );
  }

  @override
  Stream<PaginaMessaggi> ascoltaUltimi(String chatId) =>
      _osserva(() => _paginaDa(chatId, 0));

  @override
  Future<PaginaMessaggi> caricaPrecedenti(
    String chatId,
    CursoreMessaggi cursore,
  ) async {
    final r = ritardo;
    if (r != null) await Future<void>.delayed(r);
    final e = errorePrecedenti;
    if (e != null) {
      errorePrecedenti = null;
      throw EccezioneChat(e);
    }
    scritture.add('precedenti $chatId');
    return _paginaDa(chatId, (cursore as _CursoreFinto).posizione);
  }

  @override
  String nuovoIdMessaggio(String chatId) => 'n${_prossimoId++}';

  @override
  Future<void> invia({
    required Chat chat,
    required String me,
    required String id,
    required String testo,
  }) async {
    final attesa = invioInAttesa;
    if (attesa != null) await attesa.future;
    final e = prossimoErroreInvio;
    if (e != null) {
      prossimoErroreInvio = null;
      throw EccezioneChat(e);
    }
    final m = Messaggio(id: id, autore: me, testo: testo, inviatoIl: ora());
    messaggi.putIfAbsent(chat.id, () => []).add(m);
    _aggiornaRiepiloghi(chat, m);
    scritture.add('invia ${chat.id} $testo');
    notifica();
  }

  @override
  Future<void> azzeraNonLetti(String me, String chatId) async {
    final e = erroreAzzeramento;
    if (e != null) throw EccezioneChat(e);
    final r = _riepiloghiDi(me)[chatId];
    if (r == null) throw const EccezioneChat(ErroreChat.nonPermesso);
    _riepiloghiDi(me)[chatId] = r.conNonLetti(0);
    scritture.add('azzera $me $chatId');
    notifica();
  }

  @override
  Stream<PaginaRiepiloghi> ascoltaRiepiloghi(
    String me, {
    required int limite,
  }) => _osserva(() {
    final tutti = ordinaRiepiloghi(_riepiloghiDi(me).values);
    return PaginaRiepiloghi(
      riepiloghi: tutti.take(limite).toList(),
      daCache: daCache,
      piena: tutti.length >= limite,
    );
  });

  @override
  Stream<RiepilogoConversazione?> ascoltaRiepilogo(String me, String chatId) =>
      _osserva(() => _riepiloghiDi(me)[chatId]);

  @override
  Future<void> preparaDiretta(String me, String altro) async {
    final r = ritardo;
    if (r != null) await Future<void>.delayed(r);
    final e = errorePreparazione;
    if (e != null) throw EccezioneChat(e);
    final id = idCoppia(me, altro);
    if (chat.containsKey(id)) return;
    final c = contatti;
    if (c != null && c.documenti[id]?.stato != StatoContatto.accettata) {
      throw const EccezioneChat(ErroreChat.nonPermesso);
    }
    scritture.add('prepara $id');
    aggiungiDiretta(me, altro, inizio: ora());
  }
}
