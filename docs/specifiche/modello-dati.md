# Specifica — Modello dati comune

Passo P0.2 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M0–M1 · Autore: project-manager

## 1. Obiettivo

Un riferimento unico per tutte le specifiche e per lo sviluppatore: quali collezioni
Firestore esistono, quali campi hanno, quali sono pubblici o privati e chi può leggere o
scrivere cosa. Le collezioni di M0 sono **definitive**; quelle di M1 sono **confermate da
`profilo.md`**; quelle di M3–M4 sono **confermate** da `contatti.md`, `sicurezza.md` e
`chat.md`; le altre sono **abbozzi** che la specifica della rispettiva milestone può cambiare
(aggiornando questo file).

## 2. Principi

1. **Pubblico e privato in documenti separati.** Le regole Firestore autorizzano interi
   documenti, non singoli campi: ciò che altri utenti possono leggere sta in un documento
   diverso da ciò che resta privato.
2. **Minimizzazione.** Non si duplica in Firestore ciò che è già in Firebase Auth (email,
   provider). Nessuna coordinata precisa di un papà, nessun nome o foto dei figli.
3. **Date dal server.** Tutti i campi data scritti dal client usano il timestamp del server
   (`FieldValue.serverTimestamp()`), e le regole lo controllano (`== request.time`).
4. **Nomi in italiano, camelCase**; identificativi dei documenti = `uid` di Firebase Auth
   quando il documento appartiene a un utente.
5. **Negato per impostazione predefinita.** Ogni percorso non elencato nelle regole è negato.
6. **Cancellazione dal client vietata** per i dati dell'utente: la gestisce la Cloud
   Function di eliminazione account (M6).

## 3. `utenti/{uid}` — privato (M0, definitivo)

Leggibile e scrivibile **solo** dal proprietario. Creato alla registrazione o dalla
schermata Consensi ([autenticazione.md](autenticazione.md) §3.3, §3.7).

| Campo | Tipo | Obbligatorio | Note |
|---|---|---|---|
| `maggiorenne` | bool | sì | Deve essere sempre `true` |
| `maggiorenneDichiaratoIl` | timestamp | sì | Data del server della dichiarazione |
| `informativaVersione` | string | sì | Versione accettata, 1–40 caratteri (corrente: `2026-12-provvisoria`) |
| `informativaAccettataIl` | timestamp | sì | Data del server |
| `terminiVersione` | string | sì | Versione accettata, 1–40 caratteri (corrente: `2026-12-provvisori`) |
| `terminiAccettatiIl` | timestamp | sì | Data del server |
| `creatoIl` | timestamp | sì | Data del server alla creazione, poi immutabile |
| `aggiornatoIl` | timestamp | sì | Data del server a ogni scrittura |

Nessun altro campo è ammesso in M0. In M1 si aggiunge il campo privato indicato in §4.2.
L'email **non** è salvata qui.

## 4. Collezioni di M1 (confermate da `profilo.md`)

Definite in dettaglio, con limiti e regole attese, in [profilo.md](profilo.md) §5 e §7.5–7.6;
qui il riassunto.

