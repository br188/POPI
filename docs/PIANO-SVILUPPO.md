# Piano di sviluppo e coordinamento degli agenti

Mantenuto dal `project-manager`. Dice **chi fa cosa, in che ordine e quando un passo è
pronto per il successivo**. Il perimetro è in [VISIONE.md](VISIONE.md), le milestone in
[ROADMAP.md](ROADMAP.md), le scelte motivate in [DECISIONI.md](DECISIONI.md).
Lo **stato** di ogni passo (Da fare / In corso / Fatto) si tiene **solo** in
[BACKLOG.md](BACKLOG.md): questo file descrive i passi, non il loro avanzamento.

Indice
1. Protocollo di coordinamento
2. Passi di M0 (dettaglio)
3. Passi di M1 (dettaglio)
4. Schema delle dipendenze e percorso critico M0–M1
5. Passi di M2–M7 (grana grossa)
6. Prompt di avvio dei passi immediati
7. Giro integrato M0 (2026-12-02)

---

## 1. Protocollo di coordinamento

### 1.1 Chi c'è

| Chi | Ruolo nel ciclo | Possiede (scrive solo qui) |
|---|---|---|
| `project-manager` (PM) | Specifiche, piano, backlog, chiusura dei passi e delle milestone | `docs/` tranne `docs/design/` e `docs/BUG.md` |
| `sviluppatore` | Modelli, servizi, provider, regole, configurazione del progetto | `lib/models/`, `lib/services/`, `lib/providers/`, `lib/core/` (tranne `theme/` e `testi/`), `lib/main.dart`, `pubspec.yaml`, `firebase.json`, `.firebaserc`, `firestore.rules`, `firestore.indexes.json`, `storage.rules`, `functions/`, `.github/`, `android/`, `ios/`, `test/models/`, `test/services/`, `test/providers/`, `test/core/` |
| `designer` | Design system, tema, schermate, widget | `docs/design/`, `lib/core/theme/`, `lib/core/testi/`, `lib/features/*/screens/`, `lib/features/*/widgets/` |
| `tester` | Test, verifica dei criteri, bug | `test/` (tranne le tre cartelle dello sviluppatore), `integration_test/`, `docs/BUG.md` |
| **Bruno** | Decide, approva, fa il merge, compie le azioni sugli account (Firebase, store) | — |

