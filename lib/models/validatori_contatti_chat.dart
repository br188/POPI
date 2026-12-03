// Validatori puri del saluto (contatti.md §3.2, §8) e del testo di un
// messaggio (chat.md §5.2, §8). Stessa logica delle regole di Firestore:
// il telefono non deve mai inviare ciò che le regole rifiuterebbero.

import '../core/validazione/testo_sicuro.dart';
import '../core/validazione/validatori_profilo.dart'
    show contieneContenutoVietato, pulisciPresentazione;
import 'costanti_chat.dart';
import 'costanti_contatti.dart';

// ---------------------------------------------------------------------------
// Saluto della richiesta di contatto
// ---------------------------------------------------------------------------

/// Errori del saluto.
enum ErroreSaluto {
  /// Oltre 200 caratteri (il campo non dovrebbe permetterlo).
  troppoLungo,

  /// Email, link o 6+ cifre, anche camuffati, oppure un tag HTML: "Niente
  /// email, link o numeri di telefono nel saluto." (stessa funzione
  /// `contenutoVietato` del profilo, RP38, BUG-010).
  contenutoVietato,
}

/// Ripulisce il saluto prima dell'invio: toglie i caratteri di controllo, di
/// direzione e invisibili (l'a capo resta, BUG-010) e gli spazi iniziali e
/// finali. Una riga di soli spazi diventa `''` (saluto vuoto, ammesso).
String pulisciSaluto(String saluto) => pulisciPresentazione(saluto);

/// Valida il saluto GIÀ ripulito. `null` = valido (anche vuoto).
ErroreSaluto? validaSaluto(String saluto) {
  if (saluto.length > CostantiContatti.salutoMassimo) {
    return ErroreSaluto.troppoLungo;
  }
  if (contieneContenutoVietato(saluto) ||
      contieneTagHtml(saluto) ||
      contieneCaratteriVietati(saluto)) {
    return ErroreSaluto.contenutoVietato;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Testo di un messaggio
// ---------------------------------------------------------------------------

/// Errori del testo di un messaggio.
enum ErroreTestoMessaggio {
  /// Vuoto o di soli spazi e a capo: il pulsante Invia non è attivo.
  vuoto,

  /// Oltre 1000 caratteri: "Il messaggio può avere al massimo 1000 caratteri."
  troppoLungo,
}

/// Ripulisce il testo: toglie i caratteri di controllo, di direzione e
/// invisibili (BUG-010), poi spazi e a capo iniziali e finali; gli a capo
/// interni restano (le regole chiedono `testo == testo.trim()`). Un testo
/// fatto solo di spazi o invisibili diventa `''`.
/// Nei messaggi link e HTML restano ammessi: Flutter li mostra come testo
/// semplice, senza interpretarli.
String pulisciTestoMessaggio(String testo) {
  final pulito = togliCaratteriVietati(testo).trim();
  return haContenutoVisibile(pulito) ? pulito : '';
}

/// Valida il testo GIÀ ripulito. `null` = si può inviare.
/// La lunghezza è in unità UTF-16 (`String.length`), più severa del
/// conteggio delle regole: nessun falso rifiuto (chat.md §10).
/// Vuoto anche se contiene caratteri vietati o nessun carattere visibile
/// (le regole lo rifiuterebbero, BUG-010).
ErroreTestoMessaggio? validaTestoMessaggio(String testo) {
  if (testo.isEmpty ||
      contieneCaratteriVietati(testo) ||
      !haContenutoVisibile(testo)) {
    return ErroreTestoMessaggio.vuoto;
  }
  if (testo.length > CostantiChat.testoMassimo) {
    return ErroreTestoMessaggio.troppoLungo;
  }
  return null;
}

/// Tronca un testo incollato a 1000 unità senza spezzare una coppia
/// surrogata (es. un'emoji) a metà. Restituisce il testo e `true` se è
/// stato troncato (per l'avviso del designer).
(String, bool) troncaTestoMessaggio(String testo) {
  const massimo = CostantiChat.testoMassimo;
  if (testo.length <= massimo) return (testo, false);
  var fine = massimo;
  // Se l'ultima unità tenuta è la prima metà di una coppia, la togliamo.
  final unita = testo.codeUnitAt(fine - 1);
  if (unita >= 0xD800 && unita <= 0xDBFF) fine--;
  return (testo.substring(0, fine), true);
}

/// Chat dell'evento (decisione P5.3): `true` se il testo GIÀ ripulito
/// contiene un'email o un numero di telefono, anche camuffati. Le regole
/// rifiutano questi messaggi (il messaggio diventerebbe "Non inviato"); la
/// schermata può usarla per avvisare prima dell'invio con il testo
/// "Non condividere telefono o indirizzo". I link restano ammessi, come
/// nella chat 1:1.
bool testoVietatoNellaChatEvento(String testo) => contieneEmailOTelefono(testo);
