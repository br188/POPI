import 'evento.dart';
import 'riepilogo_conversazione.dart' show UltimoMessaggio;

/// Il riepilogo privato `utenti/{me}/conversazioni/evento_{id}` (eventi.md
/// §5.4): esiste esattamente per gli eventi a cui partecipo o che organizzo
/// ed è l'indice di "I miei" (§4.5). Lo scrivo e lo leggo solo io.
class RiepilogoChatEvento {
  const RiepilogoChatEvento({
    required this.chatId,
    required this.eventoId,
    required this.lettoFinoA,
    required this.creataIl,
  });

  static const String campoTipo = 'tipo';
  static const String campoEvento = 'evento';
  static const String campoLettoFinoA = 'lettoFinoA';
  static const String campoCreataIl = 'creataIl';

  /// Tutti e soli i campi.
  static const List<String> campi = [
    campoTipo,
    campoEvento,
    campoLettoFinoA,
    campoCreataIl,
  ];

  /// `evento_{id}`.
  final String chatId;
  final String eventoId;

  /// Ora del server dell'ultima apertura della chat. `null` subito dopo
  /// una scrittura non ancora confermata (= appena letta).
  final DateTime? lettoFinoA;
  final DateTime? creataIl;

  static RiepilogoChatEvento? fromMap(
    String chatId,
    Map<String, dynamic> mappa,
  ) {
    final evento = mappa[campoEvento];
    if (mappa[campoTipo] != 'evento' ||
        evento is! String ||
        idEventoDaChat(chatId) != evento) {
      return null;
    }
    DateTime? data(String campo) {
      final v = mappa[campo];
      return v is DateTime ? v : null;
    }

    return RiepilogoChatEvento(
      chatId: chatId,
      eventoId: evento,
      lettoFinoA: data(campoLettoFinoA),
      creataIl: data(campoCreataIl),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RiepilogoChatEvento &&
      other.chatId == chatId &&
      other.lettoFinoA == lettoFinoA &&
      other.creataIl == creataIl;

  @override
  int get hashCode => Object.hash(chatId, lettoFinoA, creataIl);

  @override
  String toString() => 'RiepilogoChatEvento()';
}

/// Pallino "nuovi messaggi" (§5.4): c'è un ultimo messaggio di un ALTRO
/// più recente della mia ultima lettura. Con [lettoFinoA] `null` (lettura
/// appena scritta, non ancora confermata) nessun pallino.
bool haPallino({
  required UltimoMessaggio? ultimo,
  required DateTime? lettoFinoA,
  required String me,
}) {
  final inviato = ultimo?.inviatoIl;
  if (ultimo == null || ultimo.autore == me || inviato == null) return false;
  if (lettoFinoA == null) return false;
  return inviato.isAfter(lettoFinoA);
}
