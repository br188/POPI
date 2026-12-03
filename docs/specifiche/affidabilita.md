# Specifica — Affidabilità dei papà

Passo AFF.1 di [BACKLOG.md](../BACKLOG.md) · Milestone M1 (nulla di visibile), M2 (livello base), M3 (segnalazioni accolte), M5 (valutazioni dopo gli eventi) · Autore: project-manager
Dati di riferimento: [modello-dati.md](modello-dati.md). Prerequisiti: [profilo.md](profilo.md) e, per le parti successive, `contatti.md`, `sicurezza.md`, `eventi.md` (da scrivere).

> **Richiesta di Bruno del 2026-12-02:** "più che altro metti una valutazione di affidabilità,
> come fa Tablo", come risposta ai profili falsi. Questa specifica **completa** (non
> sostituisce) le misure minime di [profilo.md §7.8](profilo.md): quelle alzano il costo di
> creare un profilo, l'affidabilità fa emergere nel tempo chi si comporta bene.

## 1. Come funzionano le app simili (solo i meccanismi)

Sintesi da fonti pubbliche; nessun testo o grafica è riutilizzato.

| App | Chi valuta chi e quando | Cosa si mostra | Anti-abuso | Fonte |
|---|---|---|---|---|
| **Tablo** (cene sociali, Italia) | **Fonti scarse.** Non ho trovato documentazione pubblica di un sistema di valutazioni. L'unico meccanismo confermato è nella scheda dell'App Store: prima di accettare una persona si può vedere se è stata **già segnalata** in passato | L'esistenza di segnalazioni precedenti, non un voto | Segnalazioni | [App Store](https://apps.apple.com/it/app/tablo/id1458474674) |
| **BlaBlaCar** | Dopo ogni viaggio autista e passeggeri si valutano **a vicenda**, entro una finestra di 14 giorni | Voto medio e numero di recensioni sul profilo | Il voto ricevuto si vede solo dopo aver valutato a propria volta (contro le ritorsioni); solo chi ha viaggiato insieme | [blog BlaBlaCar](https://blog.blablacar.com/blog/inside-story/in-trust-we-trust) |
| **Meetup** | Gli iscritti che hanno detto "partecipo" sono invitati a dare un feedback dopo l'evento; facoltativo, non modificabile; chi non è andato può rispondere "non sono andato" | Media degli eventi del gruppo (pubblica da aprile 2025 secondo la documentazione, che però è in parte incoerente) | Solo chi ha confermato la presenza; la presenza è tracciata a parte dall'organizzatore | [aiuto Meetup](https://help.meetup.com/hc/en-us/articles/360013054151-Viewing-event-feedback-from-members), [novità prodotto](https://product.meetup.com/group-ratings-are-now-public-4EKssU) |

Peanut non è stato approfondito (nessuna fonte pubblica trovata sul suo meccanismo).

**Cosa prendiamo:** valutazione solo tra chi ha partecipato allo stesso evento (Meetup,
BlaBlaCar); finestra breve (BlaBlaCar); valutazioni **mai visibili singolarmente** (versione
più forte dell'idea di BlaBlaCar); la segnalazione come segnale di sicurezza (Tablo).
**Cosa evitiamo:** voto numerico in stelle e commenti pubblici liberi.

## 2. Obiettivo e storie utente

Ogni papà ha un **livello di affidabilità** a tre gradini, mostrato accanto al nome. Serve a
distinguere chi partecipa davvero e rispetta gli altri da un profilo appena creato o falso,
senza mai mostrare un voto numerico o giudizi sul singolo.

- Come papà voglio vedere se un altro papà è "nuovo" o già conosciuto dalla comunità **per**
  decidere se fidarmi a incontrarlo.
- Come papà voglio capire **come** è calcolato il mio livello e cosa fare per crescere **per**
  non sentirmi giudicato da un meccanismo opaco.
- Come papà voglio dire in modo rapido e privato com'è andata con chi ho incontrato a un
  evento **per** aiutare gli altri, senza esporre nessuno né espormi a ritorsioni.
- Come organizzatore voglio che chi prenota e non si presenta senza avvisare pesi sul suo
  livello **per** non sprecare posti.
- Come papà voglio che una valutazione ingiusta non mi rovini e poter chiedere un controllo.

### 2.1 I livelli

| Livello | Nome in interfaccia | Significato |
|---|---|---|
| 0 | **Nuovo** | Profilo giovane o ancora poco attivo. Nessun giudizio negativo implicito |
| 1 | **Attivo** | Profilo completo, non recente, con partecipazioni reali (da M5) |
| 2 | **Affidabile** | La comunità lo ha valutato in modo positivo e costante |

Regole di interfaccia: niente numeri, percentuali, stelle, classifiche o confronti. Un
livello **può scendere** (di un gradino alla volta) ma l'interfaccia non mostra mai "perché":
il dettaglio è solo nel riepilogo privato del proprietario (§6.3). Non esiste un livello
"sospetto" mostrato: i problemi gravi si gestiscono con segnalazioni e `sospeso`
(profilo.md §7.8), non con un'etichetta.

## 3. Segnali e quando nascono

| # | Segnale | Fonte | Disponibile da | Ruolo |
|---|---|---|---|---|
| S1 | Email verificata | Auth (già richiesta per ogni profilo visibile) | M1 | Condizione di base, non distingue |
| S2 | Anzianità del profilo | `profili.creatoIl` (data del server, immutabile) | M1 | Soglie 14 e 60 giorni |
| S3 | Completezza | `profili`: ne bastano 2 su 3 tra foto, presentazione e figli, più interessi e zona (sempre presenti) | M1 | Soglia per "Attivo" |
| S4 | Segnalazioni accolte | `segnalazioni`, con esito deciso da Bruno in console | M3 | Penalità; le non accolte non contano |
| S5 | Eventi a cui ha partecipato davvero | `partecipanti/{uid}.presenza == 'presente'` | M5 | Segnale positivo principale |
| S6 | Valutazioni dei partecipanti | `eventi/{id}/valutazioni` (§5) | M5 | Positivo/negativo, pesi in §5.3 |
| S7 | Assenze senza preavviso | `presenza == 'assente'` e iscrizione non ritirata almeno 3 ore prima dell'inizio | M5 | Penalità lieve |

**Segnali volutamente esclusi:** numero di contatti, di messaggi o di blocchi ricevuti. I
blocchi sono privati e facili da usare contro qualcuno; contatti e messaggi si gonfiano con
profili finti. Posizione, figli e ogni altro dato personale non entrano nel calcolo.

### 3.1 Regole di livello (soglie provvisorie, in una costante modificabile)

- **Nuovo:** tutto ciò che non soddisfa "Attivo".
- **Attivo:** S1 + profilo di almeno 14 giorni + S3 + (da M5) almeno 1 evento con presenza
  confermata. In M2–M4, dove gli eventi non esistono, bastano S1+S2+S3.
- **Affidabile** (solo da M5): profilo di almeno 60 giorni + almeno 3 eventi con presenza
  confermata + almeno 3 valutazioni ricevute da **almeno 3 persone diverse**, con esito
  positivo pesato di almeno 80% + al più 1 assenza senza preavviso negli ultimi 5 impegni +
  nessuna segnalazione accolta negli ultimi 90 giorni.
- **Discesa:** da Affidabile ad Attivo se una condizione non è più vera; da Attivo a Nuovo
  per una segnalazione accolta negli ultimi 30 giorni o 2 assenze senza preavviso negli
  ultimi 3 impegni. Il ricalcolo avviene a ogni nuovo segnale e una volta al giorno (§7.2).
- Un profilo `sospeso` o con `visibile == false` non mostra nessun livello agli altri.

## 4. Cosa nasce in quale milestone

| Milestone | Cosa entra | Come è calcolato | Cloud Function? |
|---|---|---|---|
| **M1** | Nulla di visibile agli altri. In "Il mio profilo", scheda "Come crescere" (solo per il proprietario) con S2, S3 e le soglie. Nessun campo nuovo nel profilo (§7.1) | Sul telefono, a scopo informativo | No |
| **M2** | Livello **Nuovo/Attivo** accanto al nome negli elenchi e nel profilo pubblico; pagina "Come funziona l'affidabilità" | Derivato dai campi pubblici del profilo (S2, S3) | No: nessun permesso dipende dal livello |
| **M3** | S4: segnalazioni accolte. Bruno decide l'esito dalla console e il livello ne tiene conto | Cloud Function (§7.2) | **Sì** |
| **M5** | S5, S6, S7 e il livello **Affidabile**: presenze, valutazioni dopo l'evento, assenze | Cloud Function | **Sì** |
| **Post-MVP (P5)** | Verifica d'identità opzionale come segnale aggiuntivo; ricorsi strutturati | | |

Motivo del doppio regime: fino a M2 il livello è solo informativo e deducibile da dati che il
papà può già scrivere nel proprio profilo (nessun vantaggio a manometterlo, e nessun permesso
ne dipende). Da quando entrano segnali che il papà **non deve poter toccare** (S4–S7) il
calcolo passa al server, che diventa l'**unica fonte** del livello, anche per Nuovo/Attivo
(il calcolo sul telefono resta solo per la scheda "Come crescere").

## 5. Valutare dopo un evento (M5)

### 5.1 Chi, quando, cosa
1. L'evento è finito. Solo l'**organizzatore** segna le presenze entro 48 ore (`presente` o
   `assente` per ogni iscritto). Chi è segnato assente a torto può contestare (§9).
2. Ogni partecipante **presente** riceve per 7 giorni dalla fine dell'evento l'invito a
   valutare, **uno per uno, gli altri presenti** (organizzatore compreso), con una sola
   domanda: "Rifaresti un'uscita con lui?" **Sì / Non proprio**. Facoltativa e saltabile.
3. Con "Non proprio" si scelgono **fino a 2 motivi da un elenco chiuso** (es. "Non
   puntuale", "Poco rispettoso", "Non era come nel profilo", "Mi ha fatto sentire a
   disagio"). **Nessun commento libero**, né pubblico né privato. Per comportamenti gravi
   resta la segnalazione di `sicurezza.md`, esplicita e distinta.
4. L'autore vede di aver già valutato qualcuno; **il destinatario non vede mai le singole
   valutazioni né chi le ha date**, nemmeno nel riepilogo privato (solo effetti aggregati).

### 5.2 Protezioni contro gli abusi

| Rischio | Protezione |
|---|---|
| Valutare chi non si conosce | Solo coppie con `presenza == 'presente'` nello **stesso** evento; lo verificano le regole Firestore |
| Voti multipli | Un documento per coppia ed evento (`id = autore_destinatario`), solo creazione, non modificabile né cancellabile |
| Valutazioni a distanza di tempo | Finestra di 7 giorni dalla fine dell'evento, sull'orario del server |
| Ritorsioni | Valutazioni non visibili al destinatario; un "Non proprio" dato da chi ne ha appena ricevuto uno dalla stessa persona nello stesso evento pesa metà |
| Autori sempre negativi | Se un autore ha dato "Non proprio" a più dell'80% delle persone valutate (almeno 5 valutazioni), le sue negative pesano metà |
| Profili finti che si lodano | Il valutatore deve avere profilo di almeno 14 giorni ed essere almeno Attivo; la stessa coppia conta **al più una volta ogni 90 giorni**; per Affidabile servono 3 persone diverse (§3.1) |
| Eventi finti | Un evento conta (S5, S6) solo con almeno 3 presenti; un organizzatore con più del 50% di assenze segnate negli ultimi eventi viene escluso dal calcolo e segnalato a Bruno |
| Organizzatore che segna assente chi c'era | Le assenze pesano poco, si possono contestare (§9) e una contestazione accolta le cancella |
| Chi non valuta | Nessuna penalità |

### 5.3 Pesi
- Esito positivo: 1. Negativo normale: 1. Ritorsivo o da autore "sempre negativo": 0,5.
- Un singolo "Non proprio" non fa mai scendere di livello da solo: conta nella percentuale di §3.1.
- Le valutazioni entrano nel livello solo con almeno 3 autori distinti (anche per non rendere identificabile l'autore); sotto quella soglia si conservano ma non pesano.

## 6. Schermate e testi (indicazioni per il designer)

### 6.1 Dove compare il livello
- Chip accanto al nome nell'elenco di M2, nel profilo pubblico, nella richiesta di contatto,
  nell'elenco partecipanti di un evento. Testo "Nuovo", "Attivo", "Affidabile"; non solo
  colore (anche icona e testo, per l'accessibilità).
- Nessuna classifica, ordinamento o filtro "solo Affidabili" in MVP (da rivedere dopo la beta).

### 6.2 "Come funziona l'affidabilità" (da M2, completata in M3 e M5)
Pagina raggiungibile dal chip nella scheda di un papà e dal profilo (il chip dell'elenco
è informativo: papa-vicini.md §7): spiega i tre livelli, quali segnali contano
e quali no, che nessuno vede le valutazioni singole, che il livello non è un giudizio sulla
persona. Testi in `lib/core/testi/`.

### 6.3 Riepilogo privato (in "Il mio profilo")
Scheda "Come crescere" da M1; da M5 anche: livello, cosa manca per il successivo (es.
"ancora 1 evento"), presenza di segnalazioni accolte e di assenze senza preavviso recenti
(come conteggio, mai con nomi) e il pulsante "Chiedi un controllo" (§9). Non mostra chi ha
valutato.

### 6.4 Valutazione dopo l'evento (M5)
Avviso nell'evento concluso, elenco dei presenti con "Sì / Non proprio" per ciascuno,
saltabile, conferma neutra. Stati: finestra scaduta, nessun altro presente, rete assente,
già valutato.

## 7. Dati e regole

### 7.1 M1 e M2: nessuna modifica a `profili`
Il livello **non** si salva in `profili/{uid}`: le regole del client ammettono lì solo i campi
di profilo.md §5.5 e un campo scritto da una funzione ne spezzerebbe i controlli. Per M1 non
servono campi né regole nuove, con due verifiche (richieste allo sviluppatore, vedi
resoconto): `profili.creatoIl` resta immutabile (già previsto) e le regole di default
**negano** ogni accesso alle collezioni di §7.2.

### 7.2 Dal M3: collezioni e Cloud Function
**Serve una Cloud Function** (piano Blaze, vedi §12): il livello nasce da segnali che il
papà non deve poter scrivere (S4–S7) e da dati di altri papà (valutazioni) che per regola non
può leggere. Un calcolo sul telefono sarebbe falsificabile e non potrebbe usare le
valutazioni. Le funzioni scrivono con l'Admin SDK, che ignora le regole.

| Percorso | Campi | Lettura | Scrittura |
|---|---|---|---|
| `affidabilita/{uid}` (pubblico) | `livello` (0/1/2), `ricalcolatoIl` | Chi può leggere `profili/{uid}` (stesse condizioni di visibilità, sospensione e blocco) | **Nessuna dal client**; solo funzione |
| `utenti/{uid}/affidabilita/riepilogo` (privato) | `livello`, `eventiPresenti`, `assenzeRecenti`, `segnalazioniAccolte90g`, `prossimoPasso` (codice), `ricalcolatoIl` | Solo il proprietario | Solo funzione |
| `eventi/{id}/valutazioni/{autore_destinatario}` (M5) | `autore`, `destinatario`, `esito` (`si`/`nonProprio`), `motivi` (0–2 codici dall'elenco chiuso), `creataIl` | Solo l'autore, solo il proprio documento; mai il destinatario | `create` dall'autore se: `autore == uid`, `autore != destinatario`, entrambi `presente` in `partecipanti`, evento finito, `request.time` entro 7 giorni dalla fine, solo i campi indicati; **mai** `update`/`delete` |
| `eventi/{id}/partecipanti/{uid}` (M5, campi aggiunti) | `presenza` (`presente`/`assente`/assente), `presenzaSegnataIl` | Come previsto da `eventi.md` | `presenza` scritta solo dall'organizzatore, mai da chi è segnato, e solo da `inizio` a `fine` + 48 h |
| `segnalazioni/{id}` (M3, campi aggiunti) | `esito` (`accolta`/`respinta`/assente), `valutataIl` | Nessuna dal client | `esito` solo da Bruno in console; il client non lo scrive |

**Funzioni:** `ricalcolaAffidabilita(uid)`, invocata (a) da trigger alla scrittura di una
valutazione, di `presenza` o dell'esito di una segnalazione, (b) da un'esecuzione giornaliera
per le soglie temporali (anzianità, finestre di 30/90 giorni). Idempotente, ricalcola da dati
sorgente, scrive solo se il risultato cambia; legge al più gli ultimi 20 impegni e le
valutazioni degli ultimi 12 mesi. Alla cancellazione dell'account (M6) si anonimizzano le
valutazioni date e si ricalcola per chi le aveva ricevute.

## 8. Privacy e GDPR

- **Trasparenza:** pagina "Come funziona l'affidabilità" (§6.2) e riga nell'informativa:
  categorie di segnali, logica a soglie, nessuna decisione automatica che neghi l'accesso o
  limiti la persona (il livello è informativo; nessun permesso ne dipende).
- **Diritto di vedere e contestare:** il proprietario vede livello e riepilogo (§6.3);
  "Chiedi un controllo" invia una segnalazione di tipo `affidabilita` che Bruno rivede.
- **Minimizzazione:** nessun commento libero; autore delle valutazioni mai mostrato al
  destinatario; nessuna classifica pubblica; nessun dato su posizione o figli; blocchi e
  contatti fuori dal calcolo.
- **Conservazione:** valutazioni conservate 12 mesi. Alla cancellazione dell'account (M6) le
  valutazioni date sono anonimizzate (campo `autore` rimosso), quelle ricevute e il livello
  cancellati.
- **Profilo nascosto o sospeso:** nessun livello visibile; i dati restano.
- **Base giuridica:** legittimo interesse alla sicurezza della comunità, da validare prima
  della beta pubblica (non è un parere legale).

## 9. Casi limite ed errori

- **Nessuna rete:** la valutazione si accoda e parte al ritorno della rete se la finestra non
  è scaduta; altrimenti "Il tempo per valutare è scaduto".
- **Utente bloccato:** non si valuta chi è bloccato; il blocco non entra nel calcolo; una
  valutazione già data resta.
- **Evento annullato o con meno di 3 presenti:** non genera presenze valide né valutazioni.
- **Contestazione:** chi è segnato assente a torto usa "Chiedi un controllo"; se Bruno
  accoglie, l'assenza si cancella e il livello si ricalcola.
- **Ricalcolo in ritardo o fallito:** si mostra l'ultimo livello noto; la funzione ritenta.
  Se da M3 manca `affidabilita/{uid}` si mostra "Nuovo".
- **Account eliminato:** nessun livello mostrato; valutazioni date anonimizzate (§8).
- **Livello come pressione:** nessun filtro, ordinamento o permesso dipende dal livello.

## 10. Criteri di accettazione

Metodo: **E** emulatore (regole e Functions Emulator), **W** widget/unit test, **C** controllo
del codice. M1–M2 non dipendono dalla funzione cloud.

**M1–M2**
- CAF1 (W) "Il mio profilo" mostra la scheda "Come crescere" con anzianità e completezza, e il livello Nuovo per un profilo creato oggi.
- CAF2 (W) Un profilo completo di 14 giorni (data simulata) è Attivo; di 13 giorni è Nuovo.
- CAF3 (E) Un client autenticato non può leggere né scrivere `affidabilita/*` e `utenti/{uid}/affidabilita/*`, né aggiungere campi non previsti a `profili/{uid}`.
- CAF4 (C) Nessuna stringa né schermata mostra numeri, stelle o percentuali di affidabilità.
- CAF5 (W) Un profilo nascosto o sospeso non mostra il livello a un altro utente.

**M3**
- CAF6 (E) Una segnalazione marcata `accolta` da console porta, dopo il ricalcolo, un profilo Attivo a Nuovo per 30 giorni.
- CAF7 (E) Una segnalazione `respinta` non cambia il livello.
- CAF8 (E) Il client non può scrivere `affidabilita/{uid}` nemmeno per il proprio uid né cambiare `esito` di una segnalazione.
- CAF9 (E) Un papà legge `affidabilita/{altro}` solo se può leggere `profili/{altro}`; non se è bloccato, nascosto o sospeso.
- CAF10 (W) La pagina "Come funziona l'affidabilità" è raggiungibile dal chip nella scheda di un
  papà (non dal chip dell'elenco, papa-vicini.md §7).

**M5**
- CAF11 (E) Una valutazione è accettata solo se autore e destinatario sono entrambi `presente` nello stesso evento, l'evento è finito e sono passati meno di 7 giorni; verificati i rifiuti per: non presente, evento non finito, finestra scaduta, auto-valutazione.
- CAF12 (E) Una seconda valutazione della stessa coppia nello stesso evento è rifiutata; `update` e `delete` sono sempre rifiutati.
- CAF13 (E) Né il destinatario né un terzo leggono `eventi/{id}/valutazioni`; l'autore legge solo il proprio documento.
- CAF14 (E) Un partecipante non scrive il proprio `presenza`; solo l'organizzatore, nell'intervallo consentito.
- CAF15 (E) Con 3 autori distinti positivi, 3 eventi presenti e profilo di 60 giorni (dati simulati) il livello diventa Affidabile; con 2 autori, o con ripetute valutazioni della stessa coppia entro 90 giorni, resta Attivo.
- CAF16 (E) Un "Non proprio" ritorsivo pesa metà: con dati di prova il livello risulta quello calcolato a mano dalla tabella dei pesi.
- CAF17 (E) Una sola assenza senza preavviso non porta da Attivo a Nuovo; due su tre sì.
- CAF18 (E) Un'assenza contestata e accolta da Bruno è rimossa e il livello si ricalcola.
- CAF19 (E) Dopo l'eliminazione dell'account (M6) le valutazioni date non contengono più `autore` e quelle ricevute non esistono.
- CAF20 (W) La schermata di valutazione non ha campi di testo libero e consente al più 2 motivi.

## 11. Suddivisione dei compiti

| Agente | Passi | Compiti |
|---|---|---|
| sviluppatore | AFF.2 (M2), AFF.4 (M3), AFF.6 (M5) | AFF.2: funzione pura del livello da `Profilo` (S2, S3) con soglie in costante, provider. AFF.4: Cloud Functions (`ricalcolaAffidabilita`, pianificata), `functions/`, Blaze (con Bruno), collezioni e regole di §7.2, Functions Emulator. AFF.6: valutazioni, presenze, pesi di §5.3, anonimizzazione alla cancellazione |
| designer | AFF.3 (M2), AFF.5 (M3), AFF.7 (M5) | Chip del livello, pagina "Come funziona", scheda "Come crescere"; "Chiedi un controllo"; schermate di presenze, valutazione e riepilogo privato |
| tester | AFF.8 | CAF1–CAF20 per milestone; regole sull'emulatore; test dei pesi con dati simulati; controllo delle stringhe |
| project-manager | AFF.9 | In `contatti.md`/`sicurezza.md`: segnalazione con esito e tipo `affidabilita`; in `eventi.md`: presenze e valutazioni; informativa privacy |

## 12. Decisioni di Bruno e domande aperte

1. **Cloud Functions e piano Blaze da M3**, anziché da M6: servono per Affidabile, segnalazioni accolte e presenze. Alternativa: solo Nuovo/Attivo (M2) fino a M6.
2. **Tre livelli, nomi e soglie** di §3.1.
3. **Chi segna le presenze:** l'organizzatore (proposto) o conferma incrociata dei partecipanti.
4. **Conservazione** delle valutazioni a 12 mesi e base giuridica, da validare prima della beta.
5. Mostrare il livello già in M2, quando tutti sono Nuovo/Attivo e il segnale è debole: proposto sì.
