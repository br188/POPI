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
      screens/   schermate (designer)
      widgets/   componenti grafici (designer)
test/            test unitari e widget (tester)
integration_test/ test end-to-end (tester)
docs/            documentazione di progetto
```

## Squadra di agenti (`.claude/agents/`)

| Agente | Ruolo | Possiede |
|---|---|---|
| `project-manager` | Progettazione, requisiti, backlog, coordinamento | `docs/` (tranne `docs/design/`) |
| `designer` | Front end: design system, schermate, widget, UX | `lib/core/theme/`, `lib/features/*/screens/`, `lib/features/*/widgets/`, `docs/design/` |
| `sviluppatore` | Backend e logica: Firebase, modelli, servizi, provider, regole di sicurezza | `lib/models/`, `lib/services/`, `lib/providers/`, `firestore.rules`, `storage.rules`, `functions/` |
| `tester` | Prova le funzionalità, scrive ed esegue i test, attacchi simulati sugli emulatori, segnala i bug | `test/`, `integration_test/`, `docs/BUG.md` |
| `sicurezza` | Cybersicurezza: segreti, configurazioni, regole, dipendenze, privacy; registro delle vulnerabilità | `docs/SICUREZZA.md`, `.gitignore`, file `*.esempio`, configurazioni di cifratura, `tool/sicurezza/` |

Ognuno lavora solo nelle proprie cartelle. Se gli serve una modifica in quelle di un altro,
non la fa: la segnala nel resoconto finale (e, se ha senso, in `docs/BACKLOG.md`).

## Flusso di lavoro di una funzionalità

1. **project-manager** scrive la specifica in `docs/specifiche/<feature>.md` con criteri di accettazione
2. **sviluppatore** realizza modelli, servizi, provider e regole Firestore
3. **designer** realizza schermate e widget collegandoli ai provider
4. **tester** verifica i criteri di accettazione, scrive i test e apre le segnalazioni in `docs/BUG.md`
5. **sicurezza** controlla segreti, configurazioni e regole della funzionalità e, con il tester,
   gli attacchi simulati; registra le vulnerabilità in `docs/SICUREZZA.md`
6. **project-manager** aggiorna `docs/BACKLOG.md` e lo stato della roadmap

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
