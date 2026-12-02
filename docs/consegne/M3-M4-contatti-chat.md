# Consegne — M3 Contatti e sicurezza + M4 Chat 1:1

Specifiche: [contatti.md](../specifiche/contatti.md) (CC1–CC17, RC1–RC22) ·
[sicurezza.md](../specifiche/sicurezza.md) (CS1–CS15, RB1–RB9, RG1–RG10) ·
[chat.md](../specifiche/chat.md) (CM1–CM18, RM1–RM17).
Modello dati comune: [modello-dati.md](../specifiche/modello-dati.md) §5 (aggiornato).

## Come si lavora in questo ciclo

- **Un solo ciclo per M3 e M4** (richiesta di Bruno: "una chat tra utenti"; la chat richiede i
  contatti). Branch di integrazione: `integrazione/M3-M4`, creato da `integrazione/M2` (M0–M2
  completi, non ancora su `main`: impilamento autorizzato dal project-manager, piano §1.3).
- Ogni agente lavora su un proprio branch creato da `integrazione/M3-M4` (nomi sotto), in
  sequenza; chi coordina unisce il branch in `integrazione/M3-M4` prima del passo successivo.
  Nessun push né PR da parte degli agenti: li apre chi coordina. **Mai merge su `main`.**
- **Piano Spark: nessuna Cloud Function** e nessuna spesa. `functions/` non si crea.
- Ogni agente aggiunge in fondo a questo file la propria sezione "Consegna — <agente> (<passo>)"
  con il formato di [M2-papa-vicini.md](M2-papa-vicini.md): file creati o modificati, contratti
  per il passo successivo, esito reale dei comandi, cosa non ha potuto verificare, richieste.
- Modello consigliato secondo [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) §8; escalation al modello
  superiore solo per il pezzo fallito due volte o per un problema di sicurezza/privacy.

| Passo | Agente | Modello | Branch | Prereq. |
|---|---|---|---|---|
| P3.1 + P4.1 | project-manager | opus | `integrazione/M3-M4` | Fatto (queste specifiche) |
| P3.2 + P4.2 | sviluppatore | **opus** | `feature/P3.2-P4.2-contatti-chat-backend` | P3.1, P4.1 |
| P3.3 + P4.3 | tester | sonnet (opus se fallisce due volte un caso di regole) | `test/P3.3-P4.3-regole-contatti-chat` | P3.2 + P4.2 unito |
| P3.4 + P4.4 | designer | sonnet | `design/P3.4-P4.4-contatti-chat-schermate` | P3.2 + P4.2 unito (in parallelo a P3.3) |
| P3.5 + P4.5 | tester | sonnet | `test/P3.5-P4.5-verifica-contatti-chat` | P3.3 + P4.3 e P3.4 + P4.4 uniti |
| P3.6 + P4.6 | project-manager | haiku | `integrazione/M3-M4` | P3.5 + P4.5 e correzioni Alte |

---

## 1. Sviluppatore — P3.2 + P4.2 (backend contatti, sicurezza e chat) · modello **opus**

Motivo del modello: regole Firestore con batch, `getAfter`, transizioni di stato, blocchi e
privacy (piano §8). Prima i contatti e la sicurezza (P3.2), poi la chat (P4.2), nella stessa
sessione e sullo stesso branch; commit separati per passo.

### Passi
1. **Modelli e funzioni pure** (`lib/models/`): `idCoppia(a, b)`; `RelazioneContatto` e lo stato
   visto da me (contatti §2); `puoRiaprire(documento, me, ora)` (contatti §4.3); `Blocco`;
   `Segnalazione` con `MotivoSegnalazione`; `Chat`, `Messaggio` (stato locale
   `inInvio`/`inviato`/`nonInviato`), `RiepilogoConversazione`; validatori puri di saluto (stessa
   logica di `contenutoVietato`), nota della segnalazione e testo del messaggio.
2. **Costanti**: `costanti_contatti.dart` (contatti §7), motivi di segnalazione (sicurezza §5.2),
   `costanti_chat.dart` (chat §7). Gli stessi numeri nelle regole, con il commento "se ne cambi uno,
   cambialo in entrambi i posti".
3. **`DocumentoUtente`**: campi facoltativi `richiesteGiorno`, `richiesteNelGiorno` (contatti §5.2).
4. **Servizi** (`lib/services/`): `RepositoryContatti` (T1–T5 con il batch del contatore; T2 con
   la preparazione della chat, chat §4.1), `RepositorySicurezza` (batch del blocco con chiusura del
   contatto, sblocco, segnalazioni), `RepositoryChat` generico su `chatId` con strategia
   `RiepilogoDiretta` (chat §4.2, §6). Interfacce + implementazioni Firestore; errori come codici
   (`EccezioneContatti`, `EccezioneSicurezza`, `EccezioneChat`). Azioni su contatti e blocchi con
   attesa massima di 10 s e senza coda offline; messaggi con la coda di Firestore.
5. **Provider** (`lib/providers/`): quelli elencati in contatti §6, sicurezza §6, chat §7.
   `uidEsclusiProvider` **reale** (sicurezza §5.3) al posto di quello di M2, con rifiltro in memoria
   dell'elenco vicini (CS4). `totaleDaLeggereProvider` per la barra.
6. **Regole** `firestore.rules`: `contatti` (RC1–RC22), campi di `utenti` (§5.2 di contatti,
   RC16–RC17), `get` di `profili` (sicurezza §9, RB8, RC21–RC22), `blocchi` (RB1–RB7),
   `segnalazioni` (RG1–RG10), `chat`, `messaggi`, `utenti/{uid}/conversazioni` (RM1–RM17) con le
   funzioni `puoLeggereChat`/`puoScrivereChat`. `storage.rules`: foto con i blocchi (RB9).
   Controllare il limite di accessi a documenti (10 per operazione, 20 per batch).
7. **Indici** `firestore.indexes.json` (contatti §5.1): l'emulatore non li richiede, vanno scritti
   ragionando sulle query.
8. **Percorsi** in `lib/core/router/percorsi.dart`: `messaggi`, `contatti`, `chat` (`/chat/:chatId`),
   `chatDi(chatId)`, `bloccati`. Le GoRoute e la barra di navigazione sono del designer.
9. **Informativa**: versione `2026-12-chat-provvisoria` in `VersioniConsensi` (sicurezza §8.3).
10. **Dati di prova**: `tool/dati_prova_contatti.dart` (contatti §11.1) e
    `tool/dati_prova_chat.dart` (chat §11.1), idempotenti, con gli emulatori accesi.
11. **Finti per designer e tester** in `test/providers/`: `RepositoryContattiFinto`,
    `RepositorySicurezzaFinto`, `RepositoryChatFinto` (con errori programmabili, rete assente,
    ritardi, registro delle scritture).
