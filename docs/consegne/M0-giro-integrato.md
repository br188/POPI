# Consegne — Giro integrato M0 (2026-12-02)

File di passaggio di consegne del `project-manager` per il giro descritto nella sezione 7
di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md). Contiene:
1. il contesto comune a tutti;
2. i contratti tra agenti;
3. i tre prompt di avvio (sviluppatore → designer → tester);
4. in fondo, le sezioni **Consegna** che ogni agente compila al termine del suo turno.

Gli agenti modificano questo file **solo** aggiungendo la propria sezione Consegna in fondo
(e completandola). Il resto lo modifica il project-manager.

---

## 1. Contesto comune

- **Branch:** `feature/m0-scheletro-accesso`, già esistente. Controlla con
  `git branch --show-current` di essere lì. Non creare altri branch, **non fare push** e
  non aprire PR. Un agente alla volta.
- **Commit:** piccoli, in italiano, ognuno terminante con le due righe:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  Claude-Session: https://claude.ai/code/session_016821osqavwihd316n6aczW
  ```
  A fine turno `git status` deve risultare pulito.
- **Flutter:** `export PATH=/opt/flutter/bin:$PATH` (Flutter 3.50.1). Niente SDK Android né
  Mac: si verifica con `flutter analyze`, `flutter test`, `flutter build web`.
- **Firebase:** solo Emulator Suite, progetto dimostrativo `demo-popi`, host `127.0.0.1`
  (gli avvisi su `::1` sono innocui). Porte: Auth 9099, Firestore 8080, interfaccia 4000.
  Per eseguire comandi con gli emulatori accesi e poi spenti:
  `firebase emulators:exec --project demo-popi --only auth,firestore "<comando>"`.
- **Fuori dal giro:** login con Google, progetto reale `popi-dev`, CI GitHub Actions,
  direzione visiva definitiva.
- **Specifiche:** [autenticazione.md](../specifiche/autenticazione.md) (flussi, messaggi,
  criteri CA1–CA27) e [modello-dati.md](../specifiche/modello-dati.md) (§3 `utenti/{uid}`,
  §6 regole R1–R16).
- **Segreti:** nessuna chiave reale. Le opzioni Firebase di `demo-popi` sono valori fittizi
  (es. `apiKey: 'demo-api-key'`, `projectId: 'demo-popi'`): ammessi nel repository perché i
  progetti `demo-` funzionano solo sugli emulatori. Mai `google-services.json` o
  `GoogleService-Info.plist`.

## 2. Contratti tra agenti

Servono perché designer e tester possano lavorare sul codice dello sviluppatore senza
tornare indietro. Chi ha bisogno di cambiarli lo scrive nella propria Consegna.

### 2.1 Percorsi e schermate
Il router (sviluppatore, `lib/core/router/`) usa queste classi, tutte con costruttore
`const` senza parametri obbligatori (tranne dove indicato). **Lo sviluppatore crea i file
come segnaposto minimi** con il commento `// SEGNAPOSTO: da riscrivere dal designer (P0.13)`;
il designer ne riscrive il contenuto mantenendo nome di classe e percorso del file.

| Percorso | Classe | File | Stati in cui è consentito (spec §2) |
|---|---|---|---|
| `/avvio` | `AvvioScreen` | `lib/features/auth/screens/avvio_screen.dart` | S0 |
| `/benvenuto` | `BenvenutoScreen` | `lib/features/auth/screens/benvenuto_screen.dart` | S1 |
| `/accedi` | `AccediScreen` | `lib/features/auth/screens/accedi_screen.dart` | S1 |
| `/registrati` | `RegistratiScreen` | `lib/features/auth/screens/registrati_screen.dart` | S1 |
| `/recupero-password` | `RecuperoPasswordScreen` (parametro facoltativo `emailIniziale`) | `lib/features/auth/screens/recupero_password_screen.dart` | S1 |
| `/verifica-email` | `VerificaEmailScreen` | `lib/features/auth/screens/verifica_email_screen.dart` | S2 |
| `/consensi` | `ConsensiScreen` | `lib/features/auth/screens/consensi_screen.dart` | S3 |
| `/home` | `HomeScreen` | `lib/features/home/screens/home_screen.dart` | S4 |
| `/informativa` | `TestoLegaleScreen(tipo: TipoTestoLegale.informativa)` | `lib/features/auth/screens/testo_legale_screen.dart` | tutti tranne S0 |
| `/termini` | `TestoLegaleScreen(tipo: TipoTestoLegale.termini)` | stesso file | tutti tranne S0 |