### 4.1 `profili/{uid}` — pubblico tra utenti autenticati
Quello che gli altri papà vedono. Leggibile dal proprietario e, se `completo == true`, `visibile == true` e `sospeso == false`,
da qualsiasi utente con email verificata (nessuna reciprocità: anche chi ha un profilo
incompleto vede gli altri; in M3 si aggiunge l'esclusione dei bloccati); scrivibile solo dal proprietario; non cancellabile dal client.
Creato una sola volta, a fine onboarding.

| Campo | Tipo | Note |
|---|---|---|
| `nomeVisualizzato` | string | 2–30 caratteri |
| `fotoAggiornataIl` | timestamp o null | `null` = nessuna foto; la foto è sempre in Storage `profili/{uid}/foto.jpg` |
| `presentazione` | string | 0–300 caratteri |
| `interessi` | array di string | 1–10 codici dalla lista chiusa (profilo.md §5.3), senza ripetizioni |
| `figliNumero` | int o null | 0–10; `null` = preferisce non dirlo |
| `figliFasce` | array di string | 0–6 codici distinti tra `inArrivo`, `0-2`, `3-5`, `6-10`, `11-14`, `15-17`; nessun nome |
| `citta` | string | Nome del comune, 1–60 caratteri |
| `quartiere` | string o null | Facoltativo, 1–60 caratteri |
| `paese` | string | Codice ISO 3166-1 alfa-2 maiuscolo (es. `IT`); il modello supporta l'estero, la ricerca a mano per ora solo Italia (limite temporaneo) |
| `geohash` | string | **Esattamente 5 caratteri** (~5 km, decisione di Bruno 2026-12-02); nessuna latitudine/longitudine |
| `visibile` | bool | `false` = profilo nascosto, non lo legge nessun altro |
| `sospeso` | bool | `false` alla creazione; solo Bruno da console lo mette a `true` (profilo falso o segnalato); il client non lo modifica |
| `completo` | bool | Sempre `true` in M1 |
| `creatoIl` | timestamp | Data del server, poi immutabile |
| `aggiornatoIl` | timestamp | Data del server |
| `identitaCambiataIl` | timestamp | Ultimo cambio di nome o zona; tra due cambi passano almeno 24 ore (anti-profilo-falso) |

Le query dei papà vicini devono includere i filtri `completo == true`, `visibile == true` e
`sospeso == false` (altrimenti le regole le negano).

Query per vicinanza (M2, deciso in [papa-vicini.md](papa-vicini.md) §4): uguaglianza
`geohash in [≤ 30 celle]` più i tre filtri sopra, con `limit` ≤ 50 imposto dalle regole.
**Nessun campo `GeoPoint`** e nessun `geoflutterfire_plus`: con un geohash di lunghezza fissa
non servono. Le distanze si calcolano tra centri di cella e si mostrano in 3 fasce.

### 4.2 Campo privato aggiunto a `utenti/{uid}` in M1
| Campo | Tipo | Note |
|---|---|---|
| `cittaManuale` | bool | Facoltativo (assente nei documenti di M0); `true` se la zona è stata scelta a mano |

Tolti rispetto alla bozza: `posizioneConsentita` (non serve salvarlo, lo sa il sistema
operativo).

### 4.3 Campo privato aggiunto a `utenti/{uid}` in M2 ([papa-vicini.md](papa-vicini.md) §8.2)
| Campo | Tipo | Note |
|---|---|---|
| `raggioKm` | int | Facoltativo (assente = 10); solo `5`, `10` o `25`. Sostituisce il divieto di RP23 per questo campo |

## 5. Collezioni di M3–M4 (confermate) e abbozzi per M5–M6

### 5.1 Confermate da `contatti.md`, `sicurezza.md`, `chat.md` (2026-12-02)
Definite in dettaglio, con regole attese (RC, RB, RG, RM), nelle rispettive specifiche; qui il
riassunto. `idCoppia` = i due uid in ordine lessicografico uniti da `_`.

| Collezione | Scopo | Campi | Accesso |
|---|---|---|---|
| `contatti/{idCoppia}` | Richiesta e contatto (un documento per coppia; sostituisce `richiesteContatto`) | `membri`, `mittente`, `destinatario`, `saluto` (0–200), `stato` (`inAttesa`/`accettata`/`chiusa`), `creataIl`, `aggiornataIl`, `chiusaDa`, `chiusaIl` | Solo i due membri; transizioni T1–T5 ([contatti.md](contatti.md) §4.2); nessuna cancellazione |
| `utenti/{uid}` (campi aggiunti) | Limite di 20 richieste al giorno | `richiesteGiorno`, `richiesteNelGiorno` | Solo il proprietario |
| `blocchi/{bloccante}_{bloccato}` | Blocco | `bloccante`, `bloccato`, `nomeBloccato`, `creatoIl` | Lettura a bloccante e bloccato; scrittura e cancellazione solo al bloccante ([sicurezza.md](sicurezza.md) §5.1) |
| `segnalazioni/{id}` | Segnalazioni lette da Bruno in console | `autore`, `tipo` (`utente`/`messaggio`), `segnalato`, `motivo`, `nota`, `chatId`, `messaggioId`, `testoMessaggio`, `creataIl` (`esito`, `valutataIl` solo da console) | Solo creazione; nessuna lettura dal client |
| `chat/{chatId}` | Chi partecipa (immutabile); 1:1: `chatId = idCoppia` | `tipo` (`diretta`), `membri`, `creataIl` | Lettura ai membri; creata con il contatto accettato |
| `chat/{chatId}/messaggi/{id}` | Messaggi di testo | `autore`, `testo` (1–1000), `inviatoIl` | Lettura ai membri senza blocchi; scrittura con contatto accettato, nel batch con i riepiloghi; immutabili |
| `utenti/{uid}/conversazioni/{chatId}` | Riepilogo privato (riga di Messaggi) | `tipo`, `altro`, `ultimoMessaggio`, `nonLetti`, `creataIl`, `aggiornataIl` | Lettura solo al proprietario; scritto dall'altro membro solo nel batch di invio ([chat.md](chat.md) §4.2) |

`profili/{uid}`: il `get` esclude i bloccati in entrambe le direzioni e include i profili
nascosti dei contatti e delle richieste in attesa ([sicurezza.md](sicurezza.md) §9,
[contatti.md](contatti.md) RC21).

### 5.2 Abbozzi per M5–M6 (da confermare nelle specifiche)

| Collezione | Scopo | Campi principali | Accesso previsto |
|---|---|---|---|
| `chat/evento_{id}` + `messaggi` | Chat dell'evento sul motore di M4 ([chat.md](chat.md) §6) | chat: `tipo: 'evento'`, `evento`; messaggi come in M4 | Solo i partecipanti |
| `eventi/{id}` + `partecipanti/{uid}` | Eventi | `organizzatore`, `titolo`, `descrizione`, `inizio`, `luogoNome`, `luogo` (GeoPoint del luogo pubblico), `geohash`, `maxPartecipanti`, `numeroPartecipanti`, `adattoBambini`, `stato` | Lettura agli autenticati (esclusi i bloccati, [sicurezza.md](sicurezza.md) §4.2); scrittura all'organizzatore; partecipazione con transazione |
| `utenti/{uid}/dispositivi/{token}` | Token per le push | `piattaforma`, `aggiornatoIl` | Solo il proprietario e le Functions |

## 6. Regole Firestore attese in M0

Comportamento che lo sviluppatore realizza in `firestore.rules` e che il tester verifica
con l'emulatore (criterio CA22 di `autenticazione.md`). Ogni riga è un caso di test.

| # | Caso | Esito atteso |
|---|---|---|
| R1 | Utente non autenticato legge `utenti/{qualsiasi}` | Negato |
| R2 | Utente non autenticato scrive `utenti/{qualsiasi}` | Negato |
| R3 | Utente A legge il proprio `utenti/A` | Consentito |
| R4 | Utente A legge `utenti/B` | Negato |
| R5 | Utente A crea `utenti/A` con tutti i campi di §3 validi e date = ora del server | Consentito (anche con email non ancora verificata) |
| R6 | Utente A crea `utenti/B` | Negato |
| R7 | Utente A crea `utenti/A` con `maggiorenne == false` | Negato |
| R8 | Utente A crea `utenti/A` con un campo non previsto (es. `email`) | Negato |
| R9 | Utente A crea `utenti/A` senza uno dei campi obbligatori | Negato |
| R10 | Utente A crea `utenti/A` con una data diversa dall'ora del server | Negato |
| R11 | Utente A aggiorna le versioni dei consensi del proprio documento (con nuove date) | Consentito |
| R12 | Utente A modifica `creatoIl` del proprio documento | Negato |
| R13 | Utente A aggiorna `utenti/B` | Negato |
| R14 | Utente A cancella `utenti/A` | Negato |
| R15 | Utente autenticato legge o scrive un percorso non previsto (es. `prova/x`) | Negato |
| R16 | Utente A legge l'intera collezione `utenti` (query senza filtro sul proprio id) | Negato |

Storage in M0: tutto negato (`storage.rules`), si apre in M1 per `profili/{uid}/foto.jpg`.
Le regole attese di M1 (Firestore RP1–RP39, Storage RS1–RS10) sono in
[profilo.md](profilo.md) §7.5–7.6.

## 7. Indici

Nessun indice composto in M0. Gli indici si aggiungono in `firestore.indexes.json` con la
specifica che li richiede.

## Aggiornamento del 2026-12-03 (P5.0 e M5)

- `profili/{uid}`: la zona di casa (`citta`, `paese`, `geohash`, `quartiere`) diventa facoltativa
  come gruppo (tutti valorizzati o tutti `null`), nuovo campo `zonaCambiataIl`;
  `identitaCambiataIl` vale solo per il nome. Luogo attivo e città recenti **non** sono in
  Firestore (solo sul telefono). Dettagli: [citta-ricerca.md](citta-ricerca.md) §6.
- `eventi/{id}`, `eventi/{id}/partecipanti/{uid}`, `chat/evento_{id}`, riepiloghi `evento_{id}`,
  contatore `eventiGiorno`/`eventiNelGiorno` in `utenti/{uid}`, segnalazioni di tipo `evento`:
  definiti in [eventi.md](eventi.md) §5 e §7.4, che sostituiscono l'abbozzo della riga `eventi`
  qui sopra (niente `adattoBambini`, `geohash` diventa `geohash4`, nessuna foto).
