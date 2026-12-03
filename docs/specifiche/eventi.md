# Specifica — Eventi e chat dell'evento

Passo P5.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M5 · Autore: project-manager
(in vece di Bruno per le scelte di prodotto, vedi DECISIONI).
Prerequisiti: [citta-ricerca.md](citta-ricerca.md) (barra della città, luogo attivo),
[chat.md](chat.md) §6 (motore riusabile), [sicurezza.md](sicurezza.md) §4.2 (blocchi negli
eventi), [contatti.md](contatti.md) (contatore giornaliero), [modello-dati.md](modello-dati.md).

> **Richiesta di Bruno (2026-12-03):** "non vedo come creare un evento". Gli eventi sono M5: questa
> specifica li definisce, con un pulsante "Crea evento" ben visibile nella sezione Eventi.

## 1. Obiettivo e storie utente

Portare i papà dal contatto all'incontro dal vivo: un papà propone un'uscita in un luogo pubblico
(parco, ludoteca, bar, piscina), gli altri della zona la trovano, partecipano e si organizzano
nella chat dell'evento.

- Come papà voglio creare un evento in pochi passi **per** proporre un'uscita sabato al parco.
- Come papà voglio vedere gli eventi della città che ho scelto nella barra, filtrati per
  "questa settimana", "weekend", "gratis", con o senza bambini, **per** trovare in fretta
  qualcosa che vada bene per me e per i miei figli.
- Come papà voglio partecipare con un tocco e ritirarmi se cambio idea **per** non sentirmi
  vincolato.
- Come partecipante voglio una chat con gli altri partecipanti **per** accordarmi sui dettagli.
- Come organizzatore voglio modificare o annullare il mio evento **per** gestire gli imprevisti.
- Come papà voglio essere sicuro che nessuno scopra dove abito e che dei miei figli si sappia
  solo la fascia d'età **per** partecipare tranquillo.
- Come papà voglio segnalare un evento sospetto **per** proteggere gli altri.

### 1.1 Spunti da app simili (studiati, non copiati)
- **WeMeet (WeRoad)**: eventi della città scelta nella schermata "Scopri" con filtri per periodo,
  distanza, prezzo e tipo; creazione riservata a creatori di eventi.
- **Meetup**: creazione guidata in passi (titolo e descrizione, data e ora, luogo, dettagli),
  elenco dei partecipanti, numero massimo con chiusura quando è pieno, commenti/chat dell'evento.
- **Eventbrite**: card con data in evidenza, luogo e prezzo; filtri "questo weekend", "gratis".

Cosa prendiamo: creazione in passi brevi con riepilogo finale; filtri rapidi di periodo e prezzo;
posti limitati. Cosa cambiamo per POPI: chiunque con un profilo completo può creare (non solo
"creatori"), sempre gratis per l'app, luogo **obbligatoriamente pubblico**, nessuna foto (per non
avere foto di bambini), elenco dei partecipanti visibile solo a chi partecipa.

## 2. Perimetro

