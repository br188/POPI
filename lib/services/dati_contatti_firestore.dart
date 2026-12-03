// Mappe pure da scrivere in Firestore per contatti, blocchi e chat
// (contatti.md §5, sicurezza.md §5, chat.md §5). Sono funzioni senza
// Firebase: [oraServer] in produzione è `FieldValue.serverTimestamp()`
// (le regole chiedono `== request.time`), nei test un valore qualsiasi.
// Così la forma esatta di ogni scrittura è provata con test unitari.

import '../models/blocco.dart';
import '../models/chat.dart';
import '../models/coppia.dart';
import '../models/documento_utente.dart';
import '../models/relazione_contatto.dart';
import '../models/riepilogo_conversazione.dart';

/// Nomi delle collezioni.
const String collezioneContatti = 'contatti';
const String collezioneBlocchi = 'blocchi';
const String collezioneSegnalazioni = 'segnalazioni';
const String collezioneChat = 'chat';
const String sottocollezioneMessaggi = 'messaggi';
const String sottocollezioneConversazioni = 'conversazioni';

/// T1/T5: tutti e soli i campi di §5.1 per una nuova richiesta da [me] ad
/// [altro]. Alla riapertura (T5) si riscrive il documento intero.
Map<String, Object?> datiNuovaRichiesta({
  required String me,
  required String altro,
  required String saluto,
  required Object oraServer,
}) {
  final id = idCoppia(me, altro);
  final membri = membriDiCoppia(id)!;
  return {
    DocumentoContatto.campoMembri: [membri.$1, membri.$2],
    DocumentoContatto.campoMittente: me,
    DocumentoContatto.campoDestinatario: altro,
    DocumentoContatto.campoSaluto: saluto,
    DocumentoContatto.campoStato: StatoContatto.inAttesa.codice,
    DocumentoContatto.campoCreataIl: oraServer,
    DocumentoContatto.campoAggiornataIl: oraServer,
    DocumentoContatto.campoChiusaDa: null,
    DocumentoContatto.campoChiusaIl: null,
  };
}

/// Aggiornamento di `utenti/{me}` con il contatore giornaliero (§5.2),
/// insieme ad `aggiornatoIl` come ogni scrittura di `utenti`.
/// [giorno] è la mezzanotte UTC (passata come `Timestamp` dal repository).
/// [idRichiesta] è l'id della coppia (`contatti/{idCoppia}`) della richiesta
/// che si sta contando: le regole lo confrontano con l'id della richiesta
/// scritta nello stesso batch, così un +1 vale una sola richiesta (BUG-008).
Map<String, Object> datiContatore({
  required Object giorno,
  required int numero,
  required String idRichiesta,
  required Object oraServer,
}) => {
  DocumentoUtente.campoRichiesteGiorno: giorno,
  DocumentoUtente.campoRichiesteNelGiorno: numero,
  DocumentoUtente.campoUltimaRichiesta: idRichiesta,
  DocumentoUtente.campoAggiornatoIl: oraServer,
};

/// T2: cambiano solo stato e `aggiornataIl` (RC9).
Map<String, Object> datiAccettazione(Object oraServer) => {
  DocumentoContatto.campoStato: StatoContatto.accettata.codice,
  DocumentoContatto.campoAggiornataIl: oraServer,
};

/// T3/T4 (anche dentro il blocco): chiusa da [me], saluto svuotato (RC11).
Map<String, Object> datiChiusura(String me, Object oraServer) => {
  DocumentoContatto.campoStato: StatoContatto.chiusa.codice,
  DocumentoContatto.campoAggiornataIl: oraServer,
  DocumentoContatto.campoChiusaDa: me,
  DocumentoContatto.campoChiusaIl: oraServer,
  DocumentoContatto.campoSaluto: '',
};

/// Nome da salvare nel blocco: 2–30 caratteri come chiedono le regole.
/// Il nome visualizzato è già valido; per sicurezza si tronca a 30 e, se
/// fosse troppo corto (profilo non leggibile), si usa "Papà".
String nomePerBlocco(String nome) {
  final pulito = nome.trim();
  final runes = pulito.runes.toList();
  final troncato = runes.length > 30
      ? String.fromCharCodes(runes.take(30)).trim()
      : pulito;
  return troncato.runes.length < 2 ? 'Papà' : troncato;
}

/// `blocchi/{me}_{altro}` (§5.1).
Map<String, Object> datiBlocco({
  required String me,
  required String altro,
  required String nome,
  required Object oraServer,
}) => {
  Blocco.campoBloccante: me,
  Blocco.campoBloccato: altro,
  Blocco.campoNomeBloccato: nomePerBlocco(nome),
  Blocco.campoCreatoIl: oraServer,
};

/// `chat/{idCoppia}` per la chat 1:1 (chat.md §5.1).
Map<String, Object> datiChatDiretta({
  required String uidA,
  required String uidB,
  required Object oraServer,
}) {
  final membri = membriDiCoppia(idCoppia(uidA, uidB))!;
  return {
    Chat.campoTipo: TipoChat.diretta.codice,
    Chat.campoMembri: [membri.$1, membri.$2],
    Chat.campoCreataIl: oraServer,
  };
}

/// Riepilogo vuoto di una nuova chat 1:1 per il proprietario che ha come
/// altro membro [altro] (chat.md §5.3, RM14).
Map<String, Object?> datiRiepilogoNuovo({
  required String altro,
  required Object oraServer,
}) => {
  RiepilogoConversazione.campoTipo: TipoChat.diretta.codice,
  RiepilogoConversazione.campoAltro: altro,
  RiepilogoConversazione.campoUltimoMessaggio: null,
  RiepilogoConversazione.campoNonLetti: 0,
  RiepilogoConversazione.campoCreataIl: oraServer,
  RiepilogoConversazione.campoAggiornataIl: oraServer,
};
