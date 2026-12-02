# Specifica — Papà vicini

Passo P1.7 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M2 · Autore: project-manager
Dati e regole di riferimento: [modello-dati.md](modello-dati.md) §4 e [profilo.md](profilo.md)
§4, §5.5, §7 (geohash pubblico a 5 caratteri, nessuna coordinata salvata). Livello di
affidabilità: [affidabilita.md](affidabilita.md) §3.1, §4, §6.1–6.2 (parte M2).

> **Decisioni prese in vece di Bruno il 2026-12-02** (su sua delega, registrate in
> DECISIONI; da rivedere al suo rientro, elenco in §14): raggi 5, 10 e 25 km (tolto il 2 km
> della roadmap); query per uguaglianza sulle celle geohash di 5 caratteri senza
> `geoflutterfire_plus` né `GeoPoint`; distanza calcolata tra **centri di cella** e mostrata
> in 3 fasce; filtri applicati sul telefono; raggio salvato in `utenti/{uid}.raggioKm`;
> l'elenco diventa la Home; nessuna lettura della posizione in M2; nuova versione
> dell'informativa per il livello di affidabilità.

## 1. Obiettivo e storie utente

Un papà con profilo completo apre POPI e vede l'elenco dei papà della sua zona, dal più
vicino al più lontano per fasce, con nome, foto, livello Nuovo/Attivo, città e interessi.
Può allargare o restringere il raggio, filtrare per età dei figli e per interessi, e aprire
la scheda di un papà. Nessuna mappa dei papà (decisione già presa, vedi DECISIONI), nessuna
distanza esatta, nessuna posizione.

- Come papà voglio vedere i papà che vivono vicino a me **per** trovare qualcuno con cui
  uscire con i bambini senza fare chilometri.
- Come papà voglio scegliere fino a che distanza cercare **per** adattare la ricerca a dove
  vivo (centro città o paese).
- Come papà voglio filtrare per età dei figli **per** trovare papà con bambini coetanei dei
  miei.
- Come papà voglio filtrare per interessi **per** trovare chi fa le cose che piacciono a me.
- Come papà voglio aprire il profilo di un altro papà **per** capire se mi va di
  conoscerlo (il contatto arriva in M3).
- Come papà voglio essere sicuro che nessuno possa capire dove abito **per** usare l'app
  senza timori.
- Come papà voglio capire a colpo d'occhio se un profilo è nuovo o già presente da tempo
  **per** decidere quanto fidarmi.

### Perimetro di M2

| Funzione | In M2 | Note |
|---|---|---|
| Elenco dei papà vicini (Home) | Sì | Ordinato per fascia di distanza, paginato |
| Raggio 5 / 10 / 25 km | Sì | Salvato in `utenti/{uid}.raggioKm`, predefinito 10 |
| Fasce di distanza | Sì | "meno di 5 km", "5–10 km", "10–25 km" (§5) |
| Filtri fasce d'età figli e interessi | Sì | Sul telefono, validi per la sessione (§6) |
| Scheda di dettaglio di un papà | Sì | Senza azioni di contatto (M3) |
| Chip Nuovo/Attivo e pagina "Come funziona l'affidabilità" | Sì | Calcolo sul telefono con funzione pura condivisa (P1.4-R1, AFF.2) |
| Esclusione di sé, nascosti, sospesi, incompleti | Sì | Regole già in M1 + filtro sul telefono per sé |
| Esclusione dei bloccati | No | Da M3 (`sicurezza.md`); qui il punto di aggancio (§6.3) |
| Richiesta di contatto, segnala, blocca | No | M3 |
| Mappa dei papà | Mai nell'MVP | Solo elenco (DECISIONI) |
| Lettura della posizione | No | M2 usa solo il geohash già salvato nel profilo (§4.1) |
| Ricerca per nome | No | Favorirebbe la ricerca mirata di una persona; post-MVP se richiesta |

Tutto si prova sull'Emulator Suite (`demo-popi`) con utenti di prova in celle note (§12.1).

## 2. Stati e percorsi

Valgono gli stati di [profilo.md §2](profilo.md): l'elenco è raggiungibile solo in **S5
Attivo** (profilo completo). Un papà senza profilo completo resta in Onboarding (nessun
cambiamento: la nessuna reciprocità riguarda le regole, non l'interfaccia).

Percorsi proposti (contratto sviluppatore ↔ designer):

| Percorso | Schermata | Note |
|---|---|---|
| `/home` | Papà vicini (elenco) | Sostituisce il segnaposto di M1; in alto azione "Il mio profilo" |
| `/papa/:uid` | Scheda di un papà | `:uid` di un altro utente; il proprio uid reindirizza a `/profilo` |
| `/affidabilita` | Come funziona l'affidabilità | Raggiungibile dal chip nella scheda di un papà (non dal chip dell'elenco, §7) e dalla scheda "Come crescere" |

Il tasto indietro da `/papa/:uid` torna all'elenco **conservando** posizione di scorrimento,
pagine caricate, raggio e filtri.

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §9 sono vincolanti nel contenuto.

### 3.1 Papà vicini (Home)
- **Intestazione**: "Papà vicino a te" e sotto la zona di partenza: "Da **Milano · Brera**"
  (città e quartiere del proprio profilo, il quartiere solo se mostrato). Se
  `utenti/{uid}.cittaManuale == true`: "Da **Milano** (centro città)". Tocco sulla zona →
  `/profilo/modifica` (lì si cambia la zona, con i limiti di profilo.md §7.8).
- **Selettore del raggio**: tre scelte "5 km", "10 km", "25 km" (controllo segmentato).
  Il cambio rilancia la ricerca da capo e salva `raggioKm` (§8.2). Sotto, una riga fissa:
  "Le distanze sono approssimate: nessuno vede dove abiti." con link a una spiegazione breve
  (foglio "Come calcoliamo le distanze", §10.5).
- **Filtri**: pulsante "Filtri" con il numero di filtri attivi ("Filtri · 2"); apre un
  foglio con le fasce d'età (§6.1) e gli interessi (§6.2), "Applica" e "Azzera".
  Sopra l'elenco, i filtri attivi come chip rimovibili.