12. **Test unitari** (`test/models/`, `test/services/`, `test/providers/`): `idCoppia`,
    `puoRiaprire` (CC9), validatori, stato della relazione, unione pagine + ascoltatore senza
    duplicati, stati dei messaggi, `uidEsclusi` in entrambe le direzioni, totale da leggere.
13. **Prova delle regole** sull'emulatore con uno script REST temporaneo fuori dal repository
    (come in M2), compresi RM17 (batch concorrenti) e RB9 (Storage); i test definitivi li scrive il
    tester.
14. **Manuale**: capitolo "P3.2–P4.2 — Contatti, blocchi e chat senza Cloud Functions" in fondo a
    `docs/MANUALE.md` (perché i batch e `getAfter`, come si garantisce il contatore).

### Criterio di fatto
`flutter analyze` pulito; `flutter test` verde; regole provate sull'emulatore con l'esito atteso
per RC, RB, RG, RM; consegna scritta con l'elenco dei provider e degli stati per il designer.

### Prompt di avvio
> Sei lo sviluppatore. Lavora nel worktree di `integrazione/M3-M4` su
> `feature/P3.2-P4.2-contatti-chat-backend`. Leggi CLAUDE.md, poi
> docs/consegne/M3-M4-contatti-chat.md §1 e le specifiche contatti.md, sicurezza.md, chat.md
> (sezioni Dati, Regole, Servizi). Realizza i passi 1–14, prima P3.2 poi P4.2, con commit piccoli.
> Nessuna Cloud Function. Scrivi la sezione "Consegna — sviluppatore (P3.2 + P4.2)" in fondo al
> file di consegna. Niente push.

---

## 2. Tester — P3.3 + P4.3 (test delle regole e dei servizi) · modello sonnet

### Passi
1. `test/regole/regole_contatti.dart`: RC1–RC22 (per le date passate, documenti preparati con
   l'accesso amministrativo dell'emulatore; RC16 con il contatore a 19/20 e il giorno precedente).
2. `test/regole/regole_sicurezza.dart`: RB1–RB8, RG1–RG10; RB9 sulla foto in Storage.
3. `test/regole/regole_chat.dart`: RM1–RM17; RM17 con due batch inviati in parallelo e controllo
   finale dei due riepiloghi.
4. Gruppi registrati in `test/regole/emulatori_test.dart`; le regole precedenti (R, RP, RS, RV)
   restano verdi.
5. Test dei repository con i finti dove serve (errori tradotti, nessuna coda per contatti e
   blocchi).
6. Bug in `docs/BUG.md` (un buco di sicurezza o privacy è almeno di gravità Alta).

### Criterio di fatto
Tutti i casi RC, RB, RG, RM scritti e verdi sugli emulatori, oppure bug registrati; consegna
scritta.

### Prompt di avvio
> Sei il tester. Branch `test/P3.3-P4.3-regole-contatti-chat` da `integrazione/M3-M4` (con il
> backend unito). Leggi CLAUDE.md, la consegna dello sviluppatore in
> docs/consegne/M3-M4-contatti-chat.md e le tabelle delle regole di contatti.md §10,
> sicurezza.md §9, chat.md §10. Scrivi i test di §2, eseguili con
> `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`,
> registra i bug e la tua consegna. Niente push.

---

## 3. Designer — P3.4 + P4.4 (schermate) · modello sonnet

Riferimento visivo: il prototipo nel branch `design/prototipo`, file `prototipo/index.html`,
gruppo "Messaggi (anteprima M3-M4)" (`git show design/prototipo:prototipo/index.html`). Dove
il prototipo differisce, **vince la specifica**: niente voce "Eventi" nella barra fino a M5;
messaggi fino a 1000 caratteri (non 500); riga fissa di Messaggi senza "niente numeri di
telefono"; testi dei dialoghi di blocco e rimozione come in sicurezza §3.1 e contatti §3.5.

### Passi
1. **Barra di navigazione** in basso: "Papà vicini", "Messaggi" (con il numero di
   `totaleDaLeggereProvider`), "Profilo"; GoRoute di `/messaggi`, `/contatti`, `/chat/:chatId`,
   `/bloccati` e consentite con profilo completo nel reindirizzamento (come fatto in M2 per
   `/papa/:uid`).
2. **Scheda del papà**: area azioni per ogni stato di contatti §2 e menu ⋯ (Rimuovi, Segnala,
   Blocca); foglio "Chiedi il contatto" (contatti §3.2); avviso del profilo nascosto.
3. **Messaggi** (`/messaggi`): richieste ricevute in cima (contatti §3.3), conversazioni (chat
   §3.1), stato vuoto.
4. **I miei contatti** (`/contatti`, contatti §3.4) con ritiro e rimozione.
5. **Conversazione** (`/chat/:chatId`, chat §3.2–3.3): bolle, separatori di giorno, pagine verso
   l'alto, "Nuovi messaggi ↓", stati dei messaggi, barra di scrittura e messaggi alternativi.
   Widget **riusabili** in `lib/features/chat/widgets/` senza riferimenti a contatti (CM16).
6. **Sicurezza**: dialoghi di blocco e sblocco, foglio di segnalazione per utente e messaggio con
   la riga del 112 e l'offerta di blocco, `/bloccati`, banner del profilo sospeso (sicurezza §3).
7. **Testi** in `lib/core/testi/` (contatti, chat, sicurezza) con i messaggi vincolanti di contatti
   §8, sicurezza §7, chat §8; **informativa** con le frasi di sicurezza §8.3.
8. `Key` stabili per i test (pulsanti di azione, righe degli elenchi, barra di scrittura, voci
   della barra); etichette per il lettore di schermo come nelle specifiche.
9. Chiaro e scuro, 360 dp, testo al 200%; uno screenshot in `docs/design/` (Messaggi e
   conversazione); capitolo nel manuale.

### Criterio di fatto
`flutter analyze` pulito, `flutter test` verde (aggiornando gli aiuti dei test solo se lo chiede il
tester: altrimenti segnalarlo come richiesta), nessun dato finto nel codice di produzione, consegna
scritta.

### Prompt di avvio
> Sei il designer. Branch `design/P3.4-P4.4-contatti-chat-schermate` da `integrazione/M3-M4`
> (con il backend unito). Leggi CLAUDE.md, la consegna dello sviluppatore in
> docs/consegne/M3-M4-contatti-chat.md (provider e stati), le sezioni 2, 3 e 8 di contatti.md e
> chat.md e le sezioni 3 e 7 di sicurezza.md; guarda il prototipo (`design/prototipo`). Realizza i
> passi di §3 e scrivi la tua consegna. Niente push.

---

## 4. Tester — P3.5 + P4.5 (verifica completa) · modello sonnet

