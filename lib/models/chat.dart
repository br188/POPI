/// Tipo di una chat (chat.md §5.1). In M5 si aggiunge `evento`.
enum TipoChat {
  diretta;

  String get codice => name;

  static TipoChat? daCodice(Object? codice) {
    for (final t in values) {
      if (t.name == codice) return t;
    }
    return null;
  }
}

/// Il documento immutabile `chat/{chatId}`: dice chi partecipa.
///
/// Non contiene ultimo messaggio né contatori (stanno nei riepiloghi
/// privati, §5.3), così non rivela nulla sulla lettura.
class Chat {
  const Chat({
    required this.id,
    required this.tipo,
    required this.membri,
    required this.creataIl,
  });

  static const String campoTipo = 'tipo';
  static const String campoMembri = 'membri';
  static const String campoCreataIl = 'creataIl';

  /// Tutti e soli i campi di una chat diretta.
  static const List<String> campiDiretta = [
    campoTipo,
    campoMembri,
    campoCreataIl,
  ];

  final String id;
  final TipoChat tipo;

  /// Per `diretta`: i due uid ordinati (uguali alle parti dell'id).
  final List<String> membri;
  final DateTime? creataIl;

  /// `true` se [uid] partecipa alla chat.
  bool haMembro(String uid) => membri.contains(uid);

  /// Da una mappa con le date già convertite; `null` se il documento è rotto
  /// o di un tipo che questa versione dell'app non conosce.
  static Chat? fromMap(String id, Map<String, dynamic> mappa) {
    final tipo = TipoChat.daCodice(mappa[campoTipo]);
    final membri = mappa[campoMembri];
    if (tipo == null || membri is! List) return null;
    final creata = mappa[campoCreataIl];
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
      other.creataIl == creataIl;

  @override
  int get hashCode => Object.hash(id, tipo, membri.join(','), creataIl);

  @override
  String toString() => 'Chat(${tipo.name})';
}
