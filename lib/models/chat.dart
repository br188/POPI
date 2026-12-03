import 'riepilogo_conversazione.dart' show UltimoMessaggio;

/// Tipo di una chat (chat.md §5.1): 1:1 (M4) o dell'evento (M5).
enum TipoChat {
  diretta,

  /// Chat dell'evento `evento_{id}` (eventi.md §5.4): i membri sono i
  /// partecipanti (non elencati nel documento).
  evento;

  String get codice => name;

  static TipoChat? daCodice(Object? codice) {
    for (final t in values) {
      if (t.name == codice) return t;
    }
    return null;
  }
}

/// Il documento `chat/{chatId}`.
///
/// - `diretta`: immutabile, dice chi partecipa ([membri]); non contiene
///   ultimo messaggio né contatori (stanno nei riepiloghi privati, §5.3).
/// - `evento` (M5): [evento] è l'id dell'evento, [membri] è vuoto (i membri
///   sono i partecipanti) e [ultimoMessaggio] serve al pallino "nuovi
///   messaggi" (eventi.md §5.4).
class Chat {
  const Chat({
    required this.id,
    required this.tipo,
    required this.membri,
    required this.creataIl,
    this.evento,
    this.ultimoMessaggio,
  });

  static const String campoTipo = 'tipo';
  static const String campoMembri = 'membri';
  static const String campoCreataIl = 'creataIl';
  static const String campoEvento = 'evento';
  static const String campoUltimoMessaggio = 'ultimoMessaggio';

  /// Tutti e soli i campi di una chat diretta.
  static const List<String> campiDiretta = [
    campoTipo,
    campoMembri,
    campoCreataIl,
  ];

  /// Tutti e soli i campi di una chat dell'evento.
  static const List<String> campiEvento = [
    campoTipo,
    campoEvento,
    campoUltimoMessaggio,
    campoCreataIl,
  ];

  final String id;
  final TipoChat tipo;

  /// Per `diretta`: i due uid ordinati (uguali alle parti dell'id).
  final List<String> membri;
  final DateTime? creataIl;

  /// Solo per `evento`: l'id dell'evento.
  final String? evento;

  /// Solo per `evento`: l'ultimo messaggio (testo troncato a 100
  /// caratteri), `null` finché nessuno scrive.
  final UltimoMessaggio? ultimoMessaggio;

  /// `true` se [uid] partecipa alla chat diretta. Per la chat dell'evento
  /// la partecipazione si legge da `eventi/{id}/partecipanti`.
  bool haMembro(String uid) => membri.contains(uid);

  /// Da una mappa con le date già convertite; `null` se il documento è rotto
  /// o di un tipo che questa versione dell'app non conosce.
  static Chat? fromMap(String id, Map<String, dynamic> mappa) {
    final tipo = TipoChat.daCodice(mappa[campoTipo]);
    final creata = mappa[campoCreataIl];
    if (tipo == TipoChat.evento) {
      final evento = mappa[campoEvento];
      if (evento is! String) return null;
      return Chat(
        id: id,
        tipo: TipoChat.evento,
        membri: const [],
        creataIl: creata is DateTime ? creata : null,
        evento: evento,
        ultimoMessaggio: UltimoMessaggio.fromMap(mappa[campoUltimoMessaggio]),
      );
    }
    final membri = mappa[campoMembri];
    if (tipo == null || membri is! List) return null;
    return Chat(
      id: id,
      tipo: tipo,
      membri: [for (final m in membri) '$m'],
      creataIl: creata is DateTime ? creata : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Chat &&
      other.id == id &&
      other.tipo == tipo &&
      other.membri.join(',') == membri.join(',') &&
      other.creataIl == creataIl &&
      other.evento == evento &&
      other.ultimoMessaggio == ultimoMessaggio;

  @override
  int get hashCode => Object.hash(
    id,
    tipo,
    membri.join(','),
    creataIl,
    evento,
    ultimoMessaggio,
  );

  @override
  String toString() => 'Chat(${tipo.name})';
}
