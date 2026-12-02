/// Errori della chat (chat.md §7, §8).
enum ErroreChat {
  /// Nessuna rete e nulla in cache: "Nessuna connessione. Controlla la rete
  /// e riprova."
  nessunaRete,

  /// Le regole hanno negato (contatto chiuso, blocco, non membro, profilo
  /// sospeso). In lettura: "Questa conversazione non è più disponibile.";
  /// all'invio il messaggio diventa "Non inviato". Mai "bloccato".
  nonPermesso,

  /// Qualsiasi altro errore.
  sconosciuto,
}

/// Eccezione dei servizi della chat: contiene solo un [ErroreChat].
class EccezioneChat implements Exception {
  const EccezioneChat(this.errore);

  final ErroreChat errore;

  @override
  String toString() => 'EccezioneChat(${errore.name})';
}
