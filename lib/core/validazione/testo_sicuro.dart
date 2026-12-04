// Controlli e pulizia dei testi liberi scritti dai papà (BUG-010).
//
// Funzioni pure, condivise da tutti i validatori (nome, presentazione,
// saluto, messaggi, nota di segnalazione). Le regole Firestore fanno gli
// STESSI controlli con le stesse liste di caratteri (funzioni
// `caratteriVietati`, `contenutoVietato`, `tagHtml` e `haContenutoVisibile`
// in `firestore.rules`): se cambi qualcosa qui, cambialo anche là.
//
// Perché servono:
// - i caratteri di CONTROLLO (es. NUL, BEL) non si vedono e possono
//   rompere visualizzazione, log ed esportazioni;
// - i caratteri di DIREZIONE del testo (bidi: RLO, LRO, RLI...) ribaltano
//   l'ordine delle lettere: "Mario\u202Eexe.gpj" appare come "Mariojpg.exe";
// - i caratteri INVISIBILI (zero-width space U+200B, BOM U+FEFF...) creano
//   nomi che sembrano uguali ma non lo sono, o messaggi "vuoti";
// - i CONTATTI CAMUFFATI ("mario chiocciola gmail punto com", "333 123 45 67",
//   "ｈｔｔｐ") aggirano il divieto di email, link e telefoni nel profilo e
//   nel saluto (RP38, RC5). Il filtro resta "il meglio possibile": chi vuole
//   davvero passare un numero trova sempre un modo; serve a fermare i casi
//   comuni e a rendere chiaro che non è ammesso.
//
// Due modi di reagire:
// - i caratteri vietati si TOLGONO in silenzio prima di salvare
//   ([togliCaratteriVietati]): il papà non li ha scritti apposta (spesso
//   arrivano da un copia-incolla) e non li vedrebbe comunque;
// - i contatti camuffati e l'HTML si RIFIUTANO con un messaggio d'errore,
//   perché cambiarli di nascosto cambierebbe il senso del testo.

/// Caratteri vietati in ogni testo libero (l'a capo `\n` resta ammesso dove
/// serve; nel nome lo toglie `pulisciNome`):
/// - controllo C0 tranne l'a capo (U+0000–U+0009, U+000B–U+001F), DEL e C1
///   (U+007F–U+009F), compresi tabulazione e ritorno carrello;
/// - direzione del testo: U+061C (ALM), U+200E/U+200F (LRM/RLM),
///   U+202A–U+202E (LRE, RLE, PDF, LRO, RLO), U+2066–U+2069 (LRI, RLI, FSI,
///   PDI) e i vecchi U+206A–U+206F;
/// - invisibili: U+00AD (trattino morbido), U+034F, U+115F, U+1160, U+17B4,
///   U+17B5, U+180E, U+200B (zero-width space), U+2060–U+2064, U+3164,
///   U+FEFF (BOM), U+FFA0, U+FFF9–U+FFFB.
///
/// NON sono vietati U+200C (ZWNJ) e U+200D (ZWJ): servono a scrivere in
/// alcune lingue e a comporre le emoji (la "famiglia" è fatta di 5 punti
/// codice: tre persone unite da due ZWJ).
final RegExp _caratteriVietati = RegExp(
  r'[\u0000-\u0009\u000B-\u001F\u007F-\u009F\u00AD\u034F\u061C\u115F\u1160'
  r'\u17B4\u17B5\u180E\u200B\u200E\u200F\u202A-\u202E\u2060-\u2064'
  r'\u2066-\u206F\u3164\uFEFF\uFFA0\uFFF9-\uFFFB]',
);

/// Separatori che si possono mettere tra le lettere o le cifre di un
/// contatto camuffato: spazi di ogni tipo, punti, trattini e parentesi
/// (es. "333 123 45 67", "333-123-4567", "(333) 123.4567", "h t t p").
const String _sep = r'[\s\p{Z}().\-]*';

/// Una "cifra": 0–9, cifra a larghezza piena (０–９) o il suo nome in italiano.
const String _cifra =
    r'(?:[0-9\uFF10-\uFF19]|\b(?:zero|uno|due|tre|quattro|cinque|sei|sette|otto|nove)\b)';

