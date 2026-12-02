# Backlog

Mantenuto dal `project-manager`. Le milestone sono descritte in [ROADMAP.md](ROADMAP.md).
Un compito "Bloccato da" può iniziare solo quando i compiti indicati sono Fatti.

| # | Compito | Milestone | Agente | Priorità | Stato | Bloccato da |
|---|---|---|---|---|---|---|
| 1 | Definire roadmap e MVP | — | project-manager | Alta | Fatto | — |
| 2 | Proporre 2-3 direzioni visive in `docs/design/DIREZIONI.md` | M0 | designer | Alta | Da fare | — |
| 3 | Creare progetto Flutter e configurare Firebase (`popi-dev`, Emulator Suite, struttura cartelle, dipendenze, istruzioni per rigenerare la configurazione senza segreti nel repo) | M0 | sviluppatore | Alta | Da fare | — |
| 4 | Scrivere la specifica `docs/specifiche/autenticazione.md` | M0 | project-manager | Alta | Da fare | — |
| 5 | Scrivere `docs/specifiche/modello-dati.md` (collezioni, campi pubblici/privati, permessi) | M0 | project-manager | Alta | Da fare | — |
| 6 | Router go_router con schermate segnaposto e reindirizzamento in base allo stato di accesso | M0 | sviluppatore | Alta | Da fare | 3 |
| 7 | Pipeline GitHub Actions con `flutter analyze` e `flutter test` sulle pull request | M0 | sviluppatore | Media | Da fare | 3 |
| 8 | Predisporre la base di test: test di regole Firestore con l'emulatore e primo test di avvio dell'app | M0 | tester | Media | Da fare | 3 |
| 9 | Scrivere `docs/design/DESIGN-SYSTEM.md` e il tema chiaro/scuro in `lib/core/theme/`, testi centralizzati | M0 | designer | Alta | Da fare | 2 (scelta di Bruno), 3 |
| 10 | Accesso: servizio Auth (email con verifica, recupero password, Google), provider, salvataggio consensi e 18+, regole di base | M0 | sviluppatore | Alta | Da fare | 3, 4, 5 |
| 11 | Accesso: schermate benvenuto, registrazione, login, verifica email, recupero password, consensi | M0 | designer | Alta | Da fare | 4, 9, 10 |
| 12 | Verificare i criteri di accettazione di `autenticazione.md` e chiusura M0 | M0 | tester | Alta | Da fare | 10, 11 |
| 13 | Scrivere la specifica `docs/specifiche/profilo.md` (onboarding, profilo, posizione) | M1 | project-manager | Alta | Da fare | 5 |
| 14 | Profilo: modello Utente, servizio profilo, foto su Storage, posizione arrotondata a geohash, regole Firestore e Storage | M1 | sviluppatore | Alta | Da fare | 10, 13 |
| 15 | Profilo: schermate onboarding, consenso posizione, profilo e modifica | M1 | designer | Alta | Da fare | 9, 13, 14 |
| 16 | Verificare i criteri di `profilo.md`, incluso che non esistano coordinate precise in Firestore | M1 | tester | Alta | Da fare | 14, 15 |
| 17 | Scrivere la specifica `docs/specifiche/papa-vicini.md` | M2 | project-manager | Media | Da fare | 13 |
| 18 | Scrivere le specifiche `docs/specifiche/contatti.md` e `docs/specifiche/sicurezza.md` | M3 | project-manager | Media | Da fare | 17 |
