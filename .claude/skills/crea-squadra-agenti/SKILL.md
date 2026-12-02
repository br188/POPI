---
name: crea-squadra-agenti
description: Ricrea in un progetto la squadra di cinque agenti nata con POPI — project-manager, designer, sviluppatore, tester, sicurezza — con compiti, abilità, responsabilità, cartelle, confini e modello identici, insieme a CLAUDE.md, piano di coordinamento (PIANO-SVILUPPO con scelta del modello) e cartella docs. Usala ogni volta che l'utente vuole "la stessa squadra", "gli stessi agenti", "gli agenti di POPI", "un project manager che coordina designer, sviluppatore e tester", impostare agenti/subagent in un nuovo progetto o app, oppure chiede che cosa fa ciascun agente della squadra, anche se non nomina la skill.
---

# Crea la squadra di agenti

Questa skill riproduce in un altro progetto la squadra di agenti costruita per POPI. Le
definizioni in `assets/agenti/` sono **le stesse** usate in POPI: cambiano solo i segnaposto
`{{...}}` legati al progetto (nome, descrizione, utenti, proprietario). Lo scopo è avere la
stessa organizzazione che ha già funzionato, quindi non riscrivere né "migliorare" i file degli
agenti: copiali con lo script.

## La squadra

| Agente | Modello | Compito | Abilità | Possiede (scrive solo qui) | Non fa |
|---|---|---|---|---|---|
| `project-manager` | sonnet (opus per specifiche delicate) | Progetta il prodotto e coordina gli altri | Requisiti, specifiche con criteri di accettazione numerati e verificabili, roadmap per milestone, backlog con priorità, decisioni architetturali, ricerca su app simili (ha anche WebSearch e WebFetch) | `docs/` tranne `docs/design/`, `BUG.md`, `SICUREZZA.md` | Codice, test, regole |
| `designer` | sonnet | Front end e UX | Direzioni visive e design system, tema Material 3 chiaro/scuro, schermate e widget Flutter, accessibilità (contrasto, testo al 200%, Semantics, aree 48x48), responsive, stati caricamento/vuoto/errore/rete assente | `docs/design/`, `lib/core/theme/`, `lib/features/*/screens/`, `lib/features/*/widgets/` | Modelli, servizi, provider, regole, test |
| `sviluppatore` | sonnet (opus per regole, privacy, tempo reale) | Backend e logica | Flutter + Firebase (Auth, Firestore, Storage, Messaging, Functions), Riverpod, geolocalizzazione con geohash, chat in tempo reale, regole di sicurezza, Emulator Suite, test unitari | `lib/models/`, `lib/services/`, `lib/providers/`, configurazione, `firestore.rules`, `storage.rules`, `functions/` | Schermate, tema, test del tester |
| `tester` | sonnet | Verifica e caccia ai bug | Test unitari, widget, integration e delle regole sull'emulatore; casi limite; controlli di privacy; **attacchi simulati** solo sugli emulatori (client manomesso, accesso non autorizzato, aggiramento dei limiti, input ostili, enumerazione) | `test/`, `integration_test/`, `docs/BUG.md` | Correggere il codice dell'app |
| `sicurezza` | opus | Cybersicurezza | Ricerca di segreti anche nella cronologia Git; li toglie dal codice (file esclusi, Secret Manager), li cifra con sops/git-crypt solo se devono restare versionati, segnala quelli da ruotare; revisione di settings, `.gitignore`, manifest, CI, dipendenze, regole, GDPR; piano degli attacchi simulati | `docs/SICUREZZA.md`, `.gitignore`, file `*.esempio`, configurazioni di cifratura, `tool/sicurezza/` | Stampare il valore di un segreto; correggere codice altrui (lo chiede) |

Tutti hanno Read, Write, Edit, Glob, Grep, Bash. Regole comuni: ognuno scrive solo nelle proprie
cartelle e chiede il resto all'agente proprietario; un branch per passo e PR verso `main`; il
merge su `main` lo fa solo il proprietario del progetto; ogni agente aggiunge il proprio capitolo
didattico in `docs/MANUALE.md` e chiude il passo con una sezione "Consegna" in `docs/consegne/`.