`TipoTestoLegale` è definito dallo sviluppatore in `lib/models/` (enum con `informativa` e `termini`).

### 2.2 Tema e testi
- `lib/core/theme/tema_app.dart` esporta `ThemeData temaChiaro()` e `ThemeData temaScuro()`.
  Lo sviluppatore crea il segnaposto (Material 3 con un colore di base) e lo usa in
  `MaterialApp.router` con `themeMode: ThemeMode.system`; il designer lo riscrive.
- `lib/core/testi/` è del designer: tutti i testi dell'interfaccia, compresi i messaggi di
  errore di spec §4, e i testi provvisori di informativa e termini.

### 2.3 Errori e validazione (sviluppatore)
- `ErroreAccesso` (enum in `lib/models/`), almeno: `emailNonValida`, `emailGiaRegistrata`,
  `credenzialiErrate`, `accountDisattivato`, `troppiTentativi`, `nessunaRete`, `sconosciuto`.
  Il servizio traduce i codici Firebase in questi valori; le azioni esposte dai provider
  falliscono solo con `ErroreAccesso`.
- Validatori puri (senza Flutter) in `lib/core/validazione/validatori_accesso.dart` per
  email, password, conferma password: restituiscono `null` se valido oppure un valore enum
  `ErroreCampo` (es. `emailVuota`, `emailNonValida`, `passwordVuota`, `passwordNonConforme`,
  `passwordTroppoLunga`, `passwordDiverse`). Il designer associa a ogni valore il testo di
  spec §4.
- Pulizia dell'email (trim e minuscolo) nel servizio, non nelle schermate.

### 2.4 Provider (sviluppatore → designer)
Nomi indicativi: lo sviluppatore elenca quelli reali nella sua Consegna.
- `statoAccessoProvider` → stato S0–S4 (con l'email dell'utente quando serve).
- Azioni: registra (email, password, maggiorenne, consensi), accedi, esci, invia di nuovo la
  verifica, ricarica l'utente ("Ho confermato"), invia recupero password, salva consensi.
- Ogni azione espone lo stato "in corso" per disattivare i pulsanti (CA6).
- Il servizio di accesso e il repository utenti sono dietro **interfacce astratte**
  sovrascrivibili con `ProviderScope(overrides: ...)`, così i test usano finti.

### 2.5 Chiavi dei widget (designer → tester)
Convenzione `Key('<schermata>_<elemento>')`, almeno:
`registrati_email`, `registrati_password`, `registrati_conferma`, `registrati_maggiorenne`,
`registrati_consensi`, `registrati_invia`, `accedi_email`, `accedi_password`, `accedi_invia`,
`accedi_password_dimenticata`, `recupero_email`, `recupero_invia`, `verifica_confermato`,
`verifica_reinvia`, `verifica_esci`, `consensi_maggiorenne`, `consensi_accetto`,
`consensi_continua`, `consensi_esci`, `home_esci`, `benvenuto_crea_account`, `benvenuto_accedi`.

### 2.6 Cartelle dei test
Lo sviluppatore scrive i suoi test unitari in `test/models/`, `test/services/`,
`test/providers/`, `test/core/`; il tester in `test/regole/`, `test/schermate/`,
`test/flussi/` e `integration_test/`.

---

## 3. Prompt di avvio

### 3.1 Sviluppatore — P0.5 + P0.7 + P0.11

