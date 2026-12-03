# POPI — contesto del progetto

POPI è un'app social per papà: mette in contatto i papà che vivono nella stessa città
(geolocalizzazione), permette di creare e organizzare eventi, formare gruppi e chattare.
È pensata come l'equivalente maschile delle community per mamme (MOMI, Peanut, MamaMeet).

Tutto il materiale del progetto (codice, commenti, documenti, messaggi di commit) è in italiano.

## Stack

- **App:** Flutter (Dart), target **Android + iOS**
- **Backend:** Firebase
  - Authentication (email, Google, Apple)
  - Cloud Firestore (dati e chat in tempo reale)
  - Cloud Storage (foto profilo ed eventi)
  - Cloud Messaging (notifiche push)
  - Cloud Functions solo se servono davvero (es. notifiche, moderazione)
- **Geolocalizzazione:** `geolocator` + query per vicinanza con geohash (`geoflutterfire_plus`)
- **Mappe:** `google_maps_flutter` oppure `flutter_map` (decisione del project manager)
- **Stato:** Riverpod
- **Navigazione:** go_router
- **Test:** `flutter_test`, `integration_test`, Firebase Emulator Suite

## Struttura delle cartelle

```
lib/
  core/          tema, costanti, utilità, router
  models/        classi dati (Utente, Evento, Gruppo, Messaggio...)
  services/      accesso a Firebase e alla posizione (backend)
  providers/     provider Riverpod
  features/      una cartella per funzionalità (auth, mappa, eventi, chat, profilo, gruppi)
    <feature>/
      screens/   schermate (front-end)
      widgets/   componenti grafici (front-end)
test/            test unitari e widget (tester)
integration_test/ test end-to-end (tester)
docs/            documentazione di progetto
```

## Squadra di agenti (`.claude/agents/`)

Bruno è il responsabile del progetto: prende le decisioni finali e approva ogni modifica
prima che entri in `main`. Ogni agente firma le risposte con il proprio ruolo
(`[PROJECT MANAGER]`, `[FRONT END]`, `[BACK END]`, `[TESTER]`, `[SECURITY]`).

| Agente | Ruolo | Possiede |
|---|---|---|
| `project-manager` | Specifiche, criteri di accettazione, attività, roadmap, decisioni per Bruno. Non scrive codice né test | `docs/` (tranne `docs/design/`, `docs/BUG.md`, `docs/SICUREZZA.md`) |
| `front-end` | Stile grafico, schermate, componenti, navigazione, stati dell'interfaccia, accessibilità. Non chiama Firebase | `lib/core/theme/`, `lib/features/*/screens/`, `lib/features/*/widgets/`, `docs/design/` |
| `back-end` | Modello dati, autenticazione, modelli e repository, geohash, Cloud Functions, regole di sicurezza | `lib/models/`, `lib/services/`, `lib/providers/`, `firestore.rules`, `storage.rules`, `firestore.indexes.json`, `functions/`, `.gitignore` |
| `tester` | Test unit, widget, integrazione e delle regole; casi limite; verdetto accettabile / non accettabile. Non modifica l'app | `test/`, `integration_test/`, `docs/BUG.md` |
| `security` | Revisione regole, OWASP Mobile Top 10, posizione, dipendenze, GDPR; verdetto sicura / da correggere. Non corregge il codice | `docs/SICUREZZA.md`, `tool/sicurezza/` |

Nei documenti scritti prima del 03/12/2026 (piano, backlog, specifiche, consegne) i ruoli
avevano altri nomi: `designer` = `front-end`, `sviluppatore` = `back-end`,
`sicurezza` = `security`.

Ognuno lavora solo nelle proprie cartelle. Se gli serve una modifica in quelle di un altro,
non la fa: la passa esplicitamente a quell'agente nel resoconto (e, se ha senso, in
`docs/BACKLOG.md`).

Alla fine di ogni intervento l'agente riporta: cosa ha fatto, cosa passa a chi, decisioni
aperte per Bruno. Il tester chiude con il verdetto (accettabile / non accettabile), la
security con il suo (sicura / da correggere).

## Flusso di lavoro di una funzionalità

1. **project-manager** scrive la specifica in `docs/specifiche/<feature>.md` con criteri di
   accettazione "Dato… quando… allora…" e assegna le attività
2. **back-end** prepara modello dati, regole e metodi (repository e provider)
3. **front-end** costruisce le schermate usando quei metodi
4. **tester** verifica tutto, registra i difetti in `docs/BUG.md` e dà il verdetto
5. **security** rivede ogni modifica che riguarda login, dati personali, posizione o chat e
   registra le vulnerabilità in `docs/SICUREZZA.md`
6. **Bruno** approva (merge su `main`) o chiede modifiche; il project-manager aggiorna
   backlog e roadmap

Il coordinamento tra gli agenti (passi numerati, passaggi di consegne, branch, bug, file
condivisi) segue `docs/PIANO-SVILUPPO.md`.

## Regole Git (valide per tutti)

- Mai lavorare direttamente su `main`: un branch per funzionalità, es. `feature/eventi-crea`
- Commit piccoli e descrittivi, in italiano
- Al termine: push del branch e apertura di una **pull request** verso `main`
- **Mai fare merge su `main`**: lo approva Bruno
- Mai inserire chiavi, password o file di configurazione Firebase con segreti nel repository

## Privacy e sicurezza (non negoziabili)

- La posizione esatta di un utente **non va mai mostrata** agli altri: si mostra solo
  distanza approssimata o zona (es. "a 2 km", quartiere)
- I dati sui figli sono minimi e facoltativi (es. fascia d'età), mai nomi o foto dei bambini
- Funzioni obbligatorie: blocca utente, segnala utente/contenuto, eliminazione account
- Regole Firestore restrittive: ogni utente legge/scrive solo ciò che gli compete
- Conformità GDPR: consenso esplicito per la posizione, informativa privacy

## Manuale

Ogni funzionalità completata ha un capitolo in `docs/MANUALE.md` che spiega passo passo
come realizzarla da zero (tono didattico). Lo aggiorna chi ha scritto il codice.
