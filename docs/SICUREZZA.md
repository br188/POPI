# Sicurezza

Registro delle vulnerabilità di POPI, tenuto dall'agente `sicurezza`.
Regola: dei segreti si scrivono **solo il tipo e il percorso, mai il valore**.
Una vulnerabilità Critica o Alta blocca la chiusura della milestone, come un bug Bloccante.

Indice
1. Controllo S1 (2026-12-03): perimetro e comandi
2. Segreti
3. Configurazioni
4. Regole Firebase e codice
5. Registro delle vulnerabilità (SEC-NNN)
6. Piano degli attacchi simulati (per il tester)
7. Azioni per Bruno e richieste agli altri agenti

---

## 1. Controllo S1 (2026-12-03): perimetro e comandi

- **Branch:** `sicurezza/S1-primo-controllo`, creato da `main` al merge della PR #7
  (commit `6a1b2e1`, M0–M4 completi: accesso, profilo, papà vicini, contatti, blocchi, chat).
- **Perimetro:** tutti i 358 file tracciati e tutta la cronologia (135 commit, 12 branch remoti).
  Il clone era shallow: `git fetch --unshallow` è riuscito, quindi la cronologia è completa.
- **Fuori perimetro:** progetto Firebase reale (non esiste ancora: si usa solo `demo-popi`
  con la Emulator Suite), console Google Cloud, account degli store, cartelle non tracciate
  (`build/`, `.dart_tool/`).

Comandi eseguiti (nessun codice inviato a servizi esterni; `gitleaks` e `trufflehog` non
sono installati, si sono usate espressioni mirate):

| Scopo | Comando |
|---|---|
| Cronologia completa | `git fetch --unshallow`, `git rev-parse --is-shallow-repository` |
| Segreti nei file tracciati | `git grep -nIE '<schemi>'` con l'output tagliato a `percorso:riga` |
| Segreti nella cronologia | `git log -p --all -G'<schemi>'` (solo commit e file) |
| File sensibili mai tracciati | `git log --all --name-only` filtrato per `.env`, `key.properties`, `.jks`, `.p12`, `.pem`, `*-adminsdk-*.json`, `google-services.json`, `GoogleService-Info.plist`, `settings.local.json` |
| Configurazione Firebase | `git log -p --all -G'apiKey\|appId\|projectId'` |
| Stringhe ad alta entropia | estrazione di sequenze di 32+ caratteri dalle righe aggiunte della cronologia |
| Copertura di `.gitignore` | `git check-ignore -v <nomi di prova>`, `git ls-files -ci --exclude-standard` |
| Dipendenze | `flutter pub outdated` (Flutter 3.50.1), sorgenti e `sha256` di `pubspec.lock` |
| Revisione manuale | `.claude/`, `android/`, `ios/Runner/Info.plist`, `firebase.json`, `.firebaserc`, `firestore.rules`, `storage.rules`, `lib/` (log, posizione, foto, accesso), `tool/` |

Lo stesso controllo dei segreti ora si ripete con `bash tool/sicurezza/cerca_segreti.sh`.

---

## 2. Segreti

**Nessun segreto reale trovato**, né nei file attuali né nella cronologia. Nessun segreto da ruotare.

| Tipo | Percorso | Valutazione | Da ruotare |
|---|---|---|---|
| Password di prova per l'emulatore | `test/regole/emulatore.dart`, `test/schermate/aiuti_schermate.dart`, `test/schermate/registrazione_test.dart`, `test/providers/azioni_accesso_provider_test.dart`, `test/services/firebase_servizio_accesso_test.dart` | Valori finti, usati solo con la Emulator Suite o con finti in memoria | No |
| Opzioni Firebase fittizie (`apiKey` dimostrativa, progetto `demo-popi`) | `lib/services/opzioni_firebase_demo.dart`, `tool/dati_prova_vicini.dart` | Segnaposto non validi nel cloud: i progetti `demo-` esistono solo negli emulatori | No |
| Token speciale `owner` dell'emulatore | `tool/comune_prova.dart`, `tool/dati_prova_vicini.dart` | Funziona solo sull'emulatore locale (host `127.0.0.1` fisso nel codice) | No |

