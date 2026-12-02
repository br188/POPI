# Specifica — Contatti

Passo P3.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M3 · Autore: project-manager
Dati e regole di riferimento: [modello-dati.md](modello-dati.md) §3–§5, [profilo.md](profilo.md)
§5.5 e §7.5, [papa-vicini.md](papa-vicini.md) §3.2 e §6.4. Specifiche collegate, scritte nello
stesso ciclo: [sicurezza.md](sicurezza.md) (blocca e segnala) e [chat.md](chat.md) (M4).
Consegne: [consegne/M3-M4-contatti-chat.md](../consegne/M3-M4-contatti-chat.md).

> **Decisioni prese in vece di Bruno il 2026-12-02** (su sua delega, registrate in DECISIONI;
> elenco in §13): un solo documento per coppia `contatti/{idCoppia}` con tre stati
> (`inAttesa`, `accettata`, `chiusa`) e niente cancellazioni dal client; saluto facoltativo
> di al massimo 200 caratteri, senza email, link o numeri lunghi; dopo una chiusura chi ha
> chiuso può riaprire dopo 24 ore, l'altro dopo 30 giorni; massimo 20 nuove richieste al giorno
> per papà; per chiedere il contatto il proprio profilo deve essere visibile; un contatto
> accettato continua a vedere il profilo anche se l'altro lo nasconde.

## 1. Obiettivo e storie utente

Due papà che si sono trovati nell'elenco dei papà vicini possono entrare in contatto: uno
chiede il contatto con un breve saluto, l'altro accetta o rifiuta. Solo i contatti accettati
possono scriversi in chat (M4, [chat.md](chat.md)). Chi non vuole più un contatto lo rimuove;
chi riceve un rifiuto non conosce il motivo e non può insistere.

- Come papà voglio chiedere il contatto a un papà vicino con due righe di presentazione
  **per** fargli capire chi sono prima che accetti.
- Come papà voglio accettare o rifiutare le richieste che ricevo **per** decidere io con chi
  parlare.
- Come papà voglio vedere le richieste ricevute, quelle inviate e i miei contatti **per**
  sapere a che punto sono.
- Come papà voglio ritirare una richiesta inviata per sbaglio **per** non lasciarla in sospeso.
- Come papà voglio rimuovere un contatto **per** chiudere un rapporto che non mi interessa più,
  senza dover dare spiegazioni.
- Come papà che ha rifiutato una richiesta voglio che l'altro non possa ripresentarla subito
  **per** non sentirmi insistito.

### Perimetro di M3

| Funzione | In M3 | Note |
|---|---|---|
| Chiedi il contatto con saluto facoltativo | Sì | Dalla scheda del papà (`/papa/:uid`) |
| Accetta / rifiuta | Sì | Dalla scheda, da Messaggi e da "I miei contatti" |
| Ritira una richiesta inviata | Sì | Finché è in attesa |
| Elenco richieste ricevute, inviate e contatti | Sì | `/contatti`; le ricevute anche in cima a Messaggi |
| Rimuovi un contatto | Sì | Dalla scheda e da `/contatti` |
| Una sola richiesta in attesa per coppia | Sì | Garantito dall'id deterministico (§5.1) |
| Attesa prima di una nuova richiesta dopo una chiusura | Sì | 24 ore / 30 giorni (§4.3) |
| Limite di 20 nuove richieste al giorno | Sì | Contatore privato in `utenti/{uid}` (§5.2) |
| Blocca e segnala | Sì | In [sicurezza.md](sicurezza.md) |
| Chat tra contatti | M4 | [chat.md](chat.md); la conversazione si prepara all'accettazione (§4.2) |
| Notifica della richiesta ricevuta o accettata | No | M6 (notifiche push) |
| Ricerca dei contatti per nome, gruppi di contatti, importazione dalla rubrica | Mai nell'MVP | Minimizzazione |

## 2. Stati della relazione tra due papà

Visti da A nei confronti di B. Lo stato si ricava dal documento `contatti/{idCoppia}` (§5.1) e
dai blocchi ([sicurezza.md](sicurezza.md) §5); il blocco prevale su tutto.

| Stato visto da A | Condizione sul documento | Cosa vede A nella scheda di B |
|---|---|---|
| **Nessuno** | documento assente, oppure `chiusa` e A può già riaprire (§4.3) | "Chiedi il contatto" |
| **Inviata** | `inAttesa`, `mittente == A` | "Richiesta inviata" (non toccabile) + "Ritira" |
| **Ricevuta** | `inAttesa`, `destinatario == A` | Il saluto di B + "Accetta" e "Rifiuta" |
| **Contatto** | `accettata` | "Scrivi a B" (M4; in M3 senza chat: "Siete in contatto") + menu "Rimuovi contatto" |
| **In attesa di riaprire** | `chiusa` e A non può ancora riaprire | "Chiedi il contatto" non attivo con "Potrai inviare una nuova richiesta dal 2 gennaio." |
| **Bloccato** | esiste un blocco in una delle due direzioni | A ha bloccato B: la scheda non è raggiungibile (si sblocca da "Papà bloccati"). B ha bloccato A: per A il profilo "non è più disponibile" |

