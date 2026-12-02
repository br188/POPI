# Bug

Gestito dal `tester`.

Nessun bug aperto (verifica M0 del 2026-12-02: CA1-CA27 e R1-R16 senza difetti).
Le osservazioni di usabilità non bloccanti sono nella sezione "Consegna — tester" di
`docs/consegne/M0-giro-integrato.md`.

## BUG-001 — Test "registrazione -> S2 -> S4 -> S1" instabile sotto carico

- Gravità: Bassa (solo test; nessun difetto dell'app)
- Passi: eseguire in parallelo 8 volte `flutter test test/providers/azioni_accesso_provider_test.dart --plain-name "registrazione -> S2 -> verifica -> S4 -> uscita -> S1"`.
- Atteso: il test passa sempre. Ottenuto: 7 esecuzioni su 8 falliscono alla riga 215 (`Expected: ospite, Actual: caricamento`). In sequenza passa (22 esecuzioni su 22).
- Causa: `attendiMicrotask()` attendeva 5 ms reali e il primo evento dello stream di stato poteva arrivare dopo.
- Area/agente: `test/providers/azioni_accesso_provider_test.dart` (tester). Corretto con l'helper `attendiFase`, che attende lo stato fino a 5 s. Dopo la correzione: 8 su 8 in parallelo, anche con il file intero.
- Stato: Verificato