Per il testo completo di ogni agente leggi il file corrispondente in `assets/agenti/`.

## Procedura

1. **Raccogli i valori del progetto.** Deduci quello che puoi dal repository (README, pubspec,
   package.json, CLAUDE.md esistente) e chiedi all'utente solo il resto, in un'unica domanda:
   - `NOME_APP`: nome dell'app;
   - `DESCRIZIONE_APP`: descrizione breve con articolo, es. "l'app per trovare compagni di tennis";
   - `DESCRIZIONE_APP_ESTESA` (facoltativa): versione più lunga usata dal project manager,
     es. "l'app che mette in contatto i tennisti della stessa città";
   - `UTENTI`: utenti al plurale senza articolo, es. "tennisti";
   - `UTENTI_ART`: gli stessi con l'articolo, es. "i tennisti";
   - `UTENTE_TIPO`: al singolare senza articolo, es. "tennista";
   - `APP_SIMILI`: app di riferimento per il project manager;
   - `PROPRIETARIO`: chi approva e fa i merge;
   - `LINGUA`: lingua del progetto (predefinita "italiano");
   - `STACK`: predefinito quello di POPI, elenco puntato: Flutter (Android + iOS); Firebase con
     Authentication, Cloud Firestore, Cloud Storage, Cloud Messaging, Cloud Functions solo se
     servono; Riverpod; go_router; test con `flutter_test`, `integration_test` e Firebase
     Emulator Suite;
   - `REGOLE_PRIVACY`: regole non negoziabili del dominio come elenco puntato (dati sensibili,
     minori, posizione, blocca/segnala, eliminazione account, GDPR).
2. **Scrivi i valori** in un file JSON temporaneo (fuori dal progetto) con quelle chiavi.
3. **Esegui lo script** dalla cartella della skill:
   ```bash
   python3 scripts/crea_squadra.py --destinazione <cartella del progetto> --valori <valori.json>
   ```
   Crea `.claude/agents/*.md` (5 agenti), `CLAUDE.md`, `docs/PIANO-SVILUPPO.md`, i documenti
   base di `docs/` e le cartelle `specifiche/`, `consegne/`, `design/`. Non sovrascrive file
   esistenti: se `CLAUDE.md` c'è già, mette le sezioni della squadra in
   `CLAUDE.squadra-da-unire.md`; uniscile tu a `CLAUDE.md` aggiungendo solo le sezioni mancanti,
   poi cancella quel file. Se l'utente vuole rimpiazzare tutto, aggiungi `--sovrascrivi`.
   Lo script termina con "OK: nessun segnaposto rimasto"; se no, correggi i valori e rilancialo.
4. **Stack diverso da Flutter + Firebase:** dopo lo script adatta solo i nomi tecnici negli
   agenti (cartelle, comandi di verifica, servizi), lasciando uguali struttura, compiti, confini e
   modello, e dillo all'utente. Così la squadra resta la stessa anche con un'altra tecnologia.
5. **Riferisci** all'utente i file creati e quelli lasciati com'erano, e ricorda che gli agenti
   nuovi diventano disponibili nella sessione successiva di Claude Code (o dopo il merge, se si
   lavora con le PR).
6. **Primo passo suggerito:** far scrivere al `project-manager` visione, roadmap e MVP in
   `docs/VISIONE.md` e `docs/ROADMAP.md`, e all'agente `sicurezza` un primo controllo del
   repository.

## Come si coordinano

Specifica (project-manager) → backend (sviluppatore) → schermate (designer) e test delle regole
(tester) in parallelo → verifica completa e attacchi simulati (tester) → controllo di sicurezza
(sicurezza) → chiusura (project-manager). Gli agenti non si parlano direttamente: si passano il
lavoro con i file di `docs/consegne/`, e la sessione principale li avvia uno dopo l'altro, ognuno
nel proprio worktree Git, unendo i branch in un branch `integrazione/<milestone>`. La scelta del
modello per passo (haiku per compiti meccanici, sonnet di norma, opus per sicurezza, privacy e
tempo reale) e il risparmio di token sono in `assets/progetto/PIANO-SVILUPPO.md` §2.
