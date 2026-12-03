# Specifica — Chat 1:1 (e motore della chat dell'evento)

Passo P4.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M4 (motore riusato in M5) ·
Autore: project-manager
Prerequisiti: [contatti.md](contatti.md) (si scrive solo tra contatti accettati) e
[sicurezza.md](sicurezza.md) (blocca, segnala messaggio). Dati di riferimento:
[modello-dati.md](modello-dati.md) §5. Consegne:
[consegne/M3-M4-contatti-chat.md](../consegne/M3-M4-contatti-chat.md).

> **Decisioni prese in vece di Bruno il 2026-12-02** (su sua delega, registrate in DECISIONI;
> elenco in §13): **nessuna Cloud Function** (piano Spark): ultimo messaggio e non letti si
> aggiornano dal telefono di chi scrive nello **stesso batch** del messaggio, e le regole
> rifiutano un messaggio senza il suo riepilogo; il riepilogo (ultimo messaggio, non letti) sta in
> un documento **privato per ciascun membro** (`utenti/{uid}/conversazioni/{chatId}`), così
> nessuno può sapere se l'altro ha letto; messaggi di al massimo **1000 caratteri**, immutabili;
> pagine di **30** messaggi; la conversazione si prepara all'accettazione del contatto; i link
> nei messaggi non sono toccabili; notifiche push escluse (M6).

## 1. Obiettivo e storie utente

Due papà che sono contatti accettati si scrivono messaggi di testo in tempo reale. In Messaggi
trovano le conversazioni dalla più recente, con il numero dei messaggi non letti. Chi blocca
chiude la conversazione; chi riceve un messaggio offensivo lo segnala.

- Come papà voglio scrivere a un contatto **per** organizzare un'uscita con i bambini.
- Come papà voglio ricevere i messaggi mentre ho la chat aperta **per** conversare senza
  ricaricare.
- Come papà voglio vedere le conversazioni con l'ultima in cima e quanti messaggi non ho letto
  **per** non perdere niente.
- Come papà voglio rileggere i messaggi vecchi **per** ritrovare un'indicazione (orario, luogo).
- Come papà voglio che l'altro non sappia se e quando ho letto **per** rispondere con calma.
- Come papà voglio segnalare un messaggio e bloccare chi lo ha scritto **per** sentirmi al sicuro.

### Perimetro di M4

| Funzione | In M4 | Note |
|---|---|---|
| Chat 1:1 di solo testo tra contatti accettati | Sì | Massimo 1000 caratteri per messaggio |
| Tempo reale | Sì | Ascoltatore Firestore sulle ultime 30 |
| Paginazione dei messaggi vecchi | Sì | 30 per pagina, scorrendo verso l'alto |
| Elenco conversazioni per ultimo messaggio | Sì | Con anteprima e ora |
| Contatore non letti per conversazione e totale sulla barra | Sì | Si azzera aprendo la conversazione |
| Segnala messaggio | Sì | [sicurezza.md](sicurezza.md) §3.4 |
| Il blocco chiude la conversazione | Sì | [sicurezza.md](sicurezza.md) §4.2 |
| Contatto rimosso: sola lettura | Sì | §4.5 |
| Motore riusabile dalla chat dell'evento | Sì (progetto) | §6; la chat dell'evento si realizza in M5 |
| Notifiche push | No | M6 |
| Foto, audio, file, posizione, link toccabili, emoji personalizzate | Mai nell'MVP | DECISIONI: solo testo |
| Conferme di lettura, "sta scrivendo", "online" | Mai nell'MVP | Privacy (§9) |
| Modifica o cancellazione di un messaggio | No | Messaggi immutabili (prova per le segnalazioni) |
| Archiviare o eliminare una conversazione dal proprio elenco | No | Post-MVP |
| Ricerca nei messaggi | No | Post-MVP |
| Cloud Functions | **No** | Tutto con batch e regole (piano Spark) |

## 2. Percorsi

| Percorso | Schermata | Note |
|---|---|---|
| `/messaggi` | Messaggi (tab) | Richieste ricevute in cima ([contatti.md](contatti.md) §3.3), poi conversazioni |
| `/chat/:chatId` | Conversazione | `chatId` = `idCoppia` per la chat 1:1 (§5.1); in M5 `evento_{id}`. Costante `Percorsi.chatDi(chatId)` |

