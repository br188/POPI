# Piano di sviluppo e coordinamento degli agenti

Questo documento lo mantiene il `project-manager`. Le sezioni 1 e 2 sono il protocollo comune;
i passi delle milestone (P0.1, P0.2, ...) si aggiungono sotto, milestone per milestone.

## 1. Protocollo di coordinamento

### 1.1 Chi c'è

| Chi | Ruolo nel ciclo | Possiede (scrive solo qui) |
|---|---|---|
| `project-manager` (PM) | Specifiche, piano, backlog, chiusura dei passi e delle milestone | `docs/` tranne `docs/design/`, `docs/BUG.md`, `docs/SICUREZZA.md` |
| `sviluppatore` | Modelli, servizi, provider, regole, configurazione del progetto | `lib/models/`, `lib/services/`, `lib/providers/`, `lib/core/` (tranne `theme/` e `testi/`), `lib/main.dart`, `pubspec.yaml`, configurazione del backend, regole di sicurezza, `functions/`, `.github/`, `android/`, `ios/`, `test/models/`, `test/services/`, `test/providers/`, `test/core/` |
| `designer` | Design system, tema, schermate, widget | `docs/design/`, `lib/core/theme/`, `lib/core/testi/`, `lib/features/*/screens/`, `lib/features/*/widgets/` |
| `tester` | Test, verifica dei criteri, attacchi simulati, bug | `test/` (tranne le cartelle dello sviluppatore), `integration_test/`, `docs/BUG.md` |
| `sicurezza` | Segreti, configurazioni, regole, dipendenze, privacy, vulnerabilità | `docs/SICUREZZA.md`, `.gitignore`, file `*.esempio`, configurazioni di cifratura, `tool/sicurezza/` |
| **{{PROPRIETARIO}}** | Decide, approva, fa il merge, compie le azioni sugli account (cloud, store) | — |

File condivisi con regole speciali:
- `docs/MANUALE.md`: ognuno **aggiunge** il proprio capitolo in fondo, titolato con il codice
  del passo (es. `## P0.11 — Servizio di accesso`), e non modifica capitoli altrui.
- `docs/DECISIONI.md`: gli altri agenti possono solo **aggiungere righe**; le modifiche alle
  righe esistenti sono del PM. Le decisioni prese dal PM su delega sono marcate
  "In vece di {{PROPRIETARIO}}".
- `docs/BACKLOG.md`: lo modifica **solo il PM**; gli altri scrivono richieste nel resoconto.

### 1.2 Ciclo di una funzionalità

```
PM: specifica ─► sviluppatore: backend ─┬─► designer: schermate ─┐
                                        │                        ├─► tester: verifica completa ─► sicurezza: controllo ─► PM: chiusura
                                        └─► tester: test regole ─┘        + attacchi simulati
                                                e servizi
```

| Fase | Agente | Consegna (output) | Pronto quando |
|---|---|---|---|
| 1. Specifica | PM | `docs/specifiche/<feature>.md` con criteri di accettazione numerati e suddivisione dei compiti; `docs/consegne/<milestone>.md` con i passi e i prompt di avvio | Ogni criterio verificabile |
| 2. Backend | sviluppatore | Modelli, servizi, provider, regole, test unitari, finti per designer e tester, capitolo nel manuale, elenco dei provider per il designer | analyze pulito, test verdi, regole provate sull'emulatore |
| 3a. Test di backend | tester | Test delle regole e dei servizi sull'emulatore, bug in `BUG.md` | Test verdi o bug registrati |
| 3b. Schermate | designer | Schermate collegate ai provider, tutti gli stati, chiaro e scuro, capitolo nel manuale | analyze pulito, test verdi |
| 4. Verifica completa | tester | Tabella dei criteri, widget e integration test, attacchi simulati, bug | Ogni criterio ha un esito |
| 5. Sicurezza | sicurezza | Controllo di segreti, configurazioni, regole e dipendenze; `docs/SICUREZZA.md` | Nessuna vulnerabilità Critica o Alta aperta |
| 6. Chiusura | PM | Backlog e roadmap aggiornati, nota per il merge | Vedi 1.5 |

Le fasi 3a e 3b vanno in parallelo: toccano cartelle diverse.

### 1.3 Passaggi di consegne

