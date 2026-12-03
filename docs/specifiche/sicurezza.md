# Specifica — Sicurezza tra utenti: blocca e segnala

Passo P3.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M3 (trasversale: vale anche per
M4, M5, M6) · Autore: project-manager
Riferimenti: [modello-dati.md](modello-dati.md) §5, [contatti.md](contatti.md), [chat.md](chat.md),
[papa-vicini.md](papa-vicini.md) §6.4 (aggancio `uidEsclusi`), [profilo.md](profilo.md) §7.8
(misure anti-profilo-falso, `sospeso`), [affidabilita.md](affidabilita.md) §7.2 e §11 (AFF.9).

> **Decisioni prese in vece di Bruno il 2026-12-02** (su sua delega, registrate in DECISIONI;
> elenco in §13): il blocco è simmetrico negli effetti (nessuno dei due vede l'altro) e chiude
> subito contatto e conversazione; chi è bloccato non riceve avvisi e l'interfaccia non glielo
> mostra mai, ma il suo telefono riceve l'elenco di chi lo ha bloccato per poterlo nascondere
> (rischio residuo dichiarato in §8.1); la segnalazione di un messaggio conserva una copia del
> testo; nessuna lettura delle segnalazioni dal client; **l'esito delle segnalazioni e il
> ricalcolo dell'affidabilità con Cloud Function sono rinviati** (richiedono il piano Blaze, §12).

## 1. Obiettivo e storie utente

Appena due papà possono interagire (richieste, chat) ciascuno deve poter interrompere il
rapporto in modo definitivo e segnalare chi si comporta male. Il blocco agisce subito e su
tutte le sezioni dell'app; la segnalazione arriva a Bruno, che la esamina dalla console Firebase
(moderazione manuale, DECISIONI).

- Come papà voglio bloccare chi mi dà fastidio **per** non vederlo più e non essere più
  contattato da lui, in nessuna parte dell'app.
- Come papà voglio che chi ho bloccato non lo sappia **per** non temere reazioni.
- Come papà voglio sbloccare qualcuno che ho bloccato per errore **per** rimediare.
- Come papà voglio segnalare un profilo falso o un comportamento scorretto **per** proteggere
  me e gli altri papà.
- Come papà voglio segnalare un singolo messaggio **per** mostrare a chi modera cosa è successo.
- Come papà con il profilo sospeso voglio saperlo **per** capire perché non posso più scrivere.

### Perimetro

| Funzione | Dove | Milestone |
|---|---|---|
| Blocca utente | Scheda del papà, chat, riga di `/contatti` | M3 (chat: M4) |
| Sblocca | "Papà bloccati" (`/bloccati`, da Il mio profilo) | M3 |
| Segnala utente con motivo | Scheda del papà, chat, `/bloccati` | M3 |
| Segnala messaggio con motivo | Pressione lunga su un messaggio ricevuto | M4 ([chat.md](chat.md)) |
| Effetti del blocco su vicini, scheda, foto, richieste, contatti | §4.2 | M3 |
| Effetti del blocco su chat 1:1 | §4.2, [chat.md](chat.md) | M4 |
| Effetti del blocco su eventi e chat dell'evento | §4.2 (requisiti per `eventi.md`) | M5 |
| Nessuna notifica dal bloccato | §4.2 (requisito per `notifiche.md`) | M6 |
| Avviso al proprietario di un profilo sospeso | §3.6 | M3 |
| Segnala evento | Requisito per `eventi.md` (tipo `evento`) | M5 |
| Esito delle segnalazioni, penalità di affidabilità, "Chiedi un controllo" | **Rinviati** (§12) | Con Blaze |
| Pannello di moderazione | Post-MVP (P5) | — |

## 2. Percorsi

| Percorso | Schermata | Note |
|---|---|---|
| `/bloccati` | Papà bloccati | Da Il mio profilo, voce "Papà bloccati" (sezione "Privacy e sicurezza") |
| `/papa/:uid` | Scheda (M2) | Menu ⋯ con "Segnala" e "Blocca" ([contatti.md](contatti.md) §3.1) |

Blocca e segnala sono fogli e dialoghi, senza percorso proprio.

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §7 sono vincolanti nel contenuto.

### 3.1 Blocca
Da menu ⋯ della scheda, menu ⋯ della chat, menu della riga in `/contatti`.
Dialogo: "Bloccare Luca?" — "Non vi vedrete più nell'app: né nell'elenco, né nei contatti,
né in chat. Le richieste e la conversazione si chiudono. Luca non riceve avvisi. Puoi sbloccarlo
quando vuoi da Il mio profilo." — "Annulla" / "Blocca" (colore di errore).
Esito: si torna alla schermata da cui si era partiti prima della scheda o della chat (elenco
vicini o Messaggi), snackbar "Hai bloccato Luca." Il papà sparisce subito da ogni elenco.

### 3.2 Papà bloccati (`/bloccati`)
- Riga fissa: "Chi blocchi non lo sa e non ti vede più nell'app."
- Elenco in ordine di blocco (più recente in alto): iniziale (nessuna foto: il profilo non si
  legge), nome salvato al momento del blocco, "Bloccato il 2 dicembre", pulsante "Sblocca" e
  menu con "Segnala".
- Sblocca: dialogo "Sbloccare Luca?" — "Tornerete a vedervi nell'app. Il contatto non torna
  da solo: per riprendere a scrivervi serve una nuova richiesta." — "Annulla" / "Sblocca".
  Snackbar "Hai sbloccato Luca."
- Stato vuoto: "Non hai bloccato nessuno."

### 3.3 Segnala un papà
Da menu ⋯ della scheda, della chat o da `/bloccati`. Foglio:
- Titolo "Perché vuoi segnalare Luca?"
- Riga in evidenza: "Se qualcuno è in pericolo, chiama subito il 112."
- Motivi (una sola scelta): "Profilo falso", "Linguaggio offensivo o molestie", "Spam,
  pubblicità o truffa", "Contenuti sessuali o inappropriati", "Comportamento preoccupante verso
  i bambini", "Altro".
- Campo "Vuoi aggiungere qualcosa? (facoltativo)" 0–500 caratteri; **obbligatorio** con "Altro"
  ("Scrivi almeno qualche parola").
- Nota: "Luca non saprà chi l'ha segnalato. Esamineremo la segnalazione al più presto."
- "Invia segnalazione". Esito: snackbar "Segnalazione inviata. Grazie." e, se non è già
  bloccato, un foglio "Vuoi anche bloccare Luca?" con "Blocca" (→ §3.1 senza ripetere il
  dialogo) e "Non ora".

### 3.4 Segnala un messaggio (M4)
Pressione lunga (e azione accessibile "Segnala messaggio") su un messaggio **ricevuto**; mai sui
propri. Foglio con il messaggio citato, poi gli stessi motivi di §3.3 **senza** "Profilo falso",
la stessa nota e lo stesso esito (con l'offerta di blocco).

### 3.5 Cosa vede chi è bloccato
Niente che riveli il blocco. Per B (bloccato da A):
- A sparisce da elenco vicini, contatti, richieste e Messaggi come se avesse nascosto il profilo
  o eliminato l'account;
- un link diretto alla scheda di A mostra "Questo profilo non è più disponibile." (testo di
  papa-vicini §3.2, identico per nascosto, sospeso, eliminato e bloccato);
- nessuna snackbar, nessun testo con "bloccato" riferito ad A.

### 3.6 Profilo sospeso (avviso al proprietario)
Se il proprio `profili/{uid}.sospeso == true` (messo da Bruno in console), banner fisso in Home,
Messaggi e Il mio profilo: "Il tuo profilo è sospeso: gli altri papà non lo vedono e non puoi
inviare richieste né messaggi. Se pensi che sia un errore scrivi a {indirizzo di supporto}."
L'indirizzo è una costante del designer in `lib/core/testi/` (**da fornire da Bruno**, §13;
fino ad allora il testo termina dopo "messaggi."). L'app resta usabile in lettura.

## 4. Regole di funzionamento

### 4.1 Il blocco è un'unica scrittura
Bloccare B è **un batch** del telefono di A:
1. crea `blocchi/{A}_{B}` (§5.1);
2. se esiste `contatti/{idCoppia}` in stato `inAttesa` o `accettata`, lo porta a `chiusa` con
   `chiusaDa = A` ([contatti.md](contatti.md) §4.2, T3/T4).
Le regole rifiutano il blocco se il documento della coppia resta aperto (RB2), così non può
esistere un blocco con un contatto ancora attivo. La conversazione non si cancella: diventa
illeggibile per entrambi finché dura il blocco ([chat.md](chat.md) §4.5).

### 4.2 Effetti del blocco (in entrambe le direzioni, salvo dove indicato)

| Sezione | Effetto | Come si ottiene | Milestone |
|---|---|---|---|
| Papà vicini | Nessuno dei due compare nell'elenco dell'altro | Filtro `uidEsclusi` sul telefono (§5.3): le regole non possono controllare i blocchi per ogni risultato di una query (papa-vicini §6.4) | M3 |
| Scheda `/papa/:uid` | "Questo profilo non è più disponibile." | Regola `get` di `profili` (RB8) + filtro | M3 |
| Foto profilo | Non scaricabile dall'altro | Regola di Storage con `firestore.exists` (RB9) | M3 |
| Richieste | Quella in corso si chiude; nessuna nuova, in nessuna direzione | Batch di §4.1 + regola RC8 | M3 |
| Contatti | Il contatto si chiude e sparisce dagli elenchi | Batch di §4.1 | M3 |
| Chat 1:1 | La conversazione sparisce da Messaggi di entrambi; nessuno legge né scrive | Regole dei messaggi (RM in [chat.md](chat.md)) + filtro dell'elenco | M4 |
| Contatore di Messaggi | Non conta conversazioni e richieste dei bloccati | Filtro | M3–M4 |
| Eventi | Requisiti per `eventi.md`: nessuno dei due vede gli eventi **organizzati** dall'altro né vi partecipa; a un evento di un terzo possono partecipare entrambi, ma nell'elenco partecipanti e nella chat dell'evento ciascuno non vede nome e messaggi dell'altro (filtro sul telefono) | Da specificare in M5 | M5 |
| Notifiche | Nessuna notifica causata dal bloccato (messaggi, richieste, eventi) | Requisito per la Function di `notifiche.md` | M6 |
| Affidabilità | Il blocco non entra nel calcolo e non si valuta un bloccato | affidabilita.md §8–§9 | M5 |
| Segnalazioni | Chi blocca può comunque segnalare (anche dopo) | Regola RG11 | M3 |

### 4.3 Sblocco
Sbloccare = cancellare `blocchi/{A}_{B}` (solo A). Dopo lo sblocco i due tornano a vedersi; il
contatto **non** si riapre: resta `chiusa` con `chiusaDa = A`, quindi A può chiedere di nuovo il
contatto dopo 24 ore e B dopo 30 giorni dal blocco ([contatti.md](contatti.md) §4.3). La
conversazione torna leggibile in sola lettura ("Non siete più in contatto.").

### 4.4 Blocchi incrociati
Se A blocca B e poi B blocca A (es. da un vecchio link), esistono due documenti distinti
(`A_B` e `B_A`); per tornare a vedersi vanno cancellati entrambi, ciascuno dal suo autore.
Bloccare due volte la stessa persona non crea un secondo documento (la regola lo nega e l'app
lo tratta come "già bloccato").

### 4.5 Segnalazioni
- Una segnalazione è un documento nuovo in `segnalazioni` (§5.2), scritto una volta e mai più
  letto o modificato dal client.
- Si può segnalare la stessa persona più volte (ogni episodio è un documento); non c'è limite
  nell'MVP: Bruno valuta a mano e un'ondata di segnalazioni non sospende nessuno in automatico.
- Bruno le esamina dalla console filtrando per `creataIl`; se serve mette `profili/{uid}.sospeso
  = true` (meccanismo di M1). I campi `esito` e `valutataIl` sono riservati alla console (§12).

## 5. Dati

### 5.1 `blocchi/{bloccante}_{bloccato}`
Sostituisce l'abbozzo di modello-dati §5.

| Campo | Tipo | Note |
|---|---|---|
| `bloccante` | string | uid di chi blocca; `== request.auth.uid` alla creazione |
| `bloccato` | string | uid di chi è bloccato; diverso da `bloccante` |
| `nomeBloccato` | string | 2–30 caratteri: il nome visualizzato al momento del blocco, solo per l'elenco di §3.2 (chi blocca non può più leggere il profilo dell'altro) |
| `creatoIl` | timestamp | Ora del server |