```
Sei lo sviluppatore di POPI. Giro integrato M0: passi P0.5, P0.7 e P0.11.

Leggi prima: CLAUDE.md; docs/PIANO-SVILUPPO.md sezioni 1.1 e 7; docs/consegne/M0-giro-integrato.md
sezioni 1 e 2 (contesto e contratti: sono vincolanti); docs/specifiche/autenticazione.md;
docs/specifiche/modello-dati.md; docs/DECISIONI.md.

Lavori sul branch feature/m0-scheletro-accesso (verificalo), senza push né PR.
export PATH=/opt/flutter/bin:$PATH

Cosa fare:
1. P0.5 — Crea il progetto Flutter nella radice del repository (nome pacchetto popi,
   piattaforme android, ios e web; web solo per verificare la compilazione). Conserva il
   README.md e il .gitignore esistenti integrandoli, non sovrascriverli. Crea la struttura
   cartelle di CLAUDE.md. Aggiungi solo le dipendenze che servono ora (Riverpod, go_router,
   firebase_core, firebase_auth, cloud_firestore e quanto serve ai test); motiva in
   docs/DECISIONI.md (aggiungendo righe) ogni dipendenza non citata in CLAUDE.md.
   firebase.json con emulatori auth (9099), firestore (8080), interfaccia (4000) e
   .firebaserc con demo-popi; opzioni Firebase fittizie per demo-popi; in main.dart l'app
   si collega agli emulatori su 127.0.0.1 (attivo per impostazione predefinita, disattivabile
   con --dart-define). storage.rules che nega tutto.
2. P0.7 — Router go_router in lib/core/router/ con i percorsi del contratto 2.1 e il
   reindirizzamento degli stati S0–S4 (spec §2). Crea i segnaposto minimi delle schermate e
   del tema indicati nei contratti 2.1 e 2.2, marcati // SEGNAPOSTO.
3. P0.11 — Servizio di accesso dietro interfaccia astratta (registrazione, invio verifica,
   ricarica utente, accesso, uscita, recupero password), traduzione degli errori in
   ErroreAccesso, validatori del contratto 2.3, modello e repository di utenti/{uid}
   (modello-dati §3, versioni correnti come costanti), provider del contratto 2.4,
   firestore.rules che realizzano esattamente R1–R16 di modello-dati §6. Gestione esplicita
   di rete assente e timeout (15 s). Nessuna chiamata a Firebase fuori da lib/services/.
4. Test unitari tuoi (contratto 2.6): validatori, traduzione degli errori, calcolo dello
   stato S0–S4, reindirizzamento del router (da ospite /home porta a /benvenuto), modello
   utenti con toMap/fromMap.
5. Prova a mano le regole almeno per R3, R4, R5, R7 sull'emulatore (es. con uno script
   REST in una cartella temporanea fuori dal repo) e riporta l'esito.
6. Aggiungi in fondo a docs/MANUALE.md i capitoli "P0.5 — Progetto ed emulatori",
   "P0.7 — Router" e "P0.11 — Servizio di accesso e regole", in tono didattico.
7. Aggiungi in fondo a docs/consegne/M0-giro-integrato.md la sezione
   "## Consegna — sviluppatore" con: file creati, provider disponibili con firma e uso,
   come avviare app ed emulatori, segnaposto creati, scelte fatte, esito reale dei comandi,
   cosa non hai potuto verificare, richieste al designer o al tester.

Fatto quando:
- flutter analyze senza problemi; flutter test verde; flutter build web termina senza errori;
- firebase emulators:exec --project demo-popi --only auth,firestore "echo ok" parte e termina;
- esistono tutte le classi e i file dei contratti 2.1–2.4;
- git ls-files non contiene google-services.json, GoogleService-Info.plist né chiavi reali;
- capitoli del manuale e Consegna scritti; commit sul branch con le due righe di attribuzione
  (Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com> e
  Claude-Session: https://claude.ai/code/session_016821osqavwihd316n6aczW); git status pulito.

Comandi di verifica da riportare con l'esito reale:
  flutter pub get && flutter analyze && flutter test && flutter build web
  firebase emulators:exec --project demo-popi --only auth,firestore "echo ok"
Non dichiarare fatto ciò che non hai eseguito: se un comando fallisce per l'ambiente,
scrivilo nella Consegna con l'errore.
```

### 3.2 Designer — P0.10 (provvisorio) + P0.13

