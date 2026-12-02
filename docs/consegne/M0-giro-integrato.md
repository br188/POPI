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

## Consegna — sviluppatore

**Passi:** P0.5 + P0.7 + P0.11 · **Branch:** `feature/m0-scheletro-accesso` · nessun push né PR.

### File creati o modificati
- **Progetto (P0.5):** `pubspec.yaml`, `pubspec.lock`, `analysis_options.yaml`, `.metadata`,
  `android/`, `ios/`, `web/` (da `flutter create --org it.popi --project-name popi`),
  `.gitignore` (righe aggiunte in fondo, comprese `google-services.json` e
  `GoogleService-Info.plist`), `firebase.json`, `.firebaserc` (`demo-popi`),
  `firestore.indexes.json` (vuoto), `storage.rules` (nega tutto),
  `android/app/src/debug/AndroidManifest.xml` (HTTP in chiaro solo in debug, per gli emulatori),
  `README.md` (sezione "Avvio in sviluppo"), `docs/DECISIONI.md` (6 righe aggiunte).
- **App:** `lib/main.dart`, `lib/core/app/popi_app.dart`.
- **Router (P0.7):** `lib/core/router/percorsi.dart`, `reindirizzamento.dart`, `router_app.dart`.
- **Modelli:** `lib/models/` → `tipo_testo_legale.dart`, `versioni_consensi.dart`,
  `errore_accesso.dart` (`ErroreAccesso` + `EccezioneAccesso`), `errore_campo.dart`,
  `utente_auth.dart`, `documento_utente.dart`, `stato_accesso.dart`, `stato_operazione.dart`.
- **Validatori:** `lib/core/validazione/validatori_accesso.dart`.
- **Servizi:** `lib/services/` → `servizio_accesso.dart` (interfaccia),
  `firebase_servizio_accesso.dart`, `repository_utenti.dart` (interfaccia),
  `firestore_repository_utenti.dart`, `traduzione_errori.dart`,
  `inizializzazione_firebase.dart`, `opzioni_firebase_demo.dart` (valori fittizi).
- **Provider:** `lib/providers/` → `servizi_provider.dart`, `flusso_stato_accesso.dart`,
  `stato_accesso_provider.dart`, `azioni_accesso_provider.dart`.
- **Regole:** `firestore.rules`.
- **Test:** `test/models/` (2 file), `test/core/` (validatori, router, app intera),
  `test/services/` (traduzione errori, servizio Auth, repository), `test/providers/`
  (flusso stato, azioni) e `test/providers/finti_accesso.dart` (finti riutilizzabili).
- **Manuale:** capitoli P0.5, P0.7, P0.11 in fondo a `docs/MANUALE.md`.

### Segnaposto creati (da riscrivere dal designer)
Tutti con `// SEGNAPOSTO: da riscrivere dal designer (P0.13)` (il tema con `(P0.10)`):
`lib/core/theme/tema_app.dart` (`temaChiaro()`, `temaScuro()`),
`lib/features/auth/screens/` → `avvio_screen.dart`, `benvenuto_screen.dart`,
`accedi_screen.dart`, `registrati_screen.dart`,
`recupero_password_screen.dart` (`RecuperoPasswordScreen({String? emailIniziale})`),
`verifica_email_screen.dart`, `consensi_screen.dart`,
`testo_legale_screen.dart` (`TestoLegaleScreen({required TipoTestoLegale tipo})`),
`lib/features/home/screens/home_screen.dart`. Più `lib/features/auth/widgets/.gitkeep`
(si può cancellare quando arriva il primo widget).

### Provider disponibili (firma e uso)
Import: `package:popi/providers/...`. **Nelle schermate usare
`import 'package:material_ui/material_ui.dart';`** (in Flutter 3.50 `flutter/material.dart` è deprecato).

