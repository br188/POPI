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
  altro;

  String get codice => name;

  /// `true` se la nota deve contenere almeno un carattere non spazio.
  bool get richiedeNota => this == altro;
}

/// Motivi offerti nel foglio "Segnala un papà" (in quest'ordine).
const List<MotivoSegnalazione> motiviSegnalazioneUtente =
    MotivoSegnalazione.values;

/// Motivi offerti per un messaggio: gli stessi senza "Profilo falso" (§3.4).
final List<MotivoSegnalazione> motiviSegnalazioneMessaggio = [
  for (final m in MotivoSegnalazione.values)
    if (m != MotivoSegnalazione.profiloFalso) m,
];

/// Tipo di segnalazione: in M3–M4 solo `utente` e `messaggio` (RG9).
enum TipoSegnalazione {
  utente,
  messaggio;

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

  static const String campoAutore = 'autore';
  static const String campoTipo = 'tipo';
  static const String campoSegnalato = 'segnalato';
  static const String campoMotivo = 'motivo';
  static const String campoNota = 'nota';
  static const String campoChatId = 'chatId';
  static const String campoMessaggioId = 'messaggioId';
  static const String campoTestoMessaggio = 'testoMessaggio';
  static const String campoCreataIl = 'creataIl';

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
