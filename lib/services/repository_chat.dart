import '../models/chat.dart';
import '../models/messaggio.dart';
import '../models/riepilogo_conversazione.dart';

/// Posizione da cui caricare i messaggi precedenti. È "opaca": la crea il
/// repository (con Firestore contiene l'ultimo documento letto) e chi la
/// usa la ripassa soltanto a [RepositoryChat.caricaPrecedenti].
abstract class CursoreMessaggi {
  const CursoreMessaggi();
}

/// Una pagina di messaggi (ascoltatore delle ultime 30 o pagina vecchia).
class PaginaMessaggi {
  const PaginaMessaggi({
    required this.messaggi,
    required this.cursore,
    required this.daCache,
  });

  /// Messaggi dal più RECENTE al più vecchio (ordine della query).
  /// Quelli scritti da questo telefono e non ancora confermati dal server
  /// hanno stato `inInvio` e, spesso, `inviatoIl == null`.
  final List<Messaggio> messaggi;

  /// Cursore dopo il messaggio più vecchio della pagina, `null` se vuota.
  final CursoreMessaggi? cursore;

  /// `true` se i dati vengono dalla cache locale (nessuna rete).
  final bool daCache;
}

/// Una pagina dell'elenco delle conversazioni (riepiloghi privati).
class PaginaRiepiloghi {
  const PaginaRiepiloghi({
    required this.riepiloghi,
    required this.daCache,
    required this.piena,
  });

  /// Dal più recente (`aggiornataIl` decrescente).
  final List<RiepilogoConversazione> riepiloghi;
  final bool daCache;

  /// `true` se la pagina ha raggiunto il limite richiesto: potrebbero
  /// essercene altre ("Carica altre").
  final bool piena;
}

/// Motore della chat, GENERICO su `chatId` (chat.md §6): nessun metodo
/// conosce contatti o coppie, tranne [preparaDiretta] che serve solo alla
/// chat 1:1. L'aggiornamento dei riepiloghi all'invio è delegato a una
/// strategia scelta in base al tipo di chat (`RiepilogoDiretta` in M4,
/// `RiepilogoEvento` in M5).
///
/// Errori: sempre `EccezioneChat` (`nessunaRete`, `nonPermesso`,
/// `sconosciuto`). [me] è sempre l'uid dell'utente collegato.
abstract interface class RepositoryChat {
  /// Il documento `chat/{chatId}`, in tempo reale; `null` se non esiste
  /// (letto dal server: un'assenza vista solo nella cache non si emette).
  Stream<Chat?> ascoltaChat(String chatId);

  /// Ascoltatore delle ultime 30 (`orderBy inviatoIl desc, __name__ desc`,
  /// `limit 30`), con gli stati in invio / inviato.
  Stream<PaginaMessaggi> ascoltaUltimi(String chatId);

  /// Lettura una tantum dei 30 messaggi precedenti a [cursore].
  Future<PaginaMessaggi> caricaPrecedenti(
    String chatId,
    CursoreMessaggi cursore,
  );

  /// Nuovo id per un messaggio (generato sul telefono prima dell'invio).
  String nuovoIdMessaggio(String chatId);

  /// Invia [testo] (già ripulito e valido) con id [id]: UN batch con il
  /// messaggio e i riepiloghi della strategia del tipo di [chat].
  /// Usa la coda di Firestore: senza rete il Future resta in attesa e si
  /// completa quando il server conferma (nessun timeout). Se il server
  /// rifiuta: `EccezioneChat(nonPermesso)`.
  Future<void> invia({
    required Chat chat,
    required String me,
    required String id,
    required String testo,
  });

  /// Porta a 0 i non letti del MIO riepilogo (§4.3).
  Future<void> azzeraNonLetti(String me, String chatId);

  /// I miei riepiloghi dal più recente, al più [limite], in tempo reale.
  Stream<PaginaRiepiloghi> ascoltaRiepiloghi(String me, {required int limite});

  /// Il mio riepilogo di [chatId] (per l'azzeramento con la chat aperta).
  Stream<RiepilogoConversazione?> ascoltaRiepilogo(String me, String chatId);

  /// Chat 1:1: crea `chat/{idCoppia}` con i due riepiloghi se non esiste
  /// (contatto accettato prima che esistesse la chat, §4.1). Solo online,
  /// attesa massima 10 s. Se esiste già non fa nulla.
  Future<void> preparaDiretta(String me, String altro);
}
