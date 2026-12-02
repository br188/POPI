# Bug

Gestito dal `tester`.

Verifica M0 del 2026-12-02: CA1-CA27 e R1-R16 senza difetti. Verifica M1 (P1.5): vedi BUG-002 e BUG-003.
Le osservazioni di usabilità non bloccanti sono nella sezione "Consegna — tester" di
`docs/consegne/M0-giro-integrato.md`.

## BUG-001 — Test "registrazione -> S2 -> S4 -> S1" instabile sotto carico

- Gravità: Bassa (solo test; nessun difetto dell'app)
- Passi: eseguire in parallelo 8 volte `flutter test test/providers/azioni_accesso_provider_test.dart --plain-name "registrazione -> S2 -> verifica -> S4 -> uscita -> S1"`.
- Atteso: il test passa sempre. Ottenuto: 7 esecuzioni su 8 falliscono alla riga 215 (`Expected: ospite, Actual: caricamento`). In sequenza passa (22 esecuzioni su 22).
- Causa: `attendiMicrotask()` attendeva 5 ms reali e il primo evento dello stream di stato poteva arrivare dopo.
- Area/agente: `test/providers/azioni_accesso_provider_test.dart` (tester). Corretto con l'helper `attendiFase`, che attende lo stato fino a 5 s. Dopo la correzione: 8 su 8 in parallelo, anche con il file intero.
- Stato: Verificato

## BUG-002 — Scheda "Come crescere": overflow orizzontale a 360 dp (anche al 100%)

- Gravità: Media
- Passi: aprire Il mio profilo a 360x640 dp (profilo con interessi, figli e foto qualsiasi); provato nel test widget con font di prova a 100%, 130% e 200%, tema chiaro e scuro.
- Atteso: nessun overflow (CP35). Ottenuto: `A RenderFlex overflowed by 25 pixels on the right` al 100% (104 px al 130%, 291 px al 200%). La riga `Row(Icon, SizedBox, Text(elemento))` della lista Foto / Presentazione / "Figli (facoltativo)" non ha `Expanded`: il testo non va a capo.
- Nota: il font dei test è più largo di Roboto, quindi con il font reale il problema si vede soprattutto a 200%; la correzione è comunque a costo zero.
- Area/agente: `lib/features/profilo/widgets/scheda_come_crescere.dart` (riga 79), **designer**: avvolgere il `Text` in `Expanded`.
- Test: `test/schermate/layout_profilo_test.dart` (skip e tag rimossi dopo la correzione: 90/90 verdi). I flussi in `test/flussi/flussi_profilo_test.dart` ignorano ancora questo overflow (`ignoraOverflowSchedaCrescere` in `test/schermate/aiuti_profilo.dart`: da rimuovere dal tester).
- Correzione: `Text` avvolto in `Expanded` nella riga della lista (designer, integrazione/M1).
- Verifica (tester, 2026-12-02): `layout_profilo_test.dart` 90/90 verdi senza ignorare l'overflow (font di prova, 100/130/200%, chiaro e scuro); `ignoraOverflowSchedaCrescere` rimosso.
- Stato: Verificato

## BUG-003 — La snackbar "Profilo aggiornato." copre "Modifica profilo"

- Gravità: Bassa (usabilità)
- Passi: in Modifica cambiare un campo e premere Salva; si torna a Il mio profilo.
- Atteso: il pulsante "Modifica profilo" è subito toccabile. Ottenuto: per circa 4 secondi la snackbar copre il pulsante in basso (a 360x640 il tocco finisce sulla snackbar).
- Area/agente: `modifica_profilo_screen.dart` / `profilo_screen.dart`, **designer** (margine inferiore della snackbar o `SnackBarBehavior.floating` con margine).
- Correzione: durata della snackbar "Profilo aggiornato." ridotta a 2 s (il tema è già `SnackBarBehavior.floating`).
- Verifica (tester, 2026-12-02): controllo del codice (`modifica_profilo_screen.dart`, durata 2 s) e suite completa verde; nessun test dedicato alla durata della snackbar (da aggiungere, se si vuole una copertura specifica).
- Stato: Verificato