Percorsi proposti (contratto sviluppatore ↔ designer; le costanti in `Percorsi` le aggiunge lo
sviluppatore, le GoRoute il designer come in M2):

| Percorso | Schermata | Note |
|---|---|---|
| `/messaggi` | Messaggi (tab) | Richieste ricevute in cima, poi le conversazioni ([chat.md](chat.md) §3.1) |
| `/contatti` | I miei contatti | Tre sezioni: Richieste ricevute, Richieste inviate, Contatti |
| `/papa/:uid` | Scheda di un papà (M2) | Si aggiunge l'area azioni (§3.1) e il menu ⋯ |

**Barra di navigazione in basso** (nuova, designer): "Papà vicini" (`/home`), "Messaggi"
(`/messaggi`, con il numero di cose da vedere, [chat.md](chat.md) §3.1), "Profilo"
(`/profilo`). La voce "Eventi" del prototipo arriva con M5: niente voci disattivate o
"presto disponibile".

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §8 sono vincolanti nel contenuto.

### 3.1 Scheda di un papà (`/papa/:uid`): area azioni
Sotto nome e livello, nello spazio lasciato libero in M2, un pulsante principale che dipende
dallo stato di §2:
- **Nessuno**: "Chiedi il contatto" e sotto, in piccolo, "Potrete scrivervi solo se accetta."
  → foglio di §3.2. Se il **proprio** profilo è nascosto: il tocco apre un avviso "Per chiedere
  un contatto il tuo profilo deve essere visibile." con "Rendilo visibile" (→ Modifica profilo)
  e "Annulla". Se il proprio profilo è sospeso: pulsante non mostrato e banner di
  [sicurezza.md](sicurezza.md) §3.6.
- **Inviata**: "Richiesta inviata" (stato, non toccabile) e il pulsante testuale "Ritira"
  (dialogo "Ritirare la richiesta a Luca?" Annulla / Ritira).