- **Elenco** a sezioni per fascia di distanza: intestazione di sezione "Meno di 5 km",
  "Tra 5 e 10 km", "Tra 10 e 25 km" (solo le fasce entro il raggio scelto e non vuote).
  Ogni **scheda** mostra:
  - foto (o cerchio con l'iniziale), nome visualizzato, chip del livello (§7, solo informativo:
    il chip non è toccabile, toccare la scheda apre il profilo);
  - "Milano · Brera" (città e quartiere se presente);
  - fasce d'età dei figli come etichette brevi ("0–2", "3–5"), se indicate;
  - fino a 3 interessi, prima quelli in comune con i miei, con "+N" se ce ne sono altri;
    se ci sono interessi in comune, la riga "2 interessi in comune".
  - **Non** mostra: distanza numerica, geohash, data di iscrizione, presentazione (troppo
    lunga per la scheda), numero di figli.
  Tocco → `/papa/:uid`.
- **Caricamento progressivo**: arrivando in fondo si caricano automaticamente altri
  risultati (§4.4) con un indicatore in coda; alla fine "Hai visto tutti i papà entro
  25 km." (con il raggio scelto).
- **Aggiornamento**: trascinando verso il basso si rilancia la ricerca da capo. Nessun
  aggiornamento in tempo reale (letture una tantum, non ascoltatori: §4.5).