- Lettura: `bloccante` e `bloccato` (get e query filtrate sul proprio uid: `bloccante == me`
  oppure `bloccato == me`). Il bloccato deve poter leggere i blocchi che lo riguardano per
  nascondere chi lo ha bloccato (§5.3, rischio in §8.1).
- Scrittura: creazione e cancellazione solo da `bloccante`; mai modifiche.

### 5.2 `segnalazioni/{id}` (id automatico)

| Campo | Tipo | Note |
|---|---|---|
| `autore` | string | `== request.auth.uid` |
| `tipo` | string | `utente` o `messaggio` (M5 aggiunge `evento`; `affidabilita` arriva con Blaze, §12) |
| `segnalato` | string | uid della persona segnalata (per `messaggio`: l'autore del messaggio); diverso da `autore` |
| `motivo` | string | `profiloFalso` (solo con `tipo utente`), `molestie`, `spam`, `inappropriato`, `minori`, `altro` |
| `nota` | string | 0–500 caratteri; almeno 1 carattere non spazio se `motivo == 'altro'` |
| `chatId` | string o null | Solo per `messaggio` |
| `messaggioId` | string o null | Solo per `messaggio` |
| `testoMessaggio` | string o null | Solo per `messaggio`: copia esatta del testo, così la prova resta anche se in futuro il messaggio venisse cancellato (M6) |
| `creataIl` | timestamp | Ora del server |
| `esito`, `valutataIl` | — | **Mai** scritti dal client; riservati alla console (§12) |

Nessuna lettura, modifica o cancellazione dal client. Sostituisce l'abbozzo di modello-dati §5
(`oggettoId` diventa `segnalato` + `chatId`/`messaggioId`).

### 5.3 Insieme `uidEsclusi` (aggancio di papa-vicini §6.4)
Provider dello sviluppatore, in tempo reale:
`uidEsclusi = {mio uid} ∪ {bloccato | blocchi con bloccante == me} ∪ {bloccante | blocchi con
bloccato == me}`. È applicato **prima di mostrare** (nessun "lampeggio") a: elenco vicini (M2,
già predisposto), scheda (se l'uid è escluso si mostra "non disponibile" senza leggere il
profilo), richieste e contatti ([contatti.md](contatti.md)), elenco delle conversazioni e
contatore ([chat.md](chat.md)); in M5 a eventi, partecipanti e chat dell'evento. Quando
l'insieme cambia, gli elenchi già caricati si rifiltrano in memoria senza nuove query.

## 6. Servizi e provider (contratto per il designer)
Indicativi; i nomi definitivi nella consegna dello sviluppatore:
- `RepositorySicurezza`: `blocca(uid, nome)` (batch di §4.1), `sblocca(uid)`,
  `ascoltaBloccatiDaMe()`, `ascoltaChiMiHaBloccato()` (solo per `uidEsclusi`, mai esposto
  all'interfaccia), `segnalaUtente(uid, motivo, nota)`, `segnalaMessaggio(chatId, messaggio,
  motivo, nota)`; errori `EccezioneSicurezza` (`nessunaRete`, `giaBloccato`, `sconosciuto`).
- Provider: `uidEsclusiProvider` (sostituisce quello di M2), `bloccatiProvider` (elenco per
  `/bloccati`), `profiloSospesoProvider` (bool, dal proprio profilo).
- Validatore puro della nota (motivo `altro` ⇒ non vuota; ≤ 500).

## 7. Errori e casi limite

| Situazione | Comportamento / messaggio (contenuto vincolante) |
|---|---|
| Nessuna rete al blocco, allo sblocco o alla segnalazione | "Nessuna connessione. Riprova." Il blocco **non** si mette in coda: deve essere confermato dal server prima di mostrarsi riuscito (10 s) |
| Blocco di chi è già bloccato | Trattato come riuscito: "Hai bloccato Luca." |
| Blocco mentre B sta scrivendo un messaggio o una richiesta | La scrittura di B è rifiutata dalle regole; l'app di B mostra il messaggio generico di [chat.md](chat.md) §8 o [contatti.md](contatti.md) §8, mai "sei stato bloccato" |
| Blocco con la scheda dell'altro aperta sul telefono di B | Alla prossima lettura la scheda passa a "Questo profilo non è più disponibile." |
| Segnalazione con motivo "Altro" senza nota | Errore sotto il campo "Scrivi almeno qualche parola." e invio non attivo |
| Segnalazione di un messaggio proprio | Azione non offerta (e negata dalle regole) |
| Segnalazione inviata due volte per un doppio tocco | Pulsante disattivato durante l'invio: un solo documento |
| Profilo del segnalato eliminato nel frattempo | "Questo profilo non è più disponibile." (regola RG3) |
| Proprio profilo sospeso | Banner di §3.6; blocca, sblocca e segnala restano possibili |
| Errore inatteso | "Qualcosa è andato storto. Riprova." (nel log solo il tipo di errore) |
| Lettore di schermo | Le azioni del menu ⋯ hanno etichette complete ("Blocca Luca", "Segnala Luca") |

## 8. Privacy e sicurezza

### 8.1 Il bloccato non viene avvisato: limite dichiarato
L'interfaccia non mostra mai a B di essere stato bloccato (§3.5). Tecnicamente però il telefono
di B riceve i documenti `blocchi` che lo riguardano, perché senza un server (piano Spark, niente
Cloud Functions) è l'unico modo di togliere A dall'elenco dei vicini di B. Un client modificato
potrebbe quindi scoprire **che** A lo ha bloccato (non altro: nessun motivo, nessun dato di A
oltre al suo uid, già noto a B). **Rischio residuo accettato** per l'MVP; da rivedere con Blaze
(elenco dei vicini servito da una Function che filtra i blocchi lato server).

### 8.2 Segnalazioni
- Leggibili solo dalla console (Bruno); nessun utente, nemmeno l'autore o il segnalato, può
  leggerle (RG7). Il segnalato non sa chi lo ha segnalato.
- La copia del testo del messaggio (`testoMessaggio`) è il minimo necessario come prova.
- Conservazione proposta: 12 mesi dalla decisione di Bruno, poi cancellazione manuale; da
  validare prima della beta (come per le valutazioni di affidabilità).
- Bruno legge una conversazione dalla console **solo** per esaminare una segnalazione che la
  riguarda (impegno dichiarato nell'informativa, §8.3).

### 8.3 Informativa (versione unica per M3–M4)
Nuova versione **`2026-12-chat-provvisoria`** (gli utenti ripassano da Consensi con il
meccanismo esistente). Frasi da aggiungere (designer in `testi_legali.dart`, versione dello
sviluppatore in `VersioniConsensi`):
- "Quando chiedi il contatto a un papà, lui vede il tuo profilo e il saluto che scrivi. Puoi
  scrivere solo ai papà che hanno accettato il tuo contatto."
- "I messaggi sono di solo testo e sono conservati sui server di Firebase (Google) finché uno
  dei due non elimina l'account. Non sono cifrati end-to-end: li leggiamo solo per esaminare una
  segnalazione."
- "Se blocchi un papà non vi vedete più nell'app; lui non riceve avvisi."
- "Se segnali un papà o un messaggio, conserviamo la segnalazione (con il testo del messaggio
  segnalato) per esaminarla, per al massimo 12 mesi dalla decisione. Chi è segnalato non sa chi
  l'ha segnalato."
- "Contiamo quante richieste di contatto invii ogni giorno per limitare gli abusi."

### 8.4 Altro
- Nessuna posizione, nessun dato sui figli, nessun allegato in blocchi e segnalazioni.
- Log: nessun uid altrui, nessun motivo, nessuna nota; solo il tipo di errore.
- Il blocco è disponibile anche a chi ha il profilo nascosto o sospeso.

## 9. Regole attese (Firestore e Storage)

Restano valide R1–R16, RP1–RP39, RS1–RS10, RV1–RV15 e le regole di [contatti.md](contatti.md)
(RC) e [chat.md](chat.md) (RM). A, B, C verificati con profilo disponibile salvo indicazione.

**Blocchi e loro effetti**
| # | Caso | Esito atteso |
|---|---|---|
| RB1 | A crea `blocchi/A_B` con i quattro campi validi (`creatoIl == request.time`), senza documento `contatti/{A_B}` | Consentito |
| RB2 | A crea `blocchi/A_B` con `contatti/{A_B}` `accettata` (o `inAttesa`) chiuso nello stesso batch → consentito; senza chiuderlo → negato | Come indicato |
| RB3 | A crea `blocchi/B_A` o `blocchi/A_A`; `bloccante != A`; `bloccato == A`; un campo in più o mancante; `creatoIl` non del server; `nomeBloccato` di 1 o 31 caratteri | Negato |
| RB4 | Utente non verificato o non autenticato crea un blocco | Negato |
| RB5 | A ricrea `blocchi/A_B` già esistente o lo modifica | Negato |
| RB6 | A cancella `blocchi/A_B` → consentito; B o C lo cancellano → negato | Come indicato |
| RB7 | A e B leggono con `get` `blocchi/A_B` → consentito; C → negato. A con query `bloccante == A` e B con query `bloccato == B` → consentito; query senza filtro sul proprio uid, o A con `bloccato == C` → negato | Come indicato |
| RB8 | Con `blocchi/A_B`: B legge `profili/A` e A legge `profili/B` → negato (anche se contatti o visibili); ciascuno legge il proprio → consentito; dopo lo sblocco B legge `profili/A` visibile → consentito | Come indicato |
| RB9 | Con `blocchi/A_B`: B scarica `profili/A/foto.jpg` e A scarica `profili/B/foto.jpg` → negato; C scarica entrambe → consentito | Come indicato |

**Segnalazioni**
| # | Caso | Esito atteso |
|---|---|---|
| RG1 | A crea una segnalazione `tipo utente` su B con motivo valido, nota `''`, campi messaggio nulli, `creataIl == request.time` | Consentito |
| RG2 | Motivo `altro` con nota vuota o di soli spazi; nota di 501 caratteri; motivo non in elenco | Negato |
| RG3 | `segnalato == A`; `segnalato` senza documento in `profili` | Negato |
| RG4 | `autore != A`; campo `esito` o `valutataIl` presente; un campo in più; `creataIl` non del server; utente non verificato | Negato |
| RG5 | A, membro di `chat/{A_B}`, segnala un messaggio di B con `testoMessaggio` uguale al testo | Consentito |
| RG6 | Segnalazione di un proprio messaggio; `testoMessaggio` diverso; C segnala un messaggio di `chat/{A_B}`; messaggio inesistente; `segnalato` diverso dall'autore del messaggio; `profiloFalso` con `tipo messaggio` | Negato |
| RG7 | Autore, segnalato o altri leggono (`get` o query) `segnalazioni` | Negato |
| RG8 | Modifica o cancellazione di una segnalazione da chiunque | Negato |
| RG9 | `tipo` `evento` o `affidabilita` | Negato (fino a M5 / Blaze) |
| RG10 | Con `blocchi/A_B` esistente, A segnala B (`tipo utente`) | Consentito |

Note per lo sviluppatore:
- `allow get` di `profili` diventa: proprietario, **oppure** nessun blocco tra i due **e**
  (profilo visibile **oppure** profilo completo e non sospeso con relazione `inAttesa` o
  `accettata`, [contatti.md](contatti.md) RC21–RC22). `allow list` resta quella di M2 (il filtro
  dei blocchi sulle query è sul telefono).
- Storage: `allow read` della foto aggiunge i due `firestore.exists()` sui blocchi.
- RG5/RG6: la regola legge il messaggio con `get()` e la chat per i membri.

## 10. Criteri di accettazione

Metodo: **E** emulatore, **W** unit/widget test, **C** controllo del codice. Dati di prova di
[contatti.md](contatti.md) §11.1; per i messaggi quelli di [chat.md](chat.md) §11.1.

**Blocco** (roadmap M3, criterio 3)
- CS1 (E+W) A blocca B dalla scheda dopo il dialogo: esiste `blocchi/A_B` con `nomeBloccato`
  "Luca"; l'eventuale `contatti/{A_B}` è `chiusa` con `chiusaDa A`; A torna all'elenco con la
  snackbar e B non compare più nell'elenco dei vicini di A.
- CS2 (E+W) Nell'app di B (stessi dati): A non compare nell'elenco dei vicini, nei contatti, nelle
  richieste né in Messaggi; `/papa/<uid di A>` mostra "Questo profilo non è più disponibile."
- CS3 (E) Dopo il blocco nessuno dei due può inviare una richiesta all'altro (RC8) né leggere o
  scrivere la loro conversazione (RM in [chat.md](chat.md)); la foto dell'uno non è scaricabile
  dall'altro (RB9).
- CS4 (W) Con l'elenco dei vicini già caricato sul telefono di A, un blocco creato da B toglie B
  dall'elenco di A senza nuove query e senza che B compaia per un istante (rifiltro in memoria).
- CS5 (C+W) Nell'app di B nessun testo contiene "blocc" riferito ad A; la schermata "non
  disponibile" è identica per un profilo bloccato, nascosto e inesistente.

**Sblocco**
- CS6 (E+W) `/bloccati` mostra Luca con iniziale, nome salvato e data; dopo "Sblocca" il
  documento non esiste più, B torna nell'elenco dei vicini di A e la scheda di B mostra lo stato
  "In attesa di riaprire" con la data a 24 ore ([contatti.md](contatti.md) §2); la conversazione è
  di nuovo leggibile in sola lettura.

**Segnalazioni** (roadmap M3, criterio 4)
- CS7 (E+W) A segnala B con "Profilo falso": esiste un documento in `segnalazioni` con `autore A`,
  `tipo utente`, `segnalato B`, `motivo profiloFalso`, `creataIl`; nessun altro campo; segue
  l'offerta di bloccare.
- CS8 (W) Con "Altro" e nota vuota l'invio non è attivo; il foglio mostra la riga del 112.
- CS9 (E+W) A segnala un messaggio di B con pressione lunga: il documento ha `tipo messaggio`,
  `chatId`, `messaggioId` e `testoMessaggio` uguale al testo; sui propri messaggi l'azione non c'è
  e il foglio dei messaggi non offre "Profilo falso".
- CS10 (E) Nessun utente (autore, segnalato, terzi) legge le segnalazioni (RG7).

**Profilo sospeso e regole**
- CS11 (W) Con il proprio profilo sospeso compare il banner di §3.6 in Home, Messaggi e Il mio
  profilo; "Chiedi il contatto" e la barra di scrittura della chat non sono disponibili.
- CS12 (E) Le regole RB1–RB9 e RG1–RG10 danno l'esito atteso; RS1–RS10 e le regole precedenti
  restano verdi.
- CS13 (C) L'informativa contiene le frasi di §8.3 e la versione corrente è
  `2026-12-chat-provvisoria`.
- CS14 (W) Dialoghi e fogli di blocca, sblocca e segnala, `/bloccati` vuota e piena, banner del
  sospeso: in chiaro e scuro, a 360 dp e con testo al 200% senza overflow.
- CS15 (C) Nei log di blocchi e segnalazioni non compaiono uid altrui, motivi né note.

## 11. Suddivisione dei compiti
Passi, prerequisiti e modelli in [consegne/M3-M4-contatti-chat.md](../consegne/M3-M4-contatti-chat.md).

| Agente | Compiti |
|---|---|
| sviluppatore | Modelli `Blocco`, `Segnalazione`, motivi in costante; `RepositorySicurezza` (batch del blocco); `uidEsclusiProvider` reale; `bloccatiProvider`, `profiloSospesoProvider`; regole RB1–RB8, RG1–RG10 e `get` di `profili`; Storage RB9; versione dell'informativa; percorso `/bloccati`; dati di prova; manuale; test unitari |
| designer | Menu ⋯ con Segnala/Blocca in scheda, chat e `/contatti`; dialoghi di blocco e sblocco; foglio di segnalazione (utente e messaggio) con il 112 e l'offerta di blocco; `/bloccati`; banner del profilo sospeso; testi e informativa di §8.3 |
| tester | Test RB1–RB9, RG1–RG10 sull'emulatore (Firestore e Storage); verifica CS1–CS15; regressione di M2 con il filtro dei bloccati (CV20) |

## 12. Rinviato: esito delle segnalazioni e affidabilità (piano Blaze)

Per la delega di Bruno (nessuna spesa) e la decisione già registrata (affidabilità senza Blaze
fino a M6), restano **fuori da M3**:
- il campo `esito` (`accolta`/`respinta`) e `valutataIl` scritti da Bruno con effetto
  automatico sul livello: oggi Bruno può annotarli in console, ma nessun codice li usa;
- la Cloud Function `ricalcolaAffidabilita` e le collezioni `affidabilita/*` (AFF.4), criteri
  CAF6–CAF9;
- "Chiedi un controllo" (segnalazione di tipo `affidabilita`, AFF.5).
Le regole di M3 già impediscono al client di scrivere `esito` (RG4) e di creare il tipo
`affidabilita` (RG9), quindi la parte rinviata si aggiunge senza migrazioni. Ripresa: con
l'attivazione di Blaze (M6 o prima, decisione di Bruno).

## 13. Scelte prese in vece di Bruno da rivedere

1. **Blocco simmetrico** e immediato su tutte le sezioni; lo sblocco non riapre il contatto.
2. **Il bloccato riceve sul telefono i blocchi che lo riguardano** per nasconderli: rischio
   residuo (§8.1) accettato fino a una soluzione con Cloud Function.
3. **Nome salvato nel blocco** (`nomeBloccato`) per l'elenco dei bloccati, invece di consentire a
   chi blocca di leggere il profilo dell'altro.
4. **Copia del testo nella segnalazione di un messaggio** come prova.
5. **Motivi di segnalazione** con la voce "Comportamento preoccupante verso i bambini" e la riga
   del 112.
6. **Nessun limite alle segnalazioni** e nessuna sospensione automatica.
7. **Conservazione delle segnalazioni 12 mesi** dalla decisione (da validare prima della beta).
8. **Indirizzo di supporto** nel banner del profilo sospeso: da fornire da Bruno.
9. **Esito delle segnalazioni e affidabilità con Cloud Function rinviati** (§12).
