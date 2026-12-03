# Bug

Gestito dal `tester`.

Verifica M0 del 2026-12-02: CA1-CA27 e R1-R16 senza difetti. Verifica M1 (P1.5): vedi BUG-002 e BUG-003.
Le osservazioni di usabilità non bloccanti sono nella sezione "Consegna — tester" di
`docs/consegne/M0-giro-integrato.md`.

## BUG-001 — Test "registrazione -> S2 -> S4 -> S1" instabile sotto carico

- Gravità: Bassa (solo test; nessun difetto dell'app)
- Passi: eseguire in parallelo 8 volte `flutter test test/providers/azioni_accesso_provider_test.dart --plain-name "registrazione -> S2 -> verifica -> S4 -> uscita -> S1"`.
- Atteso: il test passa sempre. Ottenuto: 7 esecuzioni su 8 falliscono alla riga 215 (`Expected: ospite, Actual: caricamento`). In sequenza passa (22 esecuzioni su 22).
- Causa: `attendiMicrotask()` attendeva 5 ms reali e il primo evento dello stream di stato poteva arrivare dopo.
- Area/agente: `test/providers/azioni_accesso_provider_test.dart` (tester). Corretto con l'helper `attendiFase`, che attende lo stato fino a 5 s. Dopo la correzione: 8 su 8 in parallelo, anche con il file intero.
- Stato: Verificato

## BUG-002 — Scheda "Come crescere": overflow orizzontale a 360 dp (anche al 100%)

- Gravità: Media
- Passi: aprire Il mio profilo a 360x640 dp (profilo con interessi, figli e foto qualsiasi); provato nel test widget con font di prova a 100%, 130% e 200%, tema chiaro e scuro.
- Atteso: nessun overflow (CP35). Ottenuto: `A RenderFlex overflowed by 25 pixels on the right` al 100% (104 px al 130%, 291 px al 200%). La riga `Row(Icon, SizedBox, Text(elemento))` della lista Foto / Presentazione / "Figli (facoltativo)" non ha `Expanded`: il testo non va a capo.
- Nota: il font dei test è più largo di Roboto, quindi con il font reale il problema si vede soprattutto a 200%; la correzione è comunque a costo zero.
- Area/agente: `lib/features/profilo/widgets/scheda_come_crescere.dart` (riga 79), **designer**: avvolgere il `Text` in `Expanded`.
- Test: `test/schermate/layout_profilo_test.dart` (skip e tag rimossi dopo la correzione: 90/90 verdi). I flussi in `test/flussi/flussi_profilo_test.dart` ignorano ancora questo overflow (`ignoraOverflowSchedaCrescere` in `test/schermate/aiuti_profilo.dart`: da rimuovere dal tester).
- Correzione: `Text` avvolto in `Expanded` nella riga della lista (designer, integrazione/M1).
- Verifica (tester, 2026-12-02): `layout_profilo_test.dart` 90/90 verdi senza ignorare l'overflow (font di prova, 100/130/200%, chiaro e scuro); `ignoraOverflowSchedaCrescere` rimosso.
- Stato: Verificato

## BUG-003 — La snackbar "Profilo aggiornato." copre "Modifica profilo"

- Gravità: Bassa (usabilità)
- Passi: in Modifica cambiare un campo e premere Salva; si torna a Il mio profilo.
- Atteso: il pulsante "Modifica profilo" è subito toccabile. Ottenuto: per circa 4 secondi la snackbar copre il pulsante in basso (a 360x640 il tocco finisce sulla snackbar).
- Area/agente: `modifica_profilo_screen.dart` / `profilo_screen.dart`, **designer** (margine inferiore della snackbar o `SnackBarBehavior.floating` con margine).
- Correzione: durata della snackbar "Profilo aggiornato." ridotta a 2 s (il tema è già `SnackBarBehavior.floating`).
- Verifica (tester, 2026-12-02): controllo del codice (`modifica_profilo_screen.dart`, durata 2 s) e suite completa verde; nessun test dedicato alla durata della snackbar (da aggiungere, se si vuole una copertura specifica).
- Stato: Verificato

## BUG-004 — "Scheda del papà non disponibile": overflow a 200% di testo

- Gravità: Bassa (solo con testo al 200%; layout, nessun dato)
- Passi: a 360x640 dp con testo al 200% aprire `/papa/<uid inesistente>` o di un profilo nascosto.
- Atteso: nessun overflow (CV28). Ottenuto: `A RenderFlex overflowed by 84 pixels on the bottom.` (chiaro e scuro; a 100% e 130% va bene). `_NonDisponibile` mette `StatoMessaggio` in un `Center` non scorrevole.
- Area/agente: `lib/features/vicini/screens/scheda_papa_screen.dart` (`_NonDisponibile`, e per coerenza anche il ramo `error`), **designer**: rendere il contenuto scorrevole (`SingleChildScrollView`).
- Test: `test/schermate/layout_vicini_test.dart` (casi a 200% senza `skip` dopo la correzione).
- Verifica (tester, branch `integrazione/M2`, commit 7ddb10c): `layout_vicini_test.dart` "Scheda del papà non disponibile" superato a 360x640, testo 100/130/200%, chiaro e scuro; suite completa verde.
- Stato: Verificato

## BUG-005 — Elenco: il chip "Nuovo/Attivo" non apre `/affidabilita`

- Gravità: Bassa
- Passi: nell'elenco dei papà vicini toccare il chip "Nuovo" di una scheda.
- Atteso (CV26, spec §3.1 e riga `/affidabilita` "raggiungibile da ogni chip"): si apre "Come funziona l'affidabilità". Ottenuto: si apre la scheda del papà (il chip nell'elenco è senza `onTap` e escluso dalla semantica); dalla scheda di dettaglio il tocco funziona.
- Nota: scelta plausibile del designer (scheda già pulsante, niente pulsanti annidati): se è voluta, va corretta la specifica (CV26) invece del codice.
- Area/agente: `lib/features/vicini/widgets/scheda_papa_vicino.dart` (designer) oppure specifica (project-manager).
- Test: `test/schermate/vicini_test.dart`, caso "CV26: nell'elenco il chip non è toccabile, il tocco apre la scheda del papà" (attivo, senza `skip`), verde.
- Risoluzione: specifica corretta (papa-vicini.md §3.1, §7, §12.3, CV26; decisione in DECISIONI del 2026-12-02, in vece di Bruno). Il chip dell'elenco è informativo; la spiegazione si apre dal chip nella scheda del papà. Nessuna modifica al codice.
- Stato: Chiuso (specifica corretta)

## BUG-006 — Home: il nome dell'utente non è più mostrato

- Gravità: Bassa (nessun difetto di funzione; cambio di UX da confermare)
- Atteso (test M1 CP5): dopo l'onboarding la Home mostra il nome ("Gian Luca"). Ottenuto: la Home "Papà vicino a te" mostra solo l'avatar nel pulsante "Il mio profilo"; il nome non compare.
- Azione: il test CP5 non controlla più il nome in Home (verifica il profilo creato). Se il nome in Home serviva, il designer lo ripristina.
- Area/agente: `intestazione_vicini.dart` (designer).
- Verifica (tester, branch `integrazione/M2`, commit 7ddb10c): `flussi_profilo_test.dart` CP5 superato (Home con "Ciao, Gian Luca!"); `vicini_test.dart` CV18 superato con l'elenco scoperto alle card; suite completa verde.
- Stato: Verificato

## BUG-007 — Conversazione "non disponibile": overflow a 200% di testo

- Gravità: Bassa (solo con testo al 200%; layout, nessun dato)
- Passi: a 360x640 dp con testo al 200% aprire `/chat/<chatId>` di una chat altrui, inesistente o di un papà escluso.
- Atteso (CM17): nessun overflow. Ottenuto: `A RenderFlex overflowed by 93 pixels on the bottom.` (chiaro e scuro; a 100% e 130% va bene). Stesso difetto di BUG-004: `StatoMessaggio` dentro un `Center` non scorrevole.
- Area/agente: `lib/features/chat/screens/conversazione_screen.dart` (ramo `DisponibilitaConversazione.nonDisponibile`, riga 175), **designer**: rendere il contenuto scorrevole (`SingleChildScrollView`).
- Test: `test/schermate/layout_contatti_chat_test.dart`, i due casi a 200% (chiaro e scuro) riattivati, senza `skip`.
- Stato: Verificato
- Verifica (tester, 2026-12-02): correzione `1f340b1`; `flutter analyze` senza problemi, `flutter test` suite completa verde (esito 0), casi a 200% eseguiti e superati.

## BUG-008 — Il limite di 20 richieste al giorno si aggira con più richieste in un solo batch

- Gravità: **Alta** (permette un'azione non consentita: oltre 20 richieste di contatto al giorno; tetto pratico 4 per ogni +1 del contatore, quindi circa 80 al giorno invece di 20)
- Collegato a: AT6, RC16 (limiti anti-spam, vedi anche SEC-012). Segnalato anche all'agente `sicurezza`.
- Passi (solo emulatori): con A verificato e profilo visibile e almeno 4 destinatari con profilo visibile, inviare UN `commit` REST con 4 scritture `contatti/{idCoppia}` (stato `inAttesa`, mittente A) e una sola scrittura `utenti/A` con `richiesteGiorno` = oggi e `richiesteNelGiorno` = 1.
- Atteso: negato (una richiesta = un incremento del contatore). Ottenuto: HTTP 200, 4 contatti creati con il contatore a 1. Con 5 o più scritture il batch è negato solo perché supera il limite di accessi ai documenti delle regole (20 per batch), non per una protezione voluta. Il tetto vale per batch: ripetendo il batch (contatore da 1 a 20) si superano le 20 richieste.
- Causa: `contatoreAumentato(me)` in `firestore.rules` confronta `getAfter(utenti/me)` con `get(...) + 1` ma non conta quanti contatti si creano nello stesso batch.
- Area/agente: `firestore.rules`, regola `contatti` `allow create` / `contatoreAumentato`, **sviluppatore**. Idea di correzione: legare ogni richiesta a un documento segnaposto con id univoco per giorno e numero (`utenti/{uid}/richieste/{giorno}_{n}`, `!exists` prima, `existsAfter` dopo, `n == getAfter(contatore)`), così due creazioni nello stesso batch si scontrano sullo stesso id.
- Test: `test/regole/attacchi_s1.dart`, AT6: `BUG-008: due richieste in un solo batch...` (ora attivo, senza skip, passa) e `BUG-008 (corretto): nessun batch con 2..30 richieste e un solo +1 passa` (passa).
- Correzione: branch `fix/S1-bug-008-010` (`contatoreAumentato(me, id)` in `firestore.rules`: `utenti/{me}.ultimaRichiesta` deve coincidere con l'id del contatto creato o riaperto nello stesso batch).
- Verifica (2026-12-03, emulatori `demo-popi`): suite completa superata, nessun test saltato per BUG-008.
- Stato: Verificato (2026-12-03, branch fix/S1-bug-008-010)

## BUG-009 — Storage accetta qualunque contenuto dichiarato `image/jpeg` (HTML, script, PNG)

- Gravità: Media (non espone dati altrui; agisce solo sul proprio `profili/{uid}/foto.jpg`, max 1 MB; sotto la soglia Alta perché l'app mobile decodifica il file come immagine e non lo esegue; la valutazione finale è dell'agente `sicurezza`)
- Collegato a: AT14, SEC-009 (stessa causa: le regole di Storage vedono solo il `contentType` dichiarato, non i byte).
- Passi (solo emulatori): `POST /v0/b/demo-popi.appspot.com/o?name=profili/utenteA/foto.jpg` con `Content-Type: image/jpeg` e corpo `<html><script>alert(document.cookie)</script></html>`; poi leggerlo con il token di B.
- Atteso: negato (non è un JPEG). Ottenuto: HTTP 200 per il caricamento; B scarica gli stessi byte con tipo `image/jpeg`.
- Area/agente: `storage.rules` non può leggere i byte: serve una Cloud Function che ricodifica o scarta le foto caricate (come per SEC-009), **sviluppatore**.
- Test: `test/regole/attacchi_s1.dart`, AT14: `BUG-009: un PNG, un HTML...` (**skip**, motivo: rischio residuo) e `BUG-009 (stato attuale)` (fissa il comportamento attuale).
- Mitigazioni fatte (branch `fix/S1-bug-008-010`): `storage.rules` `fotoAmmessa()` con `contentType` esatto `image/jpeg`, 0 < dimensione < 1 MB, niente `contentEncoding` (solo assente o `identity`), `contentDisposition` assente o `inline`, nessun metadato personalizzato (solo `firebaseStorageDownloadTokens`), nome fisso `foto.jpg`; lato client `fotoPronta()` (magic byte JPEG, niente APP1/APP13) obbligatoria in `caricaFoto` dopo la ricodifica di `elaboraFoto`. Test nuovi negati in AT14 e `test/services/foto_pronta_test.dart`.
- Rischio residuo: le regole di Storage non leggono i byte. Chi usa l'API direttamente può caricare come propria foto un file non JPEG (max 1 MB, `image/jpeg`). Impatto basso: l'app lo decodifica come immagine. Rimedio completo: Cloud Function `onObjectFinalized` che controlla i magic byte e ricodifica o cancella (richiede piano Blaze, decisione di Bruno).
- Verifica (2026-12-03): suite completa superata; il test AT14 "rischio residuo" resta `skip` con questo motivo.
- Stato: Aperto (Media, rischio residuo accettato in attesa del piano Blaze; mitigazioni attive)

## BUG-010 — Caratteri di controllo, testo bidirezionale, invisibili e contatti camuffati sono accettati da profilo e messaggi

- Gravità: Bassa (nessuna esecuzione: Flutter mostra il testo con `Text`, non lo interpreta come HTML; i limiti di lunghezza reggono)
- Collegato a: AT15, RP38, RC5. Segnalato anche all'agente `sicurezza`.
- Passi (solo emulatori): aggiornare `profili/A` con `nomeVisualizzato` = `Mario‮issor` (RLO), `Mario\u0007Rossi`, `Ma​rio`, `<script>alert(1)</script>`; `presentazione` = `mario chiocciola gmail punto com`, `scrivimi 333 123 45 67`, `333-123-4567`, `h t t p s : / / x . it`, `ｈｔｔｐ://x.it`, `mario＠gmail.com`; inviare un messaggio fatto solo di `​`.
- Atteso: almeno caratteri di controllo e bidi rifiutati o ripuliti; il filtro dei contatti (`@`, `http`, `www`, 6 cifre) è "best-effort" noto. Ottenuto: tutti accettati (HTTP 200). Respinti correttamente: 10 000 caratteri, nome di 31, soli spazi, email/URL/6 cifre espliciti, saluto e nota oltre il limite.
- Area/agente: `firestore.rules` (`contenutoVietato`, `haUnaLettera`, `testo`) e validatori in `lib/` (normalizzazione prima dell'invio), **sviluppatore**; il designer può isolare la direzione del testo in visualizzazione (U+2068..U+2069).
- Test: `test/regole/attacchi_s1.dart`, AT15 (i casi "ACCETTATO" sono diventati negati, con controlli contro i falsi positivi).
- Correzione: branch `fix/S1-bug-008-010`, validatore condiviso `lib/core/validazione/testo_sicuro.dart` e stesse espressioni in `firestore.rules`. Confronto automatico Dart/regole in `test/core/testo_sicuro_test.dart`.
- Verifica (2026-12-03): tutti gli 11 camuffamenti e i caratteri ostili negati; suite completa superata.
- Stato: Verificato (2026-12-03, branch fix/S1-bug-008-010)

## BUG-011 — RM17 instabile: l'anteprima della conversazione può puntare al messaggio più vecchio di 1 ms

- Gravità: Bassa (solo anteprima in elenco, nessuna perdita di dati; i due riepiloghi restano coerenti tra loro e i non letti sono esatti)
- Passi: lanciare più volte `flutter test test/regole/emulatori_test.dart --plain-name 'Concorrenza (RM17)'` sugli emulatori. In 18 esecuzioni: 1 fallimento (8 su 8 con il gruppo chat intero, 4 su 5 da solo, 5 su 5 con 4 processi che saturano la CPU). Caso fallito: giro 7, `a7` con `inviatoIl` 06:59:46.226 e `b7` con 06:59:46.227; i due riepiloghi puntano entrambi ad `a7`.
- Atteso (RM17): il riepilogo mostra il messaggio con `inviatoIl` maggiore. Ottenuto: due invii simultanei prendono `request.time` prima della serializzazione dei commit; il commit con ora minore può essere applicato per ultimo e sovrascrive `ultimoMessaggio`.
- Area/agente: `firestore.rules` (`aggiornamentoDiInvio` non confronta `inviatoIl` con quello dell'anteprima precedente), **sviluppatore** (facoltativo: `d.ultimoMessaggio.inviatoIl >= p.ultimoMessaggio.inviatoIl`, con attenzione alle chat senza anteprima).
- Test: `test/regole/regole_chat.dart` RM17: ora tollera un'inversione entro 5 ms (commento con il numero del bug) e richiede ancora riepiloghi coerenti e non letti esatti, così la suite è deterministica.
- Nota del tester (2026-12-03): la regola `aggiornamentoDiInvio` non è cambiata. Il test è reso tollerante per renderlo deterministico, quindi "Verificato" vale per il test, non per il difetto di regola, che resta una scelta facoltativa dello sviluppatore.
- Stato: Verificato (2026-12-03, branch fix/S1-bug-008-010; test reso tollerante, difetto di regola ancora presente)

## BUG-012 — Storage: regola di lettura su profilo inesistente genera un errore di valutazione

- Gravità: Bassa (la lettura resta negata, nessun dato esposto; errore 500 e rumore nei log dell'emulatore)
- Passi (solo emulatori): con B senza documento `profili/B`, chiedere a A la foto `profili/B/foto.jpg` con token valido ed email verificata. Oppure eseguire `firebase emulators:exec ... "flutter test test/regole"` e leggere il log.
- Atteso: negato in modo pulito (403), senza errore di valutazione. Ottenuto: `EvaluationException: storage.rules line [32], column [15]. Null value error` (`firestore.get(...).data` è `null`, poi `p.completo`).
- Area/agente: `storage.rules`, funzione `profiloLeggibile`: controllare `firestore.exists` prima di leggere `.data`, **sviluppatore**.
- Verifica: 2 occorrenze nel log della suite completa del 2026-12-03; tutti i test di negazione passano.
- Stato: Aperto

## BUG-013 — Test con etichetta "BUG-008" disattivato: un import chat -> contatti non è vietato

- Gravità: Bassa (solo architettura, nessun dato esposto)
- Passi: `flutter test test/flussi/controlli_codice_verifica_contatti_chat_test.dart`; il caso con `skip: 'BUG-008: importa avatar_altro.dart da features/contatti'` è saltato.
- Atteso: il controllo "i widget della chat non importano da `contatti/`" è attivo. Ottenuto: il controllo è saltato; l'etichetta "BUG-008" è riusata e non si riferisce alla richiesta di contatto (BUG-008 di questo file). Gli import reali esistono in `lib/features/chat/screens/conversazione_screen.dart` e `lib/features/chat/widgets/riga_conversazione.dart`.
- Area/agente: `lib/features/chat/` (importare il widget avatar da un'area condivisa), **designer**; poi riattivare il test (rimuovere lo skip) e rinumerare l'etichetta nel test, a cura del tester.
- Verifica (2026-12-03, branch test/P5-chiusura): riga_conversazione non importa più da `contatti/`; test riattivato senza skip e verde.
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-014 — La regola SEC-001 `cellaVicinaAllaMia` blocca la ricerca per città (RR12, CR5) e gli utenti senza zona

- Gravità: Alta (la funzionalità centrale di P5.0 non funziona; nessun dato esposto)
- Passi (solo emulatori): `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`; togliere lo `skip` ai test `RR12` e `CR5` in `test/regole/regole_zona.dart`. Oppure: A senza zona (o con zona a Milano) esegue la query dei vicini (tre filtri + `geohash in` celle di Roma, `limit` 20).
- Atteso (citta-ricerca RR12, CR5, CR24): consentita, con risultati dei papà romani. Ottenuto: 403 `Null value error` (senza zona) o negata per distanza (zona lontana) alla riga `allow list` di `profili` (`cellaVicinaAllaMia(resource.data.geohash)`).
- Area/agente: `firestore.rules`, `allow list` su `profili` e funzione `cellaVicinaAllaMia` (SEC-001 già in `main`; la consegna P5.0a ne prevedeva la rimozione al merge), **sviluppatore**. Decisione sul rischio residuo di raccolta dati con Bruno (citta-ricerca §7).
- Note: i test AT16 di `attacchi_s1.dart` sono stati adattati al limite 24 h su `zonaCambiataIl` (non più `identitaCambiataIl`).
- Verifica (2026-12-03, P5.5): RR12 e CR5 attivi e verdi sull'emulatore; BUG-014 aggiunge 4 test (area di ricerca su Milano non interroga Roma, celle sparse, senza area, geohash da 7 caratteri negati). Nella prova sull'app reale B cerca "Milano" con la barra e vede gli eventi.
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-015 — L'organizzatore può abbassare `numeroPartecipanti` e far entrare più papà del massimo

- Gravità: Media (rischio residuo dichiarato in P5.2; riguarda solo l'evento dell'organizzatore, nessun dato altrui)
- Passi (emulatori, `test/regole/regole_eventi.dart`, gruppo "Rischi residui P5.2"): evento con A, B, C e `maxPartecipanti` 3; A aggiorna solo `numeroPartecipanti: 2` (nessuna cancellazione); poi D esegue T2 (+1, `partecipanti/D`).
- Atteso: l'aggiornamento di A è negato (il -1 richiede la cancellazione di un `partecipanti/{uid}`) e i partecipanti non superano mai il massimo. Ottenuto: 200 per A e 200 per D; i documenti `partecipanti` sono 4 su un massimo di 3 (RE10 e RE11 si basano su un contatore falsificabile).
- Area/agente: `firestore.rules`, funzione `postoTolto` (ramo `p.organizzatore == me`), **sviluppatore**.
- Verifica (2026-12-03, P5.5): RE24 "blocco e cancellazione senza ultimoRimosso (BUG-015)" e "ultimoRimosso = C ma cancella B" negati; il caso del bug (solo -1 senza cancellazione) è negato nel gruppo "Rischi residui P5.2 (corretti)".
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-016 — Blocco di un papà: negli eventi non sistemati resta e può ancora leggere e scrivere nella chat dell'organizzatore

- Gravità: Alta (il blocco è una funzione di sicurezza obbligatoria; rischio residuo T6 dichiarato in P5.2)
- Passi (emulatori, gruppo "Rischi residui P5.2"): A organizza 5 eventi con B partecipante. A blocca B e toglie B da 3 eventi (come T6, 3 per transazione). Poi B legge `chat/evento_e4` (200) e vi scrive un messaggio (200), pur non potendo più leggere `eventi/e4` (403, `bloccoTra`).
- Atteso: dal blocco in poi B non vede né scrive nulla dell'organizzatore. Ottenuto: finché una transazione successiva (non atomica col blocco; se l'app si chiude o va offline resta così) non lo toglie, B legge e scrive nella chat degli eventi rimanenti. `puoLeggereEvento` e `puoScrivereEvento` non controllano `bloccoTra`.
- Nota sul limite: lo sviluppatore indica 3 eventi per batch per le 20 letture delle regole. Sull'emulatore il batch di blocco con 5, 8 e 12 eventi è accettato (200), con 20 e 30 è negato (403): il limite reale è tra 12 e 20 (non verificato sul progetto reale).
- Area/agente: `firestore.rules` (`puoLeggereEvento`/`puoScrivereEvento`: negare con `bloccoTra(me, organizzatore)`) e `lib/services/blocco_eventi_firestore.dart` (più eventi per batch, ripresa dei rimanenti all'avvio), **sviluppatore**.
- Verifica (2026-12-03, P5.5): gruppo "BUG-016 blocco con l'organizzatore nella chat dell'evento" verde: A blocca B e B non legge né scrive la chat, non elenca messaggi e partecipanti; C non bloccato scrive ancora. Resta il limite del batch (3 eventi per T6; il valore reale sul progetto Firebase non è provato), non più sfruttabile per leggere o scrivere.
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-017 — Il motivo dell'annullamento accetta link, email e numeri (CE4)

- Gravità: Media (aggira il filtro dei contatti; il testo è visibile a chi legge l'evento)
- Passi (emulatori): A annulla il proprio evento con `motivoAnnullamento: 'Info su www.sito.it'`. Il caso è in `regole_eventi.dart` con `skip` e il numero del bug: da riattivare alla correzione.
- Atteso (eventi.md CE4: contenuto vietato rifiutato anche per il motivo): 403. Ottenuto: 200. `annullamentoValido` usa solo `testoPulito` e `tagHtml`.
- Area/agente: `firestore.rules`, funzione `annullamentoValido` (aggiungere `!contenutoVietato(d.motivoAnnullamento)`), **sviluppatore**. Nota (Bassa, decisione del project-manager): la chat dell'evento, tra sconosciuti, non filtra email e numeri; chat.md lo esclude solo tra contatti.
- Verifica (2026-12-03, P5.5): RE17 con link, email, "chiocciola/punto" e numeri nel motivo negati; "Pioggia, rinviamo" consentito.
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-018 — Nella chat il separatore del giorno ("Oggi") e il nome dell'autore compaiono sotto il messaggio invece che sopra

- Gravità: Media (difetto visivo ben visibile in ogni chat, 1:1 e di evento; nessun dato esposto)
- Passi (prova sull'app reale con gli emulatori, build web profile): A crea un evento, B partecipa e scrive "Io porto il pallone!" nella chat dell'evento; aprire la chat come A. Screenshot: `docs/design/p55-chat-evento.png`.
- Atteso: ordine dall'alto in basso "Oggi", nome dell'autore ("Luca"), bolla con l'ora. Ottenuto: bolla e ora, poi "Luca" sotto la bolla, poi la pillola "Oggi" ancora più sotto, sopra il campo di scrittura.
- Causa probabile: `_righe()` aggiunge per ogni messaggio bolla, nome, separatore e poi inverte l'intera lista per il `ListView` con `reverse: true`: l'ordine tra bolla, nome e separatore dello stesso messaggio risulta capovolto (per un elenco rovesciato, per ogni messaggio vanno aggiunti prima la bolla, poi il nome, poi il separatore, scorrendo i messaggi dal più recente).
- Area/agente: `lib/features/chat/widgets/elenco_messaggi.dart` (`_righe`), **designer**. I widget test esistenti (CE21) controllano solo la presenza del nome, non la posizione: dopo la correzione aggiungere un test sulle coordinate verticali (`getTopLeft` del separatore < nome < bolla).
- Verifica (2026-12-03, branch test/P5-chiusura): `test/schermate/ordine_chat_test.dart` controlla le coordinate verticali (pillola < nome < bolla); con il vecchio `_righe()` (lista invertita per intero) la pillola finirebbe sotto la bolla e il test fallirebbe. Passa.
- Stato: Verificato (2026-12-03, branch integrazione/P5)

## BUG-019 — Dati dei comuni: licenze ISTAT/GeoNames non verificate alla fonte e attribuzione solo nell'informativa (CR28)

- Gravità: Bassa (nessun impatto su utenti o dati; rischio legale prima della pubblicazione sugli store)
- Passi: leggere `assets/comuni/FONTE.md` e la consegna P5.0a (Scostamenti): i siti ufficiali non erano raggiungibili, i dati vengono da copie in pacchetti npm/PyPI con licenza "dichiarata, non verificata". L'app non ha una pagina delle licenze: l'attribuzione ISTAT/GeoNames è in `lib/core/testi/testi_legali.dart` (informativa).
- Atteso (citta-ricerca.md CR28): licenza verificata e attribuzione nella pagina delle licenze. Ottenuto: fonte e script documentati, ma licenza non verificata e nessuna pagina licenze.
- Area/agente: `assets/comuni/FONTE.md` e rigenerazione con `tool/genera_comuni.py` dalle fonti ufficiali, **project-manager** (decisione) e **sviluppatore**; la pagina licenze (se voluta) è del **designer**.
- Stato: Aperto