### Passi
1. Tabella dei criteri CC1–CC17, CS1–CS15, CM1–CM18 con esito e test collegato.
2. CM1 con due utenti reali sull'emulatore: l'app per B e uno script (o una seconda istanza) per A.
3. Regressione di M0–M2 (CA, CP, CV), con attenzione a CV20 (esclusioni) ora alimentato dai blocchi.
4. Test di layout delle nuove schermate (come `layout_vicini_test.dart`).
5. Controlli sul codice: nessuna Cloud Function, nessun allegato, nessun log con testi o uid, nessun
   testo con "blocc" nell'app del bloccato (CS5, CM15, CM18).
6. Bug in `docs/BUG.md`.

### Prompt di avvio
> Sei il tester. Branch `test/P3.5-P4.5-verifica-contatti-chat` da `integrazione/M3-M4` (con
> backend, test delle regole e schermate uniti). Leggi CLAUDE.md, le consegne precedenti in
> docs/consegne/M3-M4-contatti-chat.md e i criteri di contatti.md §11, sicurezza.md §10, chat.md
> §11. Verifica ogni criterio, esegui la regressione, registra i bug e scrivi la tua consegna con la
> tabella degli esiti. Niente push.

---

## 5. Project-manager — P3.6 + P4.6 (chiusura) · modello haiku
Controllo delle consegne contro i criteri di fatto, backlog e roadmap aggiornati, righe di
correzione per i bug, nota per Bruno sul merge di `integrazione/M3-M4` (dopo `integrazione/M2`).

---

<!-- Le sezioni "Consegna — <agente> (<passo>)" si aggiungono qui sotto, in ordine. -->

## Consegna — sviluppatore (P3.2 + P4.2)

Branch `feature/P3.2-P4.2-contatti-chat-backend` (da `origin/integrazione/M3-M4`). Nessun push né
PR: li apre chi coordina. Nessuna Cloud Function, `functions/` non esiste.

### File creati o modificati
- **Modelli e funzioni pure** (`lib/models/`): `coppia.dart` (`idCoppia`, `membriDiCoppia`,
  `altroDellaCoppia`), `relazione_contatto.dart` (`DocumentoContatto`, `StatoContatto`,
  `puoRiaprire`, `StatoRelazione`, `RelazioneContatto`, `calcolaRelazione`,
  `contatoreDopoRichiesta`), `blocco.dart` (`Blocco`, `calcolaUidEsclusi`), `segnalazione.dart`
  (`MotivoSegnalazione`, `motiviSegnalazioneUtente/Messaggio`, `validaNotaSegnalazione`),
  `chat.dart`, `messaggio.dart` (`StatoMessaggio`, `unisciMessaggi`),
  `riepilogo_conversazione.dart` (`ordinaRiepiloghi`, `totaleDaLeggere`, `etichettaNumero`),
  `validatori_contatti_chat.dart` (saluto e testo del messaggio), `errore_contatti.dart`,
  `errore_sicurezza.dart`, `errore_chat.dart`.
- **Costanti:** `costanti_contatti.dart` (`CostantiContatti`, `CostantiSicurezza`),
  `costanti_chat.dart`; stessi numeri nelle regole con il commento "cambialo in entrambi i posti".
- **`DocumentoUtente`**: `richiesteGiorno`, `richiesteNelGiorno`. **Informativa**:
  `VersioniConsensi.informativa = '2026-12-chat-provvisoria'`.
- **Servizi:** `errori_firestore.dart` (classificazione e log senza dati), `repository_contatti.dart`
  + `firestore_repository_contatti.dart`, `repository_sicurezza.dart` +
  `firestore_repository_sicurezza.dart`, `dati_contatti_firestore.dart` (mappe pure),
  `repository_chat.dart` + `firestore_repository_chat.dart` (`RiepilogoDiretta`).
- **Provider:** `contatti_provider.dart`, `sicurezza_provider.dart`, `chat_provider.dart` (nuovi);
  `servizi_provider.dart` (+ `repositoryContattiProvider`, `repositorySicurezzaProvider`,
  `repositoryChatProvider`); `vicini_provider.dart` (il vecchio `uidEsclusiProvider` è sostituito
  da quello reale, riesportato; elenco e scheda aspettano `esclusioniPronteProvider`).
- **Percorsi:** `lib/core/router/percorsi.dart`: `messaggi`, `contatti`, `bloccati`, `chat`
  (`/chat/:chatId`), `chatDi(chatId)`. GoRoute e barra sono del designer.
- **Regole:** `firestore.rules` (contatti, contatore in `utenti`, `get` di `profili` con blocchi e
  relazione aperta, `blocchi`, `segnalazioni`, `chat`, `messaggi`, `utenti/{uid}/conversazioni`);
  `storage.rules` (foto con i blocchi, RB9); `firestore.indexes.json` (3 indici su `contatti`).
- **Strumenti:** `tool/comune_prova.dart`, `tool/dati_prova_contatti.dart`, `tool/dati_prova_chat.dart`.
- **Finti** (`test/providers/`): `finti_contatti.dart` (`RepositoryContattiFinto`,
  `RepositorySicurezzaFinto`, `documentoContatto(...)`), `finti_chat.dart` (`RepositoryChatFinto`),
  `finti_m3_m4.dart` (`FintiM3M4`, `overrideFintiM3M4()`).
- **Test miei:** `test/models/contatti_sicurezza_modelli_test.dart`, `test/models/chat_modelli_test.dart`,
  `test/services/dati_contatti_firestore_test.dart`, `test/providers/contatti_sicurezza_provider_test.dart`,
  `test/providers/chat_provider_test.dart`; `test/providers/vicini_provider_test.dart` (+ finti M3).
