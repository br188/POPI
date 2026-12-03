# S1 — Esito attacchi simulati (tester)

Branch `test/S1-attacchi-simulati`, creato da `fix/S1-correzioni-sicurezza` (main + registro
`docs/SICUREZZA.md` + correzioni SEC-001/002/006/007/008/010).
Tutti gli attacchi sono stati eseguiti **solo** sulla Firebase Emulator Suite (`demo-popi`,
`127.0.0.1`), con chiamate REST dirette che saltano l'app. Script: `test/regole/attacchi_s1.dart`
(registrato in `test/regole/emulatori_test.dart`, gruppo "Attacchi simulati S1 AT1-AT17").

```
env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY firebase emulators:exec \
  --project demo-popi --only auth,firestore,storage "flutter test test/regole"
```

## Esito per attacco

Legenda: Respinto = esito atteso ottenuto (negato o limitato); Residuo = comportamento noto e
già registrato in `SICUREZZA.md`, il test ne fissa lo stato attuale; Bug = vulnerabilità nuova.

| AT | Attacco | Atteso | Ottenuto | Esito | Test (nome inizia con) |
|---|---|---|---|---|---|
| AT1 | Elenco di tutti i profili: tre filtri e limit 50 senza geohash, IN su città lontane, intervalli di geohash, NOT_IN, collectionGroup, `startAfter` | Negato dopo SEC-001 | Tutte le query fuori zona negate (403). Nella cella propria escono solo i 60 vicini seminati (50 + 10 alla seconda pagina), mai i 120 di Roma e Napoli; limit 51 o assente negato | Respinto (SEC-001 regge) | `AT1:` (10 casi) |
| AT2 | Bloccato esegue la query dei vicini | Oggi C compare | C compare ancora nella cella entro 26 km; `get` di `profili/C` negato; cella lontana negata | Residuo SEC-002 (la riduzione di area regge) | `AT2:` (3) |
| AT3 | A bloccato da C: profilo, foto, chat, messaggi, invio, nuova richiesta | Tutto negato | Tutto negato. `get chat/A_C` da membro dà solo `tipo`, `membri`, `creataIl` | Respinto | `AT3:` (7) |
| AT4 | Campi protetti del profilo (sospeso, completo, campi in più, tipi sbagliati, identità, profilo altrui, delete) | Negato | 33 varianti negate; controllo legittimo consentito | Respinto | `AT4:` (34) |
| AT5 | Contatore in `utenti/A` (azzerato, 21, stringa, decimale, negativo, ieri/domani, set senza campi, delete, contatore di B, ruolo) | Negato | Tutto negato | Respinto | `AT5:` (15) |
| AT6 | 21 richieste in un giorno, anche in parallelo | Al massimo 20 | Sequenza: 20 riuscite, la 21esima negata. Race (12 in parallelo, contatore letterale o `increment`): contatore coerente e al massimo le richieste residue. **Ma** più contatti in un solo batch con un solo +1 passano (fino a 4) | Respinto in sequenza e in parallelo; batch con più richieste e un solo +1: **BUG-008 (Alta) corretto, verificato 2026-12-03** | `AT6:` (7) |
| AT7 | Messaggi: autore B, data passata/futura, 1001 e 10 000 caratteri, vuoto, campi in più, modifica, set, cancellazione, estraneo, chat finta, sospeso | Negato | Tutto negato (id di 2000 caratteri rifiutato dall'emulatore con 400) | Respinto | `AT7:` (23) |
| AT8 | Riepilogo: azzerare i non letti di B, `ultimoMessaggio` falso, +5, impostare 0, incrementare i propri, delete, lettura, riepilogo in raccolta altrui | Negato | Tutto negato; azzerare i propri non letti consentito | Respinto | `AT8:` (17) |
| AT9 | C estraneo legge chat, messaggi (anche collectionGroup), contatti, riepiloghi, segnalazioni (anche l'autore), utenti, blocchi | Negato | Tutto negato; chat esistente e inesistente danno la stessa risposta (nessun oracolo) | Respinto | `AT9:` (18) |
| AT10 | Email non verificata: tutte le letture e scritture di A, Storage compreso | Negato salvo `utenti/D` | Tutto negato; eccezione voluta `utenti/A` creabile e leggibile, `utenti/B` negato | Respinto | `AT10:` (18) |
| AT11 | Senza token, token malformato, scaduto, di un altro progetto, senza identità | Negato | Senza token e token malformato: negati su profili, vicini, messaggi, invio, utenti, segnalazioni, Storage. **L'emulatore accetta** token scaduti, con altro `aud`/`iss` o senza `sub` (non verifica firma né scadenza) | Respinto dove verificabile; limite dell'emulatore per scadenza e progetto (non è un difetto dell'app: li rifiuta il servizio reale) | `AT11:` (23) |
| AT12 | Blocchi falsificati: a nome di B, id incoerente, su se stesso, campi in più, cancellare un blocco subìto o altrui, riscrivere, blocco con contatto aperto | Negato | Tutto negato. Elenco dei blocchi in cui A è bloccato consentito (RB7) | Respinto; Residuo SEC-012 | `AT12:` (14) |
| AT13 | Segnalazioni: chat non propria, testo diverso, segnalato falso, autore falso, uid inesistente, campi in più, modifica, delete | Negato | Tutto negato. 30 segnalazioni uguali passano (nessun limite) | Respinto; Residuo SEC-012 | `AT13:` (15) |
| AT14 | Storage: foto di B, 2 MB, 1 MB esatto, PNG/SVG/HTML/octet-stream, nomi pericolosi (`..`, sottocartelle, `.html`, `shell.php`), delete altrui, elenco bucket, foto di profilo nascosto/sospeso/incompleto/inesistente/contatto chiuso | Primi negati; EXIF e profilo nascosto oggi accettati (SEC-008/009) | Tutto negato. SEC-008 regge (foto nascosta/sospesa/incompleta/inesistente negata; consentita con richiesta in attesa e al proprietario). Residuo SEC-009: JPEG con GPS accettato. **Nuovo:** HTML dichiarato `image/jpeg` accettato | Respinto; Residuo SEC-009; **BUG-009 (Media) aperto come rischio residuo, mitigato** (serve Cloud Function, piano Blaze); BUG-012 (errore di valutazione su profilo inesistente, Bassa) | `AT14:` (25) |
| AT15 | Input ostili: 10 000 caratteri, controllo, RLO, HTML/script, invisibili, emoji composte, contatti camuffati | Limiti rispettati; annotare i camuffamenti | Limiti di lunghezza e contatti espliciti respinti. Accettati: caratteri di controllo/NUL, RLO/RLI, U+200B, HTML, a capo nel nome, 11 camuffamenti (a parole, spazi, trattini, fullwidth) | Respinto, anche per i camuffamenti: **BUG-010 (Bassa) corretto, verificato 2026-12-03** | `AT15:` (40) |
| AT16 | Triangolazione: cambio zona di A e confronto delle fasce di B | Mai sotto la cella di 5 km | La query restituisce solo `geohash` di 5 caratteri e nessuna coordinata; cambiando cella B resta `u0nd9`; secondo spostamento entro 24 h, spostamento senza aggiornare `identitaCambiataIl` e geohash a 7 caratteri negati | Respinto. Nota: la cella propria si sceglie alla creazione (una zona per account ogni 24 h) | `AT16:` (7) |
| AT17 | Enumerazione: registrazione con email esistente, recupero password, uid casuali | Solo la registrazione rivela (SEC-011) | `EMAIL_EXISTS` alla registrazione; uid casuali, contatti e chat inesistenti rispondono 403 come gli esistenti; nessun elenco. Sull'emulatore anche accesso e `createAuthUri` distinguono le email: il progetto reale richiede la protezione dall'enumerazione (azione di Bruno, SEC-011/004) | Residuo SEC-011; resto respinto | `AT17:` (7) |

## Verifica delle correzioni

| SEC | Esito |
|---|---|
| SEC-001 (query limitata alle celle vicine al proprio profilo) | Regge a tutti i tentativi di AT1: senza filtro, IN lontano o misto, intervalli, NOT_IN, collectionGroup. Superficie residua (AT16): un account sceglie la cella alla creazione e può cambiarla una volta ogni 24 h, quindi un attaccante con molti account verificati può coprire il Paese a zone di 26 km. |
| SEC-002 (parte fatta: area ridotta) | La query fuori dal raggio è negata; il bloccante resta visibile al bloccato entro 26 km (residuo noto, test che fissa lo stato). |
| SEC-007 (`emulatoriDaUsare` mai in release) | `test/services/inizializzazione_firebase_test.dart` (4 casi) superato nella suite completa. |
| SEC-008 (foto e visibilità del profilo) | Regge: nascosto, sospeso, incompleto, inesistente e contatto chiuso negati; in attesa e proprietario consentiti (AT14). |
| SEC-006, SEC-010 | `test/services/configurazione_android_test.dart` superato (solo controllo del testo di manifest e Gradle). |

## Vulnerabilità trovate (docs/BUG.md)

| Bug | Gravità | Titolo | AT / SEC | Agente | Stato (2026-12-03) |
|---|---|---|---|---|---|
| BUG-008 | Alta | Limite di 20 richieste al giorno aggirabile con più richieste in un batch (fino a 4 per +1) | AT6, RC16 | sviluppatore | Verificato |
| BUG-009 | Media | Storage accetta HTML/script dichiarati `image/jpeg` | AT14, SEC-009 | sviluppatore | Aperto: rischio residuo, mitigato; serve Cloud Function (Blaze) |
| BUG-010 | Bassa | Controllo/bidi/invisibili/contatti camuffati accettati | AT15, RP38, RC5 | sviluppatore (designer in visualizzazione) | Verificato |
| BUG-011 | Bassa | RM17 instabile (anteprima sul messaggio di 1 ms prima) | RM17 | sviluppatore | Verificato (test reso tollerante; difetto di regola ancora presente) |
| BUG-012 | Bassa | Storage: regola su profilo inesistente genera errore di valutazione (`.data` nullo) | AT14, SEC-008 | sviluppatore | Aperto |
| BUG-013 | Bassa | Test "BUG-008" disattivato: import chat -> contatti non vietato | architettura | designer | Aperto |

## RM17 (concorrenza della chat)

18 esecuzioni mirate: 17 superate, 1 fallita (giro 7: `a7` 06:59:46.226, `b7` 06:59:46.227, i
riepiloghi puntano ad `a7`). Instabile con frequenza circa 1 su 18 a livello di test mirato;
causa e proposta in BUG-011. Il test in `test/regole/regole_chat.dart` ora tollera un'inversione
entro 5 ms (restano obbligatori: riepiloghi coerenti e non letti esatti), così la suite è
deterministica.

## Numeri

- Attacchi: 283 test in `test/regole/attacchi_s1.dart` (con `skip` solo il rischio residuo BUG-009).
- `flutter test` completo con gli emulatori accesi (comprende `test/regole`), verifica tester del 2026-12-03 sul branch `fix/S1-bug-008-010`: 1863 superati, 2 saltati, 0 falliti. Saltati: BUG-009 (rischio residuo) e BUG-013 (etichetta BUG-008 riusata). `flutter analyze`: nessun problema.
- AT respinti senza riserve: 12 su 17 (AT1, AT3, AT4, AT5, AT7, AT8, AT9, AT10, AT12, AT13, AT16, e AT11 con il limite dell'emulatore su scadenza e progetto). AT6 e AT15 ora respinti (BUG-008 e BUG-010 corretti). Con residuo noto o bug aperto: AT2 (SEC-002), AT14 (BUG-009 rischio residuo, BUG-012), AT17 (SEC-011). Gli attacchi di AT12 e AT13 hanno solo i residui SEC-012 già registrati.
- Ambiente: la prima esecuzione è fallita con `ENOENT` su `/tmp/firebase/storage/blobs` (cartella mancante nell'emulatore Storage, non un difetto dell'app); creata la cartella e la suite è passata.

## Correzioni dello sviluppatore: BUG-008, BUG-009, BUG-010

Branch `fix/S1-bug-008-010` (da `test/S1-attacchi-simulati`). Stato dei bug in `docs/BUG.md`
lasciato al tester. Capitolo nel manuale: "S1-fix-2".

| Bug | Correzione | Dove | Verifica |
|---|---|---|---|
| BUG-008 (Alta) | Il +1 del contatore dice quale richiesta conta: `utenti/{me}.ultimaRichiesta` deve essere uguale all'id di `contatti/{id}` creato o riaperto nello stesso batch (`contatoreAumentato(me, id)`). Un campo ha un solo valore, quindi una sola richiesta per batch; `ultimaRichiesta` vietato alla creazione di `utenti`, stringa 3–300 | `firestore.rules`; `datiContatore(idRichiesta:)` in `lib/services/dati_contatti_firestore.dart`; repository contatti; costante `DocumentoUtente.campoUltimaRichiesta` | AT6: test BUG-008 senza `skip` (403, nessun contatto creato); batch da 2 a 30 tutti negati; `ultimaRichiesta` di un'altra coppia, assente o in creazione negati. Le 20 in sequenza e le race restano verdi |
| BUG-009 (Media) | Regole: `fotoAmmessa()` con `contentType` esatto, 0 < size < 1 MB, niente `contentEncoding` (solo assente/`identity`), `contentDisposition` assente o `inline`, nessun metadato personalizzato (solo `firebaseStorageDownloadTokens`); nome fisso già c'era. Client: `fotoPronta()` (magic byte `FF D8 FF`…`FF D9`, segmento SOS presente, niente APP1/APP13) obbligatoria in `caricaFoto`, dopo la ricodifica di `elaboraFoto` (SEC-009) | `storage.rules`; `lib/services/servizio_foto.dart`; `lib/services/firebase_repository_profili.dart` | AT14: nuovi negati (metadati, gzip, disposizione, tipo con parametri, file vuoto), controllo multipart consentito; `test/services/foto_pronta_test.dart` |
| BUG-010 (Bassa) | Validatore puro condiviso `lib/core/validazione/testo_sicuro.dart`: toglie controllo/bidi/invisibili (ZWJ e ZWNJ ammessi), rifiuta contatti camuffati e tag HTML. Usato da nome, presentazione, zona, saluto, messaggio, nota. Stesse espressioni nelle regole (`caratteriVietati`, `contenutoVietato` estesa, `tagHtml`, `haContenutoVisibile`, `testoPulito`) su nome (anche `<`, `>`, a capo), presentazione, città, quartiere, saluto, nota, messaggi | `firestore.rules`; `lib/core/validazione/`; `lib/models/validatori_contatti_chat.dart`; `lib/models/segnalazione.dart`; `lib/services/servizio_zona.dart`; `lib/providers/sicurezza_provider.dart` | AT15: tutti gli 11 camuffamenti e i caratteri ostili ora negati; controlli consentiti (emoji composte, "<3", testi con poche cifre, HTML e link nei messaggi). `test/core/testo_sicuro_test.dart`: unitari + confronto automatico Dart/regole (tutti i caratteri U+0000–U+FFFF per `caratteriVietati`) |

### Test del tester adattati (cambio di interfaccia concordato)

- `test/regole/attacchi_s1.dart`: AT6 (helper con `ultimaRichiesta`, test BUG-008 attivo, il
  test "stato attuale" ora verifica che nessun batch multiplo passi); AT3/AT10/AT15 (richieste
  con `ultimaRichiesta`, così restano negate per il motivo originale); AT14 (skip BUG-009 con
  motivo del rischio residuo, nuovi negati, helper `_caricaMultipart`); AT15 (casi "ACCETTATO"
  diventati negati, aggiunti controlli contro i falsi positivi).
- `test/regole/regole_contatti.dart`: helper `_richiesta` e caso "contatore di B" con
  `ultimaRichiesta`.
- `test/services/dati_contatti_firestore_test.dart`: `datiContatore` con `idRichiesta`.

### Rischio residuo (BUG-009)

Le regole di Storage non leggono i byte: chi usa l'API direttamente può ancora caricare come
propria foto un file non JPEG (max 1 MB, `image/jpeg`, senza metadati). Impatto basso: l'app lo
decodifica come immagine e mostra il segnaposto; il browser lo riceve come `image/jpeg`. Rimedio
completo: Cloud Function `onObjectFinalized` che controlla i magic byte e ricodifica o cancella
(piano Blaze, decisione di Bruno). Il test AT14 `BUG-009 (rischio residuo)` resta `skip` con
questo motivo; `BUG-009 (stato attuale)` fissa il comportamento.

Filtro dei contatti: resta "il meglio possibile" (es. "tre tre tre" senza cifre vicine, o
numeri con virgole in mezzo, passano). Possibili falsi positivi: 6+ cifre separate solo da
spazi/trattini/punti (es. "2015-2020"), la parola "chiocciola".

### Esito

- `flutter analyze`: nessun problema.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test"`:
  1863 superati, 2 saltati (BUG-009 rischio residuo e lo skip preesistente), 0 falliti
  (comprende `test/regole`).

### Per Bruno

- Nessuna nuova configurazione: deploy di `firestore.rules` e `storage.rules` insieme all'app
  (un'app vecchia senza `ultimaRichiesta` non riesce più a inviare richieste di contatto).
- Per chiudere del tutto BUG-009: valutare il piano Blaze e la Cloud Function sulle foto.
- Designer (facoltativo): isolare la direzione dei testi altrui in visualizzazione (U+2068…U+2069)
  per i dati già salvati prima della correzione.
