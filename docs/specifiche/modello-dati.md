# Specifica — Modello dati comune

Passo P0.2 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M0–M1 · Autore: project-manager

## 1. Obiettivo

Un riferimento unico per tutte le specifiche e per lo sviluppatore: quali collezioni
Firestore esistono, quali campi hanno, quali sono pubblici o privati e chi può leggere o
scrivere cosa. Le collezioni di M0 sono **definitive**; quelle di M1 sono **complete ma
confermate da `profilo.md`**; le altre sono **abbozzi** che la specifica della rispettiva
milestone può cambiare (aggiornando questo file).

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

Nessun altro campo è ammesso in M0. In M1 si aggiungono i campi privati indicati in §4.2.
L'email **non** è salvata qui.

## 4. Collezioni di M1 (complete, da confermare in `profilo.md`)

### 4.1 `profili/{uid}` — pubblico tra utenti autenticati
Quello che gli altri papà vedono. Leggibile da utenti autenticati con email verificata
(in M3 si aggiunge l'esclusione dei bloccati); scrivibile solo dal proprietario.

| Campo | Tipo | Note |
|---|---|---|
| `nomeVisualizzato` | string | 2–30 caratteri |
| `fotoUrl` | string o null | Percorso su Storage `profili/{uid}/foto.jpg` |
| `presentazione` | string | 0–300 caratteri |
| `interessi` | array di string | Valori dalla lista chiusa, massimo 10 |
| `figliFasce` | array di string | Fasce d'età (es. `0-2`, `3-5`, `6-10`, `11-14`, `15-17`); nessun nome |
| `citta` | string | Nome del comune |
| `quartiere` | string o null | Facoltativo |
| `geohash` | string | **Esattamente 6 caratteri** (~1 km); nessuna latitudine/longitudine |
| `completo` | bool | `true` quando l'onboarding è terminato |
| `aggiornatoIl` | timestamp | Data del server |

Nota per `papa-vicini.md`: le query per vicinanza con `geoflutterfire_plus` di solito
richiedono un campo `GeoPoint`. Se servisse, il punto salvato deve essere il **centro della
cella geohash** (non la posizione letta), così non aggiunge precisione. Da decidere in M2.

### 4.2 Campi privati aggiunti a `utenti/{uid}` in M1
| Campo | Tipo | Note |
|---|---|---|
| `posizioneConsentita` | bool | Esito dell'ultima richiesta del permesso |
| `cittaManuale` | bool | `true` se la città è stata indicata a mano |
| `raggioKm` | number | Preferenza per M2: 2, 5, 10 o 25 |

## 5. Abbozzi per M3–M6 (da confermare nelle specifiche)

| Collezione | Scopo | Campi principali | Accesso previsto |
|---|---|---|---|
| `richiesteContatto/{idCoppia}` | Richiesta e contatto; `idCoppia` = due uid ordinati uniti da `_` (una sola richiesta per coppia) | `membri` [uid, uid], `mittente`, `destinatario`, `saluto` (≤200), `stato` (`inAttesa`/`accettata`), `creataIl`, `aggiornataIl` | Solo i due membri; il destinatario cambia lo stato; il rifiuto cancella la richiesta |
| `blocchi/{bloccante_bloccato}` | Blocco | `bloccante`, `bloccato`, `creatoIl` | Da decidere in `sicurezza.md` (il bloccato non deve vedere il bloccante senza scoprire di essere bloccato) |
| `segnalazioni/{id}` | Segnalazioni lette da Bruno in console | `autore`, `tipo` (`utente`/`messaggio`/`evento`), `oggettoId`, `motivo`, `nota` (≤500), `creataIl` | Solo creazione da parte dell'autore; nessuna lettura dal client |
| `chat/{chatId}` + `messaggi/{id}` | Chat 1:1 ed evento | chat: `tipo`, `membri`, `ultimoMessaggio`, `ultimoMessaggioIl`, `nonLetti` {uid: n}; messaggio: `autore`, `testo` (≤2000), `inviatoIl` | Solo i membri |
| `eventi/{id}` + `partecipanti/{uid}` | Eventi | `organizzatore`, `titolo`, `descrizione`, `inizio`, `luogoNome`, `luogo` (GeoPoint del luogo pubblico), `geohash`, `maxPartecipanti`, `numeroPartecipanti`, `adattoBambini`, `stato` | Lettura agli autenticati; scrittura all'organizzatore; partecipazione con transazione |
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

## 7. Indici

Nessun indice composto in M0. Gli indici si aggiungono in `firestore.indexes.json` con la
specifica che li richiede.
