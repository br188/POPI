<!-- Sezioni da inserire nel CLAUDE.md del nuovo progetto. Sostituire i segnaposto {{...}}. -->

Tutto il materiale del progetto (codice, commenti, documenti, messaggi di commit) è in {{LINGUA}}.

## Stack

{{STACK}}

## Struttura delle cartelle

```
lib/
  core/          tema, costanti, utilità, router
  models/        classi dati
  services/      accesso al backend e ai servizi del dispositivo (backend)
  providers/     provider dello stato
  features/      una cartella per funzionalità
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
| `project-manager` | Progettazione, requisiti, backlog, coordinamento | `docs/` (tranne `docs/design/`, `docs/BUG.md`, `docs/SICUREZZA.md`) |
| `designer` | Front end: design system, schermate, widget, UX | `lib/core/theme/`, `lib/features/*/screens/`, `lib/features/*/widgets/`, `docs/design/` |
| `sviluppatore` | Backend e logica: modelli, servizi, provider, regole di sicurezza | `lib/models/`, `lib/services/`, `lib/providers/`, `firestore.rules`, `storage.rules`, `functions/` |
| `tester` | Prova le funzionalità, scrive ed esegue i test, attacchi simulati sugli emulatori, segnala i bug | `test/`, `integration_test/`, `docs/BUG.md` |
| `sicurezza` | Cybersicurezza: segreti, configurazioni, regole, dipendenze, privacy; registro delle vulnerabilità | `docs/SICUREZZA.md`, `.gitignore`, file `*.esempio`, configurazioni di cifratura, `tool/sicurezza/` |

Ognuno lavora solo nelle proprie cartelle. Se gli serve una modifica in quelle di un altro,
non la fa: la segnala nel resoconto finale (e, se ha senso, in `docs/BACKLOG.md`).

## Flusso di lavoro di una funzionalità

1. **project-manager** scrive la specifica in `docs/specifiche/<feature>.md` con criteri di accettazione
2. **sviluppatore** realizza modelli, servizi, provider e regole di sicurezza
3. **designer** realizza schermate e widget collegandoli ai provider
4. **tester** verifica i criteri di accettazione, scrive i test e apre le segnalazioni in `docs/BUG.md`
5. **sicurezza** controlla segreti, configurazioni e regole della funzionalità e, con il tester,
   gli attacchi simulati; registra le vulnerabilità in `docs/SICUREZZA.md`
6. **project-manager** aggiorna `docs/BACKLOG.md` e lo stato della roadmap

Il coordinamento tra gli agenti (passi numerati, passaggi di consegne, branch, bug, file
condivisi, scelta del modello) segue `docs/PIANO-SVILUPPO.md`.

## Regole Git (valide per tutti)

- Mai lavorare direttamente su `main`: un branch per funzionalità, es. `feature/eventi-crea`
- Commit piccoli e descrittivi, in {{LINGUA}}
- Al termine: push del branch e apertura di una **pull request** verso `main`
- **Mai fare merge su `main`**: lo approva {{PROPRIETARIO}}
- Mai inserire chiavi, password o file di configurazione con segreti nel repository

## Privacy e sicurezza (non negoziabili)

{{REGOLE_PRIVACY}}

## Manuale

Ogni funzionalità completata ha un capitolo in `docs/MANUALE.md` che spiega passo passo
come realizzarla da zero (tono didattico). Lo aggiorna chi ha scritto il codice.
