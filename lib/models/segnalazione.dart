import '../core/validazione/testo_sicuro.dart';
import 'costanti_contatti.dart';

/// Motivi di segnalazione (sicurezza.md §3.3, §5.2). Il codice è quello
/// salvato in Firestore e controllato dalle regole: se ne aggiungi uno,
/// aggiungilo anche in `firestore.rules`.
enum MotivoSegnalazione {
  /// "Profilo falso" (solo per la segnalazione di un utente).
  profiloFalso,

  /// "Linguaggio offensivo o molestie".
  molestie,

  /// "Spam, pubblicità o truffa".
  spam,

  /// "Contenuti sessuali o inappropriati".
  inappropriato,

  /// "Comportamento preoccupante verso i bambini".
  minori,

  /// "Altro": la nota diventa obbligatoria.
  altro,

  /// "Non è un luogo pubblico" (solo per un evento, eventi.md §7.4).
  luogoNonPubblico;

  String get codice => name;

  /// `true` se la nota deve contenere almeno un carattere non spazio.
  bool get richiedeNota => this == altro;
}

/// Motivi offerti nel foglio "Segnala un papà" (in quest'ordine).
const List<MotivoSegnalazione> motiviSegnalazioneUtente = [
  MotivoSegnalazione.profiloFalso,
  MotivoSegnalazione.molestie,
  MotivoSegnalazione.spam,
  MotivoSegnalazione.inappropriato,
  MotivoSegnalazione.minori,
  MotivoSegnalazione.altro,
];

/// Motivi offerti per un messaggio: gli stessi senza "Profilo falso" (§3.4).
final List<MotivoSegnalazione> motiviSegnalazioneMessaggio = [
  for (final m in motiviSegnalazioneUtente)
    if (m != MotivoSegnalazione.profiloFalso) m,
];

/// Motivi offerti per un evento (eventi.md §7.4, in quest'ordine).
const List<MotivoSegnalazione> motiviSegnalazioneEvento = [
  MotivoSegnalazione.luogoNonPubblico,
  MotivoSegnalazione.spam,
  MotivoSegnalazione.inappropriato,
  MotivoSegnalazione.minori,
  MotivoSegnalazione.altro,
];

/// Tipo di segnalazione: `utente` e `messaggio` (M3–M4, RG9), `evento`
/// (M5, eventi.md §7.4).
enum TipoSegnalazione {
  utente,
  messaggio,
  evento;

  String get codice => name;
}

/// Una segnalazione da scrivere in `segnalazioni/{id}` (sicurezza.md §5.2).
/// Il client la scrive una volta e non la legge mai più (RG7).
class Segnalazione {
  const Segnalazione._({
    required this.autore,
    required this.tipo,
    required this.segnalato,
    required this.motivo,
    required this.nota,
    this.chatId,
    this.messaggioId,
    this.testoMessaggio,
    this.eventoId,
  });

  /// Segnalazione di un papà.
  const Segnalazione.utente({
    required String autore,
    required String segnalato,
    required MotivoSegnalazione motivo,
    required String nota,
  }) : this._(
         autore: autore,
         tipo: TipoSegnalazione.utente,
         segnalato: segnalato,
         motivo: motivo,
         nota: nota,
       );

  /// Segnalazione di un messaggio: [segnalato] è l'autore del messaggio e
  /// [testoMessaggio] la copia esatta del testo (prova, §5.2).
  const Segnalazione.messaggio({
    required String autore,
    required String segnalato,
    required MotivoSegnalazione motivo,
    required String nota,
    required String chatId,
    required String messaggioId,
    required String testoMessaggio,
  }) : this._(
         autore: autore,
         tipo: TipoSegnalazione.messaggio,
         segnalato: segnalato,
         motivo: motivo,
         nota: nota,
         chatId: chatId,
         messaggioId: messaggioId,
         testoMessaggio: testoMessaggio,
       );

