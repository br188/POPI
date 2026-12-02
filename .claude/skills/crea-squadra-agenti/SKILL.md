---
name: crea-squadra-agenti
description: Crea in un nuovo progetto la stessa squadra di agenti di POPI (project-manager, designer, sviluppatore, tester, sicurezza) con compiti, abilità, responsabilità, confini e modello identici, più CLAUDE.md, piano di coordinamento e cartella docs. Usala quando l'utente chiede di "ricreare gli agenti", "la stessa squadra" o "gli agenti di POPI" in un altro progetto, o di descrivere gli agenti esistenti.
---

# Crea la squadra di agenti

Questa skill replica in un altro progetto la squadra di cinque agenti nata con POPI.
I file in `agenti/` sono le definizioni **identiche** a quelle di POPI: cambiano solo i
segnaposto `{{...}}` legati al progetto (nome, descrizione, proprietario, utenti).

## La squadra

| Agente | Modello | Strumenti | Compito | Abilità | Responsabilità (possiede) | Non fa |
|---|---|---|---|---|---|---|
| `project-manager` | sonnet (opus per specifiche delicate) | Read, Write, Edit, Glob, Grep, Bash, WebSearch, WebFetch | Progetta il prodotto e coordina gli altri | Analisi dei requisiti, specifiche con criteri di accettazione verificabili, roadmap per milestone, backlog con priorità, decisioni architetturali, ricerca su app simili | `docs/` (visione, specifiche, roadmap, backlog, decisioni, piano, consegne) tranne design, bug e sicurezza | Non scrive codice, test o regole |
| `designer` | sonnet | Read, Write, Edit, Glob, Grep, Bash | Front end e UX | Direzioni visive e design system, tema Material 3 chiaro/scuro, schermate e widget Flutter, accessibilità (contrasto, testo al 200%, Semantics, 48x48), responsive, stati di caricamento/vuoto/errore | `docs/design/`, `lib/core/theme/`, `lib/core/testi/`, `lib/features/*/screens/` e `widgets/` | Non tocca modelli, servizi, provider, regole, test |
| `sviluppatore` | sonnet (opus per regole, privacy, tempo reale) | Read, Write, Edit, Glob, Grep, Bash | Backend e logica | Flutter + Firebase (Auth, Firestore, Storage, Messaging, Functions), Riverpod, geolocalizzazione con geohash, chat in tempo reale, regole di sicurezza, Emulator Suite, test unitari | `lib/models/`, `lib/services/`, `lib/providers/`, configurazione, regole, `functions/` | Non tocca schermate, tema e test del tester |
| `tester` | sonnet | Read, Write, Edit, Glob, Grep, Bash | Verifica e caccia ai bug | Test unitari, widget, integration, test delle regole sull'emulatore, casi limite, controlli privacy, **attacchi simulati** (client manomesso, accesso non autorizzato, aggiramento dei limiti, input ostili, enumerazione) solo su emulatori | `test/`, `integration_test/`, `docs/BUG.md` | Non corregge il codice dell'app |
| `sicurezza` | opus | Read, Write, Edit, Glob, Grep, Bash | Cybersicurezza | Ricerca di segreti anche nella cronologia Git, protezione (fuori dal codice, Secret Manager, cifratura con sops/git-crypt, rotazione), revisione di settings, `.gitignore`, manifest, CI, dipendenze, regole, GDPR; piano degli attacchi simulati con il tester | `docs/SICUREZZA.md`, `.gitignore`, file `*.esempio`, configurazioni di cifratura, `tool/sicurezza/` | Non stampa mai il valore di un segreto; non corregge codice altrui (lo chiede) |

Regole comuni: tutto in {{LINGUA}}; ognuno scrive solo nelle proprie cartelle e chiede il resto;
un branch per passo e PR verso `main`; **mai merge su `main`** (lo fa il proprietario); ogni
agente aggiunge il proprio capitolo didattico in `docs/MANUALE.md`; ogni passo si chiude con
una sezione "Consegna" in `docs/consegne/`.

## Procedura

1. **Raccogli i dati del progetto** (chiedi solo quelli che non deduci dal repository):
   - `{{NOME_APP}}`: nome dell'app;
   - `{{DESCRIZIONE_APP}}`: descrizione breve con articolo (es. "l'app per prenotare campi da tennis");
   - `{{UTENTI}}`: gli utenti al plurale con articolo (es. "i tennisti"); `{{UTENTE_TIPO}}`: al singolare senza articolo (es. "tennista");
   - `{{APP_SIMILI}}`: app di riferimento per il PM;
   - `{{PROPRIETARIO}}`: chi approva e fa i merge;
   - `{{LINGUA}}`: lingua del progetto (predefinita: italiano);
   - `{{STACK}}`: predefinito lo stesso di POPI (Flutter Android + iOS, Firebase con Auth,
     Firestore, Storage, Messaging, Functions solo se servono, Riverpod, go_router, test con
     `flutter_test`, `integration_test` ed Emulator Suite);
   - `{{REGOLE_PRIVACY}}`: le regole non negoziabili del dominio (dati sensibili, minori, posizione, GDPR).
2. **Agenti:** copia i cinque file di `agenti/` in `.claude/agents/` del nuovo progetto e
   sostituisci i segnaposto. Non cambiare altro: compiti, abilità, confini e modello restano
   identici. Se lo stack scelto **non** è Flutter + Firebase, adatta solo i nomi tecnici
   (cartelle, comandi di verifica, servizi) mantenendo la stessa struttura e gli stessi confini,
   e dillo all'utente.
3. **CLAUDE.md:** se non esiste, crealo con un'intestazione sul progetto e le sezioni di
   `progetto/CLAUDE-squadra.md`; se esiste, aggiungi solo le sezioni mancanti senza toccare il resto.
4. **Piano:** copia `progetto/PIANO-SVILUPPO.md` in `docs/PIANO-SVILUPPO.md` sostituendo i segnaposto.
5. **Cartella docs:** crea, se mancano, `docs/VISIONE.md`, `ROADMAP.md`, `BACKLOG.md`,
   `DECISIONI.md`, `BUG.md`, `SICUREZZA.md`, `MANUALE.md` con titolo e una riga che dice chi
   li mantiene, e le cartelle `docs/specifiche/`, `docs/consegne/`, `docs/design/`.
6. **Controllo finale:** `grep -rn '{{' .claude/agents CLAUDE.md docs/PIANO-SVILUPPO.md` deve
   essere vuoto; elenca all'utente i file creati.
7. **Primo passo suggerito:** far scrivere al `project-manager` visione, roadmap e MVP partendo
   da `docs/VISIONE.md`, e all'agente `sicurezza` un primo controllo del repository.

## Come si coordinano (in breve)

Specifica (PM) → backend (sviluppatore) → schermate (designer) e test delle regole (tester) in
parallelo → verifica completa e attacchi simulati (tester) → controllo di sicurezza (sicurezza)
→ chiusura (PM). Gli agenti non si parlano direttamente: si passano il lavoro con i file di
`docs/consegne/` e chi coordina (la sessione principale) li avvia uno dopo l'altro, ognuno nel
proprio worktree Git, unendo i branch in un branch `integrazione/<milestone>`. Dettagli e scelta
del modello per passo in `progetto/PIANO-SVILUPPO.md`.

## Per usarla in un altro progetto

Copia la cartella `crea-squadra-agenti/` in `.claude/skills/` del nuovo progetto (vale solo lì)
oppure in `~/.claude/skills/` sul tuo computer (vale per tutti i tuoi progetti), poi scrivi
`/crea-squadra-agenti`.