Da "Scrivi a Luca" (scheda, `/contatti`) si apre `/chat/{idCoppia}`. Indietro torna da dove si
era partiti.

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §8 sono vincolanti nel contenuto.
Riferimento visivo: prototipo nel branch `design/prototipo`, `prototipo/index.html`, gruppo
"Messaggi (anteprima M3-M4)". Dove differisce, vince questa specifica (es. limite di 1000 e non 500
caratteri; la riga fissa non parla di numeri di telefono).

### 3.1 Messaggi (`/messaggi`)
- Titolo "Messaggi", azione in alto "Contatti" → `/contatti`.
- Riga fissa: "Puoi scrivere solo ai papà che hanno accettato il tuo contatto. Solo testo,
  niente foto."
- Sezione richieste ricevute ([contatti.md](contatti.md) §3.3), se ce ne sono.
- **Conversazioni**, dalla più recente (`aggiornataIl` decrescente). Ogni riga:
  - foto o iniziale e nome dell'altro papà (dal suo profilo; se non leggibile: iniziale neutra e
    "Profilo non disponibile");
  - anteprima su una riga: il testo dell'ultimo messaggio, preceduto da "Tu: " se è mio; se non
    ci sono messaggi: "Siete in contatto: scrivi il primo messaggio";
  - ora: "14:05" se oggi, "ieri", altrimenti "30 nov" (anno se diverso dal corrente);
  - se ci sono non letti: nome e anteprima in grassetto e un tondino con il numero ("99+" oltre
    99);
  - se il contatto è chiuso: anteprima in tono attenuato (la riga resta).
  Tocco → `/chat/:chatId`.
- Le conversazioni e le richieste dei papà in `uidEsclusi` ([sicurezza.md](sicurezza.md) §5.3)
  non compaiono.
- Stato vuoto (nessuna richiesta e nessuna conversazione): "Nessuna conversazione, per ora." —
  "Chiedi il contatto a un papà dalla sua scheda: quando accetta, potete scrivervi qui." —
  "Cerca papà vicini" → `/home`.
- **Numero sulla voce "Messaggi" della barra**: somma dei non letti delle conversazioni mostrate
  + richieste ricevute in attesa; nascosto a 0; "99+" oltre 99. Etichetta per il lettore di
  schermo: "Messaggi, 3 da leggere".

### 3.2 Conversazione (`/chat/:chatId`)
- **Intestazione**: indietro; foto, nome e "città · quartiere" dell'altro (tocco → scheda
  `/papa/:uid`); menu ⋯ con "Vedi scheda", "Segnala Luca", "Blocca Luca", "Rimuovi contatto"
  (solo se contatto attivo).
- **Messaggi**: i più recenti in basso; bolle mie a destra e dell'altro a sinistra, con l'ora
  sotto; separatori di giorno ("Oggi", "Ieri", "lunedì 30 novembre"). Il testo è selezionabile e
  copiabile; i link e i numeri **non** diventano toccabili. Pressione lunga su un messaggio
  ricevuto → "Segnala messaggio" ([sicurezza.md](sicurezza.md) §3.4).
- **Stati di un mio messaggio**: "In invio" (icona orologio) finché il server non conferma;
  "Non inviato · Tocca per riprovare" in caso di errore (con "Elimina" per toglierlo dalla
  schermata). Nessuna spunta di consegna o lettura.
- **Conversazione vuota**: "Siete in contatto. Scrivi tu il primo messaggio a Luca." e il
  consiglio "Per il primo incontro scegli un luogo pubblico."
- **Barra di scrittura** (solo se si può scrivere, §4.5): campo su più righe (fino a 5 visibili,
  poi scorre), segnaposto "Scrivi un messaggio", pulsante Invia attivo solo con testo non vuoto.
  Da 900 caratteri compare il contatore "950/1000"; a 1000 il campo non accetta altro. Invio va a
  capo (tastiera mobile); si invia solo con il pulsante.
- **Al posto della barra**, quando non si può scrivere:
  - contatto chiuso: "Non siete più in contatto." e, se si può già riaprire, "Chiedi di nuovo il
    contatto" → scheda;
  - profilo dell'altro non leggibile (sospeso, eliminato): "Questa conversazione non è più
    disponibile.";
  - proprio profilo sospeso: il banner di [sicurezza.md](sicurezza.md) §3.6.
- **Conversazione con un papà in `uidEsclusi`** o `chatId` di cui non si è membri (link vecchio):
  schermata "Questa conversazione non è più disponibile." con "Torna ai messaggi", senza
  leggere i messaggi.

