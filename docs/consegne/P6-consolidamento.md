# P6 — Consolidamento di P5 e preparazione di M6

Scritto dal `project-manager` il 2026-12-03, primo intervento con la nuova squadra
(`project-manager`, `front-end`, `back-end`, `tester`, `security`).

## 1. Stato reale (controllo dei branch remoti del 2026-12-03)

| Parte | Dove si trova | Stato |
|---|---|---|
| M0 Fondamenta | `main` | Codice unito; **aperta** per P0.4 (`popi-dev`), P0.8 (CI), P0.14 (Google), prova su dispositivo |
| M1 Profilo, M2 Papà vicini | `main` | Fatte; restano prove su dispositivo e CV31 su `popi-dev` |
| M3 Contatti e sicurezza, M4 Chat | `main` (PR #7) | Fatte; restano prove su dispositivo, RB9 e indici su `popi-dev` |
| S1 Controllo di sicurezza e correzioni | `main` (PR #8, #9) | Fatto; `SICUREZZA.md` riporta ancora "Aperta" per SEC già corrette (001, 006, 007, 008, 010) |
| P5.0 Barra della città, M5 Eventi | `integrazione/P5` | Fatte e verificate (CR1–CR30, CE1–CE33); **in attesa di merge**. Su `main` c'è solo un P5.2 parziale (PR #10) |
| Squadra nuova | `agenti/nuova-squadra` | In attesa di merge |
| Prototipo HTML | `design/prototipo` | Mai unito (solo la cartella `prototipo/`, nessun conflitto) |

`integrazione/P5` contiene già tutto `main` e tutti i branch di P5 (`feature/P5*`, `design/P5*`,
`test/P5*`, `fix/P5*`, `docs/P5*`): il merge è un avanzamento senza conflitti. Tutti gli altri
branch remoti, tranne `design/prototipo` e `agenti/nuova-squadra`, sono già in `main` o in
`integrazione/P5`.

Bug aperti (`BUG.md`): BUG-009 (rinviato a Blaze), BUG-012, BUG-013, BUG-018 (corretto, da
verificare), BUG-019. Nessuno Bloccante o Alto.

**Base di questo branch.** `pm/stato-e-piano` parte da `integrazione/P5` e non da `main`, perché
lì ci sono le versioni aggiornate di roadmap, backlog e specifiche: partendo da `main` i documenti
sarebbero andati in conflitto con P5. Va quindi unito **dopo** `integrazione/P5` (se unito prima,
porterebbe con sé tutto P5).

## 2. Cosa è cambiato nei documenti

- `ROADMAP.md`: panoramica con lo stato reale, nuova riga P6 e sezione "Prossimo passo".
- `BACKLOG.md`: stati riallineati al merge su `main`, nomi nuovi degli agenti, sezione P6 e M6.
- `specifiche/eventi.md` §10 e `specifiche/citta-ricerca.md` §11: criteri CE1–CE33 e CR1–CR30
  riscritti nel formato "Dato… quando… allora…", stessi numeri e stesso significato.

## 3. Piano di P6 (ordine del flusso)

| # | Passo | Agente | Cosa | Fatto quando |
|---|---|---|---|---|
| 1 | P6.1 | Bruno | Merge di `integrazione/P5`, `agenti/nuova-squadra`, poi `pm/stato-e-piano` | Su `main` |
| 2 | P6.2a | back-end | BUG-012: `profiloLeggibile` nega senza errore su profilo inesistente | Regola corretta, caso di prova indicato al tester, manuale aggiornato |
| 3 | P6.2b | back-end | BUG-019: `FONTE.md` con licenze verificate alla fonte, testo di attribuzione | `FONTE.md` completo; testo passato al front-end |
| 4 | P6.3 | front-end | Attribuzione dei comuni nella pagina delle licenze (CR28) | Widget test indicato al tester; schermata a 360 dp |
| 5 | P6.4 | tester | Verifica BUG-018, 012, 019/CR28; riattiva il test di BUG-013; regressione completa su `main` | `BUG.md` aggiornato, verdetto accettabile |
| 6 | P6.5 | security | Controllo di P5 (ex P5-R8) e riallineamento SEC-001…012 | `SICUREZZA.md` aggiornato, verdetto sicura / da correggere |
| 7 | P6.6 | project-manager | Rimandi in `profilo.md` e `papa-vicini.md`; decisioni di Bruno in DECISIONI | Documenti aggiornati |
| 8 | P6.7–P6.8 | project-manager | Specifiche `eliminazione-account.md` e `notifiche.md` | Dopo D2/D3; criteri "Dato… quando… allora…" |
| 9 | P6.9 | project-manager | Chiusura di P6 | Roadmap e backlog aggiornati |

P6.2a, P6.2b e P6.5 possono partire insieme subito dopo P6.1. Branch suggeriti:
`fix/P6-bug-012`, `fix/P6-bug-019-dati`, `design/P6-licenze-comuni`, `test/P6-verifica`,
`sicurezza/P6-controllo-P5`, `pm/P6-*`.

## 4. Decisioni per Bruno

**D1 — Merge di `integrazione/P5` adesso o dopo la security?**
- A. Subito (raccomandato): tester "accettabile", nessun conflitto, nessun utente reale né deploy;
  la security controlla su `main` prima di qualunque deploy. Contro: per qualche giorno su `main`
  c'è codice non ancora rivisto dalla security.
- B. Prima P6.5 su `integrazione/P5`, poi merge: rispetta alla lettera il flusso. Contro: tutti i
  rami di P6 vanno impilati su un branch non unito.
- C. Merge per parti (città poi eventi): più controllo, ma molto lavoro di separazione inutile.

**D2 — Progetto Firebase `popi-dev` (P0.4)**
- A. Crearlo ora (raccomandato): sblocca CI (P0.8), login Google (P0.14), indici reali (CV31,
  P3.1-R2), RB9, chiusura di M0 e prove su dispositivo. Contro: un'ora di lavoro di Bruno.
- B. Rinviare a M7: nessun impegno ora, ma restano aperte M0 e cinque verifiche, e il rischio
  scoperto tardi (indici, regole Storage) cresce.

**D3 — Piano Blaze per M6**
- A. Blaze con avviso di budget basso (es. 5 €/mese) subito dopo P0.4 (raccomandato): permette
  notifiche push, eliminazione completa dell'account con Cloud Function, BUG-009, M5b, AFF.4.
  Contro: serve una carta e attenzione ai costi.
- B. Restare su Spark: eliminazione dell'account fatta dal telefono (cancella i propri documenti
  e l'utente Auth; i messaggi già inviati restano o vanno anonimizzati dalle regole), niente push.
  Contro: cancellazione meno affidabile se l'app si chiude a metà, niente notifiche.
- C. Rinviare M6 e andare in beta senza: sconsigliato, l'eliminazione dell'account è un obbligo
  GDPR (SEC-003) e un requisito degli store.

**D4 — Branch `design/prototipo`**
- A. Unirlo su `main` nella cartella `prototipo/` (raccomandato): 9 file, nessun conflitto, resta
  il riferimento visivo accanto alle specifiche.
- B. Lasciarlo come branch a parte: nessun cambiamento, ma rischia di essere dimenticato.

**D5 — Pulizia dei branch remoti (circa 40)**
- A. Dopo P6.1 cancellare quelli già contenuti in `main`, tenendo `integrazione/*` come tag
  (raccomandato): elenco leggibile, storia conservata.
- B. Lasciarli tutti: nessun rischio, ma confonde gli agenti su cosa è "in attesa di merge".

**D6 — Priorità dopo P6**
- A. Eliminazione dell'account per prima, poi notifiche (raccomandato): è obbligatoria per la beta
  e chiude SEC-003; le notifiche sono utili ma non bloccanti.
- B. M6 completa in un unico ciclo (notifiche + eliminazione): meno passaggi, ciclo più lungo.
- C. Prima la chiusura di M0 e le prove su dispositivo di M1–M5, poi M6: riduce il rischio sul
  telefono reale, ma rimanda funzionalità richieste dalla beta.

Restano aperte, già note: indirizzo email di supporto (P3.1-R1), condizioni di OpenFreeMap
(P5-R5), revisione legale delle informative (P5-R6), keystore di release e App Check (SEC-004,
SEC-006).