1. Ogni agente chiude il passo con una sezione **Consegna** in fondo a `docs/consegne/<milestone>.md`:
   branch e ultimo commit, file toccati, esito reale di analyze e test, cosa è disponibile per il
   passo dopo, richieste ad altri agenti, azioni per {{PROPRIETARIO}}.
2. Il PM (o chi coordina) controlla la consegna contro il criterio di fatto; se manca qualcosa
   rilancia lo stesso agente con l'elenco puntuale.
3. Un agente alla volta per area; agenti diversi lavorano in parallelo, ognuno nel proprio
   worktree Git.
4. Le specifiche della milestone successiva partono mentre la corrente è in sviluppo.
5. Per non restare fermi in attesa dei merge si usa un branch di integrazione
   (`integrazione/<milestone>`): i branch dei passi vi si uniscono e alla fine si apre un'unica
   PR verso `main`.

### 1.4 Bug e vulnerabilità

- Il tester registra i bug in `docs/BUG.md` (gravità Bloccante / Alta / Media / Bassa, passi,
  atteso, ottenuto, agente competente, stato Aperto / Risolto / Verificato).
- L'agente `sicurezza` registra le vulnerabilità in `docs/SICUREZZA.md` (`SEC-NNN`, gravità
  Critica / Alta / Media / Bassa). I segreti si indicano per tipo e percorso, mai per valore.
- Bloccanti, Alti e Critici si correggono prima di qualunque nuovo passo dello stesso agente,
  su un branch `fix/<id>-<descrizione>`. Lo stato lo cambia solo chi ha aperto la segnalazione.
- Se il bug è un difetto della specifica, il PM corregge la specifica.

### 1.5 Chiusura di una milestone

Tutti i passi fatti; tutti i criteri superati; nessun bug Bloccante/Alto e nessuna
vulnerabilità Critica/Alta aperti; analyze e test verdi; ogni passo con codice ha il suo
capitolo nel manuale. Il PM aggiorna `ROADMAP.md` e propone i passi della milestone successiva.

### 1.6 Branch e pull request

| Agente | Prefisso |
|---|---|
| project-manager | `docs/` |
| sviluppatore | `feature/` |
| designer | `design/` |
| tester | `test/` |
| sicurezza | `sicurezza/` |
| correzione (chiunque) | `fix/` |

Nome: `<prefisso>/<codice passo>-<descrizione breve>`. Commit piccoli in {{LINGUA}}.
**Mai merge su `main`: lo fa solo {{PROPRIETARIO}}.**

### 1.7 Modifiche nella cartella di un altro agente

L'agente non la fa: usa un ripiego dichiarato (dati finti con `// TODO: collegare al provider`,
test `skip` con motivo), scrive la richiesta nella consegna e il PM la mette nel backlog.

### 1.8 Autonomia e approvazioni

{{PROPRIETARIO}} può delegare al PM le decisioni di prodotto; restano sempre a
{{PROPRIETARIO}}: merge su `main`, spese, creazione di account e progetti esterni (cloud, store),
rotazione dei segreti e riscrittura della cronologia Git.

## 2. Scelta del modello per passo

Obiettivo: usare il modello meno costoso che basta al compito (haiku < sonnet < opus).
Predefinito degli agenti: **sonnet** (campo `model:` in `.claude/agents/`), tranne `sicurezza`
che usa **opus**.

- **haiku**: operazioni meccaniche (stati di backlog/roadmap, chiusure, rilancio dei comandi di
  verifica, test ripetitivi, correzioni di bug evidenti già descritti).
- **sonnet**: lavoro ordinario (schermate da specifica, servizi CRUD e provider, test unitari e
  widget, specifiche semplici, verifiche dei criteri).
- **opus**: complessità reale (regole di sicurezza, privacy, posizione, tempo reale, transazioni,
  decisioni architetturali, debug difficili, controlli di sicurezza).

**Escalation:** si ripete solo il pezzo fallito con il modello superiore se l'agente fallisce due
volte lo stesso criterio o incontra un problema di sicurezza/privacy.

**Risparmio token:** prompt brevi che rimandano ai file; resoconti concisi (max 15-20 righe);
`grep` o intervalli di righe invece di rileggere file interi; test mirati prima della suite
completa; più passi collegati nella stessa sessione.