### 3.3 Scorrere verso i messaggi vecchi
All'apertura si vedono gli ultimi 30 messaggi. Arrivando a 5 messaggi dalla cima se ne caricano
altri 30 (indicatore in alto); quando una pagina ne restituisce meno di 30 compare in cima
"Inizio della conversazione". La posizione di lettura non salta quando arrivano pagine vecchie o
messaggi nuovi; se sono arrivati messaggi nuovi mentre si legge in alto, un pulsante "Nuovi
messaggi ↓" riporta in fondo.

## 4. Funzionamento (senza Cloud Functions)

### 4.1 Preparazione della conversazione
Quando B accetta la richiesta di A ([contatti.md](contatti.md) T2), lo stesso batch, **se
`chat/{idCoppia}` non esiste ancora**, crea:
1. `chat/{idCoppia}` (§5.1);
2. il riepilogo di A `utenti/A/conversazioni/{idCoppia}` e quello di B
   `utenti/B/conversazioni/{idCoppia}` (§5.3), con `nonLetti 0` e `ultimoMessaggio null`.
Se la chat esiste già (contatto riaperto dopo una chiusura) il batch cambia solo il contatto: la
cronologia e i riepiloghi esistenti tornano utili. Se un contatto è stato accettato prima che
esistesse la chat (es. dati creati in M3), "Scrivi a Luca" esegue lo stesso batch di creazione
prima di aprire la conversazione. Le regole ammettono la creazione solo con il contatto
`accettata` e solo se chat e due riepiloghi nascono insieme (RM13, RM14).

### 4.2 Invio di un messaggio: un batch di tre scritture
Il telefono di A genera l'id del messaggio e scrive in **un unico batch**:
1. `chat/{c}/messaggi/{id}`: `autore A`, `testo`, `inviatoIl = serverTimestamp`;
2. il proprio riepilogo `utenti/A/conversazioni/{c}`: `ultimoMessaggio = {id, autore A, testo,
   inviatoIl}`, `aggiornataIl = serverTimestamp` (i `nonLetti` di A non si toccano);
3. il riepilogo di B `utenti/B/conversazioni/{c}`: stesso `ultimoMessaggio` e `aggiornataIl`,
   `nonLetti = FieldValue.increment(1)`.
Le regole garantiscono la coerenza (§10): il messaggio è accettato solo se, a fine batch, entrambi
i riepiloghi puntano al suo id; un riepilogo altrui si modifica solo insieme a un messaggio nuovo
dello stesso autore, con il testo identico e i non letti aumentati **esattamente di 1**. Si usa
`FieldValue.increment(1)` (mai un valore letto e riscritto): due messaggi ravvicinati contano 2.
A non può leggere il riepilogo di B: scrive senza leggere. I batch che toccano gli stessi documenti
vengono applicati uno dopo l'altro, quindi l'ultimo messaggio salvato nei riepiloghi è sempre
quello con `inviatoIl` più recente.

### 4.3 Non letti
- Aumentano solo con la scrittura 3 di §4.2.
- Si azzerano quando il proprietario **apre la conversazione** con l'app in primo piano: un solo
  aggiornamento del proprio riepilogo (`nonLetti: 0`), solo se era maggiore di 0. Mentre la
  conversazione resta aperta, ogni nuovo messaggio ricevuto riporta il contatore a 0 (al più un
  aggiornamento al secondo).
- Il totale della barra è calcolato sul telefono dai riepiloghi ascoltati (§3.1).

### 4.4 Tempo reale e pagine
- Conversazione: ascoltatore su `chat/{c}/messaggi` `orderBy inviatoIl desc, __name__ desc`,
  `limit 30`; le pagine precedenti sono letture una tantum con `startAfter` dell'ultimo documento
  e `limit 30`. I messaggi sono immutabili, quindi pagine e ascoltatore si uniscono per id senza
  conflitti (un messaggio uscito dalla finestra delle ultime 30 resta in memoria).
- Messaggi in attesa di conferma: `inviatoIl` stimato (`ServerTimestampBehavior.estimate`) per
  l'ordinamento e l'ora mostrata.
- Elenco: ascoltatore sui propri riepiloghi `orderBy aggiornataIl desc`, `limit 50`, con "Carica
  altre" se sono 50. Profili degli altri letti con `get` e tenuti in memoria per la sessione.

### 4.5 Quando si può leggere e scrivere

