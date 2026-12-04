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
| P0.3 | Direzioni visive in `docs/design/DIREZIONI.md` | designer | Alta | Fatto (in attesa di merge) | — |
| P0.4 | Repository GitHub e progetto Firebase `popi-dev` | Bruno | Alta | Aperto: blocca P0.8, P0.14 e criteri M0 2 (Google), 5 | — |
| P0.5 | Progetto Flutter, struttura, dipendenze, Emulator Suite | sviluppatore | Alta | Fatto (giro, in attesa di merge) | — |
| P0.6 | Scelta della direzione visiva | Bruno | Alta | Fatto (scelta di Bruno: direzione A Focolare, applicata in `integrazione/M1`) | P0.3 |
| P0.7 | Router go_router con segnaposto e reindirizzamento | sviluppatore | Alta | Fatto (giro, in attesa di merge) | P0.5 |
| P0.8 | CI GitHub Actions (analyze e test sulle PR) | sviluppatore | Media | Rinviato (serve P0.4) | P0.4, P0.5 |
| P0.9 | Base di test (regole sull'emulatore, test di avvio) | tester | Media | Fatto (giro, in attesa di merge) | P0.5 |
| P0.10 | Design system, tema chiaro/scuro, testi centralizzati | designer | Alta | Fatto (giro; tema A applicato in `integrazione/M1`, in attesa di merge) | P0.5, P0.6 |
| P0.11 | Accesso: backend | sviluppatore | Alta | Fatto (giro, in attesa di merge) | P0.1, P0.2, P0.7 |
| P0.12 | Accesso: test di regole e servizi | tester | Alta | Fatto (giro, in attesa di merge) | P0.9, P0.11 |
| P0.13 | Accesso: schermate | designer | Alta | Fatto (giro, in attesa di merge) | P0.1, P0.10, P0.11 |
| P0.14 | Collegamento a `popi-dev` e login Google su dispositivo | sviluppatore + Bruno | Media | Rinviato (serve P0.4) | P0.4, P0.11 |
| P0.15 | Verifica completa dell'accesso e dei criteri M0 | tester | Alta | Fatto (giro, CA1–CA27 e R1–R16 superati; senza Google né dispositivo) | P0.8, P0.12, P0.13 |
| P0.16a | Revisione del giro integrato: consegne, bug, correzioni e passi rinviati | project-manager | Alta | Fatto (giro, 4°) | P0.15 |
| P0.16 | Chiusura di M0 | project-manager | Alta | Da fare (bloccata da P0.14, che a sua volta dipende da P0.4) | P0.14, P0.15, correzioni Alte |

## M1 — Profilo e posizione

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P1.1 | Specifica `profilo.md` (con conferma di Bruno su interessi e fasce d'età) | project-manager | Alta | Fatto (in attesa di merge, branch `docs/P1.1-specifica-profilo`; restano 3 conferme minori in profilo.md §10: foto facoltativa, limite 24 ore, profilo nascosto e contatti) | P0.2 |
| P1.2 | Profilo: backend (profilo, foto, posizione arrotondata, regole) | sviluppatore | Alta | Fatto (in attesa di merge, branch `feature/P1.2-profilo-backend`) | P0.11, P1.1 |
| P1.3 | Profilo: test di regole e servizi | tester | Alta | Fatto (in attesa di merge, branch `test/P1.3-profilo-regole`) | P0.9, P1.2 |
| P1.4 | Profilo: schermate (onboarding, consenso posizione, profilo, scheda "Come crescere") | designer | Alta | Fatto (in attesa di merge, branch `design/P1.4-profilo-schermate`) | P0.13, P1.1, P1.2 |
| P1.5 | Verifica completa del profilo e dei criteri M1 | tester | Alta | Fatto (CP1–CP43: 42 superati, CP18 non verificabile senza SDK Android; BUG-001/002/003 Verificati) | P0.15, P1.3, P1.4 |
| P1.6 | Chiusura di M1 | project-manager | Alta | Fatto in `integrazione/M1`, in attesa di merge (prereq. P0.16 aperto: decisione in vece di Bruno in DECISIONI.md) | P0.16, P1.5, correzioni Alte |
| P1.7 | Specifica `papa-vicini.md` (preparazione M2) | project-manager | Media | Fatto (in attesa di merge, branch `docs/P1.7-specifica-papa-vicini` da `integrazione/M1`; scelte in vece di Bruno in papa-vicini.md §14) | P1.1 |

## Correzioni di bug e richieste tra agenti

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P0.15-O1 | Verifica: avviare il conto alla rovescia di 60 s all'arrivo in Verifica email (la prima email è già partita, "Invia di nuovo" è subito attivo) | designer | Media | Verificato | P0.13 |
| P0.15-O2 | Verifica: chiedere conferma (o annullo) su "Esci per usare un'altra email"; richiede prima l'ok di Bruno perché la spec attuale non la prevede | designer | Bassa | Verificato | P0.13 |
| P0.15-O3 | Verifica: ricontrollo automatico di `emailVerified` alla ripresa dell'app (oggi solo "Ho confermato") | sviluppatore (provider) + designer (schermata) | Media | Fatto (in attesa di merge, branch `feature/P0.15-O3-ricontrollo-verifica`) | P0.11 |
| P0.15-R1 | Provare su dispositivo/emulatore Android: avvio, SDK Flutter ↔ emulatore Auth, Avvio con errore e dialogo di uscita a 360 dp, lettore di schermo | tester (+ Bruno per il dispositivo) | Alta | Da fare (criterio M0 1) | P0.15 |
| P0.16a-R1 | `model: sonnet` predefinito nei file `.claude/agents/*.md`: deciso da Bruno, vedi PIANO-SVILUPPO §8 | Bruno | Bassa | Fatto | — |
| P1.4-R1 | Funzione pura del livello di affidabilità (Nuovo/Attivo) da usare nella scheda "Come crescere", così la scheda non duplica le soglie di `affidabilita.md` (richiesta del designer, M2) | sviluppatore | Media | Da fare (incluso in P2.1: `livelloAffidabilita`, papa-vicini.md §7) | AFF.2 |
| P2.4-R1 | Riattivare il test CV26 in `test/schermate/vicini_test.dart` (caso "CV26 (bug)", oggi con `skip`) secondo la specifica corretta: il chip dell'elenco non è toccabile, il tocco sulla card apre `/papa/:uid`, il chip nella scheda apre `/affidabilita`. Poi segnare BUG-005 "Chiuso (specifica corretta)" in `docs/BUG.md` (file del tester); decisione in DECISIONI e papa-vicini.md §7 | tester | Bassa | Da fare | P2.5 |
| P2.4-R2 | Verifica di CV31 sul progetto reale `popi-dev`: la query dell'elenco non richiede indici mancanti (`firestore.indexes.json` se serve); esito in `docs/BUG.md` | tester | Media | Da fare (bloccata da P0.4 e P0.14, Rinviati) | P0.4, P0.14 |
| P2.5-R1 | Prova su dispositivo di M2 a 360 dp e con lettore di schermo: elenco e scorrimento, caricamento progressivo, stato offline con cache, scheda, chip e `/affidabilita`, posizione di scorrimento (CV24) | tester (+ Bruno per il dispositivo) | Alta | Da fare | P2.5 |
| P1.3-R1 | Rimuovere `tool/prova_regole_profilo.py`: ora ridondante perché i casi RP/RS sono in `test/regole/regole_profilo.dart`; aggiornare i riferimenti nell'intestazione di quel file e in `docs/MANUALE.md` (capitolo P1.2) | sviluppatore | Bassa | Da fare | P1.3 |

## Milestone successive

I passi di M3–M7 sono descritti a grana grossa nella sezione 5 del piano e vengono
codificati qui alla chiusura della milestone precedente.

### M2 — Papà vicini (specifica [papa-vicini.md](specifiche/papa-vicini.md), suddivisione in §13)

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P2.1 | Papà vicini: backend (celle per raggio, fasce, `livelloAffidabilita`, repository paginato, provider elenco e scheda, `raggioKm`, `limit <= 50` nelle regole, dati di prova, versione informativa, manuale). Modello: opus | sviluppatore | Alta | Fatto (integrazione/M2, in attesa di merge) | P1.6 (M1 unita), P1.7 |
| P2.2 | Papà vicini: test delle regole RV1–RV15 (e RP23 aggiornato), delle funzioni pure e del repository sull'emulatore | tester | Alta | Fatto (integrazione/M2, in attesa di merge) | P2.1 |
| P2.3 | Papà vicini: schermate (Home elenco, raggio, filtri, sezioni per fascia, scheda `/papa/:uid`, chip e pagina affidabilità, stati, testi e informativa) | designer | Alta | Fatto (integrazione/M2, in attesa di merge) | P2.1 (‖ P2.2) |
| P2.4 | Verifica completa CV1–CV32 e regressione di M1 | tester | Alta | Fatto (integrazione/M2, in attesa di merge; 31 CV su 32 superati, CV31 non verificabile qui; BUG-004 e BUG-006 Verificati; BUG-005 corretto nella specifica, chiusura in BUG.md con P2.4-R1) | P2.2, P2.3 |
| P2.5 | Chiusura di M2 | project-manager | Alta | Fatto (integrazione/M2, in attesa di merge; esito in consegne/M2-papa-vicini.md) | P2.4, correzioni Alte |
| P2.6 | Specifiche `contatti.md` e `sicurezza.md` (preparazione M3), con esclusione dei bloccati dall'elenco (papa-vicini.md §6.4). Era P2.1. Modello: opus (sicurezza e privacy) | project-manager | Media | Fatto (assorbito da P3.1, `integrazione/M3-M4`) | P1.7 |

### M3 + M4 — Contatti, sicurezza e chat 1:1 (ciclo unico in `integrazione/M3-M4`)

Specifiche [contatti.md](specifiche/contatti.md), [sicurezza.md](specifiche/sicurezza.md),
[chat.md](specifiche/chat.md); passi, branch, prompt e modelli in
[consegne/M3-M4-contatti-chat.md](consegne/M3-M4-contatti-chat.md). Branch impilato su
`integrazione/M2` autorizzato dal project-manager (piano §1.3). Nessuna Cloud Function (Spark).

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| P3.1 | Specifiche `contatti.md` e `sicurezza.md` (con l'esclusione dei bloccati, ex P2.6). Modello: opus | project-manager | Alta | Fatto (`integrazione/M3-M4`, da approvare) | P1.7 |
| P4.1 | Specifica `chat.md` (motore riusabile per M5, senza Cloud Functions). Modello: opus | project-manager | Alta | Fatto (`integrazione/M3-M4`, da approvare) | P3.1 |
| P3.2 | Backend contatti e sicurezza: modelli, `RepositoryContatti`, `RepositorySicurezza`, `uidEsclusi` reale, regole RC/RB/RG e `get` di `profili`, Storage RB9, indici, informativa `2026-12-chat-provvisoria`, dati di prova, finti, manuale. Modello: opus | sviluppatore | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge) | P3.1 |
| P4.2 | Backend chat: `RepositoryChat` con `RiepilogoDiretta`, batch di invio e di creazione, provider, regole RM, dati di prova, manuale (stessa sessione di P3.2). Modello: opus | sviluppatore | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge) | P3.2, P4.1 |
| P3.3 + P4.3 | Test delle regole RC1–RC22, RB1–RB9, RG1–RG10, RM1–RM17 sugli emulatori. Modello: sonnet (opus se un caso fallisce due volte) | tester | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge; 566 regole verdi sull'emulatore) | P3.2, P4.2 |
| P3.4 + P4.4 | Schermate: barra di navigazione, area azioni e menu della scheda, chiedi il contatto, Messaggi, `/contatti`, conversazione, blocca/sblocca/segnala, `/bloccati`, banner sospeso, testi e informativa. Modello: sonnet | designer | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge) | P3.2, P4.2 (‖ P3.3 + P4.3) |
| P3.5 + P4.5 | Verifica completa CC1–CC17, CS1–CS15, CM1–CM18 e regressione M0–M2. Modello: sonnet | tester | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge; 50 criteri su 50 superati dopo BUG-007 Verificato; esito in consegne/M3-M4-contatti-chat.md) | P3.3 + P4.3, P3.4 + P4.4 |
| P3.6 + P4.6 | Chiusura di M3 e M4. Modello: haiku | project-manager | Alta | Fatto (`integrazione/M3-M4`, in attesa di merge; esito in consegne/M3-M4-contatti-chat.md, sezione "Chiusura M3 + M4") | P3.5 + P4.5, correzioni Alte |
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
| PROTO-P5 | Prototipo HTML: togliere il passo zona dall'onboarding (bug della città a mano), barra della città, Zona di casa, Eventi, Crea evento in 5 passi, dettaglio, chat dell'evento | designer | Alta | Da fare | P5.0, P5.1 |
| P5.0a | Backend barra della città e zona facoltativa: elenco comuni (script, asset, `FONTE.md` con licenza verificata), `RepositoryComuni`, `LuogoAttivo` con `shared_preferences`, punto di partenza dei vicini, regole RR1–RR14, informativa. Modello: opus | sviluppatore | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0 |
| P5.0b | Test delle regole RR1–RR14, aggiornamento dei test RP, unitari della ricerca | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0a |
| P5.0c | Schermate: barra della città, "Dove cerchi?", Zona di casa, onboarding a 4 passi, Modifica profilo, licenze | designer | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.0a (‖ P5.0b) |
| P5.0d | Verifica CR1–CR30 e regressione M1–M4 | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; CR1–CR30: 29 superati, CR28 con riserva per BUG-019) | P5.0b, P5.0c |
| P5.2 | Backend eventi: modelli, celle di 4, `RepositoryEventi` T1–T6, ramo `evento` della chat, blocco esteso, segnalazione `evento`, regole RE1–RE26, indici. Modello: opus | sviluppatore | Alta | Fatto (`integrazione/P5`, in attesa di merge; RE1–RE26 verdi sull'emulatore) | P5.0d |
| P5.3 | Test delle regole RE1–RE26 (RE10 concorrente) | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; RE10 concorrente incluso) | P5.2 |
| P5.4 | Schermate eventi: voce Eventi, elenco/mappa, Crea evento, dettaglio, chat dell'evento | designer | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5.2 (‖ P5.3) |
| P5.5 | Verifica CE1–CE33 e regressione | tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; CE1–CE33 superati; prova sull'app reale con emulatori; esito in consegne/P5.0-citta-ricerca.md) | P5.3, P5.4 |
| P5.6 | Chiusura di M5 (senza M5b). Modello: haiku | project-manager | Alta | Fatto (branch `docs/P5.6-chiusura`, in attesa di merge) | P5.5 |
| P5-R1 | Scegliere il fornitore di tile con piano gratuito per la beta (policy OpenStreetMap) e aggiornare l'attribuzione | Bruno + project-manager | Media | Fatto (scelta: OpenFreeMap, DECISIONI 2026-12-03) | Prima di M7 |
| P5-R3 | Sostituire le tile OSM con OpenFreeMap in `mappa_eventi.dart` (plugin `vector_map_tiles`, stile `liberty`), attribuzione sempre visibile e pagina Licenze | designer (+ sviluppatore per la dipendenza in `pubspec.yaml`) | Alta | Fatto (`integrazione/P5`, in attesa di merge) | P5-R1 |
| P5-R4 | Informativa `2027-02-eventi-mappe-provvisoria`: copiare i testi di `informativa-P5.md` in `testi_legali.dart` e aggiornare `VersioniConsensi`; verifica dei criteri 1-5 | designer, sviluppatore, tester | Alta | Fatto (`integrazione/P5`, in attesa di merge; informativa `2027-02-eventi-mappe-provvisoria` in `testi_legali.dart`) | informativa-P5.md |
| P5-R5 | Rileggere le condizioni di openfreemap.org (limiti, attribuzione) e valutare il ripiego prima del lancio pubblico | Bruno + project-manager | Media | Da fare | Prima di M7 |
| P5-R2 | Aggiornare `profilo.md` e `papa-vicini.md` con i rimandi a `citta-ricerca.md` alla chiusura di P5.0 | project-manager | Bassa | Da fare | P5.0d |
| P5.5-B18 | BUG-018: nella chat il separatore del giorno e il nome dell'autore compaiono sotto la bolla | designer | Media | Fatto (corretto nel commit 68fe211 su `integrazione/P5`; `BUG.md` riporta ancora "Aperto": verifica e aggiornamento da parte del tester) | P5.4 |
| BUG-009 | Storage accetta come `image/jpeg` contenuti non JPEG (rischio residuo; mitigazioni attive) | sviluppatore (+ agente sicurezza) | Media | Rinviato (serve Blaze: Cloud Function che controlla i byte) | Blaze |
| BUG-012 | Storage: regola di lettura su profilo inesistente genera un errore di valutazione (`profiloLeggibile`) | sviluppatore | Bassa | Da fare | — |
| BUG-013 | Test con etichetta "BUG-008" disattivato: il controllo import chat -> contatti non è attivo (`AvatarAltro` spostato nel commit 68fe211, test ancora in skip) | tester | Bassa | Da fare | — |
| BUG-019 | Dati dei comuni: licenze ISTAT/GeoNames non verificate alla fonte, nessuna pagina licenze (CR28) | project-manager + sviluppatore | Bassa | Da fare | Prima di M7 |
| P5-R6 | Revisione legale delle informative `2026-12-chat-provvisoria` e `2027-02-eventi-mappe-provvisoria` prima del lancio pubblico | Bruno (con consulente legale) | Alta | Da fare | P5-R4 |
| P5-R7 | Prova su dispositivo con rete delle mappe vere (OpenFreeMap) a 360 dp e con lettore di schermo: Eventi, Crea evento, dettaglio, chat dell'evento, attribuzione | tester (+ Bruno per il dispositivo) | Alta | Da fare | P5-R3 |
| P5-R8 | Controllo di sicurezza delle funzioni di P5 (barra della città, zona di casa, eventi, chat dell'evento, mappe, regole RR/RE, Storage) | sicurezza | Alta | Da fare | P5.6 |
| P5-S1 | SEC-020: informativa `2027-02-eventi-mappe-provvisoria-2` (testi 3.5 e 3.5 bis di `informativa-P5.md`; `VersioniConsensi` e test che citano la stringa precedente) | designer (testi) + sviluppatore (costante) | Alta | Da fare | informativa-P5.md |
| P5-S2 | SEC-017: `fileCacheTtl` di 7 giorni (e dimensione massima) in `mappa_eventi.dart`, coerente con l'informativa | designer | Media | Da fare | P5-S1 |
| P5-S3 | SEC-013/016: avvisi in Crea evento (frase della decisione SEC-013 nell'ultimo passo; frase fissa e conferma "civico senza nome di luogo" nel passo "Dove") | designer | Alta | Da fare | DECISIONI 2026-12-04 |
| P5-S4 | SEC-013/019: frase nella spiegazione del blocco ("anche a chi hai bloccato se conosce la zona", "se partecipate allo stesso evento potreste vedervi") | designer | Media | Da fare | DECISIONI 2026-12-04 |
| P5-S5 | SEC-018 seconda parte: stile `liberty` negli asset con URL fissati a `tiles.openfreemap.org` (o controllo degli host) | sviluppatore (+ designer per il provider se serve) | Bassa | Da fare | — |
| P5-S6 | Test: AT18/AT28 documentano il rischio residuo accettato (non devono fallire); test dei testi nuovi (avvisi, informativa 3.5 bis) | tester | Media | Da fare | P5-S1, P5-S3, P5-S4 |
| P5-S7 | Decidere il piano Blaze e, se sì, Cloud Function di ricerca eventi che esclude i bloccati e chiude la `list` degli eventi (SEC-013, SEC-019); **condizione per la beta pubblica / M7** | Bruno (poi sviluppatore) | Alta | Da fare | Blaze |

### Affidabilità (trasversale)

| Passo | Compito | Agente | Priorità | Stato | Prereq. |
|---|---|---|---|---|---|
| AFF.1 | Specifica `affidabilita.md` (livelli Nuovo/Attivo/Affidabile, valutazioni dopo gli eventi) | project-manager | Alta | Fatto (da approvare: branch `docs/affidabilita`, impilato su `docs/P1.1-specifica-profilo`) | P1.1 |
| AFF.2 | Livello Nuovo/Attivo derivato dal profilo e scheda "Come crescere": funzione pura e provider (M2) | sviluppatore | Media | Da fare (svolto dentro P2.1) | AFF.1, P1.2 |
| AFF.3 | Chip del livello, pagina "Come funziona l'affidabilità", scheda "Come crescere" (M2) | designer | Media | Da fare (svolto dentro P2.3) | AFF.2 |
| AFF.4 | Cloud Functions di ricalcolo, collezioni `affidabilita`, esito delle segnalazioni; serve Blaze (M3) | sviluppatore (+ Bruno per Blaze) | Media | Rinviato (serve Blaze; sicurezza.md §12) | AFF.2, `sicurezza.md`, Blaze |
| AFF.5 | "Chiedi un controllo" e riepilogo privato, parte M3 | designer | Media | Rinviato (dopo AFF.4) | AFF.4 |
| AFF.6 | Presenze, valutazioni dopo l'evento, pesi, anonimizzazione: regole e funzioni (M5b, dopo Blaze: eventi.md §12) | sviluppatore | Media | Rinviato (M5b, serve Blaze) | AFF.4, `eventi.md` |
| AFF.7 | Schermate di presenze, valutazione e riepilogo privato (M5b) | designer | Media | Rinviato (M5b) | AFF.6 |
| AFF.8 | Test CAF1–CAF20, per milestone | tester | Media | Da fare | AFF.2, AFF.4, AFF.6 |
| AFF.9 | Riportare i punti di `affidabilita.md` §11 in `contatti.md`, `sicurezza.md`, `eventi.md` e nell'informativa | project-manager | Media | In corso (fatto per `sicurezza.md` e, per M5, in `eventi.md`: campi `presenza` riservati e rinvio a M5b; resta il dettaglio di M5b) | AFF.1 |