/// Contatti espliciti o camuffati (RP38, RC5, BUG-010), maiuscole e
/// minuscole indifferenti:
/// - `@`, anche nelle forme ＠ (U+FF20) e ﹫ (U+FE6B), "chiocciola",
///   "(at)" e "[at]";
/// - `http` e `www`, anche spaziati ("h t t p") o a larghezza piena
///   ("ｈｔｔｐ");
/// - "punto com", "dot it" e simili (domini scritti a parole);
/// - 6 o più cifre, anche separate da spazi, trattini, punti o parentesi,
///   a larghezza piena o scritte a parole ("zero tre tre tre uno due").
final RegExp _contenutoVietato = RegExp(
  '[@\\uFF20\\uFE6B]'
  '|\\bchiocciola\\b'
  '|[(\\[][\\s\\p{Z}]*at[\\s\\p{Z}]*[)\\]]'
  '|[h\\uFF48\\uFF28]$_sep[t\\uFF54\\uFF34]$_sep[t\\uFF54\\uFF34]$_sep[p\\uFF50\\uFF30]'
  '|[w\\uFF57\\uFF37]$_sep[w\\uFF57\\uFF37]$_sep[w\\uFF57\\uFF37]'
  '|\\b(?:punto|dot)$_sep(?:com|it|net|org|eu|info)\\b'
  '|$_cifra(?:$_sep$_cifra){5}',
  caseSensitive: false,
  unicode: true,
);

/// Solo email e numeri di telefono (anche camuffati), senza i link: per la
/// chat dell'evento (decisione P5.3). Stessa espressione di `emailOTelefono`
/// in firestore.rules.
final RegExp _emailOTelefono = RegExp(
  '[@\\uFF20\\uFE6B]'
  '|\\bchiocciola\\b'
  '|[(\\[][\\s\\p{Z}]*at[\\s\\p{Z}]*[)\\]]'
  '|$_cifra(?:$_sep$_cifra){5}',
  caseSensitive: false,
  unicode: true,
);

/// Un tag HTML: `<` seguito da una lettera, `/`, `!` o `?` (es. `<script>`,
/// `</b>`, `<!--`). "<3" (il cuore) e "a < b" restano ammessi.
final RegExp _tagHtml = RegExp(r'<[a-zA-Z/!?]');

/// Un carattere che si vede: non uno spazio (di nessun tipo), non ZWJ/ZWNJ,
/// non un selettore di variante (U+FE0E, U+FE0F).
final RegExp _visibile = RegExp(r'[^\s\p{Z}\u200C\u200D︎️]', unicode: true);

/// `true` se [testo] contiene almeno un carattere vietato (controllo, bidi,
/// invisibile). L'a capo non conta.
bool contieneCaratteriVietati(String testo) =>
    _caratteriVietati.hasMatch(testo);

/// Toglie i caratteri vietati (vedi [contieneCaratteriVietati]).
/// Esempio: `"Ma\u200Brio\u202E"` → `"Mario"`.
String togliCaratteriVietati(String testo) =>
    testo.replaceAll(_caratteriVietati, '');

/// `true` se [testo] contiene email, link o numeri di telefono, anche
/// camuffati. Usato da nome, presentazione e saluto (NON dai messaggi,
/// dove i link sono ammessi).
bool contieneContattoOCamuffato(String testo) =>
    _contenutoVietato.hasMatch(testo);

/// `true` se [testo] contiene un'email o un numero di telefono, anche
/// camuffati, ma NON per i link. Usato nella chat dell'evento, dove
/// scrivono papà che non sono contatti tra loro (decisione P5.3).
bool contieneEmailOTelefono(String testo) => _emailOTelefono.hasMatch(testo);

/// `true` se [testo] contiene un tag HTML (vedi [_tagHtml]).
bool contieneTagHtml(String testo) => _tagHtml.hasMatch(testo);

/// `true` se [testo] ha almeno un carattere visibile (non solo spazi,
/// ZWJ o selettori di variante).
bool haContenutoVisibile(String testo) => _visibile.hasMatch(testo);