- **Test e helper del tester adattati (cambi d'interfaccia concordati):**
  `test/schermate/aiuti_schermate.dart`, `test/schermate/aiuti_profilo.dart`,
  `test/core/popi_app_test.dart`, `test/providers/vicini_errore_generico_test.dart` (aggiunto
  `...overrideFintiM3M4()`: ora Vicini legge i blocchi); `test/providers/finti_vicini.dart`
  (`nascostiLeggibili`, profilo nascosto leggibile con relazione aperta);
  `test/models/documento_utente_test.dart`, `test/flussi/controlli_codice_profilo_test.dart`,
  `test/flussi/controlli_codice_vicini_test.dart` (nuova versione dell'informativa).
- **Manuale:** capitolo "P3.2–P4.2 — Contatti, blocchi e chat senza Cloud Functions".

### Struttura dati
- `contatti/{idCoppia}`: `membri` (ordinati), `mittente`, `destinatario`, `saluto`, `stato`
  (`inAttesa|accettata|chiusa`), `creataIl`, `aggiornataIl`, `chiusaDa`, `chiusaIl`. Mai cancellato.
- `utenti/{uid}`: + `richiesteGiorno` (mezzanotte UTC del server), `richiesteNelGiorno` (≤ 20).
- `blocchi/{bloccante}_{bloccato}`: `bloccante`, `bloccato`, `nomeBloccato`, `creatoIl`.
- `segnalazioni/{auto}`: solo creazione (Bruno le legge dalla console).
- `chat/{idCoppia}`: `tipo: 'diretta'`, `membri`, `creataIl`. Immutabile.
- `chat/{chatId}/messaggi/{id}`: `autore`, `testo`, `inviatoIl` (ora del server). Immutabili.
- `utenti/{uid}/conversazioni/{chatId}`: `tipo`, `altro`, `ultimoMessaggio` (`id`, `autore`,
  `testo`, `inviatoIl`) o `null`, `nonLetti`, `creataIl`, `aggiornataIl`. Lo legge solo il proprietario.

### Contratti per il designer (P3.4 + P4.4)
Le azioni restituiscono `Future<Errore…?>` (`null` = riuscita) e ignorano il doppio tocco; i
testi d'errore li sceglie la schermata. In test e anteprime: `...overrideFintiM3M4()` oppure
`FintiM3M4()` per programmare i finti.

| Provider | Tipo | Uso |
|---|---|---|
| `relazioneProvider(uid)` | `Provider.autoDispose.family<AsyncValue<RelazioneContatto>, String>` | area azioni della scheda |
| `azioneContattoProvider(uid)` | `NotifierProvider.autoDispose.family<…, StatoAzioneContatto, String>` | chiedi/accetta/rifiuta/ritira/rimuovi |
| `richiesteRicevuteProvider`, `richiesteInviateProvider`, `contattiProvider` | `Provider<AsyncValue<List<VoceContatto>>>` | I miei contatti, Messaggi |
| `numeroRichiesteRicevuteProvider` | `Provider<int>` | sezione Richieste |
| `profiloPapaProvider(uid)` | `FutureProvider.family<Profilo?, String>` | nome/foto in righe e intestazioni (`null` = "Profilo non disponibile") |
| `bloccatiProvider` | `Provider<AsyncValue<List<Blocco>>>` | `/bloccati` (più recenti prima, `nomeBloccato`) |
| `azioniSicurezzaProvider` | `NotifierProvider<…, StatoAzioniSicurezza>` | blocca/sblocca/segnala |
| `profiloSospesoProvider` | `Provider<bool>` | banner del profilo sospeso |
| `uidEsclusiProvider`, `esclusioniPronteProvider` | `Provider<Set<String>>`, `Provider<bool>` | interni (già applicati) |
| `conversazioniProvider` | `Provider<StatoConversazioni>` | Messaggi |
| `limiteConversazioniProvider` | `NotifierProvider<…, int>` | "Carica altre" → `.notifier.caricaAltre()` |
| `totaleDaLeggereProvider` | `Provider<int>` | numero sulla voce Messaggi (`etichettaNumero`) |
| `conversazioneProvider(chatId)` | `NotifierProvider.autoDispose.family<…, StatoConversazione, String>` | `/chat/:chatId` |
| `chatDirettaConProvider(uid)` | `Provider.family<String?, String>` | "Scrivi a Luca" → `Percorsi.chatDi(id)` |

Metodi:
- `AzioneContattoNotifier`: `chiedi(saluto)` (ripulisce e valida; saluto non valido →
  `ArgumentError`, quindi validare prima con `validaSaluto`), `accetta()`, `rifiuta()`, `ritira()`,
  `rimuovi()`, `reimposta()`. Stato: `inCorso` (spinner sul pulsante), `errore`, `riuscita`.
- `AzioniSicurezzaNotifier`: `blocca(uid, nome)`, `sblocca(uid)`, `segnalaUtente(uid, motivo, nota)`,
  `segnalaMessaggio(chatId, messaggio, motivo, nota)` (nota non valida → `ArgumentError`, validare
  con `validaNotaSegnalazione`; `profiloFalso` non ammesso per i messaggi), `reimposta()`.
- `ConversazioneNotifier`: `invia(testo)` → `ErroreTestoMessaggio?` (vuoto/troppo lungo; altrimenti
  parte subito come "In invio"), `riprova(id)`, `elimina(id)`, `caricaPrecedenti()` (a 5 messaggi
  dalla cima), `impostaPrimoPiano(bool)` (da `AppLifecycleState`). Per incollare: `troncaTestoMessaggio`.

`RelazioneContatto.stato` (`StatoRelazione`) → area azioni della scheda: `nessuno` "Chiedi il
contatto"; `inviata` "Richiesta inviata" + Ritira; `ricevuta` saluto (`saluto`) + Accetta/Rifiuta;
`contatto` "Scrivi a …" + Rimuovi; `inAttesaDiRiaprire` pulsante non attivo con `riapribileDal`;
`nonDisponibile` "Questo profilo non è più disponibile." (blocco in **qualsiasi** direzione).

`ErroreContatti`: `nessunaRete`, `limiteGiornaliero`, `nonDisponibile`, `attesaInCorso`,
`richiestaIncrociata` (l'altro ti ha appena chiesto il contatto: la scheda passa a "ricevuta"),
`nonPiuValida` (richiesta ritirata o chiusa nel frattempo), `sconosciuto`.
`ErroreSicurezza`: `nessunaRete`, `giaBloccato`, `nonDisponibile`, `sconosciuto`.

`StatoConversazioni` (Messaggi): `caricamento` scheletri; `voci` (`VoceConversazione`: `chatId`,
`riepilogo` con `ultimoMessaggio`/`ultimoMio(me)`/`nonLetti`/`aggiornataIl`, `profilo`,
`contattoAttivo` = false → anteprima attenuata); `errore` (`ErroreChat`, "Riprova" =
`ref.invalidate(conversazioniProvider)`); `daCache` banner offline; `haAltre` "Carica altre";
`vuoto` (stato vuoto solo se sono vuote anche le richieste ricevute).

`StatoConversazione` (`/chat/:chatId`):

| Stato di chat §3.2 / §8 | Condizione |
|---|---|
| Scheletri delle bolle | `disponibilita == caricamento` |
| "Questa conversazione non è più disponibile." + Torna ai messaggi | `disponibilita == nonDisponibile` |
| Bolle | `messaggi` (cronologico), `Messaggio.mio(me)`, `stato` `inInvio`/`inviato`/`nonInviato` |
| Conversazione vuota + consiglio del luogo pubblico | `vuota` |
| "Inizio della conversazione" | `inizioConversazione` |
| Indicatore in cima / errore precedenti + Riprova | `caricandoPrecedenti` / `errorePrecedenti` |
| Banner offline | `daCache` |
| Nessuna connessione (nulla in cache) | `errore == ErroreChat.nessunaRete` |
| Barra di scrittura | `puoScrivere` |
| Sola lettura | `motivoSolaLettura`: `contattoChiuso` ("Non siete più in contatto." + "Chiedi di nuovo il contatto" se `puoChiedereDiNuovo`), `altroNonDisponibile`, `profiloSospeso` |
| Intestazione | `altro` (per `Percorsi.papaDi`, Segnala, Blocca), `profiloAltro` |

### Esiti dei comandi (eseguiti in questa sessione)
- `flutter analyze`: **No issues found!**
- `flutter test`: **+735, 196 saltati, tutti gli altri passati** (i saltati sono i test delle regole
  senza emulatore).
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`
  (con le variabili del proxy tolte): **+197, tutti passati** (R/RP/RS/RV esistenti verdi).
- Script REST temporaneo fuori dal repository (RC1–RC22, RB1–RB9, RG1–RG10, RM1–RM17, compresi
  RM17 con batch concorrenti e RB9 su Storage): **238 casi, 238 come atteso**.
- `tool/dati_prova_contatti.dart` e `tool/dati_prova_chat.dart` lanciati **due volte di seguito**
  sull'emulatore: stesso risultato (3 chat; A↔B 75 messaggi con 3 non letti per A; A↔C 0; B↔H 3).

### Scostamenti dalla specifica
- Azioni di contatto e blocco con **transazioni** invece di batch semplici: servono letture
  (richiesta incrociata, attesa di riapertura, contatore) e garantiscono "niente coda offline".
- Due codici d'errore in più in `ErroreContatti`: `richiestaIncrociata`, `nonPiuValida`.
- cloud_firestore 7.2 non ha `serverTimestampBehavior` sugli snapshot: i messaggi in sospeso hanno
  `inviatoIl == null` e il provider usa l'ora locale d'invio (chat §4.4 parlava di stima).
- La chat 1:1 si prepara anche da `RepositoryChat.preparaDiretta` all'apertura (contatto accettato
  prima che la chat esistesse), oltre che nella transazione di `accetta`.
- `nomeBloccato`: troncato a 30 caratteri; sotto i 2 si salva "Papà".
- `RelazioneContatto` è `nonDisponibile` per il blocco in entrambe le direzioni (nessuna differenza
  visibile a chi è bloccato).

### Non verificato / da fare sul progetto reale
- Le implementazioni Firestore dei repository non sono esercitate da `flutter test` (lo sono le
  regole e le mappe pure): le proverà il tester negli integration test con l'emulatore.
- Indici di `firestore.indexes.json`: l'emulatore non li richiede; da confermare al primo uso
  sul progetto reale (se manca un indice l'errore contiene il link per crearlo).
- **Bruno:** al primo deploy di `storage.rules` accettare in console l'autorizzazione di Storage a
  leggere Firestore (`firestore.exists` per i blocchi sulle foto).
- **Emulatori e proxy:** se l'ambiente ha `HTTPS_PROXY`, l'emulatore di Storage non riesce a leggere
  Firestore e la regola dei blocchi sulle foto lascia passare (solo nell'emulatore). Avviare con
  `env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY firebase emulators:exec ...`.

### Richieste
- **Designer:** GoRoute per `Percorsi.messaggi`, `contatti`, `bloccati`, `chat`; voce Messaggi
  nella barra con `totaleDaLeggereProvider`; chiamare `impostaPrimoPiano` dal ciclo di vita
  dell'app nella schermata della conversazione.
- **Tester:** test definitivi delle regole (RC/RB/RG/RM) in `test/regole/` tenendo conto
  dell'avvertenza sul proxy; i finti sono in `test/providers/finti_m3_m4.dart`.

## Consegna — tester (P3.3 + P4.3)

Branch `test/P3.3-P4.3-regole-contatti-chat` (da `origin/integrazione/M3-M4`). Nessun push né PR.
Non è stato toccato codice dell'app (`lib/`, regole): solo `test/`.

### File creati o modificati
- `test/regole/aiuti_m3_m4.dart`: client REST comune (batch con `Scr.crea/aggiorna/imposta/cancella`,
  segnaposto `server` e `Incrementa`, query, Storage), token non firmati, preparazione dei dati con
  `Bearer owner` (`profiloAdmin`, `utenteAdmin`, `contattoAdmin`, `bloccoAdmin`, `chatAdmin`,
  `messaggioAdmin`) e `casoRegola(...)`. Esito rigoroso: consentito = HTTP 200 (404 solo per i `get`
  di documenti assenti), negato = **403**; un 400/404/409 inatteso fa fallire il caso, così un
  rifiuto non si confonde con una richiesta malformata.
- `test/regole/regole_contatti.dart` (RC1–RC22, 121 casi), `regole_sicurezza.dart` (RB1–RB9 con la foto
  in Storage, RG1–RG10, 116 casi), `regole_chat.dart` (RM1–RM17, 132 casi, RM17 con 8 giri di due batch
  paralleli e controllo dei riepiloghi), registrati in `test/regole/emulatori_test.dart`.
- `test/services/errori_firestore_test.dart` (classificazione rete/permesso/altro, 9 test) e
  `test/flussi/controlli_codice_contatti_chat_test.dart` (azioni su contatti e blocchi: transazione con
  timeout 10 s e nessun batch, quindi niente coda offline; invio messaggi: batch senza timeout, quindi
  con la coda di Firestore; nessuna Cloud Function; 5 test).

### Esito dei comandi (reale)
- `env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`: **+566, tutti passati** (197 preesistenti
  R/RP/RS/RV/Auth + 369 nuovi).
- `flutter analyze`: **No issues found!**
- `flutter test` (senza emulatori): **+750 passati, 565 saltati** (i test delle regole, senza emulatore), 0 falliti.

### Copertura dei criteri
Tutti i casi RC1–RC22, RB1–RB9, RG1–RG10, RM1–RM17 delle tabelle di contatti §10, sicurezza §9 e chat §10
sono scritti e verdi, con in più casi limite (non autenticato, email non verificata, blocco in entrambe le
direzioni, campi mancanti o di tipo sbagliato, `nonLetti` negativo o stringa, riepilogo per un estraneo,
sblocco, contatto inAttesa, tipo `evento` o `affidabilita`). Ogni gruppo ha il caso "consentito" di
controllo, così i casi "negato" non sono falsi positivi. Nessun bug nuovo: `docs/BUG.md` non cambia.

### Note
- RM17: l'ora del server ha la precisione del millisecondo; se i due messaggi hanno lo stesso `inviatoIl`
  il test accetta come ultimo l'uno o l'altro (altrimenti il più recente deve vincere). Nei 24 giri
  provati i riepiloghi sono sempre risultati coerenti tra loro e i `nonLetti` esatti (+1 ciascuno).
- RB9 prova davvero il blocco solo con il comando senza proxy (con `HTTPS_PROXY` Storage non legge
  Firestore e il caso "negato" fallirebbe: segnale di ambiente, non delle regole).

### Non verificato
- Le implementazioni Firestore dei repository (`firestore_repository_*.dart`) non girano in
  `flutter test` (serve il plugin): la traduzione degli errori e la politica "niente coda" sono provate
  solo sulla classificazione e sul codice sorgente. Il flusso reale (transazioni, ascoltatori, coda
  offline) va esercitato in P3.5 + P4.5 con l'emulatore e i dati di prova (CM1 con due utenti).
- Indici di `firestore.indexes.json`: l'emulatore non li richiede.

## Consegna — designer (P3.4 + P4.4)

Branch `design/P3.4-P4.4-contatti-chat-schermate` (da `origin/integrazione/M3-M4`). Nessun push.

### File creati o modificati
- **Testi** (`lib/core/testi/`): `testi_contatti.dart`, `testi_sicurezza.dart`, `testi_chat.dart`,
  `formati_data.dart`; `testi_legali.dart` (frasi di sicurezza §8.3); `testi_profilo.dart` (+1 voce).
- **Router**: `router_app.dart` (ShellRoute con Papà vicini, Messaggi, Profilo; rotte `/contatti`,
  `/bloccati`, `/chat/:chatId`, `/profilo/modifica` fuori dal guscio), `reindirizzamento.dart`.
- **Barra**: `features/home/widgets/guscio_app.dart` (badge da `totaleDaLeggereProvider`).
- **Chat** (`features/chat/`): `screens/messaggi_screen.dart`, `screens/conversazione_screen.dart`;
  widget riusabili senza riferimenti a contatti (CM16): `bolla_messaggio`, `separatore_giorno`,
  `barra_scrittura`, `elenco_messaggi`, `scheletro_bolle`, `foglio_azioni_messaggio`;
  `riga_conversazione` (specifica di Messaggi).
- **Contatti** (`features/contatti/`): `screens/contatti_screen.dart`; widget `area_azioni_contatto`,
  `menu_scheda_papa`, `foglio_chiedi_contatto`, `azioni_contatti`, `scheda_richiesta`,
  `righe_contatti`, `avatar_altro`, `scheletro_riga`.
- **Sicurezza** (`features/sicurezza/`): `screens/bloccati_screen.dart`; widget `banner_sospeso`,
  `dialoghi_sicurezza`, `foglio_segnalazione`.
- **Modificati**: `scheda_papa_screen.dart` (area azioni sotto nome e zona, menu ⋯), `profilo_screen.dart`
  (sezione "Privacy e sicurezza", banner, niente freccia indietro: è una voce della barra),
  `home_screen.dart` (banner sospeso), `intestazione_vicini.dart` (`go` invece di `push` al profilo).
- **Test nuovi**: `test/schermate/aiuti_messaggi.dart`, `test/schermate/contatti_chat_test.dart` (52 casi:
  barra e badge, Messaggi, tutti gli stati della scheda, foglio del saluto, contatti, conversazione
  incluse paginazione, non inviato, sola lettura, non disponibile, segnalazioni, bloccati,
  reindirizzamento, layout a 200% chiaro/scuro, etichette semantiche).
- `docs/design/screenshot-messaggi.png`, capitolo in `docs/MANUALE.md`.

### Chiavi stabili per i test
Barra: `barra_vicini`, `barra_messaggi`, `barra_messaggi_numero`, `barra_profilo`. Scheda:
`contatto_chiedi|inviata|ritira|accetta|rifiuta|scrivi|chiedi_disattivo|riapri`, `scheda_menu*`. Foglio:
`chiedi_saluto`, `chiedi_invia`. Messaggi: `messaggi_lista`, `conversazione_<chatId>`,
`non_letti_<chatId>`, `richiesta_accetta_<uid>`, `richiesta_rifiuta_<uid>`. Chat: `chat_elenco`,
`chat_campo`, `chat_invia`, `chat_contatore`, `messaggio_riprova`, `messaggio_elimina`, `chat_menu*`.
Sicurezza: `segnala_motivo_<nome>`, `segnala_nota`, `segnala_invia`, `blocca_conferma`,
`sblocca_<uid>`, `profilo_contatti`, `profilo_bloccati`.

### Scelte di design
- Area azioni subito sotto nome e zona (sotto la piega a 360x640 il pulsante non si vedeva).
- Bolle: mie in primario a destra, altre in superficie con bordo; stati con icona e testo (mai solo colore).
- Pressione lunga = foglio Copia / Segnala messaggio (niente `SelectableText`, che confligge col gesto).
- Dopo un blocco: dalla scheda si torna indietro, dalla chat a Messaggi.
- Foglio "Chiedi il contatto" resta aperto con l'errore inline; si chiude solo per non disponibile / richiesta incrociata (snackbar).

### Esito dei comandi
- `flutter analyze`: **No issues found!**
- `flutter test`: **+787, 196 saltati, tutti gli altri passati** (735 preesistenti + 52 nuovi). Nessun
  test o aiuto preesistente è stato modificato.

### Non fatto / punti aperti
- **Indirizzo di supporto** del banner sospeso: costante vuota `TestiSicurezza.indirizzoSupporto`
  (`// TODO`, da fornire da Bruno). Nessun altro dato finto nel codice di produzione.
- Paginazione "5 messaggi dalla cima" approssimata in pixel (320 px); la compensazione del salto con
  messaggi nuovi mentre si legge in alto è "best effort" (lista rovesciata con extent stimato): da
  provare su dispositivo.
- Non provato su dispositivo né con TalkBack/VoiceOver reali: solo etichette semantiche nei test.
- Nello screenshot le icone sono quadrati (font Material non caricato nel test), non nell'app.
- Pre-esistente, non toccato: `layout_vicini_test` emette avvisi "tap fuori schermo" a 200% (i test passano).
- Dopo un blocco da una scheda aperta dalla chat, il ritorno porta alla chat (diventa "non disponibile").

### Richieste
- **Tester**: verifica CC/CS/CM sui dispositivi; test di layout di `/contatti` e `/bloccati` se serve;
  gli aiuti `aiuti_messaggi.dart` sono nuovi e possono essere adottati o sostituiti.
- **Sviluppatore**: nessuna. **Project manager**: indirizzo di supporto da Bruno.

## Consegna — tester (P3.5 + P4.5)

Branch `test/P3.5-P4.5-verifica-contatti-chat` (da `origin/integrazione/M3-M4`). Non è stato toccato codice
dell'app: solo `test/`, `docs/BUG.md`, `docs/design/` (screenshot) e questo file.

### File creati o modificati
- `test/flussi/controlli_codice_verifica_contatti_chat_test.dart`: controlli sul sorgente (CM15, CM18, CS15,
  CC15, CS5, CM8, CM16, CS13).
- `test/schermate/layout_contatti_chat_test.dart`: layout degli stati di Messaggi, `/contatti`, conversazione,
  fogli e `/bloccati` a 360x640, testo 100/130/200%, chiaro e scuro (CC16, CS14, CM17).
- `test/providers/chiusura_contatto_chat_test.dart`: CM6, chiusura del contatto con la conversazione aperta.
- Screenshot sull'emulatore (CM1, CC1–CC11): `docs/design/screenshot-messaggi-elenco.png`,
  `screenshot-chat-bolle.png`, `screenshot-scheda-azioni.png`, `screenshot-richiesta-contatto.png`.
- `docs/BUG.md`: BUG-007.

### Esito dei comandi (reale)
- `flutter analyze`: **No issues found!**
- `flutter test` (senza emulatori): **+894 passati, 568 saltati** (regole senza emulatore), 0 falliti
  (prima di aggiungere i 2 test di CM6, che passano: +896).
- `env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`: **+566, tutti passati**
  (regressione M0–M2: R, RP, RS, RV, Auth, con in più RC, RB, RG, RM di M3-M4).

### Tabella dei criteri
Legenda file: **RC/RB/RG/RM** = `test/regole/regole_{contatti,sicurezza,chat}.dart` (emulatore);
**PC** = `test/providers/contatti_sicurezza_provider_test.dart`; **PH** = `test/providers/chat_provider_test.dart`;
**WS** = `test/schermate/contatti_chat_test.dart`; **LY** = `test/schermate/layout_contatti_chat_test.dart`;
**CK** = `test/flussi/controlli_codice_verifica_contatti_chat_test.dart`; **MD** = `test/models/*_test.dart`.

| Criterio | Esito | Test o prova collegata |
|---|---|---|
| CC1 | Superato | PC (relazione e azioni, CC1/CC2), WS area azioni "inviata"; RC; screenshot richiesta-contatto |
| CC2 | Superato | PC CC1/CC2; RC7 |
| CC3 | Superato | WS foglio "Chiedi il contatto" (saluto non valido, contatore 200); MD validatori |
| CC4 | Superato | WS "profilo nascosto: avviso con Rendilo visibile" |
| CC5 | Superato | PC "CC5: alla 21ª richiesta"; WS "limite giornaliero"; RC16 |
| CC6 | Superato | PC; WS "ricevuta: Accetta e passaggio a Scrivi a Luca" |
| CC7 | Superato | PC "CC7, CC8"; WS "ricevuta: Rifiuta"; CK (nessun testo "rifut") |
| CC8 | Superato | PC "CC7, CC8"; WS "inviata: Ritira" |
| CC9 | Superato | MD `contatti_sicurezza_modelli_test.dart` (`puoRiaprire`: 23 h/24 h, 29/30 giorni) |
| CC10 | Superato | PC "CC10"; WS "I miei contatti" (tre sezioni, stato vuoto) |
| CC11 | Superato | PC "CC11"; WS "menu: Rimuovi contatto"; RC |
| CC12 | Superato | WS "più di 3 richieste: Vedi tutte apre I miei contatti" |
| CC13 | Superato | RC21/RC22; PC (profilo nascosto con relazione aperta); schermata `finti_vicini` |
| CC14 | Superato | `flutter test test/regole` +566 verdi (RC1–RC22, R/RP/RV invariati) |
| CC15 | Superato | CK "CC15: il documento contatti ha solo i campi di §5.1" e "i log contengono solo operazione e tipo" |
| CC16 | Superato | LY (tutti gli stati tranne la conversazione non disponibile a 200%, vedi BUG-007), WS |
| CC17 | Superato | WS "Barra di navigazione" (tre voci, numero = non letti + richieste, 99+) |
| CS1 | Superato | PC (blocco e chiusura del contatto); WS "blocca dalla scheda"; RB |
| CS2 | Superato | PC "uidEsclusi in entrambe le direzioni (CS2)"; WS "un papà bloccato non compare" |
| CS3 | Superato | RB1–RB9 (RC8, RM, foto Storage senza proxy) |
| CS4 | Superato | `test/providers/vicini_provider_test.dart` (rifiltro in memoria) |
| CS5 | Superato | CK "i testi di chat, errori e vicini non contengono blocc"; WS non disponibile |
| CS6 | Superato | WS "Papà bloccati: sblocca"; PC sblocco; RB |
| CS7 | Superato | PC "segnalazione"; WS "segnala utente"; RG |
| CS8 | Superato | WS "segnala utente: motivi, 112, Altro richiede la nota" |
| CS9 | Superato | WS "segnala un messaggio ricevuto" e "sui propri messaggi non si offre"; RG |
| CS10 | Superato | RG7 |
| CS11 | Superato | WS "profilo sospeso: banner fisso"; PH "il mio profilo sospeso: sola lettura" |
| CS12 | Superato | `test/regole` +566 verdi (RB1–RB9, RG1–RG10, RS) |
| CS13 | Superato | CK "la versione corrente è 2026-12-chat-provvisoria" e frasi di §8.3 |
| CS14 | Superato | LY "Foglio di segnalazione e bloccati", WS "Accessibilità e layout" |
| CS15 | Superato | CK "nessun log nei repository Firestore e nelle schermate di M3-M4" |
| CM1 | Superato | Prova sull'emulatore con due utenti (app per B, script per A): screenshot-messaggi-elenco.png e screenshot-chat-bolle.png; PH "messaggio in arrivo appare senza duplicati" |
| CM2 | Superato | RM (forma di messaggio e riepiloghi: `nonLetti` +1 per l'altro, invariato per l'autore; RM17); PH "invio: il riepilogo dell'altro +1" |
| CM3 | Superato | `test/regole` +566 verdi (RM1–RM17) |
| CM4 | Superato | PH "chat di altri: non disponibile senza letture", "chat assente senza contatto"; WS "chat di cui non sono membro" |
| CM5 | Superato | PH "blocco: non disponibile e nessun messaggio letto", "un papà bloccato sparisce dall'elenco e dal totale"; CK (niente "blocc") |
| CM6 | Superato | `test/providers/chiusura_contatto_chat_test.dart` (nuovo); PH "contatto chiuso"; WS |
| CM7 | Superato | PH "aprire la conversazione azzera i miei non letti", "in secondo piano non si azzera"; WS conversazioni con non letti |
| CM8 | Superato | CK "nessun testo dice se l'altro ha letto", "il codice legge solo i riepiloghi di utenti/{me}/conversazioni" |
| CM9 | Superato | PH "75 messaggi: 30 subito, poi pagine"; WS "paginazione"; CK (limit 30) |
| CM10 | Superato | WS "Nuovi messaggi" con lettura in alto |
| CM11 | Superato | WS "conversazioni: anteprima, Tu:, non letti", "conversazione senza messaggi", barra "99+"; MD `riepilogo_conversazione` |
| CM12 | Superato | WS "solo spazi", "contatore da 900 caratteri e limite a 1000"; MD `pulisciTestoMessaggio` |
| CM13 | Superato | PH "invio: In invio, poi inviato" e "invio rifiutato: Non inviato, poi Riprova"; WS "invio rifiutato" |
| CM14 | Superato | WS "segnala un messaggio ricevuto con pressione lunga", "sui propri non si offre Segnala" |
| CM15 | Superato | CK "CM15" (nessuna Cloud Function, nessun allegato, link non toccabili) |
| CM16 | Superato | CK "i widget generici della chat non dipendono da contatti o coppie" e `RepositoryChat`/`Messaggio` |
| CM17 | Superato | LY: tutti gli stati senza overflow a 360x640, 100/130/200%, chiaro e scuro (**BUG-007** verificato, correzione `1f340b1`) |
| CM18 | Superato | CK "nessun print/debugPrint", "i log contengono solo operazione e tipo" |

**Totale: 50 criteri su 50 superati** (CM17 verificato dopo la correzione di BUG-007). Regressione M0–M2 verde, CV20 incluso
(PC "uidEsclusi", `vicini_provider_test.dart`).

### Bug
- **BUG-007** (Bassa, **designer**): overflow di 93 px a 200% nella conversazione "non disponibile"
  (`conversazione_screen.dart`, ramo `nonDisponibile`). Nessun bug di sicurezza o privacy aperto.

### Non verificato
- Le implementazioni Firestore dei repository (`firestore_repository_*.dart`) non girano in `flutter test`; i
  criteri marcati E si appoggiano alle regole sull'emulatore, ai provider con i finti e alle prove manuali con
  screenshot. Nessun integration test automatico su dispositivo.
- Indici di `firestore.indexes.json` e RB9 con proxy: come nelle consegne precedenti.
- TalkBack/VoiceOver reali; paginazione e compensazione dello scorrimento su dispositivo.

---

## Chiusura M3 + M4 — project-manager (P3.6 + P4.6)

Branch `integrazione/M3-M4`. Nessun merge su `main`. Push del branch; la PR di integrazione verso `main`
resta da aprire.

### Controllo delle consegne (2026-12-02)
- Consegne presenti e complete per tutti i passi: sviluppatore (P3.2 + P4.2), tester (P3.3 + P4.3), designer
  (P3.4 + P4.4), tester (P3.5 + P4.5). Specifiche P3.1 e P4.1 scritte in questo ciclo, da approvare da Bruno.
- Criteri di fatto: **CC1–CC17, CS1–CS15, CM1–CM18: 50 su 50 superati** (tester P3.5). CM17 dopo la correzione di
  BUG-007 (`1f340b1`), verificata con i test a 200% riattivati (`32d7246`).
- Regole sull'emulatore senza proxy: `test/regole` **+566 verdi**, con RC, RB, RG, RM e le regole di M0–M2.
- Regressione M0–M2 verde, CV20 incluso (uidEsclusi reale).
- Nessuna Cloud Function (`functions/` non creata), nessun allegato, nessun log con testi o uid.
- Schermate: stati senza overflow a 360x640, con testo 100/130/200%, chiaro e scuro (layout di M3–M4).

### Bug
- **BUG-007** (Bassa, designer): overflow a 200% nella conversazione "non disponibile". Stato **Verificato**.
- Nessun bug aperto in `docs/BUG.md`, né di sicurezza né di privacy. BUG-005 resta "Chiuso (specifica corretta)".

### Stato nel backlog e nella roadmap
- P3.2, P4.2, P3.3 + P4.3, P3.4 + P4.4, P3.5 + P4.5, P3.6 + P4.6: **Fatto** (`integrazione/M3-M4`, in attesa di merge).
- M3 e M4 in [ROADMAP.md](../ROADMAP.md): "Completata in `integrazione/M3-M4`, in attesa di merge".
- Restano aperti in backlog:
  - **P3.5-R1** (tester con Bruno, Alta): prova su dispositivo a 360 dp e con TalkBack/VoiceOver, scorrimento
    e compensazione della conversazione, CM1 tra due dispositivi.
  - **P3.5-R2** (tester, Media): RB9 sul progetto reale `popi-dev` senza proxy, dopo il deploy di `storage.rules`.
  - **P3.1-R2** (tester, Media): indici composti di `contatti` su `popi-dev`, insieme a P2.4-R2.
  - **P3.1-R1** (Bruno, Bassa): indirizzo email di supporto per il banner del profilo sospeso.
  - **P3.6-R1** (Bruno, Media, Rinviato): Blaze per esito delle segnalazioni, ricalcolo dell'affidabilità
    (AFF.4, AFF.5) e notifiche push (M6).
- Le prove sul progetto reale dipendono da P0.4 (`popi-dev`) e P0.14 (login Google su dispositivo), ancora rinviati.

### Decisioni
Nessuna decisione nuova in questa chiusura: le scelte del ciclo unico M3 + M4 sono in `docs/DECISIONI.md`
(voce del 2026-12-02 sul ciclo unico) e in `sicurezza.md` §12 (Blaze).

### Nota per Bruno
1. **Ordine dei merge:** prima la PR #5 (`integrazione/M2` verso `main`), poi la PR #6 (agente sicurezza e
   skill), infine la PR di integrazione `integrazione/M3-M4` verso `main`. Prima di unire l'ultima, controllare
   che il branch non abbia conflitti con `main` dopo #5 e #6.
2. **Cose che servono da lui:** l'indirizzo email di supporto (P3.1-R1); l'accettazione in console, al primo deploy
   di `storage.rules`, dell'autorizzazione di Storage a leggere Firestore (serve per i blocchi sulle foto); i dispositivi
   per P3.5-R1; il progetto `popi-dev` (P0.4) e la scelta di Blaze (P3.6-R1).
3. Le scelte prese in sua vece restano in `docs/DECISIONI.md`, da rivedere al suo rientro.

### Prossimi passi
- **tester:** P3.5-R1 con Bruno; P3.5-R2 e P3.1-R2 (insieme a P2.4-R2) quando `popi-dev` è pronto.
- **sviluppatore:** nessuna richiesta aperta per M3–M4; AFF.4 (Cloud Functions) solo dopo Blaze.
- **designer:** nessuna richiesta aperta per M3–M4; AFF.5 rinviato dopo AFF.4.
- **project-manager:** dopo il merge di Bruno, specifica `eventi.md` per M5 e chiusura di AFF.9 (resta `eventi.md`).
