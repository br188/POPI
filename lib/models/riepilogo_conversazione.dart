import 'chat.dart';

/// Copia dell'ultimo messaggio dentro un riepilogo (chat.md §5.3).
class UltimoMessaggio {
  const UltimoMessaggio({
    required this.id,
    required this.autore,
    required this.testo,
    required this.inviatoIl,
  });

  static const String campoId = 'id';
  static const String campoAutore = 'autore';
  static const String campoTesto = 'testo';
  static const String campoInviatoIl = 'inviatoIl';

  final String id;
  final String autore;
  final String testo;
  final DateTime? inviatoIl;

  static UltimoMessaggio? fromMap(Object? valore) {
    if (valore is! Map) return null;
    final id = valore[campoId];
    final autore = valore[campoAutore];
    final testo = valore[campoTesto];
    if (id is! String || autore is! String || testo is! String) return null;
    final ora = valore[campoInviatoIl];
    return UltimoMessaggio(
      id: id,
      autore: autore,
      testo: testo,
      inviatoIl: ora is DateTime ? ora : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is UltimoMessaggio &&
      other.id == id &&
      other.autore == autore &&
      other.testo == testo &&
      other.inviatoIl == inviatoIl;

  @override
  int get hashCode => Object.hash(id, autore, testo, inviatoIl);

  @override
  String toString() => 'UltimoMessaggio()';
}

/// Il riepilogo privato `utenti/{me}/conversazioni/{chatId}`: una riga
/// dell'elenco Messaggi (chat.md §5.3). Lo leggo solo io: l'altro non può
/// sapere se ho letto.
class RiepilogoConversazione {
  const RiepilogoConversazione({
    required this.chatId,
    required this.tipo,
    required this.altro,
    required this.ultimoMessaggio,
    required this.nonLetti,
    required this.creataIl,
    required this.aggiornataIl,
  });

  static const String campoTipo = 'tipo';
  static const String campoAltro = 'altro';
  static const String campoUltimoMessaggio = 'ultimoMessaggio';
  static const String campoNonLetti = 'nonLetti';
  static const String campoCreataIl = 'creataIl';
  static const String campoAggiornataIl = 'aggiornataIl';

  /// Tutti e soli i campi.
  static const List<String> campi = [
    campoTipo,
    campoAltro,
    campoUltimoMessaggio,
    campoNonLetti,
    campoCreataIl,
    campoAggiornataIl,
  ];

  final String chatId;
  final TipoChat tipo;

  /// Uid dell'altro membro (per la chat diretta).
  final String altro;

  /// `null` finché nessuno ha scritto: "Siete in contatto: scrivi il primo
  /// messaggio".
  final UltimoMessaggio? ultimoMessaggio;

  /// Messaggi non letti (≥ 0).
  final int nonLetti;
  final DateTime? creataIl;

  /// Ordina l'elenco (decrescente).
  final DateTime? aggiornataIl;

  /// `true` se l'ultimo messaggio è mio (anteprima "Tu: …").
  bool ultimoMio(String me) => ultimoMessaggio?.autore == me;

  static RiepilogoConversazione? fromMap(
    String chatId,
    Map<String, dynamic> mappa,
  ) {
    final tipo = TipoChat.daCodice(mappa[campoTipo]);
    final altro = mappa[campoAltro];
    if (tipo == null || altro is! String) return null;
    final nonLetti = mappa[campoNonLetti];
    DateTime? data(String campo) {
      final v = mappa[campo];
      return v is DateTime ? v : null;
    }

    return RiepilogoConversazione(
      chatId: chatId,
      tipo: tipo,
      altro: altro,
      ultimoMessaggio: UltimoMessaggio.fromMap(mappa[campoUltimoMessaggio]),
      nonLetti: nonLetti is int && nonLetti > 0 ? nonLetti : 0,
      creataIl: data(campoCreataIl),
      aggiornataIl: data(campoAggiornataIl),
    );
  }

  RiepilogoConversazione conNonLetti(int valore) => RiepilogoConversazione(
    chatId: chatId,
    tipo: tipo,
    altro: altro,
    ultimoMessaggio: ultimoMessaggio,
    nonLetti: valore,
    creataIl: creataIl,
    aggiornataIl: aggiornataIl,
  );

  @override
  bool operator ==(Object other) =>
      other is RiepilogoConversazione &&
      other.chatId == chatId &&
      other.tipo == tipo &&
      other.altro == altro &&
      other.ultimoMessaggio == ultimoMessaggio &&
      other.nonLetti == nonLetti &&
      other.creataIl == creataIl &&
      other.aggiornataIl == aggiornataIl;

  @override
  int get hashCode => Object.hash(
    chatId,
    tipo,
    altro,
    ultimoMessaggio,
    nonLetti,
    creataIl,
    aggiornataIl,
  );

  @override
  String toString() => 'RiepilogoConversazione($nonLetti non letti)';
}

/// Ordina i riepiloghi dal più recente (`aggiornataIl` decrescente; quelli
/// appena scritti, senza data, in cima).
List<RiepilogoConversazione> ordinaRiepiloghi(
  Iterable<RiepilogoConversazione> riepiloghi,
) {
  final lista = List.of(riepiloghi);
  lista.sort((a, b) {
    final da = a.aggiornataIl, db = b.aggiornataIl;
    if (da == null && db == null) return a.chatId.compareTo(b.chatId);
    if (da == null) return -1;
    if (db == null) return 1;
    final c = db.compareTo(da);
    return c != 0 ? c : a.chatId.compareTo(b.chatId);
  });
  return lista;
}

/// Totale per il numero sulla voce "Messaggi" della barra (chat.md §3.1):
/// non letti delle conversazioni mostrate + richieste ricevute in attesa.
int totaleDaLeggere(
  Iterable<RiepilogoConversazione> conversazioniMostrate,
  int richiesteRicevute,
) =>
    conversazioniMostrate.fold<int>(0, (s, r) => s + r.nonLetti) +
    richiesteRicevute;

/// Testo del numero: `null` a 0 (nascosto), "99+" oltre 99.
String? etichettaNumero(int numero) =>
    numero <= 0 ? null : (numero > 99 ? '99+' : '$numero');