```
Sei il designer di POPI. Giro integrato M0: passi P0.10 (tema provvisorio) e P0.13
(schermate di accesso).

Leggi prima: CLAUDE.md; docs/PIANO-SVILUPPO.md sezione 7; docs/consegne/M0-giro-integrato.md
sezioni 1 e 2 (contratti vincolanti) e la sezione "Consegna — sviluppatore" in fondo
(provider reali, segnaposto, come avviare l'app); docs/specifiche/autenticazione.md §2–4
e §7; docs/VISIONE.md (tono per papà adulti).

Lavori sul branch feature/m0-scheletro-accesso (verificalo), senza push né PR.
export PATH=/opt/flutter/bin:$PATH

Cosa fare:
1. P0.10 provvisorio — Bruno non ha ancora scelto la direzione visiva. Realizza un tema
   sobrio e neutro, Material 3, chiaro e scuro, in lib/core/theme/tema_app.dart (funzioni
   temaChiaro() e temaScuro() del contratto 2.2), con colori, tipografia e spaziature
   raccolti in costanti in lib/core/theme/, così che cambiare direzione significhi cambiare
   solo quei file. Contrasto dei testi principali almeno 4,5:1. Niente caratteri da
   scaricare (nessuna nuova dipendenza). Scrivi docs/design/DESIGN-SYSTEM.md marcato
   "PROVVISORIO — in attesa della direzione visiva (P0.3, P0.6)" con colori, tipografia,
   spaziature, componenti usati e stati.
2. Testi in lib/core/testi/: tutti i testi delle schermate, i messaggi di errore di spec §4
   associati a ErroreAccesso ed ErroreCampo, i testi provvisori di informativa e termini
   (brevi, chiaramente marcati "provvisori").
3. P0.13 — Riscrivi i segnaposto del contratto 2.1 (stessi nomi di classe e file):
   Avvio, Benvenuto, Registrati, Accedi, Recupero password, Verifica email (con conto alla
   rovescia di 60 s), Consensi, Testo legale, Home segnaposto con "Esci" e conferma.
   Collegali ai provider della Consegna dello sviluppatore con ref.watch/ref.read: niente
   import di firebase_* in lib/features/. Pulsanti disattivati con indicatore durante le
   operazioni; errori sotto i campi o in un messaggio come da spec §4; password svuotata
   dopo "credenziali errate". Widget piccoli in lib/features/auth/widgets/. Chiavi del
   contratto 2.5. Semantics sui controlli principali, aree toccabili di almeno 48x48,
   nessun overflow a 360x640 dp e con testo al 130%, in chiaro e scuro.
4. Se ti serve un provider, un campo o una modifica al router, non toccare i file dello
   sviluppatore: usa un ripiego marcato // TODO: collegare al provider e scrivilo nella Consegna.
5. Aggiungi in fondo a docs/MANUALE.md il capitolo "P0.10 e P0.13 — Tema provvisorio e
   schermate di accesso".
6. Aggiungi in fondo a docs/consegne/M0-giro-integrato.md la sezione
   "## Consegna — designer": schermate e componenti, scelte di design, chiavi effettive,
   ripieghi rimasti, richieste allo sviluppatore, esito reale dei comandi.

Fatto quando:
- flutter analyze senza problemi; flutter test verde (compresi i test dello sviluppatore);
  flutter build web senza errori;
- nessun commento // SEGNAPOSTO rimasto nei file del designer e nessun import firebase_* in
  lib/features/ (verifica con grep);
- tutte le chiavi del contratto 2.5 presenti (verifica con grep);
- DESIGN-SYSTEM.md provvisorio, capitolo del manuale e Consegna scritti; commit sul branch
  con le due righe di attribuzione (Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com> e
  Claude-Session: https://claude.ai/code/session_016821osqavwihd316n6aczW); git status pulito.

Comandi di verifica da riportare con l'esito reale:
  flutter analyze && flutter test && flutter build web
  grep -rn "SEGNAPOSTO" lib/features lib/core/theme
  grep -rn "package:firebase_\|package:cloud_firestore" lib/features
```

### 3.3 Tester — P0.9 + P0.12 + P0.15 (beta test)

