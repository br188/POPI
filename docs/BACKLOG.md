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
- **Squadra dal 2026-12-03:** nella colonna Agente i vecchi nomi sono stati sostituiti con i
  nuovi (`designer` → `front-end`, `sviluppatore` → `back-end`, `sicurezza` → `security`);
  nelle consegne e nel piano scritti prima restano i nomi vecchi.
- **Stato aggiornato il 2026-12-03** dal controllo dei branch remoti: M0–M4 e S1 sono su `main`;
  P5.0 e M5 sono completi in `integrazione/P5`, in attesa di merge; il prossimo passo è P6.
- Codici aggiuntivi: `Px.y-Bn` correzione del bug n emerso nel passo Px.y;
  `Px.y-Rn` richiesta di un agente a un altro emersa nel passo Px.y.

## M0 — Fondamenta

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P0.0 | Definire visione, roadmap, MVP e piano di sviluppo | project-manager | Alta | Fatto | — |
| P0.1 | Specifica `autenticazione.md` | project-manager | Alta | Fatto (giro, approvato con il merge su `main`) | — |
| P0.2 | Specifica `modello-dati.md` | project-manager | Alta | Fatto (giro, approvato con il merge su `main`) | — (dopo P0.1, stessa sessione) |
| P0.3 | Direzioni visive in `docs/design/DIREZIONI.md` | front-end | Alta | Fatto (unito su `main`) | — |
| P0.4 | Repository GitHub e progetto Firebase `popi-dev` | Bruno | Alta | Aperto: blocca P0.8, P0.14 e criteri M0 2 (Google), 5 | — |
| P0.5 | Progetto Flutter, struttura, dipendenze, Emulator Suite | back-end | Alta | Fatto (su `main`) | — |
| P0.6 | Scelta della direzione visiva | Bruno | Alta | Fatto (scelta di Bruno: direzione A Focolare, applicata in `integrazione/M1`) | P0.3 |
| P0.7 | Router go_router con segnaposto e reindirizzamento | back-end | Alta | Fatto (su `main`) | P0.5 |
| P0.8 | CI GitHub Actions (analyze e test sulle PR) | back-end | Media | Rinviato (serve P0.4) | P0.4, P0.5 |
| P0.9 | Base di test (regole sull'emulatore, test di avvio) | tester | Media | Fatto (su `main`) | P0.5 |
| P0.10 | Design system, tema chiaro/scuro, testi centralizzati | front-end | Alta | Fatto (giro; tema A applicato in `integrazione/M1`, unito su `main`) | P0.5, P0.6 |
| P0.11 | Accesso: backend | back-end | Alta | Fatto (su `main`) | P0.1, P0.2, P0.7 |
| P0.12 | Accesso: test di regole e servizi | tester | Alta | Fatto (su `main`) | P0.9, P0.11 |
| P0.13 | Accesso: schermate | front-end | Alta | Fatto (su `main`) | P0.1, P0.10, P0.11 |
| P0.14 | Collegamento a `popi-dev` e login Google su dispositivo | back-end + Bruno | Media | Rinviato (serve P0.4) | P0.4, P0.11 |
| P0.15 | Verifica completa dell'accesso e dei criteri M0 | tester | Alta | Fatto (giro, CA1–CA27 e R1–R16 superati; senza Google né dispositivo) | P0.8, P0.12, P0.13 |
| P0.16a | Revisione del giro integrato: consegne, bug, correzioni e passi rinviati | project-manager | Alta | Fatto (giro, 4°) | P0.15 |
| P0.16 | Chiusura di M0 | project-manager | Alta | Da fare (bloccata da P0.14, che dipende da P0.4 di Bruno) | P0.14, P0.15, correzioni Alte |

## M1 — Profilo e posizione

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P1.1 | Specifica `profilo.md` (con conferma di Bruno su interessi e fasce d'età) | project-manager | Alta | Fatto (unito su `main`, branch `docs/P1.1-specifica-profilo`; restano 3 conferme minori in profilo.md §10: foto facoltativa, limite 24 ore, profilo nascosto e contatti) | P0.2 |
| P1.2 | Profilo: backend (profilo, foto, posizione arrotondata, regole) | back-end | Alta | Fatto (unito su `main`, branch `feature/P1.2-profilo-backend`) | P0.11, P1.1 |
| P1.3 | Profilo: test di regole e servizi | tester | Alta | Fatto (unito su `main`, branch `test/P1.3-profilo-regole`) | P0.9, P1.2 |
| P1.4 | Profilo: schermate (onboarding, consenso posizione, profilo, scheda "Come crescere") | front-end | Alta | Fatto (unito su `main`, branch `design/P1.4-profilo-schermate`) | P0.13, P1.1, P1.2 |
| P1.5 | Verifica completa del profilo e dei criteri M1 | tester | Alta | Fatto (CP1–CP43: 42 superati, CP18 non verificabile senza SDK Android; BUG-001/002/003 Verificati) | P0.15, P1.3, P1.4 |
| P1.6 | Chiusura di M1 | project-manager | Alta | Fatto in `integrazione/M1`, unito su `main` (prereq. P0.16 aperto: decisione in vece di Bruno in DECISIONI.md) | P0.16, P1.5, correzioni Alte |
| P1.7 | Specifica `papa-vicini.md` (preparazione M2) | project-manager | Media | Fatto (unito su `main`, branch `docs/P1.7-specifica-papa-vicini` da `integrazione/M1`; scelte in vece di Bruno in papa-vicini.md §14) | P1.1 |

## Correzioni di bug e richieste tra agenti

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P0.15-O1 | Verifica: avviare il conto alla rovescia di 60 s all'arrivo in Verifica email (la prima email è già partita, "Invia di nuovo" è subito attivo) | front-end | Media | Verificato | P0.13 |
| P0.15-O2 | Verifica: chiedere conferma (o annullo) su "Esci per usare un'altra email"; richiede prima l'ok di Bruno perché la spec attuale non la prevede | front-end | Bassa | Verificato | P0.13 |
| P0.15-O3 | Verifica: ricontrollo automatico di `emailVerified` alla ripresa dell'app (oggi solo "Ho confermato") | back-end (provider) + front-end (schermata) | Media | Fatto (su `main`) | P0.11 |
| P0.15-R1 | Provare su dispositivo/emulatore Android: avvio, SDK Flutter ↔ emulatore Auth, Avvio con errore e dialogo di uscita a 360 dp, lettore di schermo | tester (+ Bruno per il dispositivo) | Alta | Da fare (criterio M0 1) | P0.15 |
| P0.16a-R1 | `model: sonnet` predefinito nei file `.claude/agents/*.md`: deciso da Bruno, vedi PIANO-SVILUPPO §8 | Bruno | Bassa | Fatto | — |
| P1.4-R1 | Funzione pura del livello di affidabilità (Nuovo/Attivo) da usare nella scheda "Come crescere", così la scheda non duplica le soglie di `affidabilita.md` (richiesta del designer, M2) | back-end | Media | Fatto (svolto in P2.1: `livelloAffidabilita`) | AFF.2 |
| P2.4-R1 | Riattivare il test CV26 in `test/schermate/vicini_test.dart` (caso "CV26 (bug)", oggi con `skip`) secondo la specifica corretta: il chip dell'elenco non è toccabile, il tocco sulla card apre `/papa/:uid`, il chip nella scheda apre `/affidabilita`. Poi segnare BUG-005 "Chiuso (specifica corretta)" in `docs/BUG.md` (file del tester); decisione in DECISIONI e papa-vicini.md §7 | tester | Bassa | Fatto (CV26 riattivato, BUG-005 chiuso in `integrazione/M2`, su `main`) | P2.5 |
| P2.4-R2 | Verifica di CV31 sul progetto reale `popi-dev`: la query dell'elenco non richiede indici mancanti (`firestore.indexes.json` se serve); esito in `docs/BUG.md` | tester | Media | Da fare (bloccata da P0.4 e P0.14, Rinviati) | P0.4, P0.14 |
| P2.5-R1 | Prova su dispositivo di M2 a 360 dp e con lettore di schermo: elenco e scorrimento, caricamento progressivo, stato offline con cache, scheda, chip e `/affidabilita`, posizione di scorrimento (CV24) | tester (+ Bruno per il dispositivo) | Alta | Da fare | P2.5 |
| P1.3-R1 | Rimuovere `tool/prova_regole_profilo.py`: ora ridondante perché i casi RP/RS sono in `test/regole/regole_profilo.dart`; aggiornare i riferimenti nell'intestazione di quel file e in `docs/MANUALE.md` (capitolo P1.2) | back-end | Bassa | Fatto (`tool/prova_regole_profilo.py` non c'è più) | P1.3 |

## Milestone successive

I passi di M3–M7 sono descritti a grana grossa nella sezione 5 del piano e vengono
codificati qui alla chiusura della milestone precedente.

### M2 — Papà vicini (specifica [papa-vicini.md](specifiche/papa-vicini.md), suddivisione in §13)

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P2.1 | Papà vicini: backend (celle per raggio, fasce, `livelloAffidabilita`, repository paginato, provider elenco e scheda, `raggioKm`, `limit <= 50` nelle regole, dati di prova, versione informativa, manuale). Modello: opus | back-end | Alta | Fatto (integrazione/M2, unito su `main`) | P1.6 (M1 unita), P1.7 |
| P2.2 | Papà vicini: test delle regole RV1–RV15 (e RP23 aggiornato), delle funzioni pure e del repository sull'emulatore | tester | Alta | Fatto (integrazione/M2, unito su `main`) | P2.1 |
| P2.3 | Papà vicini: schermate (Home elenco, raggio, filtri, sezioni per fascia, scheda `/papa/:uid`, chip e pagina affidabilità, stati, testi e informativa) | front-end | Alta | Fatto (integrazione/M2, unito su `main`) | P2.1 (‖ P2.2) |
| P2.4 | Verifica completa CV1–CV32 e regressione di M1 | tester | Alta | Fatto (integrazione/M2, unito su `main`; 31 CV su 32 superati, CV31 non verificabile qui; BUG-004 e BUG-006 Verificati; BUG-005 corretto nella specifica, chiusura in BUG.md con P2.4-R1) | P2.2, P2.3 |
| P2.5 | Chiusura di M2 | project-manager | Alta | Fatto (integrazione/M2, unito su `main`; esito in consegne/M2-papa-vicini.md) | P2.4, correzioni Alte |
| P2.6 | Specifiche `contatti.md` e `sicurezza.md` (preparazione M3), con esclusione dei bloccati dall'elenco (papa-vicini.md §6.4). Era P2.1. Modello: opus (sicurezza e privacy) | project-manager | Media | Fatto (assorbito da P3.1, `integrazione/M3-M4`) | P1.7 |

### M3 + M4 — Contatti, sicurezza e chat 1:1 (ciclo unico in `integrazione/M3-M4`)

Specifiche [contatti.md](specifiche/contatti.md), [sicurezza.md](specifiche/sicurezza.md),
[chat.md](specifiche/chat.md); passi, branch, prompt e modelli in
[consegne/M3-M4-contatti-chat.md](consegne/M3-M4-contatti-chat.md). Branch impilato su
`integrazione/M2` autorizzato dal project-manager (piano §1.3). Nessuna Cloud Function (Spark).

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P3.1 | Specifiche `contatti.md` e `sicurezza.md` (con l'esclusione dei bloccati, ex P2.6). Modello: opus | project-manager | Alta | Fatto (`integrazione/M3-M4`, approvato con il merge su `main`) | P1.7 |
| P4.1 | Specifica `chat.md` (motore riusabile per M5, senza Cloud Functions). Modello: opus | project-manager | Alta | Fatto (`integrazione/M3-M4`, approvato con il merge su `main`) | P3.1 |
| P3.2 | Backend contatti e sicurezza: modelli, `RepositoryContatti`, `RepositorySicurezza`, `uidEsclusi` reale, regole RC/RB/RG e `get` di `profili`, Storage RB9, indici, informativa `2026-12-chat-provvisoria`, dati di prova, finti, manuale. Modello: opus | back-end | Alta | Fatto (`integrazione/M3-M4`, unito su `main`) | P3.1 |
| P4.2 | Backend chat: `RepositoryChat` con `RiepilogoDiretta`, batch di invio e di creazione, provider, regole RM, dati di prova, manuale (stessa sessione di P3.2). Modello: opus | back-end | Alta | Fatto (`integrazione/M3-M4`, unito su `main`) | P3.2, P4.1 |
| P3.3 + P4.3 | Test delle regole RC1–RC22, RB1–RB9, RG1–RG10, RM1–RM17 sugli emulatori. Modello: sonnet (opus se un caso fallisce due volte) | tester | Alta | Fatto (`integrazione/M3-M4`, unito su `main`; 566 regole verdi sull'emulatore) | P3.2, P4.2 |
| P3.4 + P4.4 | Schermate: barra di navigazione, area azioni e menu della scheda, chiedi il contatto, Messaggi, `/contatti`, conversazione, blocca/sblocca/segnala, `/bloccati`, banner sospeso, testi e informativa. Modello: sonnet | front-end | Alta | Fatto (`integrazione/M3-M4`, unito su `main`) | P3.2, P4.2 (‖ P3.3 + P4.3) |
| P3.5 + P4.5 | Verifica completa CC1–CC17, CS1–CS15, CM1–CM18 e regressione M0–M2. Modello: sonnet | tester | Alta | Fatto (`integrazione/M3-M4`, unito su `main`; 50 criteri su 50 superati dopo BUG-007 Verificato; esito in consegne/M3-M4-contatti-chat.md) | P3.3 + P4.3, P3.4 + P4.4 |
| P3.6 + P4.6 | Chiusura di M3 e M4. Modello: haiku | project-manager | Alta | Fatto (`integrazione/M3-M4`, unito su `main`; esito in consegne/M3-M4-contatti-chat.md, sezione "Chiusura M3 + M4") | P3.5 + P4.5, correzioni Alte |
| P3.5-R1 | Prova su dispositivo di M3–M4 a 360 dp e con TalkBack/VoiceOver: stati di Messaggi, `/contatti`, conversazione, blocca/sblocca/segnala, `/bloccati`; paginazione e compensazione dello scorrimento della conversazione; invio e ricezione tra due dispositivi (CM1) | tester (+ Bruno per i dispositivi) | Alta | Da fare | P3.5 + P4.5 |
| P3.5-R2 | Riprovare RB9 (blocco sulle foto in Storage) sul progetto reale `popi-dev`, senza proxy, dopo il primo deploy di `storage.rules` (Bruno accetta l'autorizzazione di Storage a leggere Firestore) | tester (+ Bruno per il deploy) | Media | Da fare (bloccata da P0.4 e P0.14) | P3.2, P0.4, P0.14 |
| P3.6-R1 | Rinvii a Blaze: esito delle segnalazioni e ricalcolo dell'affidabilità (AFF.4, AFF.5; sicurezza.md §12) e notifiche push (M6, Cloud Functions); restano fuori dal piano Spark | Bruno | Media | Rinviato (serve Blaze) | Blaze |
| P3.1-R1 | Indirizzo email di supporto per il banner del profilo sospeso (sicurezza.md §3.6); oggi `TestiSicurezza.indirizzoSupporto` è vuoto (`// TODO`) | Bruno | Bassa | Da fare | — |
| P3.1-R2 | Verificare sul progetto reale `popi-dev` gli indici composti di `contatti` (contatti.md §5.1), insieme a P2.4-R2 | tester | Media | Da fare (bloccata da P0.4 e P0.14) | P3.2, P0.4, P0.14 |

### P5.0 + M5 — Barra della città, zona di casa ed eventi (ciclo in `integrazione/P5`)

Specifiche [citta-ricerca.md](specifiche/citta-ricerca.md) e [eventi.md](specifiche/eventi.md);
passi, branch, modelli, prompt e modifiche al prototipo in
[consegne/P5.0-citta-ricerca.md](consegne/P5.0-citta-ricerca.md). Richieste di Bruno del
2026-12-03. Nessuna Cloud Function (Spark).

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P5.0 | Specifica `citta-ricerca.md` (barra della città, luogo attivo solo sul telefono, zona di casa facoltativa e fuori dall'onboarding, elenco ISTAT dei comuni). Modello: opus | project-manager | Alta | Fatto (branch `docs/P5.0-citta-ricerca`, da approvare) | — |
| P5.1 | Specifica `eventi.md` (M5) | project-manager | Alta | Fatto (branch `docs/P5.0-citta-ricerca`, da approvare) | P5.0 |
| PROTO-P5 | Prototipo HTML: togliere il passo zona dall'onboarding (bug della città a mano), barra della città, Zona di casa, Eventi, Crea evento in 5 passi, dettaglio, chat dell'evento | front-end | Alta | Fatto (branch `design/prototipo`, non unito: decisione di Bruno D4 in consegne/P6-consolidamento.md) | P5.0, P5.1 |
| P5.0a | Backend barra della città e zona facoltativa: elenco comuni (script, asset, `FONTE.md` con licenza verificata), `RepositoryComuni`, `LuogoAttivo` con `shared_preferences`, punto di partenza dei vicini, regole RR1–RR14, informativa. Modello: opus | back-end | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0 |
| P5.0b | Test delle regole RR1–RR14, aggiornamento dei test RP, unitari della ricerca | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0a |
| P5.0c | Schermate: barra della città, "Dove cerchi?", Zona di casa, onboarding a 4 passi, Modifica profilo, licenze | front-end | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0a (‖ P5.0b) |
| P5.0d | Verifica CR1–CR30 e regressione M1–M4 | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; CR1–CR30: 29 superati, CR28 con riserva per BUG-019) | P5.0b, P5.0c |
| P5.2 | Backend eventi: modelli, celle di 4, `RepositoryEventi` T1–T6, ramo `evento` della chat, blocco esteso, segnalazione `evento`, regole RE1–RE26, indici. Modello: opus | back-end | Alta | Fatto (`integrazione/P5`, in attesa di merge; RE1–RE26 verdi sull'emulatore) | P5.0d |
| P5.3 | Test delle regole RE1–RE26 (RE10 concorrente) | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; RE10 concorrente incluso) | P5.2 |
| P5.4 | Schermate eventi: voce Eventi, elenco/mappa, Crea evento, dettaglio, chat dell'evento | front-end | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.2 (‖ P5.3) |
| P5.5 | Verifica CE1–CE33 e regressione | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; CE1–CE33 superati; prova sull'app reale con emulatori; esito in consegne/P5.0-citta-ricerca.md) | P5.3, P5.4 |
| P5.6 | Chiusura di M5 (senza M5b). Modello: haiku | project-manager | Alta | Fatto (branch `docs/P5.6-chiusura`, in attesa di merge) | P5.5 |
| P5-R1 | Scegliere il fornitore di tile con piano gratuito per la beta (policy OpenStreetMap) e aggiornare l'attribuzione | Bruno + project-manager | Media | Fatto (scelta: OpenFreeMap, DECISIONI 2026-12-03) | Prima di M7 |
| P5-R3 | Sostituire le tile OSM con OpenFreeMap in `mappa_eventi.dart` (plugin `vector_map_tiles`, stile `liberty`), attribuzione sempre visibile e pagina Licenze | front-end (+ back-end per la dipendenza in `pubspec.yaml`) | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5-R1 |
| P5-R4 | Informativa `2027-02-eventi-mappe-provvisoria`: copiare i testi di `informativa-P5.md` in `testi_legali.dart` e aggiornare `VersioniConsensi`; verifica dei criteri 1-5 | front-end, back-end, tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; informativa `2027-02-eventi-mappe-provvisoria` in `testi_legali.dart`) | informativa-P5.md |
| P5-R5 | Rileggere le condizioni di openfreemap.org (limiti, attribuzione) e valutare il ripiego prima del lancio pubblico | Bruno + project-manager | Media | Da fare | Prima di M7 |
| P5-R2 | Aggiornare `profilo.md` e `papa-vicini.md` con i rimandi a `citta-ricerca.md` alla chiusura di P5.0 | project-manager | Bassa | Da fare (in P6.6) | P5.0d |
| P5.5-B18 | BUG-018: nella chat il separatore del giorno e il nome dell'autore compaiono sotto la bolla | front-end | Media | Fatto (commit 68fe211 su `integrazione/P5`); da verificare dal tester in P6.4 | P5.4 |
| BUG-009 | Storage accetta come `image/jpeg` contenuti non JPEG (rischio residuo; mitigazioni attive) | back-end (+ agente security) | Media | Rinviato (serve Blaze: Cloud Function che controlla i byte) | Blaze |
| BUG-012 | Storage: regola di lettura su profilo inesistente genera un errore di valutazione (`profiloLeggibile`) | back-end | Bassa | Da fare (in P6.2) | — |
| BUG-013 | Test con etichetta "BUG-008" disattivato: il controllo import chat -> contatti non è attivo (`AvatarAltro` spostato nel commit 68fe211, test ancora in skip) | tester | Bassa | Da fare (in P6.4) | — |
| BUG-019 | Dati dei comuni: licenze ISTAT/GeoNames non verificate alla fonte, nessuna pagina licenze (CR28) | project-manager + back-end | Bassa | Da fare (in P6.2 e P6.3) | Prima di M7 |
| P5-R6 | Revisione legale delle informative `2026-12-chat-provvisoria` e `2027-02-eventi-mappe-provvisoria` prima del lancio pubblico | Bruno (con consulente legale) | Alta | Da fare | P5-R4 |
| P5-R7 | Prova su dispositivo con rete delle mappe vere (OpenFreeMap) a 360 dp e con lettore di schermo: Eventi, Crea evento, dettaglio, chat dell'evento, attribuzione | tester (+ Bruno per il dispositivo) | Alta | Da fare | P5-R3 |
| P5-R8 | Controllo di sicurezza delle funzioni di P5 (barra della città, zona di casa, eventi, chat dell'evento, mappe, regole RR/RE, Storage) | security | Alta | Da fare (in P6.5) | P5.6 |

### P6 — Consolidamento di P5 e preparazione di M6 (prossimo passo)

Piano, ordine e decisioni per Bruno in [consegne/P6-consolidamento.md](consegne/P6-consolidamento.md).
Nessuna nuova funzionalità: si porta P5 su `main`, si chiudono i residui piccoli e si fa il
controllo di sicurezza. Ogni attività sta in mezza giornata.

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P6.1 | Merge di `integrazione/P5` su `main` (avanti di 41 commit, nessun conflitto: contiene già `main`), poi di `agenti/nuova-squadra` e di `pm/stato-e-piano` | Bruno | Alta | Da fare | — |
| P6.2a | BUG-012: la regola Storage `profiloLeggibile` non deve dare errore di valutazione su un profilo inesistente (nega in modo pulito); test di regola indicato al tester | back-end | Media | Da fare | P6.1 |
| P6.2b | BUG-019 lato dati: rilancio di `tool/genera_comuni.py` dalle fonti ufficiali se raggiungibili, `assets/comuni/FONTE.md` con fonte, data, licenza verificata (ISTAT CC BY 4.0, GeoNames CC BY 4.0) e testo di attribuzione da passare al front-end | back-end | Bassa | Da fare | P6.1 |
| P6.3 | BUG-019 lato app: attribuzione dell'elenco dei comuni nella pagina delle licenze (CR28) con il testo dato dal back-end | front-end | Bassa | Da fare | P6.2b |
| P6.4 | Verifica su `main`: BUG-018 (separatore e nome sopra la bolla), BUG-012, BUG-019/CR28; riattivare il test di BUG-013 (`controlli_codice_verifica_contatti_chat_test.dart`, `AvatarAltro` ora in `profilo/widgets`); regressione completa (`flutter analyze`, `flutter test`, regole sugli emulatori); aggiornare `BUG.md`; verdetto | tester | Alta | Da fare | P6.2a, P6.3 |
| P6.5 | Controllo di sicurezza di P5 (ex P5-R8): barra della città, `areaRicerca`, zona di casa, eventi, chat dell'evento, mappe OpenFreeMap, regole RR/RE, Storage; riallineare gli stati SEC-001, 006, 007, 008, 010 dopo le correzioni già su `main`; verdetto sicura / da correggere | security | Alta | Da fare | P6.1 (‖ P6.2–P6.4) |
| P6.6 | Rimandi a `citta-ricerca.md` in `profilo.md` e `papa-vicini.md` (ex P5-R2); registrare in DECISIONI le scelte di Bruno su D1–D6 | project-manager | Bassa | Da fare | P6.1 |
| P6.7 | Specifica `eliminazione-account.md` (SEC-003, GDPR): flusso, dati cancellati o anonimizzati, con o senza Cloud Function secondo D3 | project-manager | Alta | Da fare | Decisioni D3 e D6 di Bruno |
| P6.8 | Specifica `notifiche.md` (tipi, preferenze, token, Cloud Functions) | project-manager | Media | Da fare | Decisione D3 di Bruno (Blaze) |
| P6.9 | Chiusura di P6: roadmap, backlog, nota per Bruno | project-manager | Alta | Da fare | P6.4, P6.5 |

### M6 — Notifiche push ed eliminazione account (dopo P6, a grana grossa)

Codificata in dettaglio quando P6.7 e P6.8 sono approvate. Ordine previsto: back-end (token,
Cloud Functions, cancellazione) → front-end (permesso notifiche, preferenze, flusso di
eliminazione) → tester (Functions sull'emulatore, verifica che non restino dati) → security
(GDPR, Functions, regole) → Bruno (Blaze con avviso di budget, prova su dispositivo Android).

### Affidabilità (trasversale)

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| AFF.1 | Specifica `affidabilita.md` (livelli Nuovo/Attivo/Affidabile, valutazioni dopo gli eventi) | project-manager | Alta | Fatto (approvato con il merge su `main`: branch `docs/affidabilita`, impilato su `docs/P1.1-specifica-profilo`) | P1.1 |
| AFF.2 | Livello Nuovo/Attivo derivato dal profilo e scheda "Come crescere": funzione pura e provider (M2) | back-end | Media | Fatto (svolto in P2.1, su `main`) | AFF.1, P1.2 |
| AFF.3 | Chip del livello, pagina "Come funziona l'affidabilità", scheda "Come crescere" (M2) | front-end | Media | Fatto (svolto in P2.3, su `main`) | AFF.2 |
| AFF.4 | Cloud Functions di ricalcolo, collezioni `affidabilita`, esito delle segnalazioni; serve Blaze (M3) | back-end (+ Bruno per Blaze) | Media | Rinviato (serve Blaze; sicurezza.md §12) | AFF.2, `sicurezza.md`, Blaze |
| AFF.5 | "Chiedi un controllo" e riepilogo privato, parte M3 | front-end | Media | Rinviato (dopo AFF.4) | AFF.4 |
| AFF.6 | Presenze, valutazioni dopo l'evento, pesi, anonimizzazione: regole e funzioni (M5b, dopo Blaze: eventi.md §12) | back-end | Media | Rinviato (M5b, serve Blaze) | AFF.4, `eventi.md` |
| AFF.7 | Schermate di presenze, valutazione e riepilogo privato (M5b) | front-end | Media | Rinviato (M5b) | AFF.6 |
| AFF.8 | Test CAF1–CAF20, per milestone | tester | Media | Da fare | AFF.2, AFF.4, AFF.6 |
| AFF.9 | Riportare i punti di `affidabilita.md` §11 in `contatti.md`, `sicurezza.md`, `eventi.md` e nell'informativa | project-manager | Media | In corso (fatto per `sicurezza.md` e, per M5, in `eventi.md`: campi `presenza` riservati e rinvio a M5b; resta il dettaglio di M5b) | AFF.1 |