Le attribuzioni di file non elencati in `CLAUDE.md` (router, `main.dart`, `pubspec.yaml`,
testi dell'interfaccia, CI, test unitari dello sviluppatore) sono motivate in
[DECISIONI.md](DECISIONI.md). File condivisi con regole speciali:
- `docs/MANUALE.md`: ognuno **aggiunge** il proprio capitolo in fondo, titolato con il
  codice del passo (es. `## P0.11 — Servizio di accesso`), e non modifica capitoli altrui.
- `docs/DECISIONI.md`: lo sviluppatore e il designer possono solo **aggiungere righe**
  (es. motivazione di una nuova dipendenza); le modifiche alle righe esistenti sono del PM.
- `docs/BACKLOG.md`: lo modifica **solo il PM**. Gli altri agenti scrivono richieste e
  problemi nel resoconto finale e nella descrizione della PR; il PM li trascrive.

### 1.2 Ciclo di una funzionalità

```
PM: specifica ─► sviluppatore: backend ─┬─► designer: schermate ─┐
                                        │                        ├─► tester: verifica completa ─► PM: chiusura
                                        └─► tester: test regole ─┘
                                                e servizi
```

| Fase | Agente | Riceve (input) | Consegna (output) | Pronto per il passo dopo quando |
|---|---|---|---|---|
| 1. Specifica | PM | Visione, roadmap, modello dati, bug e richieste aperte | `docs/specifiche/<feature>.md` con criteri di accettazione numerati (CA1, CA2...) e suddivisione dei compiti | Tutte le sezioni compilate, ogni criterio verificabile, PR unita da Bruno |
| 2. Backend | sviluppatore | Specifica, `modello-dati.md`, codice su `main` | Modelli, servizi, provider, regole e indici, test unitari di modelli e servizi, capitolo nel manuale, elenco dei **provider disponibili per il designer** nella PR | `flutter analyze` pulito, `flutter test` verde, regole provate sull'emulatore, PR unita |
| 3a. Test di backend | tester | Specifica, PR dello sviluppatore unita | Test delle regole Firestore/Storage e dei servizi sull'emulatore, eventuali bug in `BUG.md` | Test aggiunti e verdi oppure bug registrati; PR unita |
| 3b. Schermate | designer | Specifica, design system, provider su `main` | Schermate e widget collegati ai provider, stati (caricamento, vuoto, errore, rete assente, permesso negato) in chiaro e scuro, capitolo nel manuale | `flutter analyze` pulito, `flutter test` verde, nessun `// TODO: collegare al provider` residuo per provider già esistenti, PR unita |
| 4. Verifica completa | tester | Specifica, tutto su `main` | Tabella dei criteri (superato/fallito), widget e integration test, bug in `BUG.md` | Ogni criterio ha un esito; i falliti hanno un bug collegato |
| 5. Chiusura | PM | Resoconto del tester, `BUG.md`, PR unite | Backlog e roadmap aggiornati, righe di correzione per i bug, prompt dei passi successivi | Vedi 1.5 |

Le fasi 3a e 3b vanno in parallelo: toccano cartelle diverse.

### 1.3 Regole di passaggio di consegne

1. **Un passo è "fatto" quando** il suo criterio di fatto (sezioni 2 e 3) è soddisfatto
   **e** Bruno ha unito la PR su `main`. Il passo successivo parte da `main` aggiornato.
2. **Eccezione per non restare fermi:** se la PR del passo precedente è aperta, verde e già
   controllata dal PM ma non ancora unita, il PM può autorizzare il passo successivo su un
   **branch impilato** (creato dal branch precedente). La PR impilata lo dichiara nella
   prima riga: `Dipende da #<numero>: unire dopo`. Mai più di un livello di impilamento.
3. **Ogni agente chiude il passo con un resoconto** che contiene sempre la sezione
   *Consegna*:
   - codice del passo e branch;
   - file creati o modificati;
   - esito reale di `flutter analyze` e `flutter test` (o perché non è stato possibile);
   - cosa è disponibile per il passo successivo (es. provider, componenti, test);
   - richieste ad altri agenti (con il file che andrebbe modificato);
   - azioni richieste a Bruno.
4. **Il PM controlla la consegna** contro il criterio di fatto prima di segnalarla a Bruno
   per il merge. Se manca qualcosa, il passo resta "In corso" e il PM rilancia lo stesso
   agente con l'elenco puntuale di cosa manca.
5. **Un agente alla volta per area:** ogni agente ha al massimo un passo "In corso" e un
   branch attivo. In parallelo lavorano solo agenti diversi.
6. **Le specifiche partono in anticipo:** il PM scrive la specifica della milestone
   successiva mentre la corrente è in sviluppo, così lo sviluppatore non resta fermo.
   Il backend di una milestone può iniziare prima della chiusura della precedente se i suoi
   prerequisiti (indicati per passo) sono uniti.

### 1.4 Gestione dei bug

```
tester registra B-NNN in BUG.md (Aperto)
  └─► PM aggiunge al backlog la riga "Correggere B-NNN" (codice Px.y-Bn), agente e priorità
        └─► agente competente corregge su fix/b-nnn-<descrizione> e apre la PR
              └─► dopo il merge il tester ripete il test: B-NNN Risolto ─► Verificato
                    └─► PM segna Fatto la riga del backlog
```

- **Priorità della correzione** dalla gravità: Bloccante e Alta → priorità Alta, si
  correggono prima di qualunque nuovo passo dello stesso agente; Media → Media; Bassa → Bassa.
- **Una milestone non si chiude** con bug Bloccanti o Alti aperti. Rinviare un bug Medio o
  Basso alla milestone successiva richiede l'approvazione di Bruno, annotata nel backlog.
- Se un bug è in realtà un difetto della specifica (criterio ambiguo o sbagliato), il PM
  corregge la specifica con una PR `docs/` e lo indica nel backlog; il tester ripete la verifica.
- Lo stato in `BUG.md` lo cambia solo il tester; chi corregge indica `B-NNN` nel titolo
  della PR e nel resoconto.

### 1.5 Chiusura di una milestone

Il PM chiude una milestone quando: tutti i suoi passi sono Fatti; il tester ha dato
"superato" a tutti i criteri della roadmap e delle specifiche della milestone; non ci sono
bug Bloccanti o Alti aperti; `flutter analyze` e `flutter test` sono verdi su `main`; ogni
passo con codice ha il suo capitolo nel manuale. Il PM aggiorna lo stato in `ROADMAP.md` e
propone a Bruno i passi di avvio della milestone successiva.

### 1.6 Branch e pull request

| Agente | Prefisso | Esempio |
|---|---|---|
| project-manager | `docs/` | `docs/p0-1-spec-autenticazione` |
| sviluppatore | `feature/` | `feature/p0-11-accesso-backend` |
| designer | `design/` | `design/p0-13-schermate-accesso` |
| tester | `test/` | `test/p0-12-regole-accesso` |
| correzione di un bug (chiunque) | `fix/` | `fix/b-004-redirect-logout` |

- Nome: `<prefisso>/<codice passo in minuscolo con trattino>-<descrizione breve>`.
- Ogni agente fa push del proprio branch e **apre lui la PR** verso `main` (o verso il
  branch precedente nel caso impilato), con titolo `[P0.11] Descrizione` e il resoconto
  di consegna nella descrizione.
- Commit piccoli, in italiano. **Mai merge su `main`: lo fa solo Bruno.**
- Un passo = un branch = una PR. Passi piccoli dello stesso agente indicati come
  "stessa sessione" possono condividere un branch e una PR.

### 1.7 Quando serve una modifica nella cartella di un altro agente

1. L'agente **non la fa**. Se può proseguire, usa un ripiego dichiarato nel codice
   (dati finti con `// TODO: collegare al provider`, test marcato `skip` con motivo) e va avanti.
2. Scrive la richiesta nel resoconto e nella PR: agente destinatario, file, cosa serve, perché.
3. Il PM la trascrive nel backlog come passo di richiesta (`Px.y-Rn`), assegnato
   all'agente proprietario, con priorità Alta se blocca il percorso critico.
4. Se la richiesta cambia il comportamento previsto, il PM aggiorna prima la specifica.

Casi tipici: il designer ha bisogno di un pacchetto (es. caratteri tipografici) → lo chiede
allo sviluppatore, che lo aggiunge a `pubspec.yaml` e lo motiva in `DECISIONI.md`; il
designer ha bisogno di un provider o di un campo in più → richiesta allo sviluppatore; il
tester ha bisogno di una `Key` su un widget per i test → richiesta al designer.

### 1.8 Decisioni e approvazioni di Bruno

| Momento | Cosa decide o fa Bruno | Passo |
|---|---|---|
| Sempre | Merge di ogni PR su `main` (anche quelle del PM: unire una specifica significa approvarla) | tutti |
| M0 | Crea il progetto Firebase `popi-dev` e il repository GitHub con Actions attive | P0.4 |
| M0 | Sceglie una delle direzioni visive | P0.6 |
| M0 | Approva il design system (merge della PR di P0.10) | P0.10 |
| M0 | Esegue `flutterfire configure` sul proprio account e registra l'impronta SHA-1 per Google | P0.14 |
| M1 | Conferma la lista chiusa degli interessi e le fasce d'età dei figli | P1.1 |
| Ogni milestone | Approva il rinvio di bug Medi/Bassi | chiusure |
| M6 | Attiva il piano Blaze con un avviso di budget | M6 |
| M7 | Account Google Play Console e Apple Developer, testi legali definitivi, città pilota, numero di papà della beta, progetto `popi-prod` | M7 |

---

## 2. Passi di M0 — Fondamenta (dettaglio)

Legenda: **Prereq.** = passi che devono essere Fatti; **‖** = può andare in parallelo con.
I passi in **grassetto** nel titolo sono sul percorso critico (sezione 4).

### P0.1 — Specifica dell'accesso
- **Agente:** project-manager · **Branch:** `docs/p0-1-spec-autenticazione`
- **Prereq.:** nessuno · ‖ P0.3, P0.4, P0.5
- **Input:** VISIONE (punto 1), ROADMAP (M0), DECISIONI (login email + Google, 18+)
- **Output:** `docs/specifiche/autenticazione.md`
- **Fatto quando:** contiene tutte le sezioni richieste dal ruolo del PM; criteri numerati
  che coprono registrazione, verifica email, login email e Google, recupero password,
  logout, 18+ e consensi, utente non autenticato; per ogni errore previsto è scritto il
  messaggio atteso; PR unita.

### P0.2 — Modello dati comune
- **Agente:** project-manager · **Branch:** `docs/p0-2-modello-dati`
- **Prereq.:** nessuno (stessa sessione di P0.1, subito dopo) · ‖ P0.3, P0.4, P0.5
- **Input:** VISIONE, DECISIONI (posizione arrotondata, moderazione manuale), P0.1
- **Output:** `docs/specifiche/modello-dati.md`
- **Fatto quando:** elenca tutte le collezioni dell'MVP con campi, tipi, campi pubblici
  e privati e chi legge/scrive cosa; le collezioni di M0–M1 (`utenti`, profilo pubblico,
  consensi) sono complete, le altre almeno abbozzate; nessun campo per coordinate precise
  o nomi/foto dei figli; PR unita.

### P0.3 — Direzioni visive
- **Agente:** designer · **Branch:** `design/p0-3-direzioni-visive`
- **Prereq.:** nessuno · ‖ P0.1, P0.2, P0.4, P0.5
- **Input:** VISIONE (utenti tipo, tono), definizione del designer
- **Output:** `docs/design/DIREZIONI.md`
- **Fatto quando:** 2 o 3 direzioni, ciascuna con palette (codici colore e contrasto dei
  testi principali), tipografia, forma dei componenti, tono di icone e testi, anteprima
  descritta di benvenuto, elenco papà vicini e dettaglio evento; PR unita.

### P0.4 — Account e progetto Firebase (azione di Bruno)
- **Chi:** Bruno · **Prereq.:** nessuno · ‖ tutti
- **Compito:** creare il repository GitHub con Actions attive; creare il progetto Firebase
  `popi-dev` e abilitare Authentication (email/password e Google), Firestore e Storage.
- **Fatto quando:** Bruno conferma al PM nome del repository e ID del progetto.

### **P0.5 — Progetto Flutter e Emulator Suite**
- **Agente:** sviluppatore · **Branch:** `feature/p0-5-setup-progetto`
- **Prereq.:** nessuno · ‖ P0.1, P0.2, P0.3, P0.4
- **Input:** CLAUDE.md (stack e cartelle), DECISIONI
- **Output:** progetto Flutter Android + iOS, struttura cartelle di `CLAUDE.md` (cartelle
  vuote con `.gitkeep`), dipendenze dello stack, `firebase.json` con emulatori Auth,
  Firestore e Storage sul progetto dimostrativo `demo-popi`, avvio dell'app collegato agli
  emulatori in modalità sviluppo, `.gitignore` per i file di configurazione Firebase,
  istruzioni nel `README.md` e capitolo nel manuale.
- **Fatto quando:** `flutter analyze` senza problemi; `flutter test` verde; l'app si avvia
  su emulatore Android con gli emulatori Firebase accesi; `git ls-files` non contiene
  `google-services.json`, `GoogleService-Info.plist` né chiavi; PR unita.

### P0.6 — Scelta della direzione visiva (decisione di Bruno)
- **Chi:** Bruno · **Prereq.:** P0.3
- **Fatto quando:** il PM registra in DECISIONI la direzione scelta ed eventuali ritocchi.

### **P0.7 — Router e reindirizzamento**
- **Agente:** sviluppatore · **Branch:** `feature/p0-7-router-ci` (stessa sessione di P0.8)
- **Prereq.:** P0.5 · ‖ P0.9, P0.3, P0.10
- **Output:** `lib/core/router/` con go_router, schermate **segnaposto** definite dentro
  `lib/core/router/` (benvenuto, accesso, home), reindirizzamento basato su un provider
  dello stato di accesso (per ora simulabile).
- **Fatto quando:** con stato "non autenticato" ogni percorso interno porta al benvenuto
  (test unitario o widget dello sviluppatore); analyze e test verdi; PR unita.

### P0.8 — Verifica automatica sulle pull request
- **Agente:** sviluppatore · **Branch:** come P0.7
- **Prereq.:** P0.5, P0.4 (repository) · ‖ P0.9
- **Output:** `.github/workflows/` con `flutter analyze` e `flutter test` su ogni PR.
- **Fatto quando:** la PR di P0.7/P0.8 mostra il controllo eseguito e verde.

### P0.9 — Base di test
- **Agente:** tester · **Branch:** `test/p0-9-base-test`
- **Prereq.:** P0.5 · ‖ P0.7, P0.8, P0.10
- **Output:** struttura `test/regole/`, `test/schermate/`, `integration_test/`; strumenti
  per eseguire test delle regole Firestore contro l'emulatore; un test di avvio dell'app;
  istruzioni di esecuzione in testa ai file o nel manuale.
- **Fatto quando:** un test di regole d'esempio passa contro l'emulatore (lettura negata a
  utente non autenticato con le regole di partenza) e il test di avvio passa; esito dei
  comandi riportato; PR unita. Se le regole d'esempio richiedono modifiche a
  `firestore.rules`, le chiede allo sviluppatore.

### P0.10 — Design system e tema
- **Agente:** designer · **Branch:** `design/p0-10-design-system`
- **Prereq.:** P0.6, P0.5 · ‖ P0.7, P0.9, P0.11
- **Output:** `docs/design/DESIGN-SYSTEM.md`; `lib/core/theme/` (Material 3, chiaro e
  scuro); `lib/core/testi/` con i testi centralizzati; capitolo nel manuale.
- **Fatto quando:** il documento copre colori, tipografia, spaziature, componenti e stati;
  il tema è applicato all'app (segnaposto compresi, tramite `MaterialApp`) in chiaro e scuro;
  il contrasto dei testi principali è almeno 4,5:1; analyze e test verdi; **Bruno approva
  unendo la PR**. Se serve toccare `main.dart` per agganciare il tema, lo chiede allo
  sviluppatore (o lo sviluppatore predispone il punto di aggancio già in P0.5).

### **P0.11 — Accesso: backend**
- **Agente:** sviluppatore · **Branch:** `feature/p0-11-accesso-backend`
- **Prereq.:** P0.1, P0.2, P0.7 · ‖ P0.9, P0.10
- **Output:** modello utente minimo, servizio di accesso (registrazione, verifica email,
  login email e Google, recupero password, logout), salvataggio di 18+ e consensi con data
  e versione, provider per le schermate, reindirizzamento collegato al vero stato di accesso
  (anche "email non verificata" e "consensi mancanti"), prime regole Firestore, test unitari
  dei servizi, capitolo nel manuale; elenco dei provider nella PR.
- **Fatto quando:** analyze e test verdi; registrazione, verifica e login provati
  sull'emulatore Auth; le regole impediscono di scrivere il documento di un altro utente
  (provato sull'emulatore); PR unita.

### P0.12 — Test di backend dell'accesso
- **Agente:** tester · **Branch:** `test/p0-12-regole-accesso`
- **Prereq.:** P0.9, P0.11 · ‖ P0.13
- **Output:** test delle regole su utenti e consensi e dei servizi sull'emulatore; bug in `BUG.md`.
- **Fatto quando:** ogni criterio di `autenticazione.md` relativo a dati e permessi ha
  almeno un test; test verdi o bug registrati; PR unita.

### **P0.13 — Accesso: schermate**
- **Agente:** designer · **Branch:** `design/p0-13-schermate-accesso`
- **Prereq.:** P0.1, P0.10, P0.11 · ‖ P0.12, P1.2
- **Output:** benvenuto, registrazione, login, attesa verifica email, recupero password,
  18+ e consensi, logout; collegate ai provider di P0.11; sostituiscono i segnaposto
  (lo sviluppatore aggiorna i percorsi del router se serve: richiesta).
- **Fatto quando:** ogni schermata ha gli stati previsti dalla specifica in chiaro e scuro
  e su schermo da 360 dp; nessuna chiamata diretta a Firebase dalle schermate; analyze e
  test verdi; PR unita.

### P0.14 — Collegamento a `popi-dev`
- **Agente:** sviluppatore (istruzioni) + Bruno (esecuzione) · **Branch:** `feature/p0-14-collegamento-popi-dev`
- **Prereq.:** P0.4, P0.11 · ‖ P0.12, P0.13
- **Output:** istruzioni passo passo per `flutterfire configure`, SHA-1 per Google,
  configurazione per scegliere emulatori o `popi-dev`.
- **Fatto quando:** Bruno conferma il login con Google su un telefono Android contro
  `popi-dev`; nel repository non è entrato nessun file di configurazione con segreti.

### **P0.15 — Verifica completa dell'accesso e di M0**
- **Agente:** tester · **Branch:** `test/p0-15-verifica-m0`
- **Prereq.:** P0.8, P0.12, P0.13
- **Output:** widget test delle schermate di accesso, test di integrazione registrazione →
  verifica → login → logout sull'emulatore, tabella dei criteri di `autenticazione.md` e
  dei criteri M0 della roadmap, bug in `BUG.md`.
- **Fatto quando:** ogni criterio ha un esito; i falliti hanno un bug; PR unita.
  Seguono le correzioni (P0.15-Bn) secondo 1.4.

### **P0.16 — Chiusura di M0**
- **Agente:** project-manager · **Branch:** `docs/p0-16-chiusura-m0`
- **Prereq.:** P0.14, P0.15 e tutte le correzioni Bloccanti/Alte verificate
- **Fatto quando:** le condizioni di 1.5 sono vere; ROADMAP segna M0 "Fatto"; backlog
  aggiornato; PR unita.

---

## 3. Passi di M1 — Profilo e posizione (dettaglio)

### P1.1 — Specifica del profilo
- **Agente:** project-manager · **Branch:** `docs/p1-1-spec-profilo`
- **Prereq.:** P0.2 · ‖ tutto M0 dopo P0.2
- **Output:** `docs/specifiche/profilo.md`: onboarding, campi obbligatori e facoltativi con
  limiti di lunghezza, lista chiusa degli interessi, fasce d'età, foto (formati, peso,
  ritaglio), consenso alla posizione, arrotondamento (geohash di precisione 6), come si
  ricavano città e quartiere (e quali dati escono dal dispositivo per farlo), città manuale,
  modifica del profilo.
- **Fatto quando:** sezioni complete; criteri numerati che coprono i 5 criteri M1 della
  roadmap; Bruno ha confermato interessi e fasce d'età; PR unita.

### **P1.2 — Profilo: backend**
- **Agente:** sviluppatore · **Branch:** `feature/p1-2-profilo-backend`
- **Prereq.:** P1.1, P0.11 · ‖ P0.12, P0.13, P0.15
- **Output:** modello del profilo, servizio profilo, caricamento della foto su Storage,
  servizio posizione (permesso, lettura ad app aperta, arrotondamento **sul dispositivo**
  prima di qualsiasi scrittura), città manuale, reindirizzamento all'onboarding se il
  profilo è incompleto, regole Firestore e Storage del profilo, indici, test unitari
  (in particolare dell'arrotondamento), capitolo nel manuale, elenco dei provider.
- **Fatto quando:** analyze e test verdi; un test unitario dimostra che il dato scritto non
  contiene coordinate con più precisione del geohash 6; le regole sono provate
  sull'emulatore; PR unita.

### P1.3 — Test di backend del profilo
- **Agente:** tester · **Branch:** `test/p1-3-regole-profilo`
- **Prereq.:** P0.9, P1.2 · ‖ P1.4
- **Output:** test delle regole Firestore e Storage (nessuno modifica profilo o foto
  altrui, limiti su tipi e dimensioni), test sui dati scritti dal servizio posizione.
- **Fatto quando:** i criteri di `profilo.md` relativi a dati, permessi e privacy hanno un
  test; test verdi o bug registrati; PR unita.

### **P1.4 — Profilo: schermate**
- **Agente:** designer · **Branch:** `design/p1-4-schermate-profilo`
- **Prereq.:** P1.1, P1.2, P0.13 · ‖ P1.3
- **Output:** onboarding a passi, spiegazione e richiesta del permesso di posizione,
  inserimento manuale della città, scelta di interessi e figli, foto, il mio profilo,
  modifica; collegati ai provider di P1.2.
- **Fatto quando:** stati previsti dalla specifica (compreso permesso negato e rete
  assente) in chiaro e scuro, 360 dp; nessun campo per nomi o foto dei figli; la zona è
  mostrata solo come città/quartiere; analyze e test verdi; PR unita.

### **P1.5 — Verifica completa del profilo e di M1**
- **Agente:** tester · **Branch:** `test/p1-5-verifica-m1`
- **Prereq.:** P1.3, P1.4, P0.15
- **Output:** widget test, test di integrazione registrazione → onboarding (con e senza
  permesso di posizione) → profilo, lettura del database dell'emulatore per cercare
  coordinate precise, tabella dei criteri, bug.
- **Fatto quando:** ogni criterio di `profilo.md` e della roadmap M1 ha un esito; i falliti
  hanno un bug; PR unita.

### **P1.6 — Chiusura di M1**
- **Agente:** project-manager · **Branch:** `docs/p1-6-chiusura-m1`
- **Prereq.:** P0.16, P1.5 e correzioni Bloccanti/Alte verificate
- **Fatto quando:** condizioni di 1.5 vere; M1 "Fatto" nella roadmap; PR unita.

### P1.7 — Preparazione di M2: specifica dei papà vicini
- **Agente:** project-manager · **Branch:** `docs/p1-7-spec-papa-vicini`
- **Prereq.:** P1.1 · ‖ P1.2–P1.5
- **Output:** `docs/specifiche/papa-vicini.md`.
- **Fatto quando:** sezioni complete, criteri che coprono i criteri M2 della roadmap
  (raggi, fasce di distanza, filtri, esclusione di sé e dei bloccati in previsione di M3);
  PR unita prima della chiusura di M1.

---

## 4. Schema delle dipendenze e percorso critico M0–M1

```mermaid
flowchart LR
  classDef pm fill:#e8eef7,stroke:#3a5a8c
  classDef dev fill:#e9f5e9,stroke:#3c7a3c
  classDef des fill:#fbeee6,stroke:#b5652b
  classDef tes fill:#f3e8f7,stroke:#7a3c8c
  classDef bruno fill:#fff7cc,stroke:#a68b00
  classDef crit stroke-width:4px

  P01[P0.1 spec accesso]:::pm --> P02[P0.2 modello dati]:::pm
  P03[P0.3 direzioni visive]:::des --> P06[P0.6 scelta Bruno]:::bruno
  P04[P0.4 Firebase e GitHub]:::bruno
  P05[P0.5 setup progetto]:::dev
  P05 --> P07[P0.7 router]:::dev
  P05 --> P08[P0.8 CI]:::dev
  P04 --> P08
  P05 --> P09[P0.9 base test]:::tes
  P06 --> P010[P0.10 design system]:::des
  P05 --> P010
  P01 --> P011[P0.11 accesso backend]:::dev
  P02 --> P011
  P07 --> P011
  P09 --> P012[P0.12 test regole accesso]:::tes
  P011 --> P012
  P01 --> P013[P0.13 schermate accesso]:::des
  P010 --> P013
  P011 --> P013
  P04 --> P014[P0.14 collegamento popi-dev]:::bruno
  P011 --> P014
  P08 --> P015[P0.15 verifica M0]:::tes
  P012 --> P015
  P013 --> P015
  P014 --> P016[P0.16 chiusura M0]:::pm
  P015 --> P016

  P02 --> P11[P1.1 spec profilo]:::pm
  P11 --> P12[P1.2 profilo backend]:::dev
  P011 --> P12
  P12 --> P13[P1.3 test regole profilo]:::tes
  P09 --> P13
  P11 --> P14[P1.4 schermate profilo]:::des
  P12 --> P14
  P013 --> P14
  P13 --> P15[P1.5 verifica M1]:::tes
  P14 --> P15
  P015 --> P15
  P016 --> P16[P1.6 chiusura M1]:::pm
  P15 --> P16
  P11 --> P17[P1.7 spec papà vicini]:::pm

  class P05,P07,P011,P013,P14,P15,P16 crit
```

### Percorso critico

```
P0.5 → P0.7 → P0.11 → P0.13 → P1.4 → P1.5 → P1.6
                         ▲
P0.3 → P0.6 (Bruno) → P0.10   (ramo visivo: diventa critico se la scelta di Bruno tarda)
```

- **Il designer è il collo di bottiglia**: P0.3, P0.10, P0.13 e P1.4 sono tutti suoi e in
  sequenza. Per questo P0.3 parte subito e la scelta di Bruno (P0.6) va fatta appena
  possibile.
- Le specifiche (P0.1, P0.2, P1.1) devono essere unite prima che lo sviluppatore arrivi a
  P0.11 e P1.2: il PM le scrive per prime.
- Lo sviluppatore, finito P0.11, passa subito a P1.2 mentre designer e tester lavorano
  sull'accesso: è il parallelismo principale tra M0 e M1.

### Ondate di lavoro (chi lavora insieme)

| Ondata | project-manager | sviluppatore | designer | tester | Bruno |
|---|---|---|---|---|---|
| 1 | P0.1, P0.2 | P0.5 | P0.3 | — | P0.4 |
| 2 | P1.1 | P0.7 + P0.8 | (attesa P0.6) | P0.9 | P0.6, merge |
| 3 | P1.7 | P0.11 | P0.10 | — | merge, approva design system |
| 4 | — | P1.2, poi P0.14 | P0.13 | P0.12 | P0.14 |
| 5 | coordinamento | correzioni | P1.4 | P0.15, poi P1.3 | merge |
| 6 | P0.16 | correzioni | correzioni | P1.5 | merge |
| 7 | P1.6 | (avvio M2) | correzioni | verifiche dei fix | merge |

---

## 5. Passi di M2–M7 (grana grossa)

Da dettagliare (codici, prerequisiti, criteri di fatto) nel passo di chiusura della
milestone precedente. Ogni blocco segue il ciclo di 1.2.

### M2 — Papà vicini
1. PM: `papa-vicini.md` (già in P1.7).
2. Sviluppatore: query per geohash con raggio, calcolo della fascia di distanza, filtri,
   profilo pubblico (vista senza campi privati), indici; dati di prova a distanze note
   per l'emulatore.
3. ‖ Tester: test regole (il profilo pubblico non espone campi privati) e della logica delle fasce.
   ‖ Designer: elenco, selettore del raggio, filtri, profilo pubblico, stati.
4. Tester: verifica completa con gli utenti di prova. 5. PM: chiusura; in anticipo
   `contatti.md` e `sicurezza.md`.

### M3 — Contatti e sicurezza
> **Ciclo unico M3 + M4 (2026-12-02):** passi P3.1–P3.6 e P4.1–P4.6 dettagliati in
> [consegne/M3-M4-contatti-chat.md](consegne/M3-M4-contatti-chat.md), branch `integrazione/M3-M4`.

1. PM: `contatti.md`, `sicurezza.md` (effetti del blocco in ogni sezione, anche future).
2. Sviluppatore: richieste, contatti, blocchi, segnalazioni, regole; filtro dei bloccati
   applicato anche all'elenco di M2.
3. ‖ Tester: test regole (richieste duplicate, bloccati, segnalazioni non leggibili).
   ‖ Designer: richiesta con saluto, richieste ricevute, contatti, blocca, segnala.
4. Tester: verifica completa, compresa la regressione di M2. 5. PM: chiusura; in anticipo `chat.md`.

### M4 — Chat 1:1
1. PM: `chat.md` (motore riusabile per la chat dell'evento).
2. Sviluppatore: conversazioni, messaggi, paginazione, non letti, regole, segnala messaggio.
3. ‖ Tester: test regole (solo membri, solo contatti, bloccati).
   ‖ Designer: elenco conversazioni, conversazione, stati.
4. Tester: verifica completa con due utenti sull'emulatore. 5. PM: chiusura.

### M5 — Eventi e chat dell'evento
Può partire **dopo M1** per la parte eventi, in parallelo a M3/M4, solo se c'è un
designer libero; altrimenti segue M4. La chat dell'evento richiede M4.
1. PM: `eventi.md`.
2. Sviluppatore: eventi, partecipazione con transazione, eventi vicini, regole; poi chat
   dell'evento sul motore di M4.
3. ‖ Tester: test regole e concorrenza sull'ultimo posto.
   ‖ Designer: crea/modifica evento con scelta del luogo su `flutter_map`, elenco e mappa,
   dettaglio, partecipa, chat dell'evento.
4. Tester: verifica completa. 5. PM: chiusura.

### M6 — Notifiche push ed eliminazione account
**Prima: Bruno attiva il piano Blaze con un avviso di budget.**
1. PM: `notifiche.md`, `eliminazione-account.md`.
2. Sviluppatore: token FCM, Cloud Functions di invio e di pulizia, preferenze, apertura
   della schermata giusta dalla notifica, test delle Functions sull'emulatore.
3. ‖ Tester: test delle Functions e della cancellazione sull'emulatore.
   ‖ Designer: permesso notifiche, preferenze, flusso di eliminazione con conferma.
4. Tester: verifica su dispositivo Android reale (collegato a `popi-dev`). 5. PM: chiusura.

### M7 — Rifinitura e beta chiusa
**Prima: Bruno fornisce account store, testi legali, città pilota, numero di papà della beta.**
1. PM: `rilascio-beta.md` (checklist di pubblicazione).
2. Sviluppatore: accesso con Apple, progetto `popi-prod`, regole e indici pubblicati,
   fornitore di tile, build firmate.
3. Designer: icona, splash, schede degli store, revisione di accessibilità di tutte le schermate.
4. Tester: test di integrazione dei flussi principali, regressione completa, verifica di
   tutti i criteri MVP.
5. PM: chiusura dell'MVP; Bruno distribuisce su test interno Google Play e TestFlight.

---

## 6. Prompt di avvio dei passi immediati

Da copiare così come sono quando si lancia l'agente. Prima di lanciare, il PM segna il
passo "In corso" nel backlog.

### P0.1 + P0.2 — project-manager (subito)

```
Passi P0.1 e P0.2 di docs/PIANO-SVILUPPO.md.
Leggi CLAUDE.md, docs/VISIONE.md, docs/ROADMAP.md (M0 e M1), docs/DECISIONI.md e la
sezione 1 di docs/PIANO-SVILUPPO.md.
1) Scrivi docs/specifiche/autenticazione.md (P0.1): registrazione e login email con
   verifica, recupero password, login Google, logout, conferma 18+, consensi a informativa
   e termini (testi provvisori, con versione e data salvate), comportamento per utente non
   autenticato, email non verificata, consensi mancanti. Per ogni errore indica il
   messaggio atteso. Criteri di accettazione numerati CA1, CA2... verificabili
   sull'emulatore Auth. Suddivisione dei compiti con i codici P0.11, P0.12, P0.13, P0.15.
2) Scrivi docs/specifiche/modello-dati.md (P0.2): tutte le collezioni dell'MVP con campi,
   tipi, pubblico/privato e chi legge/scrive; complete quelle di M0–M1, abbozzate le
   altre. Nessun campo per coordinate precise né per nomi o foto dei figli.
Branch: docs/p0-1-spec-autenticazione per P0.1, docs/p0-2-modello-dati per P0.2 (puoi
creare il secondo dal primo). Aggiorna lo stato in docs/BACKLOG.md.
Fatto quando: valgono i criteri di fatto di P0.1 e P0.2 nel piano. Push e PR verso main
(per P0.2, PR impilata con "Dipende da #..." se P0.1 non è ancora unita). Non fare merge.
Resoconto con la sezione Consegna (sezione 1.3 del piano).
```

### P0.3 — designer (subito)

```
Passo P0.3 di docs/PIANO-SVILUPPO.md: direzioni visive.
Leggi CLAUDE.md, docs/VISIONE.md (utenti tipo e principi) e la sezione 1 del piano.
Crea docs/design/DIREZIONI.md con 2 o 3 direzioni visive davvero diverse tra loro, per
papà adulti (tono diretto e amichevole, mai infantile, niente estetica da template).
Per ciascuna: nome, idea in una frase, palette con codici esadecimali e rapporto di
contrasto dei testi principali su sfondo chiaro e scuro, tipografia (caratteri con
licenza libera), forma dei componenti, stile di icone e illustrazioni, tono dei testi con
3 esempi di frasi, anteprima descritta di: benvenuto, elenco dei papà vicini (solo
distanza per fasce, mai posizione esatta), dettaglio di un evento. Chiudi con un
confronto in tabella e la tua raccomandazione motivata.
Non scrivere ancora codice né DESIGN-SYSTEM.md: Bruno sceglie la direzione (passo P0.6).
Branch: design/p0-3-direzioni-visive. Push e PR verso main, non fare merge.
Fatto quando: vale il criterio di fatto di P0.3 nel piano.
Resoconto con la sezione Consegna (sezione 1.3 del piano) e le domande per Bruno.
```

### P0.5 — sviluppatore (subito)

```
Passo P0.5 di docs/PIANO-SVILUPPO.md: progetto Flutter ed Emulator Suite.
Leggi CLAUDE.md, docs/DECISIONI.md e le sezioni 1.1 e 1.7 del piano (i file che possiedi,
compresi main.dart, pubspec.yaml, lib/core/ tranne theme/ e testi/).
1) Crea il progetto Flutter per Android e iOS (nome del pacchetto popi, org coerente,
   indica la scelta nel resoconto) con la struttura cartelle di CLAUDE.md (cartelle vuote
   con .gitkeep, comprese lib/core/theme/ e lib/core/testi/ per il designer).
2) Aggiungi le dipendenze dello stack (Riverpod, go_router, firebase_core, firebase_auth,
   cloud_firestore, firebase_storage, geolocator, geoflutterfire_plus, flutter_map) solo se
   servono già in M0–M1; motiva in DECISIONI.md ogni dipendenza non elencata in CLAUDE.md.
3) Configura firebase.json con gli emulatori Auth, Firestore e Storage sul progetto
   dimostrativo demo-popi; in modalità sviluppo l'app si collega agli emulatori.
   Regole di partenza che negano tutto.
4) Prepara in main.dart un punto di aggancio per il tema del designer (ThemeData chiaro e
   scuro presi da lib/core/theme/, con un segnaposto finché non esiste).
5) .gitignore per google-services.json, GoogleService-Info.plist, firebase_options con
   chiavi; istruzioni nel README.md per avviare emulatori e app; capitolo
   "## P0.5 — Progetto ed emulatori" in fondo a docs/MANUALE.md.
Branch: feature/p0-5-setup-progetto. Push e PR verso main, non fare merge.
Fatto quando: flutter analyze senza problemi, flutter test verde, app avviata su
emulatore Android con gli emulatori Firebase accesi, git ls-files senza file di
configurazione con segreti. Se non puoi eseguire un controllo, dillo esplicitamente.
Resoconto con la sezione Consegna (sezione 1.3 del piano) e le azioni richieste a Bruno.
```

### P0.4 — Bruno (subito, checklist)

```
1. Crea il repository GitHub del progetto e verifica che GitHub Actions sia attivo.
2. Nella console Firebase crea il progetto popi-dev (piano gratuito Spark).
3. Abilita Authentication con i metodi Email/password e Google.
4. Crea il database Firestore (regione europea, es. europe-west) in modalità produzione.
5. Abilita Cloud Storage nella stessa regione.
6. Comunica al project-manager il nome del repository e l'ID del progetto.
```

### P0.7 + P0.8 — sviluppatore (dopo il merge di P0.5)

```
Passi P0.7 e P0.8 di docs/PIANO-SVILUPPO.md: router e verifica automatica.
Leggi CLAUDE.md, docs/specifiche/autenticazione.md se già unita, e il piano.
P0.7: in lib/core/router/ configura go_router con schermate segnaposto definite nella
stessa cartella (benvenuto, accesso, home) e un reindirizzamento basato su un provider
dello stato di accesso (per ora simulabile). Scrivi in test/providers/ un test che dimostri che da non autenticato ogni percorso
interno porta al benvenuto.
P0.8: in .github/workflows/ un workflow che esegue flutter analyze e flutter test su ogni
pull request verso main.
Branch: feature/p0-7-router-ci. Capitolo nel manuale. Push e PR verso main, non fare merge.
Fatto quando: valgono i criteri di fatto di P0.7 e P0.8 (il controllo è visibile e verde
sulla PR). Resoconto con la sezione Consegna.
```

### P0.9 — tester (dopo il merge di P0.5)

```
Passo P0.9 di docs/PIANO-SVILUPPO.md: base di test.
Leggi CLAUDE.md, il README per gli emulatori e le sezioni 1.1 e 1.4 del piano (le tue
cartelle: test/ tranne test/models, test/services, test/providers; integration_test/;
docs/BUG.md).
Crea test/regole/, test/schermate/ e integration_test/; prepara gli strumenti per
eseguire test delle regole Firestore contro l'emulatore sul progetto demo-popi (scegli e
motiva lo strumento nel resoconto; se serve una dipendenza in pubspec.yaml o una modifica
a firebase.json, chiedila allo sviluppatore). Scrivi un test di regole d'esempio (un
utente non autenticato non legge nessun documento) e un test di avvio dell'app.
Documenta in testa ai file o nel manuale come si eseguono.
Branch: test/p0-9-base-test. Push e PR verso main, non fare merge.
Fatto quando: vale il criterio di fatto di P0.9; riporta l'esito reale dei comandi.
Resoconto con la sezione Consegna.
```

### P0.10 — designer (dopo P0.6 e il merge di P0.5)

```
Passo P0.10 di docs/PIANO-SVILUPPO.md: design system e tema.
Leggi CLAUDE.md, docs/design/DIREZIONI.md, la direzione scelta da Bruno registrata in
docs/DECISIONI.md e il piano.
Scrivi docs/design/DESIGN-SYSTEM.md (colori, tipografia, spaziature, componenti, stati),
il tema Material 3 chiaro e scuro in lib/core/theme/ e i testi centralizzati in
lib/core/testi/. Aggancia il tema tramite il punto previsto in main.dart (se manca,
chiedilo allo sviluppatore). Se ti serve un pacchetto (es. caratteri), chiedilo allo
sviluppatore invece di modificare pubspec.yaml.
Branch: design/p0-10-design-system. Capitolo nel manuale. Push e PR, non fare merge.
Fatto quando: vale il criterio di fatto di P0.10 (contrasto almeno 4,5:1, analyze e test
verdi, segnaposto visibili in chiaro e scuro). Resoconto con la sezione Consegna.
```

---

## 7. Giro integrato M0 (2026-12-02)

Modalità decisa da Bruno per avviare subito lo sviluppo senza attendere i merge tra un
passo e l'altro. Vale **solo** per questo giro; dopo si torna al protocollo della sezione 1.

### Regole del giro
- **Un solo branch di integrazione:** `feature/m0-scheletro-accesso`, impilato su
  `docs/roadmap-mvp` (eccezione di 1.3 autorizzata per l'intero M0 ridotto). Tutti gli
  agenti committano lì, **uno alla volta, in sequenza**; nessun branch personale, nessun
  push né PR (li gestisce il coordinatore della sessione).
- **Passaggio di consegne nel file** [consegne/M0-giro-integrato.md](consegne/M0-giro-integrato.md):
  contiene i prompt e, in fondo, una sezione "Consegna — <agente>" che ogni agente compila
  prima di finire. L'agente successivo parte leggendo le consegne precedenti. Un passo è
  pronto per il successivo quando il suo criterio di fatto è soddisfatto, i commit sono sul
  branch e la consegna è scritta (al posto del merge di Bruno).
- **Solo emulatore:** Firebase gira sull'Emulator Suite con il progetto dimostrativo
  `demo-popi`. Nessun progetto reale: P0.4, P0.8 (CI) e P0.14 (Google su dispositivo) sono
  rinviati a Bruno. Il login con Google è fuori dal giro.
- **Ambiente:** Flutter 3.50.1 in `/opt/flutter/bin` (`export PATH=/opt/flutter/bin:$PATH`),
  firebase-tools e Java presenti; niente SDK Android né Mac. La verifica avviene con
  `flutter analyze`, `flutter test`, `flutter build web` e gli emulatori (host `127.0.0.1`).
  La piattaforma web serve solo per verificare la compilazione: non è un target dell'MVP.
- **Direzione visiva non ancora scelta (P0.6):** il designer realizza un tema **provvisorio**
  sobrio, isolato in `lib/core/theme/`, sostituibile senza toccare le schermate. P0.3 resta
  da fare in seguito.
- **Contratti tra agenti** fissati nel file delle consegne (percorsi e nomi delle
  schermate, file del tema, errori e validatori esposti dallo sviluppatore, chiavi dei
  widget per i test). Per evitare passaggi a vuoto, lo sviluppatore crea **segnaposto
  minimi** nei file del designer indicati dal contratto, marcati `// SEGNAPOSTO`; il
  designer ne riscrive il contenuto. È l'unica deroga alle cartelle di proprietà.

### Sequenza

| Ordine | Agente | Passi | Specifiche di riferimento |
|---|---|---|---|
| 1 | sviluppatore | P0.5 progetto ed emulatori + P0.7 router + P0.11 accesso backend e regole | `autenticazione.md`, `modello-dati.md` |
| 2 | designer | P0.10 tema provvisorio e testi + P0.13 schermate di accesso | `autenticazione.md` §3–4 |
| 3 | tester | P0.9 base di test + P0.12 test delle regole e dei servizi + P0.15 verifica completa come beta test | `autenticazione.md` §7, `modello-dati.md` §6 |
| 4 | project-manager | Revisione delle consegne, backlog, bug, piano delle correzioni e dei passi rinviati | — |

Le correzioni dei bug emersi seguono la sezione 1.4, sempre sullo stesso branch e in sequenza.

## 8. Scelta del modello per passo

Obiettivo: usare il modello meno costoso che basta al compito (haiku < sonnet < opus).
Predefinito di tutti gli agenti: **sonnet** (campo `model:` in `.claude/agents/`).

- **haiku**: operazioni meccaniche (stati di backlog/roadmap, chiusure di milestone, rilancio dei
  comandi di verifica, test ripetitivi, correzioni di bug evidenti già descritti in BUG.md).
- **sonnet**: lavoro ordinario (schermate da specifica, servizi CRUD e provider, test unitari e
  widget, specifiche semplici, revisioni, verifiche dei criteri di accettazione).
- **opus**: solo complessità reale (regole Firestore/Storage, privacy, geolocalizzazione e query
  per vicinanza, chat in tempo reale, transazioni, decisioni architetturali, debug difficili,
  specifiche con forti implicazioni di privacy: accesso, profilo, papà vicini, blocchi, chat,
  eliminazione account).

Assegnazioni principali: P0.11, P1.2 e i backend di M2–M6 su opus; P0.8, P0.16, P1.6 su haiku;
tutto il resto su sonnet. Nel dubbio si parte dal livello più basso.

**Escalation:** si ripete solo il pezzo fallito con il modello superiore se l'agente fallisce due
volte lo stesso criterio o incontra un problema di sicurezza/privacy.

**Risparmio token:** prompt brevi che rimandano ai file; resoconti concisi; `grep` o intervalli di
righe invece di rileggere file interi; test mirati prima della suite completa; più passi collegati
nella stessa sessione.