```
Sei il tester di POPI. Giro integrato M0: passi P0.9 (base di test), P0.12 (test delle
regole e dei servizi) e P0.15 (verifica completa, come primo beta test dell'accesso).

Leggi prima: CLAUDE.md; docs/PIANO-SVILUPPO.md sezioni 1.4 e 7;
docs/consegne/M0-giro-integrato.md per intero, comprese le sezioni "Consegna — sviluppatore"
e "Consegna — designer"; docs/specifiche/autenticazione.md (criteri CA1–CA27);
docs/specifiche/modello-dati.md §6 (regole R1–R16); docs/BUG.md.

Lavori sul branch feature/m0-scheletro-accesso (verificalo), senza push né PR.
export PATH=/opt/flutter/bin:$PATH
Scrivi solo in test/regole/, test/schermate/, test/flussi/, integration_test/ e docs/BUG.md
(più la tua Consegna in fondo al file delle consegne). Non correggere il codice dell'app.

Cosa fare:
1. P0.9 — Prepara l'esecuzione dei test contro l'emulatore. Suggerimento (scegli e motiva):
   test Dart in test/regole/ che, con gli emulatori accesi tramite
   firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole",
   creano utenti con l'API REST dell'emulatore Auth
   (http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key)
   e leggono/scrivono Firestore via REST (http://127.0.0.1:8080/v1/projects/demo-popi/...)
   con il token ottenuto; pulizia tra i test con
   DELETE http://127.0.0.1:8080/emulator/v1/projects/demo-popi/databases/(default)/documents
   e DELETE http://127.0.0.1:9099/emulator/v1/projects/demo-popi/accounts.
   I test di regole devono essere saltati con un messaggio chiaro se l'emulatore non è
   acceso, così flutter test da solo resta verde. Se ti serve una dipendenza in
   pubspec.yaml (es. http come dev_dependency), non aggiungerla tu: verifica se c'è già,
   altrimenti scrivilo come bug/richiesta allo sviluppatore e usa dart:io HttpClient.
2. P0.12 — Un test per ciascuna regola R1–R16 e test sui codici dell'emulatore per CA1,
   CA2, CA5, CA17, CA19 (codici letti da /emulator/v1/projects/demo-popi/oobCodes).
3. P0.15 — Widget test in test/schermate/ e test di flusso in test/flussi/ con i servizi
   finti (ProviderScope overrides, vedi Consegna dello sviluppatore) per i criteri W.
   Controlli C con grep e con i comandi. Poi una sessione esplorativa da "beta tester":
   percorri i flussi nei widget test come farebbe un papà (errori di battitura, doppio
   tocco, rete assente, uscita a metà registrazione, testo ingrandito, tema scuro, 360 dp)
   e annota problemi di chiarezza dei testi o di usabilità.
4. Registra ogni difetto in docs/BUG.md nel formato della tua definizione (ID B-001...,
   gravità, passi, atteso/ottenuto, area, agente competente, stato Aperto). Le osservazioni
   di usabilità che non sono difetti mettile nella Consegna, non in BUG.md.
5. Aggiungi in fondo a docs/consegne/M0-giro-integrato.md la sezione "## Consegna — tester"
   con: tabella CA1–CA27 e R1–R16 (superato / fallito / non verificabile e perché), test
   aggiunti, esito reale dei comandi, bug per gravità e agente, osservazioni da beta test.

Fatto quando:
- ogni criterio CA1–CA27 e ogni regola R1–R16 ha un esito nella tabella;
- ogni criterio fallito ha un bug collegato in docs/BUG.md;
- flutter analyze senza problemi; flutter test verde o con fallimenti tutti collegati a bug;
  i test di regole eseguiti davvero con l'emulatore acceso;
- Consegna scritta; commit sul branch con le due righe di attribuzione
  (Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com> e
  Claude-Session: https://claude.ai/code/session_016821osqavwihd316n6aczW); git status pulito.

Comandi di verifica da riportare con l'esito reale:
  flutter analyze
  flutter test
  firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole"
  flutter build web
```

---

## 4. Consegne degli agenti

Ogni agente aggiunge qui sotto la propria sezione, nell'ordine del giro.