| Funzionalità | In M5 | Note |
|---|---|---|
| Sezione "Eventi" nella barra in basso, con barra della città | Sì | Tra "Papà vicini" e "Messaggi" |
| Crea evento in 5 passi | Sì | §3.3 |
| Modifica e annulla (solo l'organizzatore) | Sì | §3.6 |
| Elenco per vicinanza (25 km dal luogo attivo) con filtri | Sì | §3.1, §4 |
| Mappa degli eventi (`flutter_map`) | Sì | §3.2 |
| Dettaglio, partecipa, ritirati, evento completo | Sì | §3.4, §3.5 |
| "I miei eventi" (partecipo, organizzo, passati) | Sì | §3.7 |
| Chat dell'evento (motore di M4) | Sì | §3.8, §5.4 |
| Blocchi e segnalazione dell'evento | Sì | §7 |
| Foto dell'evento | **No** | Scelta di privacy (§7.3); icona per tipo di evento |
| Eventi ricorrenti, inviti diretti, eventi privati | No | Post-MVP |
| Notifiche (nuovo partecipante, modifiche, messaggi) | No | M6 |
| Presenze, valutazioni dopo l'evento, livello Affidabile | **No, rinviati a M5b** | Richiedono Cloud Functions (Blaze), vedi §12 |
| Eventi a pagamento gestiti dall'app | No | Solo l'indicazione "gratis" o una nota sul costo |

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §9 sono vincolanti nel contenuto.

### 3.1 Eventi (`/eventi`, voce della barra in basso)
- In alto: titolo "Eventi" e la **barra della città** di [citta-ricerca.md](citta-ricerca.md) §3.1
  (stesso luogo attivo di Papà vicini).
- **Pulsante "Crea evento"** sempre visibile: pulsante flottante esteso in basso a destra con
  icona "+" e testo "Crea evento" (non solo l'icona), sopra la barra in basso. Non scompare
  scorrendo.
- Due schede: "**Vicino**" (predefinita) e "**I miei**" (§3.7).
- Filtri rapidi come chip in una riga scorrevole: "Tutti" / "Questa settimana" / "Weekend"
  (scelta singola), "Gratis" (sì/no), "Con bambini" / "Solo papà" (scelta singola facoltativa).
  Definizioni in §4.3.
- Interruttore "Elenco | Mappa" (§3.2).
- **Card evento** (ordine per data di inizio, il più vicino nel tempo prima):
  - data e ora in evidenza: "Sab 14 dic · 10:00";
  - titolo (al massimo 2 righe);
  - nome del luogo · comune ("Parco Sempione · Milano") e distanza dal luogo attivo arrotondata
    al km ("a circa 3 km"; sotto 1 km: "a meno di 1 km");
  - chip: "Con bambini · 3–5, 6–10" oppure "Solo papà"; "Gratis" se gratuito;
  - posti: "4 posti liberi" / "Ultimo posto" / "Completo";
  - etichetta "Cambiato" se data o luogo sono cambiati da quando partecipo (§3.6);
  - nessun nome di partecipante, nessuna foto.
- Tocco → dettaglio `/evento/:id`.
- Caricamento progressivo (20 per pagina), trascinamento per aggiornare, niente tempo reale
  nell'elenco (come Papà vicini).
- Elenco vuoto: "Ancora nessun evento entro 25 km da [luogo]. Proponine uno tu!" + "Crea evento".

### 3.2 Mappa
- `flutter_map` centrata sul luogo attivo, con zoom che comprende 25 km; un segnaposto per evento
  della pagina caricata (gli stessi dell'elenco, stessi filtri). Tocco su un segnaposto → card
  compatta in basso → dettaglio.
- **Nessun segnaposto per l'utente** e nessun punto "sei qui": il luogo attivo è indicato solo dal
  nome nella barra. Nessun papà è mai sulla mappa.
- Attribuzione delle tile sempre visibile (licenza OpenStreetMap o del fornitore scelto).

### 3.3 Crea evento (`/eventi/nuovo`) — 5 passi
Barra di avanzamento "Passo 2 di 5", "Indietro" e "Avanti" (attivo solo con il passo valido). Uscendo
con dati inseriti: "Vuoi uscire? L'evento non verrà salvato." (Esci / Resta). La bozza resta in
memoria finché il flusso è aperto (nessun salvataggio a metà sul server).

**Prerequisiti**: profilo completo, visibile e non sospeso. Se il profilo è nascosto: "Per creare
un evento il tuo profilo deve essere visibile: gli altri devono sapere chi organizza." +
"Rendi visibile" (→ Modifica profilo). Non serve la zona di casa.

1. **Cosa**
   - Titolo: 5–80 caratteri. Esempio nel suggerimento: "Calcetto e merenda al parco".
   - Descrizione: 10–1000 caratteri, con contatore. Testo di aiuto: "Racconta cosa farete. Non
     scrivere nomi o dettagli dei bambini."
   - Tipo: "**Con bambini**" / "**Solo papà**" (obbligatorio, nessun predefinito).
   - Se "Con bambini": "Per che età?" etichette delle fasce di profilo.md §5.4 (scelta multipla,
     facoltativa; nessuna = "tutte le età").
2. **Quando**
   - Data (calendario), ora di inizio (passi di 15 minuti), durata: "1 ora", "2 ore", "3 ore",
     "Mezza giornata (4 ore)", "Altro" (da 30 minuti a 12 ore, passi di 30 minuti).
   - Inizio almeno **1 ora** dopo adesso e al massimo **90 giorni** dopo. Errore in linea: "Scegli
     un orario tra un'ora e 90 giorni da adesso."
3. **Dove** — luogo pubblico
   - Mappa (`flutter_map`) centrata sul luogo attivo, con un segnaposto da spostare toccando la
     mappa.
   - Campo "Cerca un indirizzo o un luogo" → al tocco su "Cerca" (non a ogni lettera) fino a 5
     risultati dalla geocodifica della piattaforma, solo in Italia (§4.4). Scelto un risultato,
     la mappa si centra e il segnaposto si sposta lì.
   - Dopo ogni spostamento del segnaposto, l'indirizzo si propone con la geocodifica inversa della
     piattaforma; resta modificabile.
   - **Nome del luogo** (obbligatorio, 2–80): "Es. Parco Sempione, ingresso Arco della Pace".
   - **Indirizzo** (facoltativo, 0–150).
   - **Casella obbligatoria**: "Confermo che è un luogo pubblico (parco, piazza, bar, ludoteca...)
     e non l'abitazione di qualcuno." Senza spunta "Avanti" resta disattivato.
   - Avviso fisso: "Per la sicurezza di tutti, gli eventi si fanno solo in luoghi pubblici."
4. **Partecipanti e costi**
   - "Quanti papà al massimo, te compreso?" da 2 a 30, predefinito 8.
   - "Costo": "Gratis" (predefinito) / "Ognuno paga qualcosa" con nota facoltativa 0–80 caratteri
     ("Es. ingresso in piscina 5 €").
5. **Riepilogo**
   - La card come apparirà nell'elenco e il dettaglio completo, con "Modifica" accanto a ogni
     sezione (torna a quel passo).
   - Pulsante "**Pubblica evento**": disattivato con indicatore durante l'operazione; scrive il batch
     di §5.5 (T1). Riuscito → dettaglio dell'evento con "Evento pubblicato." e il pulsante "Apri la
     chat dell'evento".
- Testi (titolo, descrizione, nome del luogo, indirizzo, nota sul costo): vietati email, link e
  sequenze di 6 o più cifre (stessa funzione `contenutoVietato` del profilo), così i contatti
  passano dalla chat dell'app.

### 3.4 Dettaglio dell'evento (`/evento/:id`)
- Tipo (icona "con bambini" o "solo papà"), titolo, stato ("Annullato" in evidenza se annullato,
  con il motivo se c'è).
- Organizzatore: foto, nome, chip del livello; tocco → `/papa/:uid`. Se il profilo non è leggibile
  (nascosto, sospeso): "Organizzatore non disponibile" e Partecipa disattivato.
- Data, ora di inizio e fine ("Sab 14 dic, 10:00–12:00").
- Luogo: nome, indirizzo, comune, distanza dal luogo attivo; mappa piccola non interattiva con
  il segnaposto; "Apri in Mappe" (apre l'app di mappe del telefono con le coordinate del luogo
  pubblico).
- "Con bambini · 3–5, 6–10" / "Solo papà"; "Gratis" o la nota sul costo.
- Posti: "5 di 8 partecipanti".
- Descrizione.
- **Partecipanti**: se partecipo (o organizzo), elenco con foto, nome e chip (organizzatore per
  primo con l'etichetta "Organizza"); altrimenti "Partecipa per vedere chi viene."
- Se data o luogo sono cambiati dopo la mia iscrizione: banner "Data o luogo sono cambiati il
  [data]. Controlla i dettagli." (§3.6).
- Azioni (una principale in basso):
  - non partecipo, evento attivo, posti liberi → "**Partecipa**" (§3.5);
  - non partecipo, evento completo → "Evento completo" (disattivato);
  - partecipo → "**Apri la chat**" e, nel menu o come pulsante secondario, "Non vengo più";
  - organizzo → "Apri la chat", "Modifica", "Annulla evento";
  - evento iniziato o finito → nessuna partecipazione né ritiro ("Evento in corso" / "Evento
    concluso"); la chat resta come in §3.8.
- Menu "⋯": "Segnala evento" (non per l'organizzatore), "Blocca [organizzatore]" (flusso di
  sicurezza.md §3.1).

### 3.5 Partecipa e ritirati
- "Partecipa" → foglio di conferma breve con data, luogo e "Ricorda: è un incontro in un luogo
  pubblico; se qualcosa non va puoi segnalarlo." → "Partecipo". Transazione T2 (§5.5). Riuscito:
  "Ci sei! Trovi gli altri nella chat dell'evento." e il pulsante diventa "Apri la chat".
- Se nel frattempo l'evento si è riempito: "Ci dispiace, l'ultimo posto è appena stato preso."
  e il dettaglio si aggiorna su "Evento completo".
- "Non vengo più" → conferma "Ti ritiri dall'evento? Non potrai più leggere la chat." → T3.
  Possibile fino all'inizio. Il posto si libera.
- L'organizzatore non può ritirarsi: può solo annullare.

### 3.6 Modifica e annulla (solo l'organizzatore)
- **Modifica** (`/evento/:id/modifica`): lo stesso modulo in passi, precompilato, possibile fino
  all'inizio. Si possono cambiare tutti i campi; il massimo dei partecipanti non può scendere
  sotto il numero attuale ("Ci sono già 6 partecipanti: il minimo è 6."). Se cambiano data, ora,
  durata o luogo, l'evento registra `cambioImportanteIl` e i partecipanti vedono il banner e
  l'etichetta "Cambiato" (senza notifiche fino a M6); la conferma all'organizzatore dice
  "I partecipanti vedranno che data o luogo sono cambiati. Scrivilo anche nella chat."
- **Annulla evento**: conferma con motivo facoltativo (0–200 caratteri) "L'evento verrà annullato
  per tutti. Non si può tornare indietro." Possibile fino alla fine dell'evento. L'evento resta
  visibile ai partecipanti come "Annullato" in "I miei" per 7 giorni dalla fine prevista; esce
  dall'elenco "Vicino". La chat diventa di sola lettura.
- Un evento non si cancella dal client (resta per le segnalazioni; pulizia in M6).

### 3.7 I miei eventi (scheda "I miei")
- Sezioni: "**Organizzo**", "**Partecipo**" (futuri, per data), "**Passati e annullati**" (degli
  ultimi 30 giorni, i più recenti prima).
- Stessa card di §3.1. Vuoto: "Non hai ancora eventi in programma." + "Cerca eventi" (va a
  "Vicino") e "Crea evento".

### 3.8 Chat dell'evento (`/chat/evento_{id}`)
- Stessa schermata e stessi widget della chat 1:1 (chat.md), con: intestazione con titolo
  dell'evento e data (tocco → dettaglio), **nome dell'autore** sopra ogni gruppo di bolle degli
  altri, nessuna azione di contatto.
- Possono leggere e scrivere solo i partecipanti (organizzatore compreso). Chi si ritira o viene
  tolto perde subito la lettura.
- Scrittura consentita fino a **7 giorni dopo la fine**; poi, e subito se l'evento è annullato,
  sola lettura con la riga "La chat è chiusa." in basso.
- Nell'elenco **Messaggi** le chat degli eventi compaiono insieme alle conversazioni 1:1, con
  l'icona dell'evento, il titolo e un **pallino** "nuovi messaggi" (non un numero: §5.4). Nel
  numero della barra in basso ogni chat di evento con il pallino conta 1.
- Messaggi di un papà bloccato (in entrambe le direzioni) in un evento di un terzo: non mostrati
  (filtro sul telefono, sicurezza.md §4.2); al loro posto nulla.
- Segnala messaggio: come in M4 (tipo `messaggio` con `chatId = evento_{id}`).

## 4. Ricerca degli eventi

### 4.1 Punto di partenza e raggio
- Punto di partenza: il centro del **luogo attivo** (citta-ricerca.md §4.1). Senza luogo attivo,
  la scheda "Vicino" mostra lo stato "Dove vuoi cercare eventi?" (citta-ricerca.md §3.3).
- Raggio **fisso di 25 km** (nessun selettore: per un'uscita si accettano distanze maggiori che
  per conoscere un vicino, e la scelta in più non serve all'MVP).
- La distanza mostrata è tra il punto di partenza e il luogo dell'evento (haversine, raggio
  terrestre 6371,0 km), calcolata sul telefono.

### 4.2 Query
- Ogni evento salva `geohash4` (4 caratteri del luogo; cella di circa 20 × 28 km a 45°).
- Celle: tutte quelle di 4 caratteri il cui rettangolo dista al più 25 km dal punto di partenza
  (stesso metodo di papa-vicini.md §4.2, precisione 4); al massimo 30 (limite di `in`; alle
  latitudini italiane sono al più 16). Esempio di riferimento: dal centro della cella `u0nd9`
  (45.461426, 9.206543) sono 8: `u0n3`, `u0n6`, `u0n7`, `u0n9`, `u0nd`, `u0ne`, `u0nf`, `u0ng`.
- Query: `eventi where geohash4 in [celle] and stato == 'attivo' and inizio >= da and inizio < a
  [and gratuito == true] [and conBambini == true|false] orderBy inizio, __name__ limit 20`, con
  `startAfter` per le pagine successive.
- Sul telefono si scartano: eventi oltre 25 km, eventi di organizzatori in `uidEsclusi`
  (sicurezza.md §5.3), eventi già iniziati.
- Nessun ascoltatore in tempo reale nell'elenco; il dettaglio invece **ascolta** il documento
  dell'evento (posti, stato, modifiche).

### 4.3 Filtri (fuso orario del telefono, Europe/Rome per i test)
| Filtro | `da` | `a` |
|---|---|---|
| Tutti | adesso | adesso + 90 giorni |
| Questa settimana | adesso | lunedì successivo alle 00:00 |
| Weekend | max(adesso, sabato 00:00 di questa settimana) | lunedì successivo alle 00:00 (di domenica: il weekend in corso) |
- "Gratis": `gratuito == true`. "Con bambini": `conBambini == true`; "Solo papà": `conBambini ==
  false`.
- Indici composti in `firestore.indexes.json`: (`geohash4`, `stato`, `inizio`), con in più
  `gratuito`, `conBambini`, entrambi (4 indici).

### 4.4 Ricerca del luogo nella creazione
- Geocodifica della piattaforma (pacchetto `geocoding` già nel progetto: gratuita, senza chiavi),
  solo al tocco di "Cerca", risultati tenuti se `isoCountryCode == 'IT'`, al massimo 5, mostrati
  con l'indirizzo ricavato dalla geocodifica inversa.
- Il testo cercato e le coordinate del luogo scelto escono dal telefono verso il fornitore del
  sistema operativo: è un luogo pubblico scelto dall'organizzatore, non la sua posizione; va
  scritto nell'informativa.
- Nessuna lettura della posizione GPS in questo flusso: la mappa parte dal luogo attivo.

### 4.5 "I miei"
- Indice: i riepiloghi privati `utenti/{me}/conversazioni` con `tipo == 'evento'` (§5.4), che
  esistono esattamente per gli eventi a cui partecipo o che organizzo; per ognuno si legge
  `eventi/{id}` (letture una tantum, con cache). Nessuna query `collectionGroup`.

### 4.6 Costi nel piano Spark
- Elenco: 20 letture per pagina; dettaglio: 1 lettura + aggiornamenti; partecipanti: fino a 30
  letture di profili (solo per chi partecipa).
- Creazione: 6 scritture (T1). Partecipa: 3 scritture. Messaggio: 2 scritture (§5.4) + 1 lettura per
  ogni partecipante con la chat aperta.
- Ampiamente nei limiti gratuiti per la beta.

## 5. Dati

### 5.1 `eventi/{id}` (id automatico)
| Campo | Tipo | Regola |
|---|---|---|
| `organizzatore` | string | `== request.auth.uid` alla creazione, poi immutabile |
| `titolo` | string | 5–80, senza contenuto vietato |
| `descrizione` | string | 10–1000, senza contenuto vietato |
| `conBambini` | bool | |
| `fasceBambini` | list di string | 0–6 codici di profilo.md §5.4, senza ripetizioni; vuota se `conBambini == false` |
| `inizio` | timestamp | Alla creazione e a ogni cambio: tra `request.time + 1 h` e `request.time + 90 giorni` |
| `fine` | timestamp | `inizio + 30 min` ≤ `fine` ≤ `inizio + 12 h` |
| `luogoNome` | string | 2–80, senza contenuto vietato |
| `indirizzo` | string | 0–150, senza contenuto vietato |
| `comune` | string | 1–60: nome del comune del luogo (dalla geocodifica inversa o, in mancanza, comune più vicino dell'elenco di citta-ricerca.md §5) |
| `luogo` | GeoPoint | Coordinate del luogo pubblico, arrotondate a 5 decimali (~1 m) sul telefono |
| `geohash4` | string | 4 caratteri dell'alfabeto geohash, coerente con `luogo` (controllato sul telefono e dai test; le regole controllano solo il formato) |
| `luogoPubblicoConfermato` | bool | Sempre `true` |
| `maxPartecipanti` | int | 2–30 e ≥ `numeroPartecipanti` |
| `numeroPartecipanti` | int | 1 alla creazione (l'organizzatore); cambia solo di ±1 con T2/T3/T6 |
| `gratuito` | bool | |
| `notaCosto` | string | 0–80; vuota se `gratuito` |
| `stato` | string | `attivo` alla creazione; `annullato` solo dall'organizzatore; `rimosso` **solo da console** (moderazione) |
| `motivoAnnullamento` | string | 0–200; vuoto se non annullato |
| `annullatoIl` | timestamp o null | `== request.time` all'annullamento |
| `cambioImportanteIl` | timestamp o null | `== request.time` quando cambiano `inizio`, `fine` o `luogo`; altrimenti invariato |
| `creatoIl` | timestamp | `== request.time`, poi immutabile |
| `aggiornatoIl` | timestamp | `== request.time` a ogni scrittura dell'organizzatore (non con T2/T3) |

Nessun altro campo: in particolare nessuna foto, nessun dato dei partecipanti, nessuna posizione
dell'organizzatore. Sostituisce l'abbozzo di modello-dati §5 (`luogoNome`, `luogo`, `geohash`,
`adattoBambini`).

### 5.2 `eventi/{id}/partecipanti/{uid}`
| Campo | Tipo | Regola |
|---|---|---|
| `uid` | string | `== uid` del documento |
| `iscrittoIl` | timestamp | `== request.time` |

Campi `presenza`, `presenzaSegnataIl` riservati a M5b (affidabilita.md §7), non scrivibili in M5.

### 5.3 `utenti/{uid}`: contatore di creazione
`eventiGiorno` (timestamp, mezzanotte UTC) e `eventiNelGiorno` (int 1–3), con lo stesso schema di
`richiesteGiorno`/`richiesteNelGiorno` di contatti.md §5.2: **al massimo 3 eventi creati al
giorno** per utente. `campiUtente` aggiunge i due campi.

### 5.4 Chat dell'evento (ramo `evento` del motore di chat.md §6)
- `chat/evento_{id}`: `tipo: 'evento'`, `evento: id`, `ultimoMessaggio` (map o null: `{id, autore,
  testo (primi 100 caratteri), inviatoIl}`), `creataIl`. Creato nel batch T1. A differenza della
  chat diretta **non è immutabile**: un partecipante aggiorna solo `ultimoMessaggio`, nello stesso
  batch del messaggio e con lo stesso id (`getAfter`).
- `chat/evento_{id}/messaggi/{id}`: schema identico a chat.md §5.2.
- `utenti/{uid}/conversazioni/evento_{id}` (riepilogo privato): `tipo: 'evento'`, `evento`,
  `lettoFinoA` (timestamp), `creataIl`. **Scritto solo dal proprietario** (creato in T1/T2,
  aggiornato aprendo la chat, cancellato in T3).
- **Scelta tra le due opzioni di chat.md §6**: pallino "nuovi messaggi" (`ultimoMessaggio.inviatoIl
  > lettoFinoA` e autore diverso da me), non contatore per membro. Motivo: 2 scritture per
  messaggio invece di N+1, nessuna scrittura nei documenti degli altri, regole più semplici.
  Il telefono ascolta i documenti `chat/evento_{id}` degli eventi futuri o finiti da meno di 7
  giorni a cui partecipo (al massimo 20 ascolti: oltre, gli altri si leggono all'apertura di
  Messaggi).
- `RiepilogoEvento` è la strategia di riepilogo del `RepositoryChat` per il ramo evento.

### 5.5 Operazioni (batch e transazioni)
| # | Operazione | Scritture |
|---|---|---|
| T1 | Crea | `eventi/{id}` + `partecipanti/{me}` + `chat/evento_{id}` + `utenti/{me}/conversazioni/evento_{id}` + `utenti/{me}` (contatore) — batch |
| T2 | Partecipa | **Transazione**: legge `eventi/{id}`; scrive `partecipanti/{me}`, `numeroPartecipanti + 1`, il mio riepilogo |
| T3 | Ritirati | Transazione: cancella `partecipanti/{me}`, `numeroPartecipanti - 1`, cancella il mio riepilogo |
| T4 | Modifica | Aggiornamento di `eventi/{id}` dall'organizzatore |
| T5 | Annulla | Aggiornamento di `stato`, `annullatoIl`, `motivoAnnullamento`, `aggiornatoIl` |
| T6 | Blocco con effetto sugli eventi | Nel batch del blocco (sicurezza.md §4.1) si aggiungono: se blocco l'organizzatore di eventi futuri a cui partecipo → T3 per ciascuno; se blocco un partecipante dei miei eventi futuri → cancellazione di `partecipanti/{lui}` e `numeroPartecipanti - 1` per ciascuno (al massimo 5 eventi per batch; oltre, in batch successivi). Il suo riepilogo resta: il suo telefono lo pulisce quando scopre di non partecipare più |
| T7 | Messaggio | Batch: messaggio + `ultimoMessaggio` in `chat/evento_{id}` |
| T8 | Letto | Aggiornamento di `lettoFinoA` nel mio riepilogo |

Partecipa e Ritirati: attesa massima 10 s, **nessuna coda offline** (come i contatti): senza rete
"Serve la connessione per partecipare." I messaggi usano la coda di Firestore come in M4.

## 6. Percorsi e navigazione
- Barra in basso: "Papà vicini", **"Eventi"**, "Messaggi", "Profilo" (decisione del 2026-12-02:
  la voce arriva con M5).
- `Percorsi`: `eventi` (`/eventi`), `eventoNuovo` (`/eventi/nuovo`), `evento` (`/evento/:id`) con
  `eventoDi(id)`, `eventoModifica` (`/evento/:id/modifica`); chat con `Percorsi.chatDi('evento_'
  + id)`. Le GoRoute sono del designer, le costanti dello sviluppatore.

## 7. Privacy e sicurezza

### 7.1 Luogo pubblico, mai una casa
- Il luogo è scelto dall'organizzatore su mappa o ricerca; l'app non può sapere se è una casa,
  quindi: casella obbligatoria di conferma (§3.3), avviso fisso, testo nelle linee guida
  (termini d'uso), motivo di segnalazione dedicato `luogoNonPubblico` (§7.4), rimozione da
  console (`stato: 'rimosso'`).
- La creazione **non legge mai la posizione** del telefono: la mappa parte dal luogo attivo.
- Il luogo dell'evento non dice nulla sulla casa di chi partecipa: i partecipanti non hanno
  posizione nell'evento.

### 7.2 Chi vede cosa
| Dato | Chi lo vede |
|---|---|
| Evento (titolo, descrizione, luogo, data, posti, tipo, fasce, costo, organizzatore) | Ogni utente verificato non bloccato con l'organizzatore |
| Elenco dei partecipanti | Solo i partecipanti (organizzatore compreso) |
| Numero dei partecipanti | Chi vede l'evento |
| Chat dell'evento | Solo i partecipanti attuali |
| `lettoFinoA` | Solo il proprietario |

### 7.3 Bambini
- Dei bambini l'evento dice solo "con bambini" e le fasce d'età (codici); nessun nome, numero o
  foto. Gli eventi **non hanno foto** (nessun caricamento su Storage): si evita che compaiano foto
  di bambini e non serve moderare immagini.
- Aiuto nella descrizione: "Non scrivere nomi o dettagli dei bambini." Segnalazione con motivo
  `minori`.

### 7.4 Segnala evento
- Voce "Segnala evento" nel dettaglio. Motivi: `luogoNonPubblico` ("Non è un luogo pubblico"),
  `spam`, `inappropriato`, `minori`, `altro` (nota obbligatoria), nota 0–500.
- `segnalazioni/{id}` con `tipo: 'evento'`, `segnalato` = organizzatore, `eventoId`, il resto come
  sicurezza.md §5.2. Dopo l'invio: "Grazie, la controlleremo." e la possibilità di bloccare
  l'organizzatore. Nessun effetto automatico (moderazione da console).

### 7.5 Blocchi (sicurezza.md §4.2)
- Organizzatore ↔ me bloccati (in una delle due direzioni): l'evento non compare nell'elenco né
  in mappa (filtro `uidEsclusi`), il dettaglio è negato dalle regole ("Questo evento non è
  disponibile."), non posso partecipare (regole).
- Bloccare dopo l'iscrizione: T6.
- Due papà bloccati tra loro all'evento di un terzo: entrambi possono partecipare; ciascuno non
  vede nome, foto e messaggi dell'altro (filtro sul telefono). Rischio residuo dichiarato: si
  incontreranno comunque dal vivo; l'avviso nel foglio di conferma di §3.5 lo ricorda solo in
  generale (non diciamo a nessuno chi lo ha bloccato).

### 7.6 Log
Nei log niente coordinate, geohash, uid, titoli o testi dei messaggi; solo tipi di errore.

### 7.7 Informativa
Nuova versione (insieme a quella di citta-ricerca.md §10 se le due uscite coincidono): eventi
pubblici con luogo, partecipazioni visibili ai soli partecipanti, chat dell'evento, geocodifica
della piattaforma per cercare il luogo.

## 8. Regole Firestore attese
| # | Caso | Atteso |
|---|---|---|
| RE1 | A verificato con profilo completo, visibile, non sospeso esegue T1 valido | Consentito |
| RE2 | T1 con `inizio` tra 30 minuti, o tra 91 giorni, o `fine` < `inizio` + 30 min o > `inizio` + 12 h | Negato |
| RE3 | T1 con titolo di 4 caratteri, descrizione con un link o un'email, `maxPartecipanti` 1 o 31, `luogoPubblicoConfermato` false, un campo `foto` o un campo sconosciuto | Negato |
| RE4 | T1 con `organizzatore` diverso da A, o `numeroPartecipanti` diverso da 1, o senza `partecipanti/A`, `chat/evento_{id}` o il contatore | Negato |
| RE5 | T1 da A con profilo nascosto o sospeso, o non verificato | Negato |
| RE6 | Quarto T1 di A nello stesso giorno UTC | Negato; il giorno dopo consentito |
| RE7 | B verificato legge (`get`) l'evento di A | Consentito; con un blocco A↔B in una delle due direzioni → Negato |
| RE8 | B esegue la query di §4.2 con `limit 20` | Consentito; senza `limit` o con `limit 51` → Negato |
| RE9 | B esegue T2 su un evento attivo, futuro, non pieno, senza blocchi con A | Consentito |
| RE10 | Due T2 concorrenti sull'ultimo posto | Uno consentito, l'altro negato o ripetuto e rifiutato: alla fine `numeroPartecipanti == maxPartecipanti` e i documenti `partecipanti` sono esattamente `maxPartecipanti` |
| RE11 | T2 su evento pieno, annullato, rimosso o già iniziato; T2 con `numeroPartecipanti + 2`; T2 senza il documento `partecipanti/{me}`; T2 con un blocco con l'organizzatore | Negato |
| RE12 | B crea `partecipanti/C` (per un altro) | Negato |
| RE13 | B esegue T3 prima dell'inizio | Consentito; dopo l'inizio → Negato; A (organizzatore) esegue T3 su se stesso → Negato |
| RE14 | A (organizzatore) modifica titolo, luogo e data validi prima dell'inizio con `cambioImportanteIl == request.time` | Consentito; cambiando il luogo senza aggiornare `cambioImportanteIl` → Negato |
| RE15 | A porta `maxPartecipanti` sotto `numeroPartecipanti`; A cambia `organizzatore`, `numeroPartecipanti` o `creatoIl`; A scrive `stato: 'rimosso'` | Negato |
| RE16 | B (non organizzatore) modifica qualsiasi campo tranne `numeroPartecipanti` con T2/T3 | Negato |
| RE17 | A annulla prima della fine | Consentito; dopo la fine, o rimettendo `attivo` un evento annullato → Negato |
| RE18 | Nessuno cancella `eventi/{id}` | Negato |
| RE19 | B partecipante legge `partecipanti`; C non partecipante lo legge | B consentito, C negato |
| RE20 | B partecipante legge e scrive nella chat (T7) entro 7 giorni dalla fine | Consentito; C non partecipante → Negato; B dopo T3 → Negato |
| RE21 | B scrive nella chat di un evento annullato o finito da più di 7 giorni | Negato; la lettura resta consentita ai partecipanti |
| RE22 | B aggiorna `chat/evento_{id}` con un `ultimoMessaggio` che non corrisponde al messaggio scritto nello stesso batch, o cambia `tipo`/`evento` | Negato |
| RE23 | B crea, aggiorna `lettoFinoA` o cancella il proprio riepilogo `evento_{id}`; C scrive nel riepilogo di B | B consentito; C negato |
| RE24 | A (organizzatore) blocca B partecipante e, nello stesso batch, cancella `partecipanti/B` con `numeroPartecipanti - 1` | Consentito; la stessa cancellazione senza il blocco nel batch → Negato |
| RE25 | A crea `segnalazioni` con `tipo: 'evento'`, `eventoId`, `segnalato` = organizzatore, motivo `luogoNonPubblico` | Consentito; `luogoNonPubblico` con `tipo: 'utente'` → Negato |
| RE26 | Scrittura di `presenza` in `partecipanti` | Negato in M5 |

Le regole precedenti (R, RP, RS, RV, RC, RB, RG, RM, RR) restano verdi. Attenzione al limite di
accessi a documenti nelle regole (10 per richiesta singola, 20 per batch).

## 9. Errori e casi limite
| Caso | Comportamento |
|---|---|
| Nessuna rete in creazione | "Serve la connessione per pubblicare l'evento." La bozza resta; "Riprova" |
| Nessuna rete su Partecipa / Non vengo più | "Serve la connessione per partecipare." nessuna coda |
| Elenco offline | Banner "Sei offline: gli eventi potrebbero non essere aggiornati." con i dati in cache |
| Ultimo posto preso da un altro | Testo di §3.5; dettaglio "Evento completo" |
| Evento annullato mentre lo guardo | Il dettaglio (in ascolto) mostra "Annullato" e toglie Partecipa |
| Evento modificato mentre lo guardo | Il dettaglio si aggiorna; se partecipo compare il banner di §3.4 |
| Organizzatore sospeso, nascosto o che elimina l'account | "Organizzatore non disponibile", Partecipa disattivato; l'evento resta per i partecipanti (pulizia in M6) |
| Sono stato tolto da un evento (blocco) | Il dettaglio dice "Non partecipi più a questo evento."; il riepilogo si cancella; la chat non si apre |
| Limite di 3 eventi al giorno | "Hai già creato 3 eventi oggi. Riprova domani." |
| Ricerca del luogo senza risultati | "Nessun luogo trovato. Sposta il segnaposto sulla mappa." |
| Geocodifica inversa non disponibile | Indirizzo vuoto e modificabile; comune dal comune più vicino dell'elenco |
| Luogo fuori dall'Italia | "Per ora gli eventi si possono creare solo in Italia." |
| Ora legale / cambio d'ora | Date salvate come timestamp; visualizzate nel fuso del telefono |
| Data nel passato per orologio del telefono sbagliato | Le regole usano l'ora del server: "Scegli un orario tra un'ora e 90 giorni da adesso." |
| Tile della mappa non caricate | Mappa grigia con "Mappa non disponibile"; elenco e creazione per ricerca funzionano |
| Doppio tocco su Pubblica o Partecipa | Pulsante disattivato durante l'operazione; un solo documento |
| Profilo senza zona di casa | Può creare e partecipare (la zona serve solo a essere trovati) |

## 10. Criteri di accettazione

Legenda: (U) unitario, (W) widget, (E) emulatori, (M) manuale/codice.
Formato "Dato… quando… allora…" (riscrittura del project-manager del 2026-12-03, senza
cambiare il significato né la numerazione dei criteri già verificati in P5.5).

**Navigazione e creazione**
- CE1 (W) Dato un papà con il profilo completo, quando apre la sezione dalla voce "Eventi" della
  barra in basso e scorre l'elenco, allora vede la barra della città e il pulsante "Crea evento"
  con testo visibile, anche dopo lo scorrimento.
- CE2 (W) Dato un papà nella sezione Eventi, quando tocca "Crea evento", allora si apre il modulo
  in 5 passi, "Avanti" resta disattivato finché il passo non è valido e, se esce con dati
  inseriti, gli viene chiesta conferma.
- CE3 (W) Dato un papà con il profilo nascosto, quando tocca "Crea evento", allora vede il
  messaggio di §3.3 e il modulo non si apre.
- CE4 (U) Dati i validatori degli eventi, quando ricevono titolo, descrizione, nome del luogo,
  indirizzo, nota, motivo, inizio, durata e massimo, allora accettano solo titolo 5–80,
  descrizione 10–1000, nome del luogo 2–80, indirizzo 0–150, nota 0–80, motivo 0–200, inizio tra
  +1 h e +90 giorni, durata 30 min–12 h, massimo 2–30, e rifiutano il contenuto vietato (email,
  link, 6 cifre).
- CE5 (W) Dato il passo Dove, quando manca la spunta "luogo pubblico" oppure il nome del luogo,
  allora "Avanti" resta disattivato.
- CE6 (W) Dato un papà che arriva al passo Dove, quando il passo si apre, allora non compare
  nessuna richiesta di permesso di posizione e la mappa parte dal luogo attivo.
- CE7 (E) Dato un modulo completo con il luogo Parco Sempione (45.4723, 9.1767), quando il papà
  tocca "Pubblica evento", allora il batch T1 scrive l'evento con `numeroPartecipanti: 1`,
  `stato: 'attivo'` e `geohash4` coerente con `luogo` (`u0nd`), insieme a `partecipanti/{me}`,
  `chat/evento_{id}`, il mio riepilogo e il contatore.
- CE8 (E) Dato un papà che ha già creato 3 eventi oggi, quando prova a pubblicarne un quarto,
  allora la creazione è rifiutata con il messaggio di §9.

**Elenco, filtri e mappa**
- CE9 (U) Dato il centro della cella `u0nd9` e un raggio di 25 km, quando si calcolano le celle
  di 4 caratteri e si filtrano gli eventi, allora le celle sono esattamente le 8 di §4.2, un
  evento a 24 km resta nell'elenco e uno a 26 km è scartato sul telefono.
- CE10 (U) Dato l'orologio finto, quando sono le 10:00 di mercoledì 11/12, allora "Questa
  settimana" va fino a lunedì 16/12 00:00 e "Weekend" va da sabato 14/12 00:00 a lunedì 16/12
  00:00; quando sono le 18:00 di domenica 15/12, allora "Weekend" va da adesso a lunedì 16/12
  00:00.
- CE11 (W) Dato un evento nell'elenco, quando la card viene mostrata, allora contiene data e ora,
  titolo, luogo · comune, "a circa N km", il chip con bambini (con le fasce) o solo papà,
  "Gratis" se gratuito e posti liberi / "Ultimo posto" / "Completo".
- CE12 (W) Dato un papà nella sezione Eventi, quando cambia città nella barra, allora la città
  cambia anche in Papà vicini e l'elenco degli eventi si rilancia dal nuovo punto.
- CE13 (W) Dato un organizzatore bloccato (da me o che mi ha bloccato), quando si caricano
  l'elenco e la mappa, allora i suoi eventi non compaiono in nessuno dei due.
- CE14 (W) Dati degli eventi caricati, quando il papà apre la mappa, allora vede i loro
  segnaposto e l'attribuzione delle tile, e nessun segnaposto che indichi la sua posizione.
- CE15 (E) Dati eventi annullati, rimossi o già iniziati nel raggio, quando si carica l'elenco
  "Vicino", allora nessuno di essi compare.

**Dettaglio, partecipazione e chat**
- CE16 (W) Dato il dettaglio di un evento, quando lo apre un non partecipante, allora vede il
  numero dei partecipanti ma non l'elenco; quando lo apre un partecipante, allora vede l'elenco
  con l'organizzatore per primo.
- CE17 (E) Dato un evento con posti liberi, quando un papà tocca Partecipa (T2), allora
  `numeroPartecipanti` aumenta di 1 e si creano `partecipanti/{me}` e il mio riepilogo; quando
  poi tocca Non vengo più (T3), allora questi vengono tolti e il numero torna come prima.
- CE18 (E) Dato un evento con 1 posto libero, quando due papà eseguono T2 contemporaneamente,
  allora entra un solo partecipante in più e il secondo riceve "l'ultimo posto è appena stato
  preso".
- CE19 (W) Dato un evento completo, quando un non partecipante apre il dettaglio, allora vede il
  pulsante "Evento completo" disattivato; dato un evento già iniziato, quando si apre il
  dettaglio, allora non compaiono né Partecipa né Non vengo più.
- CE20 (E) Dato un papà che si è ritirato da un evento, quando prova a leggere la chat
  dell'evento, allora la lettura è negata.
- CE21 (W) Dato un partecipante nella chat dell'evento, quando la apre, allora vede il nome
  dell'autore sulle bolle altrui e il titolo dell'evento nell'intestazione; dato un messaggio non
  letto di un altro, quando guarda Messaggi, allora la chat dell'evento ha il pallino, che
  sparisce dopo averla aperta.
- CE22 (W) Dato un evento di un terzo a cui partecipa anche un papà che ho bloccato, quando apro
  la chat dell'evento, allora i messaggi e il nome di quel papà non compaiono.
- CE23 (E) Dato un evento annullato, o finito da più di 7 giorni, quando un partecipante prova a
  scrivere nella sua chat, allora la scrittura è negata (sola lettura).

**Modifica, annullamento, segnalazione**
- CE24 (W+E) Dato un evento con partecipanti, quando l'organizzatore ne modifica il luogo,
  allora `cambioImportanteIl` è aggiornato e un partecipante vede il banner e l'etichetta
  "Cambiato".
- CE25 (W) Dato un evento con N partecipanti, quando l'organizzatore prova a impostare un
  massimo inferiore a N, allora non può e vede il messaggio di §3.6.
- CE26 (E) Dato un evento attivo, quando l'organizzatore lo annulla, allora lo stato diventa
  `annullato`, Partecipa sparisce e l'evento compare in "Passati e annullati" dei partecipanti.
- CE27 (W) Dato il dettaglio di un evento, quando lo apre l'organizzatore, allora vede Modifica e
  Annulla e non vede "Segnala evento" né "Non vengo più"; quando lo apre chiunque altro, allora
  Modifica e Annulla non compaiono.
- CE28 (E) Dato un evento di un altro papà, quando lo segnalo con "Segnala evento", allora viene
  scritta una segnalazione con `tipo: 'evento'` e i campi di §7.4.
- CE29 (E) Dato un evento futuro a cui partecipo, quando blocco l'organizzatore, allora la mia
  partecipazione è tolta nello stesso batch del blocco; dato un mio evento con un partecipante,
  quando blocco quel partecipante, allora lui viene tolto dall'evento.

**Privacy**
- CE30 (M) Dato il codice e i dati del flusso eventi, quando il tester li controlla, allora non
  trova nessun campo foto, nessun caricamento su Storage e nessun nome o numero di bambini nei
  dati dell'evento.
- CE31 (M) Dato l'uso completo del flusso eventi, quando si leggono i log, allora non contengono
  coordinate, geohash, uid né testi.
- CE32 (E) Date le regole RE1–RE26 e quelle delle milestone precedenti, quando si esegue la suite
  sugli emulatori, allora RE1–RE26 hanno l'esito atteso e le regole precedenti restano verdi.
- CE33 (W) Dato il lettore di schermo attivo su uno schermo di 360 dp, quando si usano card,
  pulsanti dei passi, chip dei filtri e segnaposto, allora ognuno ha un'etichetta comprensibile
  e tutto resta usabile.

## 11. Suddivisione dei compiti

| Agente | Passo | Compiti |
|---|---|---|
| sviluppatore (opus) | P5.2 | Modelli `Evento`, `Partecipazione`, `FiltriEventi`, `BozzaEvento` e validatori; costanti (`costanti_eventi.dart`: limiti, 25 km, 30 posti, 3 al giorno, 7 giorni, 90 giorni, 20 per pagina); celle di 4 caratteri entro un raggio; `RepositoryEventi` (query paginata, ascolto del dettaglio, T1–T6) con transazioni; `ServizioLuogo` (ricerca e geocodifica inversa della piattaforma, solo IT); ramo `evento` del `RepositoryChat` con `RiepilogoEvento`; estensione del batch del blocco (T6); segnalazione `evento`; provider (elenco, filtri, dettaglio, i miei, bozza, pallini in Messaggi e nel totale della barra); regole RE1–RE26; indici; percorsi; informativa; dati di prova `tool/dati_prova_eventi.dart`; finti; manuale |
| tester (sonnet) | P5.3 | Test delle regole RE1–RE26 (RE10 con transazioni concorrenti) e dei servizi; bug in BUG.md |
| designer (sonnet) | P5.4 | Voce Eventi nella barra in basso; schermata Eventi con barra della città, schede Vicino/I miei, chip, elenco/mappa (`flutter_map`), pulsante "Crea evento"; modulo in 5 passi con mappa e ricerca del luogo; riepilogo; dettaglio con partecipanti, banner, azioni; fogli di conferma; modifica e annullamento; chat dell'evento (riuso dei widget di M4 con nome dell'autore); righe evento in Messaggi; segnalazione evento; stati vuoti ed errori di §9 |
| tester (sonnet) | P5.5 | Verifica completa CE1–CE33 e regressione M1–M4 e P5.0 |
| project-manager (haiku) | P5.6 | Chiusura di M5: roadmap, backlog, nota per Bruno |

## 12. Decisioni (in vece di Bruno)
1. **Mappa `flutter_map`** (confermata la decisione del 2026-12-02): nessuna chiave né fatturazione;
   tile OpenStreetMap in sviluppo, fornitore con piano gratuito prima della beta (azione aperta).
2. **Ricerca del luogo con la geocodifica della piattaforma** (gratuita, già nel progetto) invece di
   Google Places (a pagamento) o Nominatim (la sua policy vieta l'autocompletamento): ricerca al
   tocco di "Cerca", non a ogni lettera.
3. **Nessuna foto negli eventi** nell'MVP (privacy dei bambini, nessuna moderazione di immagini).
4. **Massimo 30 partecipanti** e **3 eventi creati al giorno** (gruppi piccoli e sicuri; chat
   leggera; anti-spam senza server).
5. **Raggio fisso di 25 km** per gli eventi e `geohash4` per la query (il luogo è pubblico: la
   precisione non è un problema di privacy; una sola query invece di molte).
6. **Elenco dei partecipanti visibile solo ai partecipanti.**
7. **Chat con pallino, non contatore** (opzione di chat.md §6), chiusa 7 giorni dopo la fine.
8. **Presenze, valutazioni e livello Affidabile rinviati a M5b**, insieme al passaggio a Blaze di
   M6: senza Cloud Functions il livello non si calcola in modo affidabile; i campi sono riservati.
9. **Chiunque abbia un profilo completo e visibile può creare eventi** (non solo creatori scelti):
   la community è piccola e paritaria; i rischi si gestiscono con limiti, segnalazioni e blocchi.
