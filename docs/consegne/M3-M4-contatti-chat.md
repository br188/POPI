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
