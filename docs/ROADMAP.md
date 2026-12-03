# Roadmap

Mantenuta dal `project-manager`. Parte da [VISIONE.md](VISIONE.md); le scelte sono motivate in
[DECISIONI.md](DECISIONI.md); i compiti operativi sono in [BACKLOG.md](BACKLOG.md).

La sequenza dei passi e il coordinamento tra gli agenti (chi fa cosa, in che ordine, quando
un passo è pronto per il successivo) sono in [PIANO-SVILUPPO.md](PIANO-SVILUPPO.md).

Ogni milestone si chiude solo quando **tutti** i suoi criteri sono soddisfatti. Per ogni
milestone con funzionalità il tester verifica i criteri di accettazione della specifica e
`flutter analyze` e `flutter test` sono verdi su `main` dopo il merge.

## Panoramica

Aggiornata il 2026-12-03 dal `project-manager` dopo il controllo dei branch sul remoto. "Su
`main`" = unita da Bruno; "in attesa di merge" = completata su un branch di integrazione.
Squadra dal 2026-12-03: `project-manager`, `front-end` (ex designer), `back-end` (ex
sviluppatore), `tester`, `security` (ex sicurezza).

| Milestone | Nome | Dipende da | Stato |
|---|---|---|---|
| M0 | Fondamenta: progetto, Firebase, design system, accesso | — | **In corso** (codice su `main`, PR unite; non chiusa: mancano P0.4 progetto `popi-dev` di Bruno, P0.8 CI, P0.14 login Google e la prova su dispositivo) |
| M1 | Profilo e posizione | M0 | **Fatta, su `main`**; resta la prova su dispositivo |
| M2 | Papà vicini | M1 | **Fatta, su `main`**; restano CV31 su `popi-dev` e la prova su dispositivo |
| M3 | Contatti e sicurezza tra utenti | M2 | **Fatta, su `main`** (PR #7, ciclo unico con M4); restano prova su dispositivo, RB9 e indici su `popi-dev` |
| M4 | Chat 1:1 | M3 | **Fatta, su `main`** (PR #7); restano prova su dispositivo e indici su `popi-dev` |
| S1 | Primo controllo di sicurezza e correzioni (SEC-001…012, BUG-008…011) | M4 | **Fatta, su `main`** (PR #8, #9); il registro `SICUREZZA.md` va riallineato dalla security (vedi P6.5) |
| P5.0 | Barra della città e zona di casa facoltativa | M2 | **Fatta, in attesa di merge** in `integrazione/P5` (specifica [citta-ricerca.md](specifiche/citta-ricerca.md); CR1–CR30, CR28 con riserva per BUG-019) |
| M5 | Eventi e chat dell'evento | P5.0, M4 | **Fatta in beta, in attesa di merge** in `integrazione/P5` (specifica [eventi.md](specifiche/eventi.md); CE1–CE33 superati; su `main` c'è solo un P5.2 parziale, PR #10). M5b rinviata a Blaze |
| P6 | Consolidamento: merge di P5, controllo di sicurezza P5, residui | P5.0, M5 | **Prossimo passo** (piano qui sotto e in [consegne/P6-consolidamento.md](consegne/P6-consolidamento.md)) |
| M6 | Notifiche push ed eliminazione account | M4, M5 | Da fare: servono la decisione di Bruno su Blaze e le specifiche `notifiche.md` ed `eliminazione-account.md` |
| M7 | Rifinitura e beta chiusa (fine MVP) | M0–M6 | Da fare |
| P1–P6 | Post-MVP | M7 | — |

### Prossimo passo: P6 — Consolidamento di P5 e preparazione di M6

Nessuna nuova funzionalità finché P5 non è su `main` e controllata dalla security. Ordine
(dettaglio in [BACKLOG.md](BACKLOG.md), sezione P6):

1. **Bruno** — merge di `integrazione/P5` su `main` (contiene tutti i branch di P5) e di
   `agenti/nuova-squadra`; poi di `pm/stato-e-piano`.
2. **back-end** — BUG-012 (regola Storage su profilo inesistente); BUG-019 lato dati
   (`assets/comuni/FONTE.md`, licenze alla fonte).
3. **front-end** — attribuzione dei comuni nella pagina delle licenze (BUG-019, CR28).
4. **tester** — verifica di BUG-018 e BUG-012/019, riattivazione del test di BUG-013,
   regressione completa su `main` dopo il merge.
5. **security** — controllo di P5 (P5-R8) e riallineamento degli stati SEC-001…012 dopo le
   correzioni di S1; verdetto sicura / da correggere.
6. **project-manager** — rimandi in `profilo.md` e `papa-vicini.md` (P5-R2); specifiche di M6
   dopo la decisione di Bruno su Blaze.

Criterio di fatto di P6: `integrazione/P5` unita, `flutter analyze` e `flutter test` verdi su
`main`, nessun bug Alto aperto, verdetto della security "sicura" (o rischi residui accettati
da Bruno e registrati in DECISIONI).

```
M0 ─► M1 ─► M2 ─► M3 ─► M4 ─┬─► M6 ─► M7
       │                    │
       └──────► M5 ◄────────┘   (gli eventi base possono partire dopo M1,
                                 la chat dell'evento richiede M4)
```

---

## M0 — Fondamenta

**Obiettivo:** avere un'app vuota ma solida su cui costruire: progetto Flutter configurato,
Firebase collegato, design system scelto e applicato, accesso funzionante.

**Funzionalità incluse**
- Progetto Flutter (Android + iOS) con la struttura cartelle di `CLAUDE.md` e le dipendenze
  dello stack (Riverpod, go_router, Firebase)
- Progetto Firebase `popi-dev` con Authentication, Firestore, Storage; Emulator Suite
  configurata; nessun segreto nel repository (istruzioni per rigenerare i file di configurazione)
- Router con schermate segnaposto e reindirizzamento in base allo stato di accesso
- Direzione visiva scelta da Bruno, `docs/design/DESIGN-SYSTEM.md`, tema chiaro e scuro in
  `lib/core/theme/`, testi dell'interfaccia centralizzati
- Accesso: registrazione e login con email e password, verifica dell'email, recupero
  password, login con Google, logout; al primo accesso conferma 18+ e accettazione di
  informativa privacy e termini (testi provvisori)
- Verifica automatica (GitHub Actions) di `flutter analyze` e `flutter test` sulle pull request
- Base per i test: test con emulatore per le regole Firestore

**Milestone completata quando**
1. L'app si avvia su emulatore Android (e su simulatore iOS, se è disponibile un Mac) senza errori.
2. Un utente nuovo si registra con email, riceve la mail di verifica, accede dopo la verifica
   ed esce; lo stesso con Google; il recupero password invia la mail (tutto verificato contro
   l'emulatore Auth).
3. Un utente non autenticato non raggiunge nessuna schermata interna.
4. Il design system è approvato da Bruno e il tema è applicato a tutte le schermate di M0
   in chiaro e scuro.
5. La pipeline CI esegue analyze e test su ogni pull request ed è verde.
6. Nel repository non ci sono chiavi né file di configurazione Firebase con segreti.

**Dipendenze:** nessuna. Richiede azioni di Bruno: creazione del progetto Firebase,
scelta della direzione visiva.

**Stato (2026-12-03):** il codice di M0 è su `main`; M0 resta aperta per P0.4, P0.8, P0.14 e la
prova su dispositivo (sotto, la storia del giro integrato).

**Stato (2026-12-02, giro integrato su `feature/m0-scheletro-accesso`, in attesa di merge):**
M0 non è chiusa (aggiornamento 2026-12-02, `integrazione/M1`). Criteri: 3 e 6 soddisfatti
(CA/R superati sull'emulatore); 1 parziale (build web e test ok, manca la prova su emulatore
Android); 2 parziale (email e recupero verificati sull'emulatore Auth, manca Google: serve
P0.4/P0.14); 4 soddisfatto in integrazione (Bruno ha scelto la direzione A Focolare, P0.6; tema
applicato in chiaro e scuro, P0.10; da confermare dopo il merge); 5 mancante (CI, serve P0.4 e P0.8).
Mancano quindi: **P0.4** (progetto `popi-dev`, di Bruno), **P0.8** (CI, serve P0.4), **P0.14**
(login Google su dispositivo, serve P0.4) e la **prova su dispositivo** (criterio 1 e riga
P0.15-R1). P0.16 (chiusura di M0) resta da fare.

---

## M1 — Profilo e posizione

**Obiettivo:** ogni papà ha un profilo completo e una zona, senza mai esporre la sua
posizione esatta.

**Funzionalità incluse**
- Onboarding dopo il primo accesso: nome visualizzato, foto facoltativa (Cloud Storage),
  presentazione breve, interessi da lista chiusa, figli facoltativi (numero e fasce d'età)
- Consenso alla posizione con spiegazione; posizione letta ad app aperta e salvata solo come
  geohash arrotondato + città/quartiere; inserimento manuale della città se il permesso è negato
- Visualizzazione e modifica del proprio profilo
- Regole Firestore e Storage del profilo (ognuno scrive solo il proprio)
- Affidabilità ([affidabilita.md](specifiche/affidabilita.md)): in M1 solo la scheda privata "Come crescere" (anzianità e completezza), nessun dato nuovo

**Milestone completata quando**
1. Un utente appena registrato non può usare l'app finché non completa i campi obbligatori
   dell'onboarding.
2. Nel documento Firestore dell'utente non compaiono mai coordinate precise (verificato dal
   tester leggendo il database dell'emulatore).
3. Con il permesso di posizione negato l'utente completa comunque l'onboarding indicando la città.
4. Un utente non può modificare il profilo o la foto di un altro (test sulle regole).
5. Nessun campo consente nomi o foto dei figli.

**Dipendenze:** M0.

**Stato (2026-12-03: `integrazione/M1` unita su `main` da Bruno; testo del 2026-12-02):** M1 è completata in integrazione,
in attesa di merge; resta la prova su dispositivo (permessi di posizione, geocoder, foto,
manifest Android finale CP18). Esito: CP1–CP43 con 42 superati e 1 non verificabile qui (CP18);
BUG-001, BUG-002 e BUG-003 verificati; criteri 1–5 verificati (sull'emulatore e sul codice; vedi
`docs/consegne/M1-profilo.md`, sezione "Chiusura M1"). La scheda "Come crescere" mostra solo
anzianità e completezza, senza livello: il livello Nuovo/Attivo arriva in M2.

---

## M2 — Papà vicini

**Obiettivo:** trovare i papà della propria zona.

**Funzionalità incluse**
Specifica: [papa-vicini.md](specifiche/papa-vicini.md) (P1.7, criteri CV1–CV32, regole RV1–RV15).

- Elenco dei papà (Home) nel raggio scelto (**5, 10, 25 km**: il 2 km è tolto perché più
  stretto della cella di ~5 km) con query per uguaglianza sulle celle geohash di 5 caratteri
- Distanza tra centri di cella mostrata in 3 fasce (meno di 5, 5–10, 10–25 km), mai il valore preciso
- Filtri per fascia d'età dei figli e per interessi (applicati sul telefono)
- Profilo pubblico di un altro papà (senza dati privati)
- Stati vuoto, caricamento, errore, assenza di rete; nessuna lettura della posizione in M2
  (si usa la zona salvata), quindi il permesso negato non ha effetto
- Livello di affidabilità Nuovo/Attivo accanto al nome e pagina "Come funziona" (affidabilita.md, calcolo sul telefono, nessuna Cloud Function)

**Milestone completata quando**
1. Con utenti di prova a distanze note, l'elenco mostra solo quelli entro il raggio scelto,
   ciascuno con la fascia di distanza corretta.
2. I filtri restringono l'elenco come atteso per ogni combinazione prevista dalla specifica.
3. Il proprio profilo non compare nell'elenco.
4. Il profilo pubblico non mostra email né altri campi privati.
5. Profili nascosti, sospesi e incompleti non compaiono mai; l'esclusione dei bloccati
   arriva in M3 sul punto di aggancio previsto dalla specifica.

**Dipendenze:** M1.

**Passi:** P2.1 backend (sviluppatore) → P2.2 test di regole e logica (tester) ‖ P2.3
schermate (designer) → P2.4 verifica completa (tester) → P2.5 chiusura (PM); in parallelo
P2.6 specifiche `contatti.md` e `sicurezza.md`.

**Stato (2026-12-03: `integrazione/M2` unita su `main` da Bruno; testo del 2026-12-02):** M2 è completata in integrazione,
in attesa di merge. Esito: 31 criteri CV su 32 superati; CV31 (indici sul progetto reale)
non verificabile sull'emulatore e da provare su `popi-dev` (bloccato da P0.4 e P0.14).
BUG-004 e BUG-006 verificati; BUG-005 corretto nella specifica (il chip dell'elenco non è
toccabile, si apre dalla scheda del papà). Suite: 656 test verdi, 197 regole verdi sugli
emulatori. Restano la prova su dispositivo (P2.5-R1). Esito dettagliato in
`docs/consegne/M2-papa-vicini.md`, sezione "Chiusura M2".

---

## M3 — Contatti e sicurezza tra utenti

**Obiettivo:** due papà possono entrare in contatto in modo sicuro; chi dà fastidio può
essere bloccato e segnalato.

**Funzionalità incluse**
Specifiche: [contatti.md](specifiche/contatti.md) (CC1–CC17, RC1–RC22) e
[sicurezza.md](specifiche/sicurezza.md) (CS1–CS15, RB1–RB9, RG1–RG10).

- Richiesta di contatto con breve saluto; accetta / rifiuta; elenco richieste e contatti;
  rimozione di un contatto
- Blocca utente: chi è bloccato e chi blocca non si vedono più in elenco, profili, richieste
  (e, nelle milestone successive, chat ed eventi)
- Segnala utente con motivo (collezione delle segnalazioni, letta solo dalla console)
- Modello di blocco e segnalazione riusabile da chat ed eventi
- ~~Affidabilità: esito delle segnalazioni, ricalcolo con Cloud Function, "Chiedi un controllo"~~:
  **rinviata** all'attivazione di Blaze (sicurezza.md §12; DECISIONI, in vece di Bruno)
- Limite di 20 richieste al giorno, attese di 24 ore / 30 giorni dopo una chiusura, avviso al
  proprietario di un profilo sospeso

**Milestone completata quando**
1. Una richiesta può essere inviata una sola volta alla stessa persona finché è in attesa.
2. Dopo l'accettazione entrambi si vedono nei contatti; dopo il rifiuto chi ha inviato la
   richiesta non riceve dettagli sul motivo.
3. Dopo un blocco, nessuno dei due vede l'altro in nessuna schermata esistente e non può
   inviargli richieste (verificato anche sulle regole Firestore).
4. Una segnalazione crea un documento con autore, utente segnalato, motivo e data, non
   leggibile da altri utenti.

**Dipendenze:** M2.

**Stato (2026-12-03: `integrazione/M3-M4` unita su `main` da Bruno; testo del 2026-12-02):** M3 è completata in integrazione,
in un unico ciclo con M4 su richiesta di Bruno ("una chat tra utenti"). Esito: criteri CC1–CC17 e
CS1–CS15 superati, insieme a CM1–CM18 di M4 (50 criteri su 50 dopo la correzione di BUG-007,
Verificato); regole RC, RB, RG e RM verdi sull'emulatore. Restano la prova su dispositivo e con
TalkBack/VoiceOver (P3.5-R1), la verifica di RB9 sul progetto reale (P3.5-R2), l'indirizzo di supporto
di Bruno (P3.1-R1), gli indici su `popi-dev` (P3.1-R2) e i rinvii a Blaze (P3.6-R1). Esito dettagliato in
[consegne/M3-M4-contatti-chat.md](consegne/M3-M4-contatti-chat.md), sezione "Chiusura M3 + M4".

---

## M4 — Chat 1:1

**Obiettivo:** i contatti si scrivono in tempo reale.

**Funzionalità incluse**
Specifica: [chat.md](specifiche/chat.md) (CM1–CM18, RM1–RM17). Senza Cloud Functions (piano
Spark): ultimo messaggio e non letti aggiornati nel batch di invio, garantiti dalle regole.

- Chat di solo testo tra contatti accettati, in tempo reale, con paginazione
- Elenco conversazioni ordinate per ultimo messaggio con contatore non letti
- Segnala messaggio; il blocco chiude la conversazione
- Motore di chat progettato per essere riusato dalla chat dell'evento

**Milestone completata quando**
1. Un messaggio inviato da A compare sul dispositivo di B senza ricaricare.
2. Solo i due membri possono leggere e scrivere la conversazione (test sulle regole).
3. Non si può aprire una chat con chi non è un contatto o con chi ti ha bloccato.
4. Il contatore dei non letti si azzera aprendo la conversazione.
5. Con conversazioni lunghe i messaggi più vecchi si caricano scorrendo.

**Dipendenze:** M3.

**Stato (2026-12-03: `integrazione/M3-M4` unita su `main` da Bruno; testo del 2026-12-02):** M4 è completata in integrazione,
insieme a M3. Esito: criteri CM1–CM18 superati (CM17 dopo la correzione di BUG-007, Verificato); la
regressione di M0–M2 è verde. Restano la prova su dispositivo (P3.5-R1) e gli indici su `popi-dev`
(P3.1-R2). Notifiche push escluse (M6). Esito in
[consegne/M3-M4-contatti-chat.md](consegne/M3-M4-contatti-chat.md), sezione "Chiusura M3 + M4".

---

## M5 — Eventi e chat dell'evento

**Obiettivo:** dal contatto all'incontro dal vivo.

Specifica: [eventi.md](specifiche/eventi.md). Prima di M5 si realizza P5.0, la barra della città
([citta-ricerca.md](specifiche/citta-ricerca.md)), che M5 riusa.

**Funzionalità incluse**
- Voce "Eventi" nella barra in basso, con la barra della città condivisa con Papà vicini e il
  pulsante "Crea evento" sempre visibile
- Crea evento in 5 passi: cosa (titolo, descrizione, con bambini con fasce d'età / solo papà),
  quando (inizio tra 1 ora e 90 giorni, durata), dove (luogo **pubblico** su `flutter_map` o per
  ricerca, nome e indirizzo, conferma obbligatoria), partecipanti (2–30) e costo, riepilogo
- Modifica (con avviso "data o luogo cambiati") e annullamento, solo l'organizzatore
- Eventi entro 25 km dal luogo attivo, in elenco e su mappa, con filtri Questa settimana,
  Weekend, Gratis, Con bambini / Solo papà; scheda "I miei"
- Partecipa / Non vengo più; un evento pieno non accetta altri (transazione)
- Chat dell'evento per i soli partecipanti (motore di M4, pallino "nuovi messaggi")
- Segnala evento (anche "non è un luogo pubblico"); blocchi; nessuna foto negli eventi
- **M5b (dopo Blaze):** presenze segnate dall'organizzatore, valutazione dei presenti, assenze
  senza preavviso, livello Affidabile

**Milestone completata quando** (senza M5b)
1. Non si può creare un evento nel passato, oltre 90 giorni, senza i campi obbligatori o senza
   la conferma del luogo pubblico.
2. Con N posti, due partecipazioni contemporanee sull'ultimo posto ne accettano una sola.
3. Solo l'organizzatore può modificare o annullare; un evento annullato non accetta
   partecipazioni ed è indicato come annullato.
4. Solo i partecipanti leggono e scrivono la chat dell'evento; chi si ritira perde l'accesso.
5. La mappa mostra gli eventi vicini e mai la posizione di un papà.
6. I criteri CE1–CE33 di eventi.md sono verificati.

**Dipendenze:** P5.0 (barra della città) e M4 (motore della chat); M5b dopo il passaggio a Blaze di M6. La parte eventi può essere
avviata in parallelo a M3/M4 se c'è capacità.

**Stato (2026-12-03, `integrazione/P5`, in attesa di merge — prossimo passo P6; chiusura in
`docs/consegne/P5.0-citta-ricerca.md`, sezione "Consegna — project-manager (P5.6)"):** M5 è
completata in beta, senza M5b. Esito: CE1–CE33 superati (tester, P5.5) e CR1–CR30 con CR28 con
riserva (BUG-019); suite `flutter test` verde e regole sugli emulatori verdi; prova sull'app reale
con due utenti (crea, partecipa, chat, annullamento) superata. Restano: prova su dispositivo con
rete e mappe vere (P5-R7), revisione legale delle informative (P5-R6), condizioni di OpenFreeMap
(P5-R5), controllo di sicurezza (P5-R8), verifica di BUG-018 e BUG-019 da chiudere prima di M7.
M5b resta rinviata a Blaze.

---

## M6 — Notifiche push ed eliminazione account

**Obiettivo:** l'app richiama l'utente quando succede qualcosa; l'utente può andarsene
portandosi via i suoi dati.

**Funzionalità incluse**
- Firebase Cloud Messaging: permesso notifiche, salvataggio token, notifiche per nuovo
  messaggio (1:1 ed evento), richiesta di contatto ricevuta/accettata, evento modificato o
  annullato; tocco sulla notifica apre la schermata giusta
- Preferenze notifiche (attive/disattive per tipo)
- Cloud Functions per l'invio delle push (piano Blaze con avviso di budget)
- Eliminazione account: conferma, cancellazione dell'utente Auth e, tramite Cloud Function,
  di profilo, foto, contatti, partecipazioni, token e messaggi (o loro anonimizzazione,
  come stabilito nella specifica)

**Milestone completata quando**
1. Su dispositivo reale Android arriva la notifica per ciascun tipo previsto; a utente
   bloccato non arrivano notifiche dal bloccante.
2. Disattivando un tipo di notifica, quella notifica non arriva più.
3. Dopo l'eliminazione, il tester verifica sull'emulatore che non resti nessun documento o
   file riconducibile all'utente, salvo quanto la specifica prevede di anonimizzare.
4. Le Functions hanno test con l'emulatore e girano solo per gli eventi previsti.

**Dipendenze:** M4, M5. Richiede azione di Bruno: passaggio al piano Blaze.

---

## M7 — Rifinitura e beta chiusa (fine MVP)

**Obiettivo:** un MVP stabile nelle mani di un gruppo di papà reali.

**Funzionalità incluse**
- Accesso con Apple
- Informativa privacy e termini definitivi; link nell'app e nelle schede degli store
- Icona, splash screen, nome e schede store; fornitore di tile della mappa per la distribuzione
- Progetto Firebase `popi-prod`, regole e indici pubblicati
- Test end-to-end dei flussi principali (registrazione, papà vicini, contatto, chat,
  evento con partecipazione, eliminazione account)
- Distribuzione in test interno: Google Play (test interno/chiuso) e TestFlight

**Milestone completata quando**
1. Tutti i criteri di accettazione delle specifiche MVP risultano superati nell'ultimo
   resoconto del tester.
2. In `docs/BUG.md` non ci sono bug Bloccanti o di gravità Alta aperti.
3. I test di integrazione dei flussi principali passano.
4. La build è installata da almeno 10 papà della beta (numero da confermare con Bruno).

**Dipendenze:** M0–M6. Richiede azioni di Bruno: account Google Play Console e Apple
Developer, testi legali, scelta della città pilota.

---

## Post-MVP (in ordine indicativo)

| ID | Funzionalità | Note |
|---|---|---|
| P1 | Gruppi per città o interesse con chat di gruppo | Riusa il motore chat |
| P2 | Eventi ricorrenti e promemoria | Richiede notifiche programmate (Functions) |
| P3 | Bacheca domande e consigli | Richiede strumenti di moderazione |
| P4 | Foto nelle chat e copertina degli eventi | Storage e moderazione immagini |
| P5 | Verifica del profilo e pannello di moderazione | |
| P6 | Luoghi consigliati a misura di bambino | Ricerca luoghi per nome |

Le priorità del post-MVP saranno riviste con i risultati della beta.

---

## Specifiche necessarie (`docs/specifiche/`)

Da scrivere a cura del `project-manager` in quest'ordine, ciascuna prima che inizi il
lavoro della relativa milestone.

| Ordine | File | Milestone | Contenuto principale |
|---|---|---|---|
| 1 | `autenticazione.md` | M0 | Registrazione, login email e Google, verifica email, recupero password, 18+ e consensi, logout |
| 2 | `modello-dati.md` | M0–M1 | Panoramica di collezioni Firestore, campi pubblici e privati, chi legge e scrive cosa: riferimento comune per tutte le specifiche successive |
| 3 | `profilo.md` | M1 | Onboarding, profilo, interessi, figli, foto, posizione arrotondata e consenso |
| 4 | `papa-vicini.md` | M2 | Elenco, raggio, fasce di distanza, filtri, profilo pubblico (**scritta**, P1.7) |
| 5 | `contatti.md` | M3 | Richiesta, accettazione, rifiuto, rimozione (**scritta**, P3.1) |
| 6 | `sicurezza.md` | M3 (trasversale) | Blocca e segnala per utenti, messaggi ed eventi; effetti del blocco in ogni sezione (**scritta**, P3.1) |
| 7 | `chat.md` | M4 (e M5) | Chat 1:1 e motore riusabile per la chat dell'evento (**scritta**, P4.1) |
| 8 | `citta-ricerca.md` | P5.0 | Barra della città, luogo attivo, zona di casa facoltativa, elenco dei comuni (**scritta**, P5.0) |
| 8b | `eventi.md` | M5 | Creazione, modifica, annullamento, mappa, partecipazione, chat dell'evento (**scritta**, P5.1) |
| 9 | `notifiche.md` | M6 | Tipi di notifica, preferenze, Cloud Functions |
| 10 | `eliminazione-account.md` | M6 | Flusso, dati cancellati o anonimizzati, Cloud Function |
| 11 | `rilascio-beta.md` | M7 | Accesso con Apple, checklist di pubblicazione, ambiente di produzione |
