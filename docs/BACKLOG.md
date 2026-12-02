# Backlog

Mantenuto **solo** dal `project-manager` (gli altri agenti segnalano richieste e problemi
nel resoconto e nella PR). Ogni riga corrisponde a un passo di
[PIANO-SVILUPPO.md](PIANO-SVILUPPO.md), dove si trovano input, output e criterio di fatto;
le milestone sono descritte in [ROADMAP.md](ROADMAP.md).

- Un passo può iniziare solo quando i passi in "Prereq." sono Fatti (merge su `main`),
  salvo branch impilato autorizzato dal PM (piano, 1.3).
- Stato: Da fare / In corso / Fatto / Rinviato. Un passo è Fatto quando la sua PR è unita da Bruno.
- **Giro integrato M0 (2026-12-02)**, piano sezione 7: i passi segnati "giro" si svolgono in
  sequenza sul branch `feature/m0-scheletro-accesso`; lì "Fatto" significa criterio di fatto
  soddisfatto e Consegna scritta in [consegne/M0-giro-integrato.md](consegne/M0-giro-integrato.md),
  in attesa del merge di Bruno.
- Codici aggiuntivi: `Px.y-Bn` correzione del bug n emerso nel passo Px.y;
  `Px.y-Rn` richiesta di un agente a un altro emersa nel passo Px.y.

## M0 — Fondamenta

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P0.0 | Definire visione, roadmap, MVP e piano di sviluppo | project-manager | Alta | Fatto | — |
| P0.1 | Specifica `autenticazione.md` | project-manager | Alta | Fatto (giro, da approvare) | — |
| P0.2 | Specifica `modello-dati.md` | project-manager | Alta | Fatto (giro, da approvare) | — (dopo P0.1, stessa sessione) |
| P0.3 | Direzioni visive in `docs/design/DIREZIONI.md` | designer | Alta | Da fare | — |
| P0.4 | Repository GitHub e progetto Firebase `popi-dev` | Bruno | Alta | Rinviato (Bruno) | — |
| P0.5 | Progetto Flutter, struttura, dipendenze, Emulator Suite | sviluppatore | Alta | In corso (giro, 1° sviluppatore) | — |
| P0.6 | Scelta della direzione visiva | Bruno | Alta | Da fare | P0.3 |
| P0.7 | Router go_router con segnaposto e reindirizzamento | sviluppatore | Alta | In corso (giro, 1° sviluppatore) | P0.5 |
| P0.8 | CI GitHub Actions (analyze e test sulle PR) | sviluppatore | Media | Rinviato (serve P0.4) | P0.4, P0.5 |
| P0.9 | Base di test (regole sull'emulatore, test di avvio) | tester | Media | Da fare (giro, 3° tester) | P0.5 |
| P0.10 | Design system, tema chiaro/scuro, testi centralizzati | designer | Alta | Da fare (giro, 2° designer, tema provvisorio) | P0.5, P0.6 |
| P0.11 | Accesso: backend | sviluppatore | Alta | In corso (giro, 1° sviluppatore) | P0.1, P0.2, P0.7 |
| P0.12 | Accesso: test di regole e servizi | tester | Alta | Da fare (giro, 3° tester) | P0.9, P0.11 |
| P0.13 | Accesso: schermate | designer | Alta | Da fare (giro, 2° designer) | P0.1, P0.10, P0.11 |
| P0.14 | Collegamento a `popi-dev` e login Google su dispositivo | sviluppatore + Bruno | Media | Rinviato (serve P0.4) | P0.4, P0.11 |
| P0.15 | Verifica completa dell'accesso e dei criteri M0 | tester | Alta | Da fare (giro, 3° tester, beta test senza Google) | P0.8, P0.12, P0.13 |
| P0.16a | Revisione del giro integrato: consegne, bug, correzioni e passi rinviati | project-manager | Alta | Da fare (giro, 4°) | P0.15 |
| P0.16 | Chiusura di M0 | project-manager | Alta | Da fare | P0.14, P0.15, correzioni Alte |

## M1 — Profilo e posizione

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P1.1 | Specifica `profilo.md` (con conferma di Bruno su interessi e fasce d'età) | project-manager | Alta | Da fare | P0.2 |
| P1.2 | Profilo: backend (profilo, foto, posizione arrotondata, regole) | sviluppatore | Alta | Da fare | P0.11, P1.1 |
| P1.3 | Profilo: test di regole e servizi | tester | Alta | Da fare | P0.9, P1.2 |
| P1.4 | Profilo: schermate (onboarding, consenso posizione, profilo) | designer | Alta | Da fare | P0.13, P1.1, P1.2 |
| P1.5 | Verifica completa del profilo e dei criteri M1 | tester | Alta | Da fare | P0.15, P1.3, P1.4 |
| P1.6 | Chiusura di M1 | project-manager | Alta | Da fare | P0.16, P1.5, correzioni Alte |
| P1.7 | Specifica `papa-vicini.md` (preparazione M2) | project-manager | Media | Da fare | P1.1 |

## Correzioni di bug e richieste tra agenti

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| — | Nessuna | — | — | — | — |

## Milestone successive

I passi di M2–M7 sono descritti a grana grossa nella sezione 5 del piano e vengono
codificati qui alla chiusura della milestone precedente. Già noto:

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P2.1 | Specifiche `contatti.md` e `sicurezza.md` (preparazione M3) | project-manager | Media | Da fare | P1.7 |