### 3.2 Scheda di un papà (`/papa/:uid`)
- Si apre subito con i dati già letti dall'elenco, poi rilegge il documento
  `profili/{uid}` dal server (una lettura): se nel frattempo è diventato nascosto, sospeso o
  incompleto, la lettura è negata e la scheda mostra "Questo profilo non è più disponibile."
  con "Torna all'elenco" (e la scheda sparisce dall'elenco in memoria).
- Contenuto: foto grande (o iniziale), nome, chip del livello (tocco → `/affidabilita`),
  città e quartiere, **fascia di distanza** ("a meno di 5 km da te"), presentazione,
  interessi (quelli in comune evidenziati), figli: "2 figli · 3–5, 6–10 anni" oppure solo le
  parti indicate; se nulla è indicato la sezione figli non compare.
- Nessun dato privato: niente email, `cittaManuale`, `raggioKm`, date, geohash.
- Azioni in M2: nessuna. Il designer lascia lo spazio per "Chiedi il contatto" e per il
  menu "Segnala / Blocca" di M3, **senza** pulsanti disattivati o "presto disponibile".
- Arrivando con un `:uid` inesistente o non leggibile (link vecchio): stesso messaggio
  "Questo profilo non è più disponibile." (non si distingue tra assente, nascosto e sospeso).

### 3.3 Come funziona l'affidabilità (`/affidabilita`)
Pagina testuale di affidabilita.md §6.2 nella versione M2: i livelli che esistono oggi
(Nuovo, Attivo), da cosa dipendono (profilo completo da almeno 14 giorni con almeno 2 tra
foto, presentazione e figli), che **non è una verifica d'identità**, che non è un giudizio
sulla persona e che in futuro conteranno anche le uscite agli eventi. Nessun numero oltre
alle soglie (14 giorni, "2 su 3").

### 3.4 Primo accesso all'elenco
La prima volta che un papà apre la Home di M2 compare un foglio informativo una tantum
(memorizzato solo in memoria del dispositivo per la sessione: se ricompare a un riavvio è
accettato) con: "Qui trovi i papà entro il raggio che scegli. Vedi solo città, quartiere e
una distanza approssimata, e gli altri vedono lo stesso di te." e "Ho capito". Facoltativo
per il designer se il testo fisso di §3.1 basta (scelta del designer, non un criterio).

## 4. Query per vicinanza

Sezione vincolante per lo sviluppatore (P2.1) e verificata dal tester.

### 4.1 Punto di partenza
- Il punto di partenza è il **centro della cella** del proprio `profili/{uid}.geohash`
  (5 caratteri), mai la posizione del telefono: **in M2 l'app non legge mai la posizione**.
  Chi ha inserito la città a mano ha comunque un geohash (centro del comune, profilo.md §4.4)
  e usa l'elenco come tutti gli altri.
- Il proprio profilo si legge con il provider di M1 (già in memoria). Se cambia la zona
  (Modifica profilo), l'elenco si rilancia da capo.

### 4.2 Celle da interrogare
1. Dal centro della propria cella `(lat0, lon0)` e dalle dimensioni della cella di 5
   caratteri (`Δlat = Δlon = 180/4096 = 0,0439453125°`, uguali per tutte le celle) si
   considerano le celle vicine `(lat0 + i·Δlat, lon0 + j·Δlon)` per interi `i`, `j`, e
   per ciascuna si calcola la **distanza tra centri** `d` con la formula dell'emisenoverso
   (haversine), raggio terrestre **6371,0 km** (costante).
2. Si tengono le celle con `d ≤ raggio`. Il codice della cella si ottiene codificando il
   centro spostato a 5 caratteri (funzioni già presenti in `lib/core/geo/geohash.dart`):
   non serve un algoritmo dei vicini né una libreria esterna.
3. Si scartano le celle con latitudine del centro fuori da [-90°, 90°]; la longitudine si
   riporta in [-180°, 180°) (caso teorico, non per l'Italia).
4. Numero di celle (a 45,46° N, Milano; tra 37,5° e 46,5° varia poco): **5 km → 5 celle,
   10 km → 17 celle, 25 km → 117 celle** (107 a 37,5° N, 121 a 46,5° N). Il tester lo
   verifica con la cella di riferimento `u0nd9` (§12.1).
5. Ogni cella riceve la sua **fascia** (§5) in base a `d`. Le celle si raggruppano per fascia.

### 4.3 Forma delle query
Una query per gruppo di **al massimo 24 celle** (limite di Firestore: con tre filtri di uguaglianza ogni cella conta come 4 filtri più l'ordinamento, e il totale non può superare 100; con 25 celle l'emulatore risponde 400):

```
profili
  where completo == true
  where visibile == true
  where sospeso == false
  where geohash in [≤ 24 celle della stessa fascia]
  orderBy __name__        (ordine stabile per la paginazione)
  limit 20
```

- I tre filtri di uguaglianza sono **obbligatori**: senza, le regole negano la query (RP28).
- Le celle della stessa fascia vanno insieme e le fasce si interrogano **in ordine**: prima
  "meno di 5 km" (5 celle, 1 query), poi "5–10 km" (12 celle, 1 query), poi "10–25 km"
  (100 celle, 5 query da 24, 24, 24, 24, 4). Così l'elenco è sempre ordinato per fascia anche
  caricando a pagine.
- Dentro una fascia l'ordine è quello del documento (`__name__`, cioè l'uid): neutro e
  stabile. **Non** si ordina per data di aggiornamento o di iscrizione (rivelerebbe
  l'attività di un papà) né per livello di affidabilità (affidabilita.md §9).
- Niente `GeoPoint` e niente `geoflutterfire_plus`: con un geohash di lunghezza fissa la
  ricerca per uguaglianza sulle celle è esatta, più semplice e senza campi in più. Il campo
  `GeoPoint` del centro cella ipotizzato in modello-dati §4.1 **non serve** (decisione in
  DECISIONI).
- Nessun filtro per interessi o fasce d'età nella query: Firestore ammette un solo
  `array-contains-any` per query e il prodotto con `in` (24 celle × N valori) supera il
  limite di 30 disgiunzioni. I filtri si applicano sul telefono (§6).

### 4.4 Paginazione
- Una "pagina" = una query con `limit 20`. Si prosegue con `startAfter` sull'ultimo
  documento della stessa query finché restituisce meno di 20 documenti, poi si passa al
  gruppo di celle successivo (o alla fascia successiva).
- Si carica una nuova pagina quando mancano circa 5 schede alla fine dell'elenco visibile.
- Con i filtri attivi una pagina può dare poche schede visibili: si caricano pagine
  successive in automatico finché si mostrano almeno 10 nuove schede **o** si sono letti
  **100 documenti** in quel caricamento; in quel caso compare in coda "Carica altri" (tocco
  esplicito), per non consumare letture in silenzio.
- Le schede già mostrate non si duplicano (chiave = uid).
- La ricerca da capo (raggio, filtri, zona cambiati o trascinamento) svuota l'elenco e
  ricomincia dalla prima fascia. Il cambio di **filtri** non rilegge da Firestore le pagine
  già caricate: le rifiltra in memoria e prosegue dal punto raggiunto.

### 4.5 Costi di lettura Firestore (piano gratuito Spark: 50.000 letture al giorno)
- Ogni documento restituito costa 1 lettura; una query che non restituisce nulla costa
  comunque 1 lettura. Una ricerca completa a 25 km usa 7 gruppi di celle (1 + 1 + 5), quindi
  almeno 7 query: il costo minimo di una ricerca vuota è 1 lettura a 5 km, 2 a 10 km, 7 a 25 km.
- Letture una tantum (`get`), **non** ascoltatori in tempo reale: un ascoltatore su 117
  celle rileggerebbe a ogni modifica di un profilo vicino.
- La scheda di dettaglio costa 1 lettura (rilettura di controllo, §3.2).
- Stima per la beta (qualche centinaio di papà in una città): un papà che scorre tutto
  l'elenco a 25 km legge al più qualche centinaio di documenti; con 100 papà attivi al giorno
  e 3 aperture ciascuno siamo nell'ordine di 10.000–30.000 letture al giorno, dentro il piano
  gratuito. Il quinto gruppo della fascia 10–25 km (7 query invece di 6 a 25 km) aggiunge al più
  1 lettura per ricerca: con 100 papà e 3 aperture al giorno sono al più 300 letture in più, e
  l'ordine di grandezza resta quello. Se la base cresce, prima misura: ridurre il raggio predefinito o portare la
  pagina iniziale a 1 fascia; seconda: cache delle pagine per qualche minuto. **Nessuna
  spesa** decisa qui.
- La cache locale di Firestore (attiva di predefinito) serve solo senza rete (§9); i
  risultati da sola cache sono marcati come tali (`isFromCache`) e mostrati con il banner
  "Sei offline: l'elenco potrebbe non essere aggiornato."

### 4.6 Indici
- La query usa solo uguaglianze (`==` e `in`) più `orderBy __name__`: Firestore la serve con
  l'unione degli indici a campo singolo, senza indice composto. Lo sviluppatore lo conferma
  e, se in fase di collegamento a `popi-dev` (P0.4/P0.14) Firestore chiede un indice, lo
  aggiunge a `firestore.indexes.json` (`completo`, `visibile`, `sospeso`, `geohash`).
- **Attenzione:** l'emulatore non richiede mai indici; la prova degli indici si fa solo sul
  progetto reale (criterio dichiarato non verificabile qui, CV31).

## 5. Fasce di distanza

### 5.1 Definizione
La distanza `d` è quella tra i **centri delle due celle** di 5 caratteri (la mia e quella
dell'altro papà), mai tra posizioni reali, che non esistono nel database.

| Fascia | Condizione su `d` | Testo nell'elenco (sezione) | Testo nella scheda |
|---|---|---|---|
| `entro5` | `d < 5` km (compresa la stessa cella, `d = 0`) | "Meno di 5 km" | "a meno di 5 km da te" |
| `da5a10` | `5 ≤ d < 10` km | "Tra 5 e 10 km" | "tra 5 e 10 km da te" |
| `da10a25` | `10 ≤ d ≤ 25` km | "Tra 10 e 25 km" | "tra 10 e 25 km da te" |

- Un papà compare se `d ≤ raggio`: raggio 5 → solo `entro5`; 10 → `entro5`, `da5a10`;
  25 → tutte e tre.
- **La stessa cella non si distingue dalle celle adiacenti** (entrambe "meno di 5 km"):
  nessun testo tipo "nella tua zona" o "vicinissimo".
- Fascia e distanza `d` si calcolano con una **funzione pura** (sviluppatore, nel modello o
  in `lib/core/geo/`), provata con i valori di §12.1. La distanza numerica non esce mai
  dalla funzione verso l'interfaccia: il widget riceve solo la fascia.

### 5.2 Limiti di precisione (perché le fasce sono larghe)
Una cella di 5 caratteri misura circa 4,9 km (nord-sud) × 3,5 km (est-ovest) a 45° N. Due
papà nelle celle con centri a distanza `d` possono essere realmente distanti da circa
`d − 6` a `d + 6` km (6 km ≈ diagonale della cella). Quindi:
- "meno di 5 km" significa in realtà "probabilmente entro 10 km"; la riga fissa "Le distanze
  sono approssimate" e il foglio di §10.5 lo dicono in parole semplici;
- un raggio di 2 km (previsto in bozza dalla roadmap) non avrebbe senso: la fascia minima è
  già più larga. **Tolto** (DECISIONI);
- celle adiacenti in diagonale (centri a ~6 km) cadono in "5–10 km" anche se i due papà
  possono vivere a 1 km l'uno dall'altro: accettato, è il prezzo della privacy.

## 6. Filtri ed esclusioni

### 6.1 Fasce d'età dei figli
- Scelta multipla tra le 6 fasce di profilo.md §5.4 (`inArrivo`, `0-2`, `3-5`, `6-10`,
  `11-14`, `15-17`). Nessuna preselezione automatica dalle fasce dei propri figli.
- Un profilo passa se `figliFasce` contiene **almeno una** delle fasce scelte (OR).
- Con il filtro attivo, i profili con `figliFasce` vuoto (non detto) sono **esclusi**; il
  foglio filtri lo dice: "Vedrai solo i papà che hanno indicato le età dei figli."

### 6.2 Interessi
- Scelta multipla tra i 20 interessi di profilo.md §5.3; in cima "I miei interessi" come
  scorciatoia che li seleziona tutti in un tocco.
- Un profilo passa se ha **almeno uno** degli interessi scelti (OR).

### 6.3 Combinazione e regole comuni
- Tra le due categorie vale **AND**: con fasce e interessi attivi, un profilo deve
  soddisfare entrambe.
- Nessun filtro = tutti i profili entro il raggio.
- I filtri restano attivi finché l'app è aperta (stato in memoria, provider); a un
  riavvio si azzerano. Non si salvano in Firestore (minimizzazione: rivelerebbero
  preferenze).
- Nessun filtro su livello di affidabilità, numero di figli, foto presente o città
  (affidabilita.md §6.1; la città è già implicita nel raggio).
- Tabella di verità per il tester in §12.2.

### 6.4 Esclusioni (sempre attive)
| Chi | Come si esclude | Dove |
|---|---|---|
| Profili nascosti (`visibile == false`) | Filtro nella query + regola (RP25, RP28) | Server |
| Profili sospesi (`sospeso == true`) | Filtro nella query + regola (RP26, RP28) | Server |
| Profili incompleti (`completo != true`) | Filtro nella query + regola (RP27) | Server |
| Il proprio profilo | Scartato sul telefono confrontando l'uid (non si può escludere con `!=` insieme a `in`) | Telefono |
| Bloccati, in entrambe le direzioni (**da M3**) | Da definire in `sicurezza.md`; vincolo noto: le regole di una query non possono controllare documenti `blocchi` per ogni risultato, quindi l'elenco dovrà essere filtrato sul telefono da un insieme di uid fornito dal backend senza rivelare a un papà chi lo ha bloccato. Il punto di aggancio in M2 è un insieme `uidEsclusi` (oggi solo il proprio uid) passato al filtro, così M3 lo riempie senza toccare l'interfaccia | Telefono (+ regole su `get` in M3) |

Un profilo escluso non deve mai comparire nemmeno per un istante (niente "lampeggio"): il
filtro si applica prima di mostrare la pagina.

## 7. Livello di affidabilità (chip)

- Il chip usa la **funzione pura condivisa** richiesta in P1.4-R1 e prevista da AFF.2:
  `livelloAffidabilita(profilo, ora)` → `nuovo` | `attivo`, con le soglie di
  affidabilita.md §3.1 (profilo di almeno **14 giorni** da `creatoIl` + completezza **2 su 3**
  tra foto, presentazione non vuota, figli indicati — `figliNumero != null` oppure
  `figliFasce` non vuoto) in **un'unica costante** dello sviluppatore. La stessa funzione
  serve la scheda "Come crescere" di M1, che smette di avere soglie proprie.
- `ora` è l'orologio del telefono (il livello è informativo e nessun permesso ne dipende,
  affidabilita.md §4); la funzione la riceve come parametro, così i test la simulano.
- Testo e icona, non solo colore: "Nuovo" / "Attivo" (affidabilita.md §6.1). Nessun numero,
  stella, percentuale, classifica.
- Calcolato solo per profili che l'utente può leggere: nascosti e sospesi non arrivano mai
  al telefono, quindi CAF5 è soddisfatto per costruzione.
- Nessun ordinamento né filtro per livello.
- **Tocco** (decisione in vece di Bruno, 2026-12-02, da BUG-005): nell'elenco il chip è
  solo informativo, senza `onTap` e con la semantica unita alla scheda (una sola area
  toccabile per papà). Il tocco sulla scheda apre `/papa/:uid`. La spiegazione
  dell'affidabilità si apre dal chip **nella scheda di dettaglio** (§3.2) e dalla scheda
  "Come crescere" di M1. Non si annidano pulsanti nella card.

## 8. Dati

### 8.1 Collezioni lette
Solo `profili/{uid}` (campi di profilo.md §5.5, nessuna modifica) e il proprio
`utenti/{uid}`. M2 **non aggiunge campi a `profili`** e non crea collezioni nuove.

### 8.2 Campo privato aggiunto a `utenti/{uid}` in M2
| Campo | Tipo | Obbligatorio | Note |
|---|---|---|---|
| `raggioKm` | int | no (assente = 10) | Solo `5`, `10` o `25`. Scritto al cambio del raggio, insieme ad `aggiornatoIl == request.time` |

Rispetto a profilo.md §5.6 e RP23 (che negava `raggioKm` in M1): in M2 il campo diventa
ammesso con i soli valori sopra. La lista dei campi ammessi di `utenti` diventa
`campiUtente() + ['cittaManuale', 'raggioKm']`. Il cambio di raggio non ha il limite di
10 s di `profili` (riguarda un altro documento), ma l'interfaccia scrive al più una volta
ogni cambio effettivo (nessuna scrittura se il valore è uguale).

Motivo della scelta (alternative in DECISIONI): il dato è privato, resta coerente se il papà
cambia telefono e non richiede una nuova dipendenza per le preferenze locali.

### 8.3 Costanti (sviluppatore, un solo file)
`raggiAmmessiKm = [5, 10, 25]`, `raggioPredefinitoKm = 10`, soglie delle fasce `[5, 10, 25]`,
`raggioTerrestreKm = 6371.0`, `celleMassimePerQuery = 24`, `paginaElenco = 20`,
`schedeMinimePerCaricamento = 10`, `lettureMassimePerCaricamento = 100`,
`limiteQueryRegole = 50` (§11), soglie di affidabilità (14 giorni, 2 su 3).

### 8.4 Informativa
Il testo attuale dice già che gli altri vedono città, quartiere e una distanza approssimata.
Si aggiunge: livello di affidabilità (logica a soglie, informativo, non è una verifica
d'identità: affidabilita.md §8), raggio salvato come preferenza privata, e la frase "Gli
altri papà vedono il tuo profilo solo se rientri nel loro raggio di ricerca". Nuova versione
`2026-12-vicini-provvisoria` (gli utenti passano di nuovo da Consensi, meccanismo esistente).

## 9. Errori, stati vuoti e casi limite

| Situazione | Comportamento / messaggio (contenuto vincolante) |
|---|---|
| Primo caricamento | Scheletri delle schede (3–5) al posto dell'elenco, selettore e filtri già usabili |
| Nessun papà entro il raggio, senza filtri, raggio < 25 | "Ancora nessun papà entro 10 km." + pulsante "Cerca entro 25 km" |
| Nessun papà entro 25 km, senza filtri | "Ancora nessun papà entro 25 km. POPI è appena nato: invita un papà che conosci!" (nessun link di invito in M2: solo testo) |
| Nessun risultato con filtri attivi | "Nessun papà corrisponde ai filtri." + "Azzera filtri" (e, se raggio < 25, "Cerca entro 25 km") |
| Nessuna rete al primo caricamento, nulla in cache | "Nessuna connessione. Controlla la rete e riprova." + "Riprova" |
| Nessuna rete con risultati in cache | Elenco dalla cache con banner "Sei offline: l'elenco potrebbe non essere aggiornato." |
| Rete persa durante il caricamento di una pagina | In coda all'elenco: "Non riusciamo a caricare altri papà." + "Riprova"; le schede già mostrate restano |
| Query rifiutata dalle regole (`permission-denied`) o errore inatteso | "Qualcosa è andato storto. Riprova." (dettaglio solo nel log, senza geohash né uid altrui) |
| Tempo scaduto (15 s senza risposta) | Come "Nessuna rete" |
| Scheda di un profilo diventato nascosto/sospeso/incompleto o inesistente | "Questo profilo non è più disponibile." + "Torna all'elenco"; la scheda si toglie dall'elenco in memoria |
| Salvataggio di `raggioKm` fallito | La ricerca usa comunque il nuovo raggio; nessun messaggio bloccante; al prossimo avvio si riparte dal valore salvato |
| `raggioKm` nel documento con valore non ammesso (dato vecchio o manomesso da console) | Si usa 10 |
| Permesso di posizione negato, negato per sempre o servizi spenti | **Nessun effetto**: M2 non legge la posizione. L'elenco funziona con la zona salvata. Nessun messaggio sul permesso |
| Zona inserita a mano | Funziona come le altre; intestazione "Da Milano (centro città)" |
| Il proprio profilo è nascosto (`visibile == false`) | L'elenco funziona (il papà vede gli altri, profilo.md §7.8) con banner "Il tuo profilo è nascosto: gli altri papà non ti vedono." e link a Modifica profilo |
| Il proprio profilo viene sospeso | Nessun cambiamento in M2 (l'avviso al proprietario è di M3, `sicurezza.md`) |
| Cambio della propria zona in Modifica profilo | Al ritorno l'elenco riparte da capo dalla nuova cella |
| Papà in un'altra nazione o al confine | Funziona uguale (le celle non conoscono i confini); città e paese mostrati come salvati |
| Molti risultati nella prima cella (es. > 20 nella stessa query) | Paginazione con `startAfter` (§4.4); nessun risultato perso né duplicato |
| Doppio tocco sul raggio o cambi rapidi | Vale l'ultima scelta; le risposte di ricerche superate si scartano (identificativo della ricerca) |
| Orologio del telefono sbagliato | Può cambiare solo il chip Nuovo/Attivo (informativo); accettato |
| Lettore di schermo | La scheda si legge come "Luca, Attivo, Milano Brera, meno di 5 chilometri, 2 interessi in comune" |

## 10. Privacy e sicurezza

### 10.1 Cosa vede un altro papà
Nome, foto, livello, città, quartiere (se mostrato), fascia di distanza, presentazione,
interessi, numero e fasce d'età dei figli se indicati. **Mai**: email, posizione,
geohash in interfaccia, distanza numerica, `cittaManuale`, `raggioKm`, date.

### 10.2 Rischio di triangolazione: valutazione
Triangolazione = ricavare dove abita una persona combinando più misure di distanza prese da
punti diversi (es. un malintenzionato che cambia zona tre volte e confronta le distanze).

| Vettore | Valutazione | Mitigazione |
|---|---|---|
| Distanze mostrate da più punti | **Nessun guadagno** oltre la cella: la fascia è funzione solo dei **centri** delle due celle, non della posizione reale, che non è mai nel database. Qualunque combinazione di misure ricostruisce al massimo la cella di 5 caratteri (~17 km²) | Distanza tra centri di cella (§5.1); fasce larghe; stessa cella indistinguibile dalle adiacenti |
| Lettura diretta del `geohash` via API (con un client modificato) | Il geohash di 5 caratteri è leggibile da chi può leggere il profilo (decisione di Bruno, profilo.md §7.1): rivela la stessa cella che la triangolazione darebbe. Rischio accettato e già dichiarato | Precisione 5 per tutti; nessuna coordinata salvata (RP10) |
| Cella ∩ quartiere ∩ città | Il quartiere riduce l'area a una parte della cella | Quartiere facoltativo e nascondibile (profilo.md §3.2); nessun dato più fine |
| Zone poco abitate (una cella con un solo paese) | La cella può coincidere con un piccolo comune: ma la città è comunque mostrata e scelta dal papà | Informativa e spiegazione "Gli altri vedono la tua città"; possibilità di nascondere il profilo |
| Spostare la propria zona per sondare | Il sondaggio non dà più della cella (sopra); inoltre la zona cambia al più ogni 24 ore e solo con un tocco | Limite di profilo.md §7.8 (RP35); M2 non legge mai la posizione |
| Seguire gli spostamenti di un papà | La zona non si aggiorna mai in automatico | profilo.md §7.1 (già in M1) |
| Raccolta in massa dei profili (scraping) con un account verificato | Rischio **residuo**: un client modificato può interrogare tutte le celle d'Italia. Non porta posizioni più precise, ma raccoglie nomi, foto, città e fasce dei figli | Regola `request.query.limit <= 50` sulle query (§11, RV5); query sempre filtrate (RP28); App Check da valutare con il progetto reale (§14, nessuna spesa: è gratuito); sospensione da console; post-MVP: query servita da una Cloud Function che restituisce solo la fascia, senza `geohash` (richiede Blaze) |
| Ricerca mirata di una persona per nome | Non prevista | Nessuna ricerca per nome (§1) |
| Ordinamento come segnale d'attività | Un ordine per data rivelerebbe chi è attivo | Ordine per uid dentro la fascia (§4.3) |

**Conclusione:** con la distanza calcolata tra centri di cella la triangolazione non aggiunge
informazione rispetto al geohash di 5 caratteri già pubblico; il rischio residuo principale è
la raccolta in massa, mitigato ma non eliminato nell'MVP (scelta da rivedere, §14).

### 10.3 Log e telemetria
Nei log non si scrivono geohash (propri o altrui), elenchi di uid, distanze né filtri
scelti. In caso di errore si registra solo il tipo di errore.

### 10.4 GDPR
- Nessun nuovo trattamento della posizione: M2 usa la zona già salvata col consenso di M1.
- Il raggio è una preferenza privata (minimizzazione: un solo intero); i filtri non si
  salvano.
- Livello di affidabilità: trasparenza nella pagina dedicata e nell'informativa (§8.4).
- I dati dei figli mostrati sono solo quelli già facoltativi e pubblici del profilo.

### 10.5 Foglio "Come calcoliamo le distanze"
Testo indicativo: "Non conosciamo la tua posizione esatta e non la salviamo. Dividiamo la
mappa in zone di circa 5 km e calcoliamo la distanza tra il centro della tua zona e quello
della zona dell'altro papà. Per questo le distanze sono indicative: chi è 'a meno di 5 km'
può essere anche un po' più lontano, o molto più vicino."

## 11. Regole Firestore attese

Restano valide RP1–RP39 di profilo.md §7.5 e R1–R16 di modello-dati §6, con la modifica di
RP23 indicata sotto. Ogni riga è un caso di test sull'emulatore (P2.2). "Verificato" =
token con `email_verified == true`; "query vicini" = query di §4.3.

| # | Caso | Esito atteso |
|---|---|---|
| RV1 | A verificato esegue la query vicini con `geohash in [5 celle]`, i tre filtri e `limit 20` | Consentito |
| RV2 | Come RV1 con 24 celle | Consentito |
| RV3 | Come RV1 senza `visibile == true` o senza `sospeso == false` o senza `completo == true` | Negato (come RP28) |
| RV4 | A **non** verificato esegue la query vicini | Negato |
| RV5 | A verificato esegue la query vicini con `limit 51`, o senza `limit` | Negato (`request.query.limit <= 50`) |
| RV6 | A verificato esegue la query vicini con `limit 50` | Consentito |
| RV7 | Con dati di prova contenenti un profilo nascosto, uno sospeso e uno incompleto nelle celle interrogate, la query vicini consentita non restituisce nessuno dei tre | Verificato sui risultati |
| RV8 | A verificato legge con `get` `profili/B` visibile (scheda) | Consentito (come RP4) |
| RV9 | A verificato legge con `get` `profili/B` nascosto, sospeso o incompleto | Negato (come RP25–RP27) |
| RV10 | A legge il proprio `profili/A` con `get` (anche nascosto) | Consentito (come RP29); il `limit` non si applica al `get` |
| RV11 | A aggiorna `utenti/A` con `raggioKm` 5, 10 o 25 e `aggiornatoIl == request.time` | Consentito (**sostituisce** la parte `raggioKm` di RP23) |
| RV12 | A aggiorna `utenti/A` con `raggioKm` 2, 7, 50, 0, -5, `"10"` (stringa) o 10.5 | Negato |
| RV13 | A aggiorna `utenti/B` con `raggioKm` | Negato (come R13) |
| RV14 | A aggiorna `utenti/A` con `posizioneConsentita`, `lat` o `filtri` | Negato (resto di RP23) |
| RV15 | A crea `profili/A` o aggiorna con un campo `posizione` (GeoPoint) o `geohash6` | Negato (come RP10: M2 non aggiunge campi) |

Note per lo sviluppatore:
- `allow list` di `profili` diventa `verificato() && profiloVisibile(resource.data) &&
  request.query.limit <= 50`; `allow get` resta invariato.
- In M3 `sicurezza.md` aggiungerà l'esclusione dei bloccati sul `get` della scheda; sulle
  query vale il vincolo di §6.4.

## 12. Criteri di accettazione

Metodo: **E** emulatore (Auth + Firestore, anche via REST), **W** unit/widget test con
repository finto o emulatore, **C** controllo del codice. Database dell'emulatore:
`GET http://127.0.0.1:8080/v1/projects/demo-popi/databases/(default)/documents/<percorso>`.

### 12.1 Dati di prova (utente che cerca: cella `u0nd9`, Milano)
Distanze tra centri calcolate con haversine, raggio 6371,0 km; sono il riferimento dei test.

| Utente di prova | Cella | `d` (km) | Fascia | Visibile a 5 / 10 / 25 km |
|---|---|---|---|---|
| P0 (stessa cella) | `u0nd9` | 0,000 | entro5 | sì / sì / sì |
| P1 (est) | `u0ndd` | 3,427 | entro5 | sì / sì / sì |
| P2 (nord) | `u0ndc` | 4,886 | entro5 | sì / sì / sì |
| P3 (diagonale) | `u0ndf` | 5,968 | da5a10 | no / sì / sì |
| P4 | `u0ne1` | 9,773 | da5a10 | no / sì / sì |
| P5 | `u0nds` | 10,282 | da10a25 | no / no / sì |
| P6 | `u0nf8` | 23,991 | da10a25 | no / no / sì |
| P7 (fuori) | `u0nf9` | 27,419 | — | no / no / no |
| PN nascosto, PS sospeso | `u0nd9` | 0 | — | mai |

Profili con figli e interessi per i filtri (tutti visibili, celle entro 5 km):
F1 `figliFasce [0-2]`, `interessi [calcio]`; F2 `[3-5, 6-10]`, `[cucina, parchi]`;
F3 `[]`, `[calcio, parchi]`; F4 `[0-2, 3-5]`, `[lettura]`.

Lo sviluppatore fornisce uno script o una funzione di caricamento di questi dati
nell'emulatore (P2.1), usata da tester e designer.

### 12.2 Tabella di verità dei filtri (su F1–F4)
| Fasce scelte | Interessi scelti | Risultato atteso |
|---|---|---|
| — | — | F1, F2, F3, F4 |
| `0-2` | — | F1, F4 |
| `3-5`, `6-10` | — | F2, F4 |
| `15-17` | — | nessuno (stato "Nessun papà corrisponde ai filtri.") |
| — | `calcio` | F1, F3 |
| — | `parchi`, `lettura` | F2, F3, F4 |
| `0-2` | `calcio` | F1 |
| `3-5` | `parchi` | F2 |
| `0-2` | `parchi` | nessuno |

### 12.3 Criteri
**Query e raggio** (roadmap M2, criterio 1)
- CV1 (W) La funzione delle celle, dalla cella `u0nd9`, restituisce 5 celle a 5 km, 17 a
  10 km e 117 a 25 km, tutte di 5 caratteri e senza ripetizioni, e contiene `u0nf8` ma non
  `u0nf9` a 25 km.
- CV2 (W) La funzione della fascia dà, per ogni riga di §12.1, la `d` attesa (±0,01 km) e
  la fascia attesa.
- CV3 (E+W) Con i dati di §12.1 caricati nell'emulatore, l'elenco a 5 km mostra P0, P1, P2;
  a 10 km aggiunge P3, P4; a 25 km aggiunge P5, P6; P7 non compare mai.
- CV4 (W) Ogni scheda mostra la fascia attesa di §12.1 e le sezioni compaiono nell'ordine
  "Meno di 5 km", "Tra 5 e 10 km", "Tra 10 e 25 km", senza sezioni vuote.
- CV5 (W) Ogni query inviata ha al più 24 celle, i tre filtri di uguaglianza e `limit` ≤ 50;
  le celle di una query appartengono a una sola fascia.
- CV6 (E) Con 45 profili visibili nella cella `u0nd9`, scorrendo l'elenco si vedono tutti e
  45 una volta sola (paginazione `startAfter`, nessun duplicato né mancante).
- CV7 (W) Il cambio di raggio rilancia la ricerca da capo e scrive `raggioKm` in
  `utenti/{uid}`; riaprendo l'app il selettore mostra il valore salvato; senza campo mostra 10.
- CV8 (E) Dopo il cambio di raggio a 25, il documento `utenti/{uid}` contiene `raggioKm: 25`
  e nessun altro campo nuovo.

**Fasce e precisione**
- CV9 (C+W) Nessuna stringa dell'interfaccia contiene una distanza numerica diversa dalle
  soglie 5, 10, 25 km; nessun widget riceve la distanza numerica (solo la fascia).
- CV10 (W) P0 (stessa cella) e P1 (cella adiacente) hanno lo stesso testo di fascia e nessun
  testo aggiuntivo che li distingua.
- CV11 (C) In M2 nessun codice dell'elenco o della scheda chiama il servizio di posizione
  (`geolocator`) né il geocoder.
- CV12 (W) Con il permesso di posizione negato (servizio finto) l'elenco funziona e non
  compare alcun messaggio sul permesso.

**Filtri** (roadmap M2, criterio 2)
- CV13 (W) Ogni riga della tabella di §12.2 dà esattamente il risultato atteso.
- CV14 (W) Il numero sul pulsante "Filtri" e i chip sopra l'elenco corrispondono ai filtri
  attivi; "Azzera" li toglie tutti; un chip rimosso aggiorna subito l'elenco.
- CV15 (W) Il cambio di filtri non rilancia query già fatte (il repository finto conta zero
  nuove query per le pagine già caricate).
- CV16 (W) Con filtri molto restrittivi, un caricamento si ferma a 100 documenti letti e
  mostra "Carica altri".
- CV17 (W) Dopo un riavvio dell'app i filtri sono azzerati; nessun filtro è scritto in
  Firestore (verifica sul database dell'emulatore).

**Esclusioni** (roadmap M2, criterio 3)
- CV18 (E+W) Il proprio profilo (stessa cella dei dati di prova) non compare nell'elenco a
  nessun raggio.
- CV19 (E) PN (nascosto) e PS (sospeso) non compaiono, e non compaiono neanche nei dati
  ricevuti dal repository (RV7).
- CV20 (W) Il filtro di esclusione accetta un insieme di uid: un uid aggiunto all'insieme
  sparisce dall'elenco prima di essere mostrato (aggancio per i bloccati di M3).

**Scheda e profilo pubblico** (roadmap M2, criterio 4)
- CV21 (W) La scheda mostra nome, livello, città/quartiere, fascia, presentazione,
  interessi (in comune evidenziati) e figli indicati; non mostra email, geohash, date,
  `cittaManuale`, `raggioKm` né distanza numerica.
- CV22 (E+W) Se un profilo diventa nascosto dopo il caricamento dell'elenco, aprendo la sua
  scheda compare "Questo profilo non è più disponibile." e la scheda sparisce dall'elenco.
- CV23 (W) `/papa/<proprio uid>` porta a `/profilo`; `/papa/<uid inesistente>` mostra
  "Questo profilo non è più disponibile."
- CV24 (W) Indietro dalla scheda riporta all'elenco con raggio, filtri e posizione di
  scorrimento invariati.

**Affidabilità**
- CV25 (W) La funzione `livelloAffidabilita` dà Attivo per un profilo di 14 giorni con 2 su
  3 tra foto, presentazione e figli; Nuovo a 13 giorni, o con 1 su 3. La scheda "Come
  crescere" usa la stessa funzione (C: nessuna soglia duplicata nei widget). Copre CAF1,
  CAF2 per la parte M2.
- CV26 (W) Ogni scheda dell'elenco mostra il chip con testo e icona, **non toccabile**: il
  tocco sulla scheda apre `/papa/:uid`. La scheda di dettaglio mostra il chip con testo e
  icona; il tocco sul chip apre `/affidabilita` (CAF10 per la parte M2).
- CV27 (C) Nessun numero, stella o percentuale di affidabilità nell'interfaccia (CAF4);
  nessun ordinamento o filtro per livello.

**Stati ed errori**
- CV28 (W) Sono presenti, con i testi di §9: caricamento, vuoto senza filtri (raggio < 25 e
  = 25), vuoto con filtri, nessuna rete senza cache, offline con cache, errore in coda,
  errore generico, profilo nascosto proprio. In chiaro e scuro, a 360 dp senza overflow.
- CV29 (E) Le regole RV1–RV15 danno l'esito atteso; RP1–RP39 (con RP23 aggiornato) e R1–R16
  restano verdi.
- CV30 (C) Nei log dell'elenco e della scheda non compaiono geohash, uid altrui né filtri.
- CV31 (non verificabile sull'emulatore) Sul progetto reale la query vicini non richiede un
  indice mancante; da provare dopo P0.4/P0.14.
- CV32 (C) L'informativa contiene le frasi di §8.4 e la versione corrente è
  `2026-12-vicini-provvisoria`.

## 13. Suddivisione dei compiti (passi P2.x)

| Passo | Agente | Compiti | Prereq. |
|---|---|---|---|
| P2.1 | sviluppatore (opus) | Funzioni pure: celle per raggio, distanza tra centri e fascia (§4.2, §5); funzione `livelloAffidabilita` con soglie in costante (P1.4-R1, AFF.2); repository dei papà vicini (query per fascia, gruppi di 24 celle, `limit 20`, `startAfter`, letture una tantum, `isFromCache`); provider dell'elenco (raggio, filtri, esclusioni con insieme `uidEsclusi`, caricamento progressivo con tetto di 100 letture, scarto delle risposte superate); provider della scheda (rilettura `get`); `raggioKm` in `utenti` (modello, repository, regole); `request.query.limit <= 50` nelle regole; costanti di §8.3; dati di prova di §12.1 caricabili nell'emulatore; versione `2026-12-vicini-provvisoria` in `VersioniConsensi`; capitolo nel manuale; test unitari di CV1, CV2, CV25 | P1.6 (M1 unita) |
| P2.2 | tester | Test delle regole RV1–RV15 e aggiornamento di RP23 in `test/regole/`; test delle funzioni pure (CV1, CV2, CV13 sul filtro puro, CV25); test del repository sull'emulatore (CV3, CV6, CV19) | P2.1 |
| P2.3 | designer | Home "Papà vicini" con selettore del raggio, foglio filtri e chip, sezioni per fascia, schede, caricamento progressivo, tutti gli stati di §9; scheda `/papa/:uid`; chip del livello e pagina `/affidabilita` (AFF.3); scheda "Come crescere" collegata alla funzione condivisa; foglio "Come calcoliamo le distanze"; testi in `lib/core/testi/` (fasce, filtri, stati, informativa §8.4); percorsi `/home`, `/papa/:uid`, `/affidabilita` nel router (il router è in `lib/core/router/`: se lo sviluppatore lo considera suo, lo aggiunge in P2.1); `Key` stabili; chiaro/scuro, 360 dp, lettore di schermo | P2.1 (‖ P2.2) |
| P2.4 | tester | Verifica completa CV1–CV32 con i dati di prova, regressione di M1 (CP1–CP43), tabella dei criteri, bug in `docs/BUG.md` | P2.2, P2.3 |
| P2.5 | project-manager | Chiusura di M2 (backlog, roadmap) | P2.4 e correzioni Alte |
| P2.6 | project-manager | Specifiche `contatti.md` e `sicurezza.md` (preparazione M3), con l'esclusione dei bloccati dall'elenco (vincolo di §6.4) e dal `get` della scheda | P1.7 (‖ P2.1–P2.4) |

## 14. Scelte prese in vece di Bruno da rivedere

1. **Raggi 5 / 10 / 25 km**, predefinito 10; tolto il 2 km della roadmap perché più stretto
   della cella. Alternativa: aggiungere 50 km per le zone poco abitate (fino a ~4 volte le
   query e le letture).
2. **Query per uguaglianza sulle celle**, senza `geoflutterfire_plus` e senza `GeoPoint`.
   Alternativa: libreria con `GeoPoint` del centro cella (campo in più, nessun guadagno di
   precisione).
3. **Tre fasce** "meno di 5", "5–10", "10–25 km" calcolate tra centri di cella.
4. **Filtri sul telefono** e non nella query, con tetto di 100 letture per caricamento.
   Da rivedere se la base cresce (costi di lettura).
5. **Raggio salvato in `utenti/{uid}.raggioKm`** (privato) invece che solo sul telefono.
6. **Elenco come Home** dell'app in M2.
7. **Filtro fasce d'età esclude chi non le ha indicate.** Alternativa: includerli in coda.
8. **Nuova versione dell'informativa** (`2026-12-vicini-provvisoria`), con nuovo passaggio
   da Consensi.
9. **Raccolta in massa (scraping)**: rischio residuo accettato per l'MVP con `limit <= 50` e
   query filtrate. Da decidere con il progetto reale: attivare **Firebase App Check** (senza
   costi nel piano gratuito, ma da configurare con Play Integrity e App Attest) e, dopo
   l'MVP, una Cloud Function che serva l'elenco senza esporre il `geohash` (richiede Blaze:
   spesa, quindi decisione di Bruno).
10. **Nessuna ricerca per nome** nell'MVP.
11. **Chip dell'elenco non toccabile** (BUG-005, CV26 corretto il 2026-12-02): la card è già
   l'unico bersaglio di tocco e apre la scheda; il chip Nuovo/Attivo nell'elenco è informativo.
   La spiegazione si apre dal chip nella scheda del papà. Alternativa: chip toccabile
   nell'elenco, con un secondo bersaglio dentro la card (più difficile da usare con il
   lettore di schermo e a 360 dp). Motivo: un solo tocco per papà, nessun pulsante annidato.