| Situazione | Leggere la cronologia | Scrivere |
|---|---|---|
| Contatto `accettata`, nessun blocco, mio profilo non sospeso | Sì | Sì |
| Contatto `chiusa` (rimosso, richiesta chiusa dopo un vecchio contatto) | Sì, sola lettura | No |
| Mio profilo sospeso | Sì | No |
| Profilo dell'altro sospeso o assente | Sì (dalle regole), ma l'interfaccia mostra "non più disponibile" | Le regole lo consentono, l'interfaccia no |
| Blocco in una delle due direzioni | **No** (regole) | **No** |
| Non membro | No | No |

### 4.6 Rete assente
- Firestore conserva sul telefono le ultime conversazioni aperte: senza rete si leggono dalla
  cache con il banner "Sei offline: i messaggi potrebbero non essere aggiornati."
- Un messaggio scritto offline resta "In invio" e parte al ritorno della rete (coda di Firestore).
  Se il server lo rifiuta (es. il contatto è stato chiuso nel frattempo) diventa "Non inviato";
  se l'app era stata chiusa nel frattempo, il messaggio rifiutato sparisce (limite accettato).
- Le azioni sui contatti e sui blocchi invece non vanno in coda ([contatti.md](contatti.md) §8).

## 5. Dati

### 5.1 `chat/{chatId}`
Documento immutabile che dice chi partecipa. Per la chat 1:1 `chatId = idCoppia`
([contatti.md](contatti.md) §5.1).

| Campo | Tipo | Note |
|---|---|---|
| `tipo` | string | `diretta` (M5 aggiunge `evento`) |
| `membri` | array di 2 string | Solo per `diretta`: gli uid ordinati, uguali alle due parti di `chatId` |
| `creataIl` | timestamp | Ora del server |

Nessun ultimo messaggio né contatore qui: stanno nei riepiloghi privati (§5.3), così il
documento condiviso non rivela niente sulla lettura.

### 5.2 `chat/{chatId}/messaggi/{messaggioId}`
| Campo | Tipo | Note |
|---|---|---|
| `autore` | string | uid di chi scrive (`== request.auth.uid`) |
| `testo` | string | 1–1000 caratteri, senza spazi o a capo iniziali e finali (ripulito sul telefono, controllato dalle regole); a capo interni ammessi |
| `inviatoIl` | timestamp | Ora del server |

Nessun altro campo (niente allegati, niente "letto", niente risposte citate). Mai modificati né
cancellati dal client. L'id è generato dal telefono prima del batch.

### 5.3 `utenti/{uid}/conversazioni/{chatId}` — riepilogo privato
Una riga dell'elenco Messaggi. Leggibile **solo dal proprietario**; scritta dal proprietario
(azzeramento) e dall'altro membro (solo nel batch di invio o di creazione).

| Campo | Tipo | Note |
|---|---|---|
| `tipo` | string | `diretta` |
| `altro` | string | uid dell'altro membro |
| `ultimoMessaggio` | map o null | `{id, autore, testo, inviatoIl}` copiati dal messaggio; `null` finché non si scrive |
| `nonLetti` | int | ≥ 0 |
| `creataIl` | timestamp | Ora del server |
| `aggiornataIl` | timestamp | Ora del server alla creazione e a ogni messaggio; ordina l'elenco |

Sostituisce l'abbozzo di modello-dati §5 (`ultimoMessaggio`, `nonLetti` nel documento della chat).
I riepiloghi non si cancellano dal client (pulizia in M6).

### 5.4 Query e indici
| Uso | Query | Indice |
|---|---|---|
| Ultimi messaggi | `chat/{c}/messaggi` `orderBy inviatoIl desc` `limit 30` (+ `startAfter`) | Campo singolo (automatico) |
| Elenco conversazioni | `utenti/{me}/conversazioni` `orderBy aggiornataIl desc` `limit 50` | Campo singolo (automatico) |

### 5.5 Costi nel piano gratuito Spark
Scritture: 3 per messaggio (limite giornaliero 20.000: circa 6.600 messaggi al giorno). Letture:
30 all'apertura di una conversazione non in cache, 1 per ogni messaggio ricevuto con la chat
aperta, 1 per aggiornamento di un riepilogo ascoltato (limite 50.000 al giorno). Ampiamente
sufficiente per la beta; da rivedere oltre qualche centinaio di papà attivi.

## 6. Motore riusabile (chat dell'evento, M5)