  /// Segnalazione di un evento (eventi.md §7.4): [segnalato] è
  /// l'organizzatore. Il campo `eventoId` si aggiunge solo qui.
  const Segnalazione.evento({
    required String autore,
    required String organizzatore,
    required MotivoSegnalazione motivo,
    required String nota,
    required String eventoId,
  }) : this._(
         autore: autore,
         tipo: TipoSegnalazione.evento,
         segnalato: organizzatore,
         motivo: motivo,
         nota: nota,
         eventoId: eventoId,
       );

  static const String campoAutore = 'autore';
  static const String campoTipo = 'tipo';
  static const String campoSegnalato = 'segnalato';
  static const String campoMotivo = 'motivo';
  static const String campoNota = 'nota';
  static const String campoChatId = 'chatId';
  static const String campoMessaggioId = 'messaggioId';
  static const String campoTestoMessaggio = 'testoMessaggio';
  static const String campoCreataIl = 'creataIl';

  /// Solo nelle segnalazioni di tipo `evento` (fuori da [campi]).
  static const String campoEventoId = 'eventoId';

  /// Tutti e soli i campi scritti dal client (mai `esito` né `valutataIl`).
  static const List<String> campi = [
    campoAutore,
    campoTipo,
    campoSegnalato,
    campoMotivo,
    campoNota,
    campoChatId,
    campoMessaggioId,
    campoTestoMessaggio,
    campoCreataIl,
  ];

  final String autore;
  final TipoSegnalazione tipo;
  final String segnalato;
  final MotivoSegnalazione motivo;

  /// 0–500 caratteri (già ripulita dagli spazi iniziali e finali).
  final String nota;
  final String? chatId;
  final String? messaggioId;
  final String? testoMessaggio;

  /// Solo per `evento`: l'id dell'evento segnalato.
  final String? eventoId;

  /// Mappa da scrivere: [oraServer] è `FieldValue.serverTimestamp()` in
  /// produzione (le regole chiedono `creataIl == request.time`).
  Map<String, Object?> toMap(Object oraServer) => {
    campoAutore: autore,
    campoTipo: tipo.codice,
    campoSegnalato: segnalato,
    campoMotivo: motivo.codice,
    campoNota: nota,
    campoChatId: chatId,
    campoMessaggioId: messaggioId,
    campoTestoMessaggio: testoMessaggio,
    campoCreataIl: oraServer,
    if (tipo == TipoSegnalazione.evento) campoEventoId: eventoId,
  };

  /// Niente uid, motivo né nota nei log (§8.4).
  @override
  String toString() => 'Segnalazione(${tipo.name})';
}

/// Errori del campo nota (sicurezza.md §3.3).
enum ErroreNotaSegnalazione {
  /// Motivo "Altro" senza nota: "Scrivi almeno qualche parola".
  vuotaConAltro,

  /// Oltre 500 caratteri (il campo non dovrebbe permetterlo).
  troppoLunga,
}

/// Ripulisce la nota prima dell'invio: toglie i caratteri di controllo, di
/// direzione e invisibili (l'a capo resta, BUG-010) e gli spazi iniziali e
/// finali.
String pulisciNotaSegnalazione(String nota) =>
    togliCaratteriVietati(nota).trim();

/// Valida la nota per il [motivo] scelto. `null` = valida. Stessa logica
/// delle regole (RG2). La nota viene valutata come sarà dopo
/// [pulisciNotaSegnalazione]: una nota fatta solo di caratteri invisibili
/// conta come vuota (BUG-010).
ErroreNotaSegnalazione? validaNotaSegnalazione(
  String nota,
  MotivoSegnalazione motivo,
) {
  final pulita = pulisciNotaSegnalazione(nota);
  if (pulita.length > CostantiSicurezza.notaMassima) {
    return ErroreNotaSegnalazione.troppoLunga;
  }
  if (motivo.richiedeNota && pulita.isEmpty) {
    return ErroreNotaSegnalazione.vuotaConAltro;
  }
  return null;
}