| Provider | Tipo | Uso |
|---|---|---|
| `statoAccessoProvider` | `Provider<StatoAccesso>` | `ref.watch(...)` → `.fase` (`FaseAccesso.caricamento/ospite/daVerificare/senzaConsensi/attivo`), `.email` (S2–S4), `.uid`, `.errore` (`ErroreAccesso?`, solo in S0: es. `nessunaRete` dopo 10 s → mostrare "Riprova") |
| `flussoStatoAccessoProvider` | `StreamProvider<StatoAccesso>` | Per "Riprova" in Avvio: `ref.invalidate(flussoStatoAccessoProvider)` |
| `registrazioneProvider` | `NotifierProvider.autoDispose<RegistrazioneNotifier, StatoOperazione>` | `ref.read(registrazioneProvider.notifier).registra(email:, password:, maggiorenne:, consensiAccettati:)` → `Future<bool>` |
| `accessoProvider` | idem `AccessoNotifier` | `.accedi(email:, password:)` → `Future<bool>` |
| `uscitaProvider` | idem `UscitaNotifier` | `.esci()` → `Future<bool>` |
| `reinvioVerificaProvider` | idem `ReinvioVerificaNotifier` | `.invia()` → `Future<bool>` (il conto alla rovescia di 60 s è della schermata) |
| `ricaricaUtenteProvider` | idem `RicaricaUtenteNotifier` | `.ricarica()` → `Future<bool>`: `true` se ora l'email è verificata; se `false` e `stato.errore == null` mostrare "L'email non risulta ancora confermata." |
| `recuperoPasswordProvider` | idem `RecuperoPasswordNotifier` | `.invia(email)` → `Future<bool>`; se `true` mostrare sempre il messaggio di §3.6 |
| `consensiProvider` | idem `ConsensiNotifier` | `.salva(maggiorenne:, consensiAccettati:)` → `Future<bool>` |
| `servizioAccessoProvider` | `Provider<ServizioAccesso>` | solo per i test (override) |
| `repositoryUtentiProvider` | `Provider<RepositoryUtenti>` | solo per i test (override) |
| `routerProvider` | `Provider<GoRouter>` | già usato da `PopiApp` |