La chat dell'evento (M5, `eventi.md`) riusa senza modifiche:
- **schema** di `chat/{chatId}` e `messaggi` (con `tipo: 'evento'`, campo `evento` con l'id
  dell'evento, nessun `membri`: i membri sono i partecipanti; `chatId = evento_{idEvento}`);
- **regole** scritte come funzioni `puoLeggereChat(chatId)` e `puoScrivereChat(chatId)` che
  scelgono il ramo in base a `tipo`; M5 aggiunge solo il ramo `evento` (partecipante, evento non
  annullato, nessun blocco con l'autore filtrato sul telefono);
- **codice dello sviluppatore**: `RepositoryChat` generico su `chatId` (ascolto delle ultime,
  pagine precedenti, invio) con una **strategia di riepilogo** separata: `RiepilogoDiretta` (i due
  riepiloghi di §4.2) ora, `RiepilogoEvento` in M5;
- **widget del designer** in `lib/features/chat/widgets/`: elenco dei messaggi con pagine e
  separatori, bolla (con nome dell'autore facoltativo per i gruppi), barra di scrittura, stati;
  nessun riferimento a contatti o coppie dentro i widget.
Vincolo per M5: con N partecipanti un riepilogo per membro con contatore costerebbe N+1 scritture
per messaggio; `eventi.md` sceglierà tra contatore per membro (con un tetto di partecipanti) e un
semplice pallino "nuovi messaggi" (ultimo messaggio nel documento della chat + ora dell'ultima
lettura nel proprio riepilogo).

## 7. Servizi e provider (contratto per il designer)
Indicativi; nomi definitivi nella consegna dello sviluppatore:
- Modelli `Chat`, `Messaggio` (con stato locale `inInvio`/`inviato`/`nonInviato`),
  `RiepilogoConversazione`; costanti `testoMassimo = 1000`, `contatoreDa = 900`,
  `paginaMessaggi = 30`, `paginaConversazioni = 50`, `limiteQueryRegole = 50`.
- `RepositoryChat`: `preparaDiretta(uidAltro)` (batch di §4.1), `ascoltaUltimi(chatId)`,
  `caricaPrecedenti(chatId, cursore)`, `invia(chatId, testo)`, `azzeraNonLetti(chatId)`,
  `ascoltaRiepiloghi()`; errori `EccezioneChat` (`nessunaRete`, `nonPermesso`, `sconosciuto`).
- Provider: `conversazioniProvider` (riepiloghi filtrati con `uidEsclusi`, con profilo
  dell'altro), `totaleDaLeggereProvider` (non letti + richieste ricevute),
  `conversazioneProvider(chatId)` (messaggi uniti, `haAltri`, `caricandoPrecedenti`,
  `puoScrivere` con il motivo di §4.5, `daCache`), metodi `invia`, `riprova(id)`, `elimina(id)`,
  `caricaPrecedenti()`.
- Validatore puro del testo (ripulitura, 1–1000).

## 8. Errori, stati vuoti e casi limite

| Situazione | Comportamento / messaggio (contenuto vincolante) |
|---|---|
| Caricamento iniziale di Messaggi o della conversazione | Scheletri (righe o bolle) |
| Nessuna rete, nulla in cache | "Nessuna connessione. Controlla la rete e riprova." + "Riprova" |
| Nessuna rete con cache | Contenuto dalla cache con il banner "Sei offline: i messaggi potrebbero non essere aggiornati." |
| Invio rifiutato perché il contatto è stato chiuso | Il messaggio diventa "Non inviato"; la barra lascia il posto a "Non siete più in contatto." |
| Invio rifiutato perché l'altro ha bloccato | Il messaggio diventa "Non inviato" e la conversazione passa a "Questa conversazione non è più disponibile." (mai "sei stato bloccato") |
| Altro errore all'invio | "Non inviato · Tocca per riprovare" |
| Errore nel caricare pagine vecchie | In cima: "Non riusciamo a caricare i messaggi precedenti." + "Riprova"; il resto resta |
| Testo di soli spazi o a capo | Invio non attivo |
| Testo incollato oltre 1000 caratteri | Troncato a 1000 con l'avviso "Il messaggio può avere al massimo 1000 caratteri." |
| Due messaggi inviati nello stesso istante da A e da B | Entrambi salvati; i riepiloghi finiscono con quello arrivato per ultimo al server; ognuno ha +1 non letto per il messaggio dell'altro |
| Conversazione aperta su due telefoni dello stesso papà | Entrambi si aggiornano; l'azzeramento da uno vale per tutti |
| Molti messaggi nuovi mentre si legge in alto | Pulsante "Nuovi messaggi ↓"; nessun salto della posizione |
| Contatto riaperto dopo una chiusura | Stessa conversazione con tutta la cronologia |
| Orologio del telefono sbagliato | Nessun effetto sull'ordine (ora del server); l'ora mostrata è quella del server convertita in locale |
| Errore inatteso o `permission-denied` in lettura | "Questa conversazione non è più disponibile." (nel log solo il tipo di errore) |
| Lettore di schermo | Ogni bolla si legge "Luca, 14:05: testo" o "Tu, 14:05: testo, in invio"; la riga dell'elenco "Luca, 2 messaggi non letti, ultimo messaggio: …, ieri" |

## 9. Privacy e sicurezza
- **Solo testo**: nessun allegato, nessuna foto, nessuna posizione; i link non sono toccabili
  (riduce truffe e phishing). Nessun filtro sul contenuto tra contatti accettati: possono
  scambiarsi un numero se lo vogliono (il saluto prima dell'accettazione invece è filtrato,
  [contatti.md](contatti.md) §9).
- **Nessuna conferma di lettura, nemmeno nascosta**: i non letti di ciascuno sono in un documento
  che l'altro non può leggere (§5.3, RM10); niente "online" né "sta scrivendo".
- **Solo i due membri** leggono e scrivono (RM3); il blocco toglie a entrambi anche la lettura
  (RM6).
- **Messaggi immutabili**: servono come prova per le segnalazioni; nessuna cancellazione dal client.
- **Conservazione**: fino all'eliminazione dell'account di uno dei due (M6 stabilirà
  cancellazione o anonimizzazione); informativa in [sicurezza.md](sicurezza.md) §8.3.
- **Moderazione**: Bruno legge una conversazione in console solo per esaminare una segnalazione.
- **Dati dei figli**: nessun campo; il testo libero è dell'utente (il consiglio della
  conversazione vuota invita al luogo pubblico, non chiede dati).
- **Log e telemetria**: mai il testo dei messaggi né gli uid; solo il tipo di errore.
- **Notifiche**: nessuna in M4; in M6 la notifica non conterrà il testo nella schermata di blocco
  se non per scelta dell'utente (requisito per `notifiche.md`).

## 10. Regole Firestore attese

Restano valide tutte le regole precedenti e quelle di [contatti.md](contatti.md) (RC) e
[sicurezza.md](sicurezza.md) (RB, RG). A e B verificati, contatti `accettata`, con
`chat/{A_B}` e i due riepiloghi; C verificato estraneo. "Batch di invio" = le tre scritture di
§4.2 in un `WriteBatch`.

| # | Caso | Esito atteso |
|---|---|---|
| RM1 | A esegue il batch di invio corretto (testo di 1 e di 1000 caratteri, con a capo interni) | Consentito |
| RM2 | A scrive solo il messaggio senza riepiloghi; o con il riepilogo di B a `nonLetti` invariato o +2; o con `ultimoMessaggio.id` o `testo` diversi dal messaggio; o senza aggiornare il proprio riepilogo | Negato |
| RM3 | C scrive un messaggio in `chat/{A_B}`, legge un messaggio o esegue la query dei messaggi | Negato |
| RM4 | Messaggio con `autore != A`, `inviatoIl` non del server, un campo in più, `testo` vuoto, di soli spazi, con spazio iniziale o finale, di 1001 caratteri, o non stringa | Negato |
| RM5 | Con `contatti/{A_B}` `chiusa`: A invia → negato; A e B leggono i messaggi → consentito | Come indicato |
| RM6 | Con `blocchi/A_B` o `blocchi/B_A`: A e B inviano, leggono un messaggio o eseguono la query → negato | Negato |
| RM7 | Con `profili/A` sospeso, A invia | Negato |
| RM8 | Chiunque modifica o cancella un messaggio | Negato |
| RM9 | A esegue la query dei messaggi con `limit 30` → consentito; senza `limit` o con `limit 51` → negato | Come indicato |
| RM10 | A legge con `get` e con query i propri riepiloghi → consentito; B legge un riepilogo di A → negato | Come indicato |
| RM11 | A porta a 0 i `nonLetti` del proprio riepilogo (unico campo cambiato) → consentito; A li porta a 5, o cambia `ultimoMessaggio`, `altro` o `aggiornataIl` fuori da un batch di invio → negato | Come indicato |
| RM12 | B modifica il riepilogo di A fuori da un batch di invio (es. `nonLetti` a 0, +1 senza messaggio, `ultimoMessaggio` inventato) | Negato |
| RM13 | Creazione di `chat/{A_B}` con i due riepiloghi nello stesso batch: nel batch di accettazione (T2) → consentito; dopo, con contatto `accettata` e chat assente → consentito; con contatto `inAttesa` o `chiusa`, senza uno dei riepiloghi, con `membri` non ordinati o diversi dall'id, da C, con un blocco, con `tipo` diverso da `diretta` → negato | Come indicato |
| RM14 | Creazione di un riepilogo quando la chat esiste già, con `nonLetti != 0`, `ultimoMessaggio` non nullo, `altro` sbagliato, o per un proprietario estraneo alla coppia | Negato |
| RM15 | Modifica o cancellazione di `chat/{A_B}`; cancellazione di un riepilogo | Negato |
| RM16 | A legge con `get` `chat/{A_B}` (anche prima che esista) → consentito; C → negato; query sull'intera collezione `chat` → negato | Come indicato |
| RM17 | A e B eseguono il batch di invio nello stesso momento | Entrambi consentiti; alla fine ogni riepilogo ha come `ultimoMessaggio` quello con `inviatoIl` maggiore, A ha `nonLetti` +1 e B +1 |

Note per lo sviluppatore:
- Nel messaggio: `getAfter()` dei due riepiloghi (id dell'ultimo messaggio = id del documento
  creato). Nei riepiloghi: `getAfter()` del messaggio indicato in `ultimoMessaggio.id`
  (`existsAfter`, autore, testo, `inviatoIl == request.time`).
- Membri della chat dal documento `chat`; per il `get` di una chat che può non esistere usare le
  due parti di `chatId` (`chatId.split('_')`).
- Ripulitura del testo: `testo == testo.trim()`; il limite usa `size()` delle regole, il telefono
  conta in unità UTF-16 (più severo, nessun falso rifiuto).
- Accessi a documenti per il batch di invio: circa 8 (chat, contatto, due blocchi, profilo,
  messaggio, due riepiloghi), sotto il limite di 20 per batch: verificarlo sull'emulatore.

## 11. Criteri di accettazione

Metodo: **E** emulatore, **W** unit/widget test con repository finto o emulatore, **C** controllo
del codice.

### 11.1 Dati di prova
`tool/dati_prova_chat.dart` (idempotente, sopra i dati di [contatti.md](contatti.md) §11.1):
A↔B contatti con conversazione di **75 messaggi** alternati (uno al minuto, l'ultimo di B, A con
3 non letti); A↔C contatti senza messaggi (chat e riepiloghi creati); B↔H contatto `chiusa` con 3
messaggi.

### 11.2 Criteri
**Tempo reale** (roadmap M4, criterio 1)
- CM1 (E+W) Con A e B collegati all'emulatore (due istanze dell'app, oppure app e script), un
  messaggio inviato da A compare nella conversazione aperta di B entro 2 secondi senza ricaricare;
  nell'elenco di B la conversazione sale in cima con l'anteprima e il numero aumentato di 1.
- CM2 (E) Dopo l'invio il messaggio ha solo `autore`, `testo`, `inviatoIl`; il riepilogo di A ha
  il nuovo `ultimoMessaggio` e `nonLetti` invariato; quello di B lo stesso `ultimoMessaggio` e
  `nonLetti` +1.

**Accesso** (roadmap M4, criteri 2 e 3)
- CM3 (E) Le regole RM1–RM17 danno l'esito atteso; RC, RB, RG e le regole precedenti restano verdi.
- CM4 (E+W) Con un papà che non è un contatto non c'è "Scrivi" nella scheda; `/chat/<idCoppia>` di
  un non contatto senza chat, di un papà in `uidEsclusi` o di una chat altrui mostra "Questa
  conversazione non è più disponibile." e non legge messaggi.
- CM5 (E+W) Dopo che B blocca A, la conversazione sparisce dall'elenco di entrambi e dal numero
  sulla barra; un invio di A è rifiutato e mostrato come "Non inviato" senza la parola "bloccato".
- CM6 (E+W) Dopo che B rimuove A dai contatti con la conversazione aperta da A, entro 2 secondi la
  barra di A lascia il posto a "Non siete più in contatto."; la cronologia resta leggibile.

**Non letti** (roadmap M4, criterio 4)
- CM7 (E+W) B riceve 3 messaggi: riepilogo `nonLetti 3`, riga in grassetto con "3", barra con 3
  (più le richieste); B apre la conversazione: il documento passa a 0 e numero e grassetto
  spariscono; con la conversazione aperta un nuovo messaggio non lascia il contatore sopra 0 per
  più di 2 secondi.
- CM8 (C+W) Nessun elemento dell'interfaccia dice se l'altro ha letto; il codice non legge mai un
  riepilogo diverso da `utenti/{me}/conversazioni`.

**Pagine** (roadmap M4, criterio 5)
- CM9 (E+W) Nella conversazione di 75 messaggi all'apertura ci sono gli ultimi 30; scorrendo verso
  l'alto arrivano 30 e poi 15 messaggi e "Inizio della conversazione"; nessun duplicato né
  mancante, ordine cronologico; ogni query ha `limit 30`.
- CM10 (W) Un messaggio ricevuto mentre si legge in alto non sposta la posizione e mostra "Nuovi
  messaggi ↓".

**Elenco e scrittura**
- CM11 (W) L'elenco è ordinato per `aggiornataIl`; anteprima con "Tu: " per i miei; "Siete in
  contatto: scrivi il primo messaggio" per A↔C; ore nel formato di §3.1; "99+" con 120 non letti.
- CM12 (W) Invio non attivo con testo vuoto o di soli spazi; contatore da 900; a 1000 il campo non
  accetta altro; spazi iniziali e finali tolti, a capo interni conservati.
- CM13 (W) Con la rete assente (finto) il messaggio è "In invio" e diventa inviato al ritorno;
  rifiutato diventa "Non inviato · Tocca per riprovare" e "Riprova" lo reinvia con lo stesso testo.
- CM14 (W) Pressione lunga su un messaggio ricevuto apre "Segnala messaggio" (CS9); sui propri no.

**Vincoli di progetto**
- CM15 (C) Nessuna Cloud Function aggiunta; nessun allegato nel codice della chat (niente
  `image_picker`, file o posizione); i link nel testo non sono toccabili.
- CM16 (C) Riuso: i widget in `lib/features/chat/widgets/` e `RepositoryChat` non dipendono da
  contatti o coppie; `Messaggio` non ha campi specifici della chat 1:1; la strategia di riepilogo è
  separata (§6).
- CM17 (W) Stati di §8 (scheletri, nessuna rete, offline con cache, errore pagine, contatto chiuso,
  non disponibile, sospeso, elenco vuoto, conversazione vuota) in chiaro e scuro, a 360 dp e con
  testo al 200% senza overflow.
- CM18 (C) Nei log della chat non compaiono testi dei messaggi né uid.

## 12. Suddivisione dei compiti
Passi, prerequisiti e modelli in [consegne/M3-M4-contatti-chat.md](../consegne/M3-M4-contatti-chat.md).

| Agente | Compiti |
|---|---|
| sviluppatore | Modelli e costanti di §7; `RepositoryChat` con strategia `RiepilogoDiretta`; creazione della chat nel batch di accettazione; provider; regole RM1–RM17 (funzioni `puoLeggereChat`/`puoScrivereChat`); percorso `/chat/:chatId`; dati di prova §11.1; manuale; test unitari (validatore, unione pagine e ascoltatore, stati dei messaggi) |
| designer | Messaggi (`/messaggi`) con elenco, numero sulla barra e stato vuoto; conversazione con bolle, separatori, pagine, stati dei messaggi, barra di scrittura e alternative; menu ⋯; widget riusabili in `lib/features/chat/widgets/`; testi |
| tester | Test RM1–RM17 sull'emulatore (compreso RM17 con batch concorrenti); verifica CM1–CM18 con due utenti; regressione di M2–M3 |

## 13. Scelte prese in vece di Bruno da rivedere

1. **Nessuna Cloud Function**: riepiloghi aggiornati nel batch di chi scrive, coerenza garantita
   dalle regole. Alternativa con Blaze: un trigger che aggiorna i riepiloghi (più semplice per il
   client, ma con costi e un ritardo).
2. **Riepilogo privato per membro** invece di `ultimoMessaggio` e `nonLetti` nel documento
   condiviso della chat (abbozzo di modello-dati): evita una conferma di lettura nascosta.
3. **1000 caratteri per messaggio** (il prototipo ne aveva 500, l'abbozzo 2000).
4. **Pagine di 30 messaggi** e ascoltatore solo sulle ultime 30.
5. **Cronologia leggibile dopo la rimozione del contatto**, illeggibile per entrambi con un blocco.
6. **Link e numeri non toccabili** nei messaggi; nessun filtro sul contenuto tra contatti.
7. **Messaggi offline in coda** (comportamento di Firestore), mentre contatti e blocchi richiedono
   la rete.
8. **Conversazione preparata all'accettazione** del contatto (compare subito in Messaggi).