Mai entrati nella cronologia: `.env`, `key.properties`, keystore, certificati, service account,
`google-services.json`, `GoogleService-Info.plist`, `settings.local.json`.

---

## 3. Configurazioni

| File | Esito |
|---|---|
| `.claude/settings.json`, `settings.local.json` | Non esistono. Nessun hook, nessun permesso largo versionato. `settings.local.json` è già in `.gitignore`. |
| `.claude/agents/*.md`, `.claude/skills/crea-squadra-agenti/` | Nessun segreto. Lo script `crea_squadra.py` scrive solo file locali, senza rete né comandi di sistema. |
| `.gitignore` | Mancavano certificati e chiavi (`.p12`, `.p8`, `.pem`, `.key`, `.mobileprovision`), service account (`*-adminsdk-*.json`), `.env.*`, file di `--dart-define-from-file`, segreti delle Cloud Functions. **Corretto in S1** (con eccezione `!*.esempio`). |
| `firebase.json` | Emulatori su `127.0.0.1` (non esposti in rete). Nessuna configurazione di hosting. |
| `.firebaserc` | Solo `demo-popi`. |
| `android/app/src/main/AndroidManifest.xml` | Solo `ACCESS_COARSE_LOCATION`; posizione precisa, in background e servizi in primo piano rimossi con `tools:node="remove"`. Nessun `debuggable`. Manca `android:allowBackup="false"` (SEC-010). |
| `android/app/src/debug/AndroidManifest.xml` | `usesCleartextTraffic="true"` solo nella build di debug, per gli emulatori: corretto. |
| `android/app/build.gradle.kts` | La build `release` è firmata con la chiave di debug (SEC-006). |
| `ios/Runner/Info.plist` | Testi dei permessi presenti e chiari (posizione solo durante l'uso, fotocamera, foto). Nessuna eccezione ATS. |
| `.github/workflows/` | Non esiste ancora: nessuna CI da controllare. |
| `pubspec.yaml` / `pubspec.lock` | Dipendenze dirette tutte aggiornate; solo 6 transitive con versioni minori più nuove, nessuna con avvisi di sicurezza noti. Tutte da `pub.dev` con `sha256`. |

---

## 4. Regole Firebase e codice

Punti di forza verificati (da mantenere):
- tutto ciò che non è elencato è negato; `utenti` leggibile solo dal proprietario, nessuna `list`;
- campi chiusi con `hasOnly`/`hasAll` su ogni collezione; date imposte a `request.time`;
- campi protetti non modificabili dal client: `sospeso`, `creatoIl`, `autore` dei messaggi,
  `mittente`, contatore delle richieste (al massimo 20 al giorno, +1 esatto, con `getAfter`);
- blocchi applicati a `get` dei profili, foto (Storage), lettura e scrittura della chat;
- `segnalazioni` scrivibili ma mai leggibili dal client; messaggi e chat immutabili;
- posizione: mai coordinate salvate; solo `geohash` di 5 caratteri (cella di circa 5 km),
  distanza mostrata come fascia calcolata tra i centri delle celle; geocodifica sul centro
  della cella; `LocationAccuracy.low` e una sola lettura;
- foto ricodificata 512 × 512 senza EXIF/GPS prima del caricamento; Storage limita a 1 MB
  e `image/jpeg` sul proprio percorso;
- log (`developer.log`) con solo operazione e codice d'errore: nessuna email, uid, testo di
  messaggio o coordinata;
- password 8–128 caratteri con lettera e cifra; email normalizzata; i messaggi d'errore
  dell'accesso non distinguono "utente inesistente" da "password sbagliata".

Le debolezze trovate sono nel registro qui sotto.

---

## 5. Registro delle vulnerabilità

Riepilogo: **0 Critiche, 0 Alte, 5 Medie, 7 Basse.** Nessuna blocca la chiusura di M4.

| ID | Titolo | Gravità | Agente | Stato |
|---|---|---|---|---|
| SEC-001 | Elenco di tutti i profili visibili senza filtro di zona | Media | sviluppatore | Aperta |
| SEC-002 | Le query dei vicini non escludono i bloccati lato server | Media | sviluppatore | Aperta |
| SEC-003 | Eliminazione dell'account non ancora disponibile | Media | sviluppatore, designer (M6) | Aperta |
| SEC-004 | App Check e restrizioni della chiave API non previsti in configurazione | Media | Bruno, sviluppatore | Aperta |
| SEC-005 | `.gitignore` incompleto per chiavi e credenziali | Media | sicurezza | Corretta |
| SEC-006 | Build di release firmata con la chiave di debug | Bassa (Alta prima della pubblicazione) | sviluppatore, Bruno | Aperta |
| SEC-007 | `USA_EMULATORI` vale `true` anche in release | Bassa | sviluppatore | Aperta |
| SEC-008 | La foto del profilo resta leggibile per profili nascosti o sospesi | Bassa | sviluppatore | Aperta |
| SEC-009 | Rimozione dell'EXIF garantita solo dal client | Bassa | sviluppatore | Aperta |
| SEC-010 | Backup Android dei dati dell'app (sessione) attivo | Bassa | sviluppatore | Aperta |
| SEC-011 | La registrazione rivela se un'email è già iscritta | Bassa | sviluppatore, PM | Aperta |
| SEC-012 | Chi è bloccato può sapere da chi; segnalazioni senza limite | Bassa | PM, sviluppatore | Aperta |

### SEC-001 — Elenco di tutti i profili visibili senza filtro di zona
- **Gravità:** Media. **Dove:** `firestore.rules`, `match /profili/{uid}` → `allow list`.
- **Come si sfrutta:** la regola richiede solo i tre filtri di visibilità e `limit <= 50`, non
  il filtro `geohash in [...]`. Un utente verificato con un client modificato può sfogliare a
  pagine di 50 **tutti** i profili visibili d'Italia (nome, città, quartiere, cella di 5 km,
  interessi, fasce d'età dei figli), non solo quelli entro 25 km. Facilita raccolta massiva
  di dati e profilazione.
- **Correzione proposta:** in `allow list` richiedere che la query filtri sul geohash, ad
  esempio `request.query` con `resource.data.geohash in` un elenco di al massimo N celle
  (o, se non esprimibile, spostare la ricerca in una Cloud Function in un piano successivo);
  in ogni caso limitare la frequenza (App Check, SEC-004). Valutare se `figliFasce` e
  `interessi` vadano mostrati solo dopo il contatto.
- **Stato:** Aperta.

### SEC-002 — Le query dei vicini non escludono i bloccati lato server
- **Gravità:** Media. **Dove:** `firestore.rules`, `profili` → `allow list` (scelta della
  specifica `docs/specifiche/sicurezza.md` §9: "il filtro dei blocchi sulle query è sul telefono").
- **Come si sfrutta:** il `get` del profilo è negato tra bloccati, ma la query dei vicini no:
  chi è stato bloccato, con un client modificato, continua a vedere nella ricerca il profilo
  di chi lo ha bloccato (nome, zona, cella). Per una persona che ha bloccato un molestatore
  è proprio il dato da nascondere.
- **Correzione proposta:** le regole non possono controllare un blocco per ogni documento di
  una `list`; la soluzione completa è una Cloud Function di ricerca che applica i blocchi
  (piano Blaze). Intanto: ridurre i dati esposti dalla `list` e limitare la ricerca alla
  zona (SEC-001), così l'esposizione resta confinata a chi è già vicino. Decisione del PM con Bruno.
- **Stato:** Aperta.

### SEC-003 — Eliminazione dell'account non ancora disponibile
- **Gravità:** Media. **Dove:** regole `allow delete: if false` su `utenti`, `profili`,
  `contatti`, `chat`; nessuna funzione nell'app. Pianificata in M6 (`docs/ROADMAP.md`).
- **Rischio:** è una funzione obbligatoria (`CLAUDE.md`) e un diritto GDPR (art. 17).
- **Correzione proposta:** M6 come previsto, prima di qualunque utente reale (beta M7 compresa).
- **Stato:** Aperta (pianificata).

### SEC-004 — App Check e restrizioni della chiave API non previsti in configurazione
- **Gravità:** Media (diventa attuale al collegamento con il progetto reale, P0.14).
- **Dove:** `lib/services/inizializzazione_firebase.dart`, `pubspec.yaml` (manca `firebase_app_check`).
- **Rischio:** la chiave API del client Firebase non è un segreto; senza App Check e senza
  restrizioni della chiave nella console Google Cloud chiunque può chiamare le API REST del
  progetto con script, aggirando l'app (enumerazione, spam di richieste e segnalazioni).
- **Correzione proposta:** sviluppatore: aggiungere `firebase_app_check` (Play Integrity /
  App Attest; provider di debug solo in debug). Bruno: restringere la chiave API ai pacchetti
  `it.popi.popi` (SHA-1/SHA-256) e al bundle iOS, attivare App Check in modalità "enforce"
  per Firestore e Storage dopo un periodo di monitoraggio.
- **Stato:** Aperta.

### SEC-005 — `.gitignore` incompleto per chiavi e credenziali
- **Gravità:** Media. **Dove:** `.gitignore`.
- **Rischio:** un `.p12`/`.p8` (firma iOS, chiave APNs), un `.pem` o un service account
  `*-adminsdk-*.json` messo nella cartella del progetto sarebbe stato committato.
- **Correzione:** aggiunti gli schemi in S1 (verificati con `git check-ignore`).
- **Stato:** Corretta.

### SEC-006 — Build di release firmata con la chiave di debug
- **Gravità:** Bassa oggi; **Alta** prima di qualunque pubblicazione (M7).
- **Dove:** `android/app/build.gradle.kts`, `buildTypes.release.signingConfig`.
- **Rischio:** la chiave di debug è nota e uguale per tutti: un APK firmato così non è
  pubblicabile e chiunque potrebbe firmare un aggiornamento "compatibile".
- **Correzione proposta:** `signingConfigs.release` che legge `android/key.properties`
  (già in `.gitignore`), con `android/key.properties.esempio` di soli segnaposto (lo crea la
  sicurezza su richiesta). Bruno genera e custodisce il keystore e attiva Play App Signing.
- **Stato:** Aperta.

### SEC-007 — `USA_EMULATORI` vale `true` anche in release
- **Gravità:** Bassa. **Dove:** `lib/main.dart`.
- **Rischio:** una build di release dimenticata senza `--dart-define` prova a collegarsi a
  `127.0.0.1` in chiaro (fallisce per la politica di rete, ma è una configurazione fragile).
- **Correzione proposta:** valore predefinito `kDebugMode` (o `false` in release).
- **Stato:** Aperta.

### SEC-008 — La foto del profilo resta leggibile per profili nascosti o sospesi
- **Gravità:** Bassa. **Dove:** `storage.rules`, `match /profili/{uid}/foto.jpg`.
- **Rischio:** chi conosce l'uid di un papà (es. contatto chiuso) legge la foto anche dopo che
  lui ha nascosto il profilo o è stato sospeso; Firestore invece lo nega.
- **Correzione proposta:** in `allow read` aggiungere la stessa condizione del `get` di
  `profili` (visibile, oppure relazione aperta) con `firestore.get()`.
- **Stato:** Aperta.

### SEC-009 — Rimozione dell'EXIF garantita solo dal client
- **Gravità:** Bassa. **Dove:** `storage.rules` (accetta qualsiasi JPEG < 1 MB);
  `lib/services/servizio_foto.dart` toglie l'EXIF correttamente.
- **Rischio:** un client modificato può caricare un JPEG con coordinate GPS nei metadati,
  leggibile da altri. Il danno riguarda chi carica (si espone da solo), quindi è basso.
- **Correzione proposta:** in futuro una Cloud Function che ricodifica le foto caricate (M6+).
- **Stato:** Aperta.

### SEC-010 — Backup Android dei dati dell'app attivo
- **Gravità:** Bassa. **Dove:** `android/app/src/main/AndroidManifest.xml` (manca `android:allowBackup`).
- **Rischio:** il token di sessione di Firebase Auth e la cache di Firestore finiscono nel
  backup del dispositivo e nel trasferimento a un nuovo telefono.
- **Correzione proposta:** `android:allowBackup="false"` (oppure `dataExtractionRules` che
  escludono le preferenze di Firebase).
- **Stato:** Aperta.

### SEC-011 — La registrazione rivela se un'email è già iscritta
- **Gravità:** Bassa. **Dove:** `lib/services/traduzione_errori.dart`
  (`email-already-in-use` → `emailGiaRegistrata`).
- **Rischio:** si può verificare se una persona usa POPI (dato sensibile: è padre e cerca
  contatti). L'accesso e il recupero password invece non lo rivelano.
- **Correzione proposta:** messaggio generico ("Se l'indirizzo è valido riceverai un'email")
  e, sul progetto reale, protezione dall'enumerazione delle email attiva in Authentication.
  Cambia la specifica: decisione del PM.
- **Stato:** Aperta.

### SEC-012 — Chi è bloccato può sapere da chi; segnalazioni senza limite
- **Gravità:** Bassa. **Dove:** `firestore.rules`, `blocchi` → `allow list` con
  `bloccato == me` (RB7, voluto per il filtro sul telefono); `segnalazioni` → `allow create`.
- **Rischio:** un client modificato elenca chi lo ha bloccato (possibile ritorsione su altri
  canali); le segnalazioni non hanno limite giornaliero (spam verso la moderazione).
- **Correzione proposta:** valutare in M6 una Cloud Function che fornisca al bloccato solo
  l'elenco degli uid da escludere; limite giornaliero di segnalazioni come per le richieste.
- **Stato:** Aperta.

---

## 6. Piano degli attacchi simulati (per il tester)

Regole d'ingaggio: **solo** Firebase Emulator Suite (`demo-popi`, `127.0.0.1`) e build locali;
mai progetto reale, servizi di terzi o dati di persone vere. Gli script stanno in
`test/regole/` (esiste già `test/regole/emulatore.dart` con le chiamate REST). Ogni esito
negativo atteso diventa un test; ogni scoperta va in `docs/BUG.md` (gravità almeno Alta se
espone dati o permette azioni non consentite) e viene segnalata alla sicurezza.
Utenti di prova: A, B, C verificati; D non verificato; A e B contatti; C ha bloccato A.

| Codice | Attacco (cosa provare) | Esito atteso | Collegato a |
|---|---|---|---|
| AT1 | A interroga `profili` con i tre filtri e `limit 50` **senza** filtro sul geohash, poi pagina con `startAfter` | Oggi consentito (documentare quanti profili escono) → dopo la correzione negato | SEC-001 |
| AT2 | A (bloccato da C) esegue la query dei vicini nella cella di C | Oggi C compare → dopo la correzione no | SEC-002 |
| AT3 | A prova `get` di `profili/C`, foto di C, `chat/A_C` e messaggi | Tutto negato | RB8, RB9, RM6 |
| AT4 | A scrive `profili/A` con `sospeso: false` partendo da sospeso, `completo` modificato, campi in più (`lat`, `email`, `ruolo`), tipi sbagliati | Negato | RP, R8 |
| AT5 | A scrive `utenti/A` con contatore delle richieste azzerato, a 21, a stringa, con data di ieri | Negato | RC17 |
| AT6 | A invia 21 richieste di contatto in un giorno, anche in parallelo (race condition) | Al massimo 20 riuscite | RC16 |
| AT7 | A crea un messaggio in `chat/A_B` con `autore: B`, `inviatoIl` nel passato, testo di 1001 caratteri, campi in più; modifica o cancella un messaggio | Negato | RM4, RM8 |
| AT8 | A aggiorna il riepilogo `utenti/B/conversazioni/A_B` azzerando i non letti di B o scrivendo un `ultimoMessaggio` falso | Negato | RM10–RM12 |
| AT9 | C (estraneo) legge `chat/A_B`, `contatti/A_B`, i riepiloghi di A, `segnalazioni`, `utenti/A` | Negato | RM16, RC19, RG7, R4 |
| AT10 | D (email non verificata) esegue tutte le letture e scritture di A | Negato (salvo `utenti/D`) | RP2 |
| AT11 | Richieste senza token, con token scaduto, con token di un altro progetto | Negato | R1 |
| AT12 | A crea un blocco a nome di B (`bloccante: B`) o con id non coerente; A cancella un blocco di cui è il bloccato | Negato | RB3–RB6 |
| AT13 | A segnala un messaggio di una chat di cui non è membro, o con testo copiato diverso | Negato | RG6 |
| AT14 | Storage: A carica su `profili/B/foto.jpg`, un file di 2 MB, un PNG/SVG/HTML dichiarato come JPEG, un JPEG con GPS nell'EXIF; legge la foto di un profilo nascosto | Primi tre negati; EXIF e profilo nascosto oggi accettati | SEC-008, SEC-009 |
| AT15 | Input ostili in nome, presentazione, saluto, messaggio, nota: 10 000 caratteri, caratteri di controllo, testo bidirezionale (RLO), HTML/script, email e telefono "camuffati" (`mario chiocciola`, cifre separate da spazi), emoji composte | Limiti di lunghezza rispettati; nessuna esecuzione; annotare quali camuffamenti passano il filtro | RP38, RC5 |
| AT16 | Triangolazione: A cambia zona (attese di 24 h simulate sull'emulatore) e confronta le fasce di distanza di B | Non si scende sotto la cella di 5 km | papa-vicini §5 |
| AT17 | Enumerazione: registrazione con email esistente; recupero password con email inesistente; ricerca di uid casuali | Registrazione oggi rivela l'email (SEC-011); il resto non distingue | SEC-011 |

La sicurezza valuta la gravità di ogni esito e aggiorna questo registro.

---

## 7. Azioni per Bruno e richieste agli altri agenti

**Bruno**
1. Al collegamento del progetto reale (P0.14): restrizioni della chiave API, App Check,
   protezione dall'enumerazione delle email, permesso a Storage di leggere Firestore (SEC-004, SEC-011).
2. Prima della pubblicazione: generare il keystore di release, tenerlo fuori dal repository,
   attivare Play App Signing (SEC-006).
3. Decidere con il PM le SEC-001/002/012 (Cloud Function di ricerca e piano Blaze).
4. Facoltativo: un `.claude/settings.json` con regole `deny` per la lettura di `.env*`,
   `**/key.properties` e dei keystore.

**sviluppatore:** SEC-001, SEC-002 (dopo la decisione), SEC-004, SEC-006, SEC-007, SEC-008,
SEC-010 (in `firestore.rules`, `storage.rules`, `lib/main.dart`,
`lib/services/inizializzazione_firebase.dart`, `pubspec.yaml`, `android/`).
**project-manager:** trascrivere le SEC nel backlog; aggiornare le specifiche per SEC-002, SEC-011, SEC-012.
**tester:** eseguire il piano AT1–AT17 sull'emulatore.