- **Ricevuta**: riquadro "Luca vorrebbe entrare in contatto" con il saluto tra virgolette (se
  c'è), poi "Accetta" (principale) e "Rifiuta" (secondario, senza conferma).
- **Contatto**: "Scrivi a Luca" (M4: apre `/chat/:chatId`). Prima della chat (solo M3 isolata)
  la riga "Siete in contatto".
- **In attesa di riaprire**: pulsante non attivo con la data ("dal 2 gennaio", data locale del
  giorno in cui scade l'attesa).
- Menu ⋯ in alto a destra: "Rimuovi contatto" (solo nello stato Contatto), "Segnala Luca",
  "Blocca Luca" ([sicurezza.md](sicurezza.md) §3).

La scheda ascolta in tempo reale il documento della coppia: se B accetta mentre A ha la scheda
aperta, il pulsante diventa "Scrivi a Luca" senza ricaricare.

### 3.2 Foglio "Chiedi il contatto"
- Titolo "Chiedi il contatto a Luca".
- Campo "Saluto (facoltativo)", più righe, segnaposto "Presentati in due righe: ad esempio
  quanti anni hanno i tuoi figli o cosa ti piace fare." Contatore "0/200".
- Nota: "Luca vedrà il tuo profilo e il saluto. Non scrivere numeri di telefono, email o link:
  potrete scambiarli in chat, se vorrete." (il saluto arriva a uno sconosciuto: §9).
- "Invia richiesta" (attivo anche con saluto vuoto; non attivo durante l'invio) e "Annulla".
- Esito: foglio chiuso, snackbar "Richiesta inviata a Luca.", scheda nello stato Inviata.
- Il saluto viene ripulito dagli spazi iniziali e finali prima dell'invio; una riga vuota o di
  soli spazi vale come saluto vuoto.

### 3.3 Messaggi (`/messaggi`): richieste ricevute
In cima alla schermata Messaggi (il resto è in [chat.md](chat.md) §3.1), se ci sono richieste
ricevute in attesa: sezione "Richieste di contatto · 2" con fino a 3 schede (le più recenti) e
"Vedi tutte" → `/contatti`. Ogni scheda: foto o iniziale, nome, città · quartiere, il saluto
(massimo 3 righe, poi "…"), "Accetta" e "Rifiuta". Tocco sulla scheda → `/papa/:uid`.
- Accetta: snackbar "Luca è ora tra i tuoi contatti."; la richiesta sparisce e compare la
  conversazione vuota ([chat.md](chat.md) §3.1).
- Rifiuta: snackbar "Richiesta rifiutata."; la richiesta sparisce. Nessun "Annulla" (un rifiuto
  non si può disfare: chi ha rifiutato può però chiedere lui il contatto dopo 24 ore, §4.3).

### 3.4 I miei contatti (`/contatti`)
Raggiungibile da Messaggi (azione in alto "Contatti") e da Il mio profilo ("I miei contatti").
Tre sezioni, ciascuna nascosta se vuota, tutte in tempo reale:
1. **Richieste ricevute** — come §3.3, tutte, dalla più recente.
2. **Richieste inviate** — foto, nome, "Inviata il 2 dicembre", pulsante "Ritira".
3. **Contatti** — in ordine alfabetico di nome visualizzato: foto, nome, città · quartiere.
   Tocco → `/papa/:uid`. Menu della riga: "Scrivi" (M4), "Rimuovi contatto".
- Stato vuoto (tutte e tre vuote): "Non hai ancora contatti. Trova un papà vicino e chiedigli il
  contatto dalla sua scheda." con "Cerca papà vicini" → `/home`.
- In cima, la riga fissa: "Solo tu vedi l'elenco dei tuoi contatti."
- I papà bloccati (in entrambe le direzioni) non compaiono in nessuna sezione.

### 3.5 Rimuovi contatto
Dialogo: "Rimuovere Luca dai contatti?" — "Non potrete più scrivervi. La conversazione resta
leggibile per entrambi. Luca non riceve avvisi." — "Annulla" / "Rimuovi". Esito: snackbar
"Luca non è più tra i tuoi contatti."; la scheda passa a "In attesa di riaprire" (24 ore per
chi rimuove, §4.3). Per bloccare invece di rimuovere c'è "Blocca" ([sicurezza.md](sicurezza.md)).

### 3.6 Cosa vede chi riceve un rifiuto o una rimozione
Nessun avviso, nessuna parola "rifiutata" o "rimosso", nessun motivo (non esiste un campo
motivo). La richiesta sparisce da "Inviate" (o il contatto da "Contatti") e nella scheda
compare lo stato "In attesa di riaprire" con la data. La conversazione di un contatto rimosso
resta leggibile con la riga "Non siete più in contatto." ([chat.md](chat.md) §3.2).

## 4. Regole di funzionamento

### 4.1 Una richiesta per coppia
L'id del documento è la coppia ordinata dei due uid (§5.1): esiste **un solo documento** per
coppia, quindi non possono esistere due richieste in attesa tra gli stessi papà, in nessuna
direzione. Se A ha chiesto il contatto a B e B apre la scheda di A, B vede "Ricevuta" (accetta o
rifiuta), non può inviarne una sua.

### 4.2 Transizioni ammesse
| # | Da | A | Chi | Effetti sul documento |
|---|---|---|---|---|
| T1 | assente | `inAttesa` | il mittente | Tutti i campi di §5.1; `chiusaDa` e `chiusaIl` nulli |
| T2 | `inAttesa` | `accettata` | **solo** il destinatario | Cambiano solo `stato` e `aggiornataIl`. Nella stessa scrittura (batch) si prepara la chat se non esiste ([chat.md](chat.md) §5.2) |
| T3 | `inAttesa` | `chiusa` | mittente (ritiro) o destinatario (rifiuto) | `chiusaDa` = chi chiude, `chiusaIl` = ora del server, `saluto` = `''` |
| T4 | `accettata` | `chiusa` | uno dei due (rimozione) | Come T3 |
| T5 | `chiusa` | `inAttesa` | uno dei due, dopo l'attesa di §4.3 | Come T1: il nuovo mittente è chi riapre; `chiusaDa`, `chiusaIl` tornano nulli |

Ogni altra transizione è negata (es. `accettata` → `inAttesa`, `chiusa` → `accettata`), così
come la cancellazione del documento dal client. Il blocco chiude il documento con T3/T4 nella
stessa scrittura ([sicurezza.md](sicurezza.md) §4.1).

### 4.3 Attesa dopo una chiusura
- **Chi ha chiuso** (`chiusaDa`) può riaprire dopo **24 ore** da `chiusaIl` (evita il ciclo
  "ritiro e reinvio" a raffica e dà tempo per ripensarci).
- **L'altro** può riaprire dopo **30 giorni** da `chiusaIl` (chi è stato rifiutato o rimosso
  non può insistere).
- Le attese valgono anche dopo uno sblocco (il blocco chiude con `chiusaDa` = chi blocca).
- Le soglie sono in una costante dello sviluppatore (§7) e nelle regole.

### 4.4 Chi può chiedere e a chi
Per T1 e T5 servono **tutte** queste condizioni, controllate dalle regole (§10):
- il mittente ha email verificata e un profilo **completo, visibile e non sospeso**;
- il destinatario ha un profilo completo, visibile e non sospeso (si chiede il contatto solo a
  chi si può vedere);
- nessun blocco tra i due, in nessuna direzione;
- il mittente non ha superato **20 nuove richieste nel giorno** (UTC) (§5.2).

Accettare (T2) richiede solo di essere il destinatario, nessun blocco e il proprio profilo non
sospeso; il proprio profilo può essere nascosto. Chiudere (T3, T4) è sempre consentito a uno dei
due membri, anche se sospeso o bloccato.

### 4.5 Profilo nascosto e contatti (risponde a profilo.md §10, domanda 3)
Un papà con profilo nascosto (`visibile == false`):
- non compare nell'elenco dei vicini né a chi non è suo contatto (come in M1–M2);
- resta visibile (nome, foto, scheda) ai **contatti accettati** e a chi ha con lui una
  **richiesta in attesa** (in entrambe le direzioni), perché la chat e la richiesta devono
  mostrare chi c'è dall'altra parte; dopo una chiusura non è più visibile;
- non può inviare nuove richieste (§3.1) ma può accettare, rifiutare, rimuovere e scrivere
  ai contatti.
Un profilo **sospeso** non è mai visibile, nemmeno ai contatti (la chat mostra "Questo profilo
non è più disponibile.", [chat.md](chat.md) §8).

## 5. Dati

### 5.1 `contatti/{idCoppia}`
`idCoppia` = i due uid in ordine lessicografico, uniti da `_` (es. `aaa_bbb`). Lo stesso id è
usato dalla chat 1:1 ([chat.md](chat.md) §5.1). Funzione pura condivisa dello sviluppatore
`idCoppia(uidA, uidB)` in `lib/models/`; gli uid di Firebase Auth non contengono `_`.
Sostituisce l'abbozzo `richiesteContatto` di modello-dati §5.

| Campo | Tipo | Note |
|---|---|---|
| `membri` | array di 2 string | I due uid **ordinati**; `membri[0] + '_' + membri[1] == idCoppia`; immutabile |
| `mittente` | string | Chi ha inviato la richiesta in corso (o l'ultima); uno dei `membri` |
| `destinatario` | string | L'altro membro |
| `saluto` | string | 0–200 caratteri, senza email, link o 6+ cifre consecutive (stessa funzione `contenutoVietato` di profilo.md RP38); `''` quando la relazione è `chiusa` |
| `stato` | string | `inAttesa`, `accettata`, `chiusa` |
| `creataIl` | timestamp | Ora del server dell'ultima T1/T5 |
| `aggiornataIl` | timestamp | Ora del server a ogni transizione |
| `chiusaDa` | string o null | Chi ha chiuso (T3/T4 o blocco); `null` se non `chiusa` |
| `chiusaIl` | timestamp o null | Ora del server della chiusura; `null` se non `chiusa` |

Nessun campo motivo, nessun campo letto/non letto, nessuna posizione. I documenti non si
cancellano dal client (la pulizia all'eliminazione dell'account è di M6).

Query previste (tutte dal telefono, in tempo reale):
| Uso | Query | Indice |
|---|---|---|
| Richieste ricevute | `destinatario == me`, `stato == 'inAttesa'`, `orderBy creataIl desc` | composto (destinatario, stato, creataIl) |
| Richieste inviate | `mittente == me`, `stato == 'inAttesa'`, `orderBy creataIl desc` | composto (mittente, stato, creataIl) |
| Contatti | `membri array-contains me`, `stato == 'accettata'` | composto (membri, stato) |
| Relazione con un papà (scheda) | `get` di `contatti/{idCoppia}` (anche se assente) | — |

L'emulatore **non** segnala gli indici mancanti: lo sviluppatore li scrive in
`firestore.indexes.json` e il tester li prova sul progetto reale con P2.4-R2.

### 5.2 Campi privati aggiunti a `utenti/{uid}` (limite giornaliero)
| Campo | Tipo | Note |
|---|---|---|
| `richiesteGiorno` | timestamp | Facoltativo (assente = nessuna richiesta). Sempre la mezzanotte UTC del giorno (`request.time.date()` nelle regole) |
| `richiesteNelGiorno` | int | Facoltativo; 1–20. Numero di T1/T5 fatte in quel giorno |

Ogni T1/T5 è un **batch** che scrive anche `utenti/{me}`: se `richiesteGiorno` è oggi,
`richiesteNelGiorno` aumenta di 1 (e non può superare 20); altrimenti `richiesteGiorno` diventa
oggi e `richiesteNelGiorno` = 1. Insieme ad `aggiornatoIl == request.time` come ogni scrittura di
`utenti`. Il contatore non è leggibile da altri (è in `utenti`). La lista dei campi ammessi di
`utenti` diventa `campiUtente() + ['cittaManuale', 'raggioKm', 'richiesteGiorno',
'richiesteNelGiorno']`.

### 5.3 Profili letti
`profili/{uid}` dei papà mostrati in richieste e contatti (una lettura `get` per papà,
condivisa con la scheda). La regola di `get` cambia come in §10 (contatti e richieste vedono
anche un profilo nascosto; i bloccati non si vedono mai).

## 6. Servizi e provider (contratto per il designer)

Indicativi, lo sviluppatore sceglie i nomi definitivi e li elenca nella consegna:
- `RepositoryContatti`: `ascoltaRelazione(uidAltro)`, `ascoltaRicevute()`, `ascoltaInviate()`,
  `ascoltaContatti()`, `chiedi(uidAltro, saluto)`, `accetta(uidAltro)`, `rifiuta(uidAltro)`,
  `ritira(uidAltro)`, `rimuovi(uidAltro)`; errori tradotti in codici (`EccezioneContatti`:
  `nessunaRete`, `limiteGiornaliero`, `nonDisponibile`, `attesaInCorso`, `sconosciuto`).
- `relazioneProvider(uid)` → stato di §2 con eventuale data di riapertura; `richiesteRicevuteProvider`,
  `richiesteInviateProvider`, `contattiProvider` (già filtrati con `uidEsclusi`,
  [sicurezza.md](sicurezza.md) §5.3), `numeroRichiesteRicevuteProvider` (per il numero sulla barra).
- Funzione pura `puoRiaprire(documento, me, ora)` → `(bool, DateTime? dal)` con le soglie di §4.3,
  usata dalla scheda per lo stato "In attesa di riaprire" (le regole restano l'autorità).

## 7. Costanti (sviluppatore, un solo file `costanti_contatti.dart`)
`salutoMassimo = 200`, `attesaRiaperturaChiHaChiuso = 24 h`, `attesaRiaperturaAltro = 30 giorni`,
`richiesteMassimeAlGiorno = 20`, `ricevuteInAnteprima = 3`. Gli stessi numeri nelle regole, con il
commento "se ne cambi uno, cambialo in entrambi i posti" come per profilo e vicini.

## 8. Errori, stati vuoti e casi limite

| Situazione | Comportamento / messaggio (contenuto vincolante) |
|---|---|
| Nessuna rete all'invio di una richiesta, accettazione, rifiuto, ritiro o rimozione | Il pulsante torna attivo, snackbar "Nessuna connessione. Riprova." Nessuna scrittura in coda: le azioni sui contatti si fanno solo online (la scrittura si annulla se non conferma entro 10 s) |
| 21ª richiesta nel giorno (regola rifiuta) | "Hai inviato molte richieste oggi. Potrai inviarne altre domani." |
| Il destinatario nel frattempo è diventato nascosto, sospeso o ha bloccato | "Non è possibile inviare la richiesta: questo profilo non è più disponibile." La scheda passa a "non disponibile" (papa-vicini §3.2) |
| Richiesta incrociata: A invia mentre B sta inviando ad A | Una delle due scritture fallisce perché il documento esiste già; chi perde vede la scheda passare a "Ricevuta" con "Luca ti ha appena chiesto il contatto." |
| Accettazione di una richiesta già ritirata | "Questa richiesta non è più valida." e la richiesta sparisce |
| Riapertura prima del tempo (orologio del telefono avanti) | La regola rifiuta; "Potrai inviare una nuova richiesta dal 2 gennaio." con la data calcolata da `chiusaIl` |
| Saluto con email, link o 6+ cifre | Errore sotto il campo: "Niente email, link o numeri di telefono nel saluto." e invio non attivo (validatore puro uguale alla regola) |
| Saluto oltre 200 caratteri | Il campo non accetta altri caratteri; contatore in rosso a 200 |
| Proprio profilo nascosto | Avviso di §3.1 con "Rendilo visibile" |
| Proprio profilo sospeso | Nessuna azione di contatto; banner di [sicurezza.md](sicurezza.md) §3.6 |
| Contatto che nasconde il profilo | Resta nei contatti con nome e foto (§4.5) |
| Contatto sospeso o con account eliminato | La riga mostra "Profilo non disponibile" senza foto e solo "Rimuovi contatto" |
| Molte richieste ricevute | Elenco completo in `/contatti` (nessuna paginazione nell'MVP: al massimo qualche decina per persona); Messaggi ne mostra 3 |
| Doppio tocco su Accetta / Rifiuta / Invia | Una sola scrittura (pulsante disattivato durante l'operazione) |
| Errore inatteso o `permission-denied` non previsto | "Qualcosa è andato storto. Riprova." (nel log solo il tipo di errore, nessun uid) |
| Lettore di schermo | La scheda di una richiesta si legge "Richiesta di contatto da Luca, Milano Brera. Saluto: …" con le azioni Accetta e Rifiuta |

## 9. Privacy e sicurezza

- **Cosa vede l'altro:** nome, foto, città e quartiere, livello e saluto; mai email, posizione,
  geohash, distanza numerica né dati privati. Nessun dato sui figli oltre a quelli già pubblici
  del profilo; il segnaposto del saluto **non** invita a scrivere nomi dei figli.
- **Il saluto arriva a uno sconosciuto:** per questo niente email, link o numeri lunghi (stessa
  regola del profilo), lunghezza breve e niente allegati. Dopo l'accettazione ci si scrive in chat.
- **Rifiuto senza motivo:** nessun campo motivo, nessun avviso al mittente; il mittente vede
  solo che non può chiedere di nuovo fino a una data.
- **Niente insistenza:** attesa di 30 giorni per chi è stato rifiutato o rimosso; limite di 20
  richieste al giorno contro gli invii a tappeto; il blocco ([sicurezza.md](sicurezza.md)) chiude
  tutto e impedisce nuove richieste.
- **Elenco dei contatti privato:** nessuno vede i contatti di un altro; le regole consentono di
  leggere solo i documenti di cui si è membri (RC18, RC19).
- **Minimizzazione:** il saluto si svuota alla chiusura; il contatore giornaliero è un giorno e
  un numero; nessuno storico di richieste oltre all'ultimo stato della coppia.
- **Log:** nei log nessun uid altrui, nessun saluto.
- **GDPR:** nuovo trattamento (relazioni di contatto e saluti) da aggiungere all'informativa
  ([sicurezza.md](sicurezza.md) §8.3, versione unica per M3–M4).

## 10. Regole Firestore attese

Restano valide R1–R16, RP1–RP39 (con RP23 aggiornata da M2 e da §5.2), RV1–RV15. "Verificato"
= token con `email_verified == true`. "Profilo disponibile" = `completo == true`,
`visibile == true`, `sospeso == false`. A, B, C verificati con profilo disponibile salvo
indicazione. Ogni riga è un caso di test sull'emulatore (P3.3); per i casi con date passate il
tester prepara i documenti con l'accesso amministrativo dell'emulatore.

| # | Caso | Esito atteso |
|---|---|---|
| RC1 | A crea `contatti/{A_B}` (id ordinato) con T1 valida, saluto `''` o di 200 caratteri, e il batch con il contatore in `utenti/A` | Consentito |
| RC2 | Come RC1 con id non ordinato, `membri` non ordinati o diversi dall'id, `mittente != A`, `destinatario` non nei membri, o A in entrambi i ruoli | Negato |
| RC3 | Come RC1 verso B nascosto, sospeso, incompleto o senza profilo | Negato |
| RC4 | Come RC1 con A nascosto, sospeso o senza profilo, oppure A non verificato o non autenticato | Negato |
| RC5 | Come RC1 con saluto di 201 caratteri, con `@`, `http`, `www` o 6 cifre consecutive, o non stringa | Negato |
| RC6 | Come RC1 con un campo in più (es. `motivo`) o senza un campo, `creataIl != request.time`, `chiusaDa` non nullo | Negato |
| RC7 | Con `contatti/{A_B}` già `inAttesa` o `accettata`, A o B lo ricreano/sovrascrivono come nuova richiesta | Negato |
| RC8 | Come RC1 con un blocco `A_B` o `B_A` esistente | Negato |
| RC9 | B (destinatario) porta la richiesta da `inAttesa` ad `accettata` cambiando solo `stato` e `aggiornataIl` | Consentito |
| RC10 | A (mittente) o C accettano; B accetta cambiando anche `saluto`, `mittente` o `creataIl`; B accetta con un blocco esistente o con profilo sospeso | Negato |
| RC11 | B rifiuta o A ritira (`chiusa`, `chiusaDa` = sé, `chiusaIl == request.time`, `saluto ''`); A o B rimuovono un contatto `accettata` allo stesso modo | Consentito |
| RC12 | Chiusura da C; `chiusaDa` diverso da chi scrive; `chiusaIl` diverso dall'ora del server; saluto non svuotato | Negato |
| RC13 | Transizioni non previste: `accettata` → `inAttesa`, `chiusa` → `accettata`, `inAttesa` → `inAttesa` con altro saluto | Negato |
| RC14 | Qualsiasi utente cancella `contatti/{A_B}` | Negato |
| RC15 | Riapertura T5: `chiusaDa == A`, `chiusaIl` 25 ore fa, A riapre → consentito; 23 ore fa → negato. B (l'altro) riapre con `chiusaIl` 31 giorni fa → consentito; 29 giorni fa → negato | Come indicato |
| RC16 | Limite giornaliero: con `richiesteGiorno` = oggi e `richiesteNelGiorno` 19, T1 con contatore a 20 → consentito; con 20, qualsiasi T1/T5 → negato; con `richiesteGiorno` = ieri e 20, T1 con contatore a 1 e giorno = oggi → consentito; T1 senza aggiornare il contatore nello stesso batch → negato | Come indicato |
| RC17 | A aggiorna `utenti/A` portando `richiesteNelGiorno` da 15 a 3 nello stesso giorno, a 21, a 0, a `"5"`, o `richiesteGiorno` diverso dalla mezzanotte UTC di oggi | Negato |
| RC18 | A e B leggono con `get` `contatti/{A_B}`; A esegue le query di §5.1 sulle proprie richieste e contatti | Consentito |
| RC19 | C legge con `get` `contatti/{A_B}`; A esegue una query su `contatti` senza filtro sul proprio uid (es. solo `stato == 'accettata'`) | Negato |
| RC20 | A legge con `get` `contatti/{A_C}` inesistente | Consentito (documento assente) |
| RC21 | B legge `profili/A` con A **nascosto**: con `contatti/{A_B}` `accettata` o `inAttesa` → consentito; con `chiusa` o assente → negato; C legge `profili/A` nascosto → negato | Come indicato |
| RC22 | B legge `profili/A` con A **sospeso** anche se contatto accettato | Negato |

Note per lo sviluppatore:
- Calcolo dell'id della coppia nelle regole: `a < b ? a + '_' + b : b + '_' + a` (confronto tra
  stringhe); prima di `get()` di un documento che può non esistere usare `exists()`.
- I controlli su `utenti/{me}` nel batch si fanno con `getAfter()` confrontato con `get()`.
- Rispettare il limite di accessi a documenti nelle regole (10 per operazione, 20 per batch):
  T1 ne usa circa 6 (due profili, due blocchi, `utenti` prima e dopo).

## 11. Criteri di accettazione

Metodo: **E** emulatore (Auth + Firestore, anche via REST), **W** unit/widget test con
repository finto o emulatore, **C** controllo del codice.

### 11.1 Dati di prova
Lo sviluppatore fornisce `tool/dati_prova_contatti.dart` (idempotente, come quello dei vicini),
con password `Password1`: **A** Marco (`u0nd9`), **B** Luca (`u0ndd`), **C** Giorgio (`u0ndc`),
**H** Hugo nascosto, **S** Sandro sospeso, tutti verificati e con profilo completo; più le
relazioni di partenza: A↔C `accettata`, C→B `inAttesa` con saluto "Ciao Luca, anche io ho due
bimbi piccoli.", e una coppia B↔H `chiusa` da H 2 giorni fa.

### 11.2 Criteri
**Richiesta** (roadmap M3, criterio 1)
- CC1 (E+W) A apre la scheda di B, invia una richiesta con saluto "Ciao!": in `contatti/{A_B}`
  ci sono `stato inAttesa`, `mittente A`, `destinatario B`, `saluto "Ciao!"`; la scheda mostra
  "Richiesta inviata" e la richiesta compare in "Inviate" di A e in "Ricevute" di B.
- CC2 (E+W) Con la richiesta in attesa, né A né B vedono "Chiedi il contatto" nella scheda
  dell'altro; una seconda scrittura T1 da A o da B è negata dalle regole (RC7).
- CC3 (W) Saluto vuoto: la richiesta parte; saluto con "mario@x.it", "www.x.it" o "3331234567":
  errore sotto il campo e invio non attivo; il contatore si ferma a 200.
- CC4 (W) Con il proprio profilo nascosto, "Chiedi il contatto" apre l'avviso con "Rendilo
  visibile"; nessuna scrittura parte.
- CC5 (E) Dopo 20 richieste in un giorno la 21ª è rifiutata e l'app mostra "Hai inviato molte
  richieste oggi. Potrai inviarne altre domani."

**Risposta** (roadmap M3, criterio 2)
- CC6 (E+W) B accetta da Messaggi: il documento è `accettata`; A e B si trovano a vicenda nella
  sezione Contatti di `/contatti`; la scheda di A per B mostra "Scrivi a Luca" (M4) senza
  ricaricare (ascolto in tempo reale).
- CC7 (E+W) B rifiuta: il documento è `chiusa` con `chiusaDa B` e saluto vuoto; nell'app di A la
  richiesta sparisce da "Inviate" e la scheda di B mostra "Potrai inviare una nuova richiesta dal
  <data a 30 giorni>"; nessun testo nell'app di A contiene "rifiut" né un motivo (C sui testi).
- CC8 (E+W) A ritira una richiesta: sparisce dalle Ricevute di B; per A la scheda mostra la data
  a 24 ore; dopo 24 ore (orologio simulato) torna "Chiedi il contatto".
- CC9 (W) La funzione `puoRiaprire` dà: chi ha chiuso a 23 h no, a 24 h sì; l'altro a 29 giorni
  no, a 30 giorni sì.

**Elenchi e rimozione**
- CC10 (W) `/contatti` mostra le tre sezioni con i dati di §11.1 (per B: ricevuta da C; per A:
  contatto C), in tempo reale, con lo stato vuoto quando non c'è nulla; i contatti sono in
  ordine alfabetico.
- CC11 (E+W) A rimuove C dopo la conferma: il documento è `chiusa` con `chiusaDa A`; C sparisce
  dai contatti di entrambi; C non riceve alcun avviso.
- CC12 (W) Messaggi mostra al massimo 3 richieste ricevute con "Vedi tutte" che apre `/contatti`.
- CC13 (E+W) H (nascosto) resta visibile a un suo contatto accettato in `/contatti` e nella
  scheda; non è visibile a un papà senza relazione (RC21).

**Sicurezza delle regole**
- CC14 (E) Le regole RC1–RC22 danno l'esito atteso; R1–R16, RP1–RP39, RV1–RV15 restano verdi.
- CC15 (C) Il documento `contatti` non ha campi diversi da quelli di §5.1 e il codice non scrive
  mai un motivo di rifiuto; nei log dei contatti non compaiono uid altrui né saluti.

**Stati ed errori**
- CC16 (W) Sono presenti, con i testi di §8: nessuna rete, limite giornaliero, profilo non più
  disponibile, richiesta incrociata, richiesta non più valida, errore generico, stato vuoto di
  `/contatti`; in chiaro e scuro, a 360 dp e con testo al 200% senza overflow.
- CC17 (W) La barra di navigazione ha le voci "Papà vicini", "Messaggi", "Profilo" (nessuna
  voce Eventi né voci disattivate) e "Messaggi" mostra il numero delle richieste ricevute in
  attesa (più i non letti di M4).

## 12. Suddivisione dei compiti
Dettaglio dei passi, prerequisiti e modello consigliato in
[consegne/M3-M4-contatti-chat.md](../consegne/M3-M4-contatti-chat.md).

| Agente | Compiti |
|---|---|
| sviluppatore | Modello `RelazioneContatto`, `idCoppia`, `puoRiaprire`, costanti; `RepositoryContatti` con batch del contatore; provider di §6; regole RC1–RC22 e campi di §5.2 in `utenti`; indici di §5.1; dati di prova §11.1; percorsi `/messaggi`, `/contatti` in `Percorsi`; capitolo nel manuale; test unitari di CC9 e del repository con finto |
| designer | Barra di navigazione; area azioni e menu ⋯ della scheda; foglio "Chiedi il contatto"; richieste in Messaggi; `/contatti`; dialoghi di ritiro e rimozione; testi di §3 e §8 in `lib/core/testi/`; `Key` stabili; chiaro/scuro, 360 dp, lettore di schermo |
| tester | Test delle regole RC1–RC22 in `test/regole/`; verifica completa CC1–CC17 e regressione di M2 |
| project-manager | Chiusura di M3 insieme a M4 |

## 13. Scelte prese in vece di Bruno da rivedere

1. **Un documento per coppia con tre stati e niente cancellazioni** (`contatti/{idCoppia}`),
   invece della richiesta cancellata al rifiuto prevista dall'abbozzo: senza una traccia della
   chiusura non si potrebbe impedire il reinvio immediato.
2. **Saluto facoltativo** (0–200 caratteri). Alternativa: obbligatorio, che filtra gli invii a
   tappeto ma aggiunge attrito alla prima richiesta.
3. **Attese di 24 ore (chi ha chiuso) e 30 giorni (l'altro)**. Alternativa: rifiuto definitivo
   (solo chi ha rifiutato potrebbe poi chiedere il contatto).
4. **Limite di 20 nuove richieste al giorno** con contatore privato in `utenti`.
5. **Profilo nascosto**: non può chiedere contatti; resta visibile a contatti e richieste in
   attesa (risposta alla domanda 3 di profilo.md §10).
6. **Chi riceve un rifiuto vede solo la data da cui potrà riprovare**, senza la parola
   "rifiutata". Alternativa: lasciare per sempre "Richiesta inviata" (rifiuto silenzioso), non
   realizzabile in modo onesto perché lo stato del documento è leggibile da entrambi.