`StatoOperazione`: `inCorso` (disattivare il pulsante e mostrare l'indicatore), `errore`
(`ErroreAccesso?`), `riuscita`. Ogni notifier ha `reimposta()` per nascondere un errore.
Una seconda chiamata mentre la prima è in corso è ignorata (restituisce `false`, nessuna
chiamata al servizio). Le azioni non lanciano mai eccezioni: l'errore è solo in `stato.errore`.
Dopo accesso, registrazione, "Ho confermato", consensi e uscita **non serve navigare**: il
router porta da solo alla schermata della nuova fase.

Altri elementi per il designer:
- `ErroreAccesso`: `emailNonValida`, `emailGiaRegistrata`, `passwordDebole` (rifiuto di
  Firebase: usare lo stesso testo di "password non conforme"), `credenzialiErrate`,
  `accountDisattivato`, `troppiTentativi`, `nessunaRete`, `sconosciuto`.
- `ErroreCampo`: `emailVuota`, `emailNonValida`, `passwordVuota`, `passwordNonConforme`,
  `passwordTroppoLunga`, `passwordDiverse`, più `maggiorenneMancante` e `consensiMancanti`
  (le due caselle).
- Validatori (`lib/core/validazione/validatori_accesso.dart`): `validaEmail`,
  `validaPasswordNuova` (registrazione), `validaPasswordAccesso` (accesso: solo non vuota),
  `validaConfermaPassword(password, conferma)`, `validaMaggiorenne(bool?)`, `validaConsensi(bool?)`.
- Percorsi in `lib/core/router/percorsi.dart` (`Percorsi.accedi`, ...). Recupero con email
  già scritta: `context.push(Percorsi.recuperoPassword, extra: email)`. Testi legali:
  `context.push(Percorsi.informativa)` / `Percorsi.termini` (consentiti in S1–S4).
- `VersioniConsensi.informativa` / `.termini` in `lib/models/versioni_consensi.dart`.

### Come avviare app ed emulatori
```bash
export PATH=/opt/flutter/bin:$PATH
flutter pub get
firebase emulators:start --project demo-popi --only auth,firestore   # UI: http://127.0.0.1:4000
flutter run                                   # emulatori su 127.0.0.1 (predefinito)
flutter run --dart-define=HOST_EMULATORI=10.0.2.2   # da emulatore Android
flutter run --dart-define=USA_EMULATORI=false       # solo con progetto reale (P0.14)
```

### Struttura dati Firestore
Solo `utenti/{uid}` con gli 8 campi di modello-dati §3, date sempre con
`FieldValue.serverTimestamp()`. Creazione con `set` di tutti i campi; aggiornamento (S3 con
documento esistente) con `update` di tutti i campi tranne `creatoIl`. Nessuna email salvata.

### Scelte fatte
- Logica di registrazione nei provider (crea account → salva consensi → invia verifica):
  fallisce solo se fallisce la creazione dell'account; gli altri due passi, se falliscono,
  vengono registrati nel log e recuperati da S3 / "Invia di nuovo" (spec §3.3).
- `ricaricaUtente`: se l'account è stato eliminato o disattivato fa l'uscita e lo stato
  torna S1 (spec §4, ultima riga). Il controllo avviene a "Ho confermato"; non c'è ancora un
  controllo periodico o alla ripresa dell'app.
- Il flusso dello stato non torna ad Avvio mentre aspetta il documento (es. dopo "Ho
  confermato" resta in S2 finché non sa se andare a S3 o S4); dopo 10 s senza risposta
  emette S0 con `nessunaRete`.
- **R16 più restrittiva:** `allow list: if false`, quindi è negata qualsiasi query sulla
  collezione `utenti`, anche filtrata sul proprio id. L'app legge solo con `get`/`snapshots`
  sul singolo documento.
- Nessun generatore di codice (freezed/riverpod_generator); test dei servizi con `Fake` di
  `flutter_test`; `cupertino_icons` rimossa; `fake_async` aggiunta come dev-dependency
  (motivi in DECISIONI).

### Esito reale dei comandi (2026-12-02)
- `flutter pub get && flutter analyze && flutter test && flutter build web` → codice di
  uscita 0: "Got dependencies!", "No issues found!", "+110: All tests passed!",
  "✓ Built build/web".
- `firebase emulators:exec --project demo-popi --only auth,firestore "echo ok"` → stampa
  `ok`, "Script exited successfully (code 0)", emulatori spenti (avvisi su `::1` innocui).
- `git ls-files | grep -iE "google-services|GoogleService-Info|\.env|firebase_options"` → nessun risultato.
- **Prova manuale delle regole** con script REST (fuori dal repository) dentro
  `firebase emulators:exec`: 19 casi, tutti con l'esito atteso — R1 403, R2 403, **R3 200**,
  **R4 403**, **R5 200** (email non verificata), R6 403, **R7 403**, R8 403, R9 403, R10 403,
  R11 200, R11b (versione cambiata senza nuova data) 403, R12 403, R13 403, R14 403,
  R15 lettura e scrittura 403, R16 403, creazione con le stesse mappe dell'app 200.

### Cosa non ho potuto verificare
- Avvio dell'app su emulatore Android o simulatore iOS (niente SDK Android né Mac nel
  container) e quindi il collegamento reale `FirebaseServizioAccesso` ↔ emulatore Auth da
  Flutter: i servizi sono provati con finti e le regole via REST. La build iOS richiede
  iOS 15 (già impostato nel progetto) per Firebase Apple SDK 13.
- Registrazione, codici `VERIFY_EMAIL`/`PASSWORD_RESET` e login sull'emulatore con l'SDK
  Flutter: li verifica il tester via REST (P0.12).

### Richieste
**Al designer**
1. Riscrivere i segnaposto mantenendo nomi di classe, file e costruttori (sopra).
2. In Avvio: se `stato.errore != null` mostrare il messaggio di rete e "Riprova" →
   `ref.invalidate(flussoStatoAccessoProvider)`.
3. Convalidare i campi con i validatori **prima** di chiamare le azioni (CA3); svuotare il
   campo password quando `errore == ErroreAccesso.credenzialiErrate`.
4. Per "Ho confermato" usare il valore restituito da `ricarica()` (vedi tabella).
5. Non serve `context.go` dopo le azioni: ci pensa il router.

**Al tester**
1. I finti `ServizioAccessoFinto` e `RepositoryUtentiFinto` (con contatori di chiamate,
   `prossimoErrore`, `attesa` per simulare "in corso", `emailVerificataSulServer`) sono in
   `test/providers/finti_accesso.dart`: importali pure; se servono modifiche chiedile a me.
2. Nei widget test usa `PopiApp` dentro `ProviderScope(overrides: [...])`. Se crei il
   router a mano, ascoltalo con `container.listen(routerProvider, ...)`: in Riverpod 3 un
   provider solo letto viene messo in pausa e non segue più lo stato.
3. Se un finto non emette mai lo stato iniziale resta attivo il timer di 10 s del flusso:
   usa `tester.pump(const Duration(seconds: 11))` per provare il caso "nessuna rete" in Avvio.
4. CA5 via REST prova l'emulatore, non il nostro codice: la pulizia dell'email del servizio
   è coperta da `test/services/firebase_servizio_accesso_test.dart`.
5. Per le date del server via REST: `documents:commit` con `updateTransforms`
   (`setToServerValue: "REQUEST_TIME"`).

**Al project-manager**
- `git status` non è del tutto pulito: `.claude/agents/{designer,project-manager,sviluppatore,tester}.md`
  risultano modificati (riga `model:` da `inherit` a `sonnet`) già dall'ambiente, non da me.
  Non li ho toccati né committati: decidi tu se tenerli o ripristinarli.
- CI (P0.8), `popi-dev` e login Google (P0.14) restano da fare.

## Consegna — designer

**Passi:** P0.10 (provvisorio) + P0.13 · **Branch:** `feature/m0-scheletro-accesso` · nessun push né PR.

### Schermate e componenti
- **Tema** (`lib/core/theme/`): `tema_app.dart` (`temaChiaro()`, `temaScuro()`), `colori_app.dart`,
  `spaziature_app.dart`, `tipografia_app.dart`. Material 3, carattere di sistema, nessuna nuova dipendenza.
- **Testi** (`lib/core/testi/`): `testi_auth.dart`, `testi_errori.dart` (`TestiErrori.perCampo(ErroreCampo)`,
  `perAccesso(ErroreAccesso)`; `passwordDebole` usa il testo "password non conforme"), `testi_legali.dart` (provvisori).
- **Schermate riscritte** (stessi nomi e file del contratto 2.1): Avvio, Benvenuto, Registrati, Accedi, Recupero
  password, Verifica email (conto alla rovescia 60 s), Consensi, Testo legale, Home segnaposto con "Esci" e conferma.
- **Widget** (`lib/features/auth/widgets/`): `SchermataAuth`, `LogoPopi`, `CampoEmail`, `CampoPassword`,
  `CaselleConsensi`, `PulsanteConIndicatore`, `MessaggioAuth`. Rimosso `.gitkeep`.
- `docs/design/DESIGN-SYSTEM.md` (PROVVISORIO) e capitolo in `docs/MANUALE.md`.

### Scelte di design
- Palette neutra blu-grigio, contrasti alti; errori con icona e testo (mai solo colore).
- Moduli scorrevoli con larghezza massima 480 dp; pulsanti alti 52 dp; link come `TextButton` da 48 dp.
- I link a informativa e termini sono due pulsanti sotto le caselle (non testo cliccabile in linea), per l'area toccabile.
- Errori di campo (validatori, email già registrata, password debole) sotto il campo; gli altri in un riquadro sopra il pulsante.
- Avvio mostra il testo "Caricamento…" e non uno spinner animato: il test `router_test.dart` ("S0 mostra Avvio")
  usa `pumpAndSettle`, che non termina con un'animazione infinita.
- "Registrati" e "Accedi" si aprono con `push` da Benvenuto; tra loro si scambiano con `pushReplacement`.
  "Password dimenticata?" passa l'email pulita come `extra`.

### Chiavi effettive
Tutte quelle del contratto 2.5, applicate al widget interattivo (TextField, CheckboxListTile, FilledButton/OutlinedButton/TextButton).
In più: `avvio_riprova`, `registrati_errore`, `accedi_errore`, `recupero_errore`, `recupero_esito`, `recupero_torna`,
`verifica_errore`, `verifica_non_confermata`, `verifica_reinviata`, `consensi_errore`, `home_esci_conferma`, `home_esci_annulla`.
Il pulsante di reinvio ha sempre la chiave `verifica_reinvia`; durante l'attesa l'etichetta è "Puoi inviarla di nuovo tra N s".
Il pulsante "Esci" di Verifica ha etichetta "Esci per usare un'altra email" (chiave `verifica_esci`).

### Ripieghi rimasti
Nessun dato finto e nessun `TODO: collegare al provider`: tutto è collegato ai provider reali.
Logo e testi legali sono provvisori.

### Richieste
- **Sviluppatore:** nessuna.
- **Tester:** le schermate sono più alte dello schermo a 360x640: nei widget test usare `tester.ensureVisible(...)`
  prima di `tap` sui pulsanti in fondo. Per Avvio con errore: `pump(Duration(seconds: 11))` poi cercare `avvio_riprova`.
  Verifiche già fatte a mano con test usa-e-getta (non nel repository): nessun overflow a 360x640 con testo 130% in chiaro e scuro
  su Benvenuto, Accedi, Registrati, Recupero, Informativa, Termini, Verifica email, Consensi.
  Non provate visivamente: Avvio con errore, Home e il dialogo di conferma (nessun test usa-e-getta; compilano e analizzano).

### Esito reale dei comandi
- `flutter analyze` → "No issues found!"
- `flutter test` → "+110: All tests passed!"
- `flutter build web` → "✓ Built build/web"
- `grep -rn "SEGNAPOSTO" lib/features lib/core/theme` → nessun risultato.
- `grep -rn "package:firebase_\|package:cloud_firestore" lib/features` → nessun risultato.
- Tutte le 22 chiavi del contratto 2.5 trovate con grep in `lib/features`.

## Consegna — tester

**Passi:** P0.9 + P0.12 + P0.15 · **Branch:** `feature/m0-scheletro-accesso` · nessun push né PR.

### Scelta per la base di test (P0.9)
Test Dart in `test/regole/` con solo `dart:io` (nessuna dipendenza nuova): parlano con le API
REST di Auth e Firestore dell'emulatore, come un client esterno. Se gli emulatori sono spenti i
test si saltano con un messaggio, quindi `flutter test` da solo resta verde. Regole e prove Auth
stanno in un solo file d'ingresso (`emulatori_test.dart`) perché due file di test girano in
parallelo e la pulizia dell'emulatore tra un test e l'altro li farebbe interferire.

### Test aggiunti
- `test/regole/emulatore.dart` (aiuti REST), `regole_firestore.dart` (R1–R16 + R11b),
  `auth_emulatore.dart` (CA1, CA2, CA5, CA7/8, CA10, CA11, CA17–CA19), `emulatori_test.dart` (ingresso). 26 test.
- `test/schermate/`: `aiuti_schermate.dart`, `registrazione_test.dart` (CA3 ×10 casi, CA4, CA6, rete, esito),
  `accesso_recupero_test.dart` (CA11–CA13, CA17/18 W, doppio tocco, account disattivato/troppi tentativi),
  `layout_test.dart` (CA27: 9 schermate × chiaro/scuro × testo 130% e 200%).
- `test/flussi/flussi_accesso_test.dart`: CA7–CA10, CA14–CA16, CA20, CA21, avvio senza rete, sessione beta.

### Esito dei criteri
| Criterio | Esito | Note |
|---|---|---|
| CA1 | Superato | REST su emulatore: utente Auth + documento con 8 campi e date del server |
| CA2 | Superato | codice `VERIFY_EMAIL` presente |
| CA3 | Superato | 10 casi (W), 0 chiamate al servizio |
| CA4 | Superato | |
| CA5 | Superato (parziale) | emulatore: l'email già pulita è registrata e duplicata rifiutata; la pulizia `  Papa@Esempio.IT ` -> minuscolo è nel servizio, coperta da `test/services/firebase_servizio_accesso_test.dart` e dal test di Registrati con servizio finto. Mancano prove end-to-end SDK Flutter ↔ emulatore (nessun device) |
| CA6 | Superato | |
| CA7 | Superato | W su 6 percorsi; lato E: `emailVerified` false finché non si applica il codice |
| CA8 | Superato | Home e Consensi (W); verifica con codice applicato (E) |
| CA9 | Superato | |
| CA10 | Superato | W: conto alla rovescia 60→0 e secondo tocco ignorato; E: nuovo codice a ogni invio |
| CA11 | Superato | |
| CA12 | Superato | stesso messaggio e password svuotata |
| CA13 | Superato | campi compilati |
| CA14 | Superato | uscita, indietro e `/home` diretto |
| CA15 | Superato | |
| CA16 | Superato | |
| CA17 | Superato | |
| CA18 | Superato | W: stesso messaggio, nessun errore; E: nessun codice per email ignota |
| CA19 | Superato | nuova password ok, vecchia rifiutata |
| CA20 | Superato | |
| CA21 | Superato | |
| CA22 | Superato | 17 test sulle regole, tutti verdi |
| CA23 | Superato | nessun file sensibile tracciato; solo `demo-api-key`; nessun campo email nel documento |
| CA24 | Superato | nessun import `firebase_*`/`cloud_firestore` in `lib/features` e `lib/core` |
| CA25 | Superato | analyze pulito, test verdi |
| CA26 | Superato | |
| CA27 | Superato | 36 combinazioni (anche testo al 200%) senza eccezioni di overflow. Non provato: Avvio con errore a 360 dp |

| Regola | Esito | | Regola | Esito |
|---|---|---|---|---|
| R1 | Superato | | R9 | Superato (tutti gli 8 campi omessi uno a uno) |
| R2 | Superato | | R10 | Superato (tutte e 5 le date) |
| R3 | Superato | | R11 | Superato (+ R11b: versione cambiata senza data nuova negata) |
| R4 | Superato | | R12 | Superato |
| R5 | Superato (email non verificata) | | R13 | Superato |
| R6 | Superato | | R14 | Superato |
| R7 | Superato | | R15 | Superato (anche sotto-percorso di utenti/{uid}) |
| R8 | Superato | | R16 | Superato |

Nessun buco nelle regole di sicurezza trovato.

### Esito reale dei comandi
- `flutter analyze` → "No issues found!"
- `flutter test` → "+192 ~26: All tests passed!" (26 saltati = test emulatore, emulatori spenti)
- `firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole"` → "+26: All tests passed!", codice 0
- `flutter build web` → "✓ Built build/web"

### Bug
Nessuno aperto (`docs/BUG.md`). Durante la scrittura dei test due fallimenti erano errori miei
(testo di Avvio e finto che non simula l'uscita automatica), corretti nei test.

### Osservazioni da beta test (non difetti)
1. Dopo la registrazione la prima email è già partita ma il pulsante "Invia di nuovo" è subito attivo:
   il conto alla rovescia di 60 s parte solo dopo un reinvio manuale. Un papà impaziente può
   inviarne più di una; valutare di far partire il conto alla rovescia all'arrivo in Verifica (designer).
2. "Esci per usare un'altra email" esce senza conferma (a differenza di Home): coerente con la spec, ma un tocco sbagliato fa perdere la registrazione già fatta (si può riaccedere).
3. Il controllo "Ho confermato" è solo manuale: non c'è ricontrollo alla ripresa dell'app (già noto dallo sviluppatore).
4. Layout tenuto anche con testo al 200%; Avvio con errore e dialogo di uscita non verificati visivamente a 360 dp.
5. Non verificabile qui: collegamento reale SDK Flutter ↔ emulatore Auth, device Android/iOS, accessibilità con lettore di schermo.
6. `git status` iniziale mostrava modifiche ai file `.claude/agents/*` non mie (segnalate dallo sviluppatore).

## Chiusura del giro — project-manager

**Esito:** giro completato. Sviluppatore, designer e tester hanno chiuso i loro passi senza
bug aperti; CA1–CA27 e R1–R16 superati (192 test verdi, 26 su emulatore). M0 **non è chiusa**:
mancano i criteri 5 (CI), 2 per Google, 4 (scelta visiva) e la parte Android del criterio 1.
BACKLOG e ROADMAP aggiornati; le tre osservazioni di usabilità sono P0.15-O1, O2, O3.

**Prossimi passi**
- **Bruno:** rivedere e unire la PR del giro; creare repository e `popi-dev` (P0.4); scegliere
  la direzione visiva (P0.3/P0.6, serve prima il designer); decidere sui file `.claude/agents/*`
  e su O2; fornire un dispositivo/emulatore Android.
- **Sviluppatore:** P0.15-O3 (ricontrollo alla ripresa); CI (P0.8) e Google (P0.14) dopo P0.4.
- **Designer:** P0.3 direzioni visive; P0.15-O1 (conto alla rovescia all'arrivo in Verifica);
  poi aggiornare il tema dopo P0.6; O2 solo se Bruno approva.
- **Tester:** P0.15-R1 (prova su dispositivo); rifare CA10 dopo O1 e un test per O3.
- **Project-manager:** P0.16 alla chiusura dei punti aperti; poi P1.1 (specifica profilo).

## Sviluppatore — P0.15-O3 (ricontrollo verifica alla ripresa)

- Nuovo `lib/providers/ricontrollo_verifica_provider.dart` (osservatore del ciclo di vita);
  attivato da `statoAccessoProvider`. Nessuna modifica alle schermate, nessuna richiesta al designer.
- Test: `test/providers/ricontrollo_verifica_provider_test.dart` (4). Analyze pulito, suite verde.
- Al tester: provare su dispositivo il passaggio app di posta -> POPI in S2 (avanza senza "Ho confermato"),
  e con rete assente (nessun errore visibile).
