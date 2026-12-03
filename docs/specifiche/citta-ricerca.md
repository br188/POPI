# Specifica — Barra della città e zona di casa

Passo P5.0 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Prima di M5 (serve a Papà vicini e a
Eventi) · Autore: project-manager (in vece di Bruno per le scelte di prodotto, vedi DECISIONI).
Modifica: [profilo.md](profilo.md) §3.2, §3.3, §3.8, §4.4, §5.5, §7.8 · [papa-vicini.md](papa-vicini.md)
§3.1, §3.2, §4.1 · [modello-dati.md](modello-dati.md) §4. Dove questa specifica e quelle
precedenti non coincidono, vale questa.

> **Richiesta di Bruno (2026-12-03):** "la città non va messa nel profilo ma tramite una barra di
> ricerca su eventi (e papà vicini), e si deve poter cambiare. Prendi spunto da WeMeet."
> Inoltre nel prototipo, scegliendo "Inserisco la città a mano", l'onboarding salta la città.

## 1. Obiettivo e storie utente

Oggi la città è un passo obbligatorio dell'onboarding e si cambia da Modifica profilo, con il
limite di una volta ogni 24 ore: chi vuole guardare cosa succede in un'altra città non può farlo.
Separiamo due cose diverse:

| | **Città che sto guardando** ("luogo attivo") | **Zona di casa** |
|---|---|---|
| A cosa serve | Scegliere dove cercare papà ed eventi | Farsi trovare dai papà vicini |
| Dove si sceglie | Barra in alto in Papà vicini ed Eventi | Schermata "Zona di casa" (dal Profilo o dall'invito in Papà vicini) |
| Chi la vede | Nessun altro papà. Il luogo resta sul telefono; solo il **centro approssimato (cella di circa 5 km)** dell'area che guardi è copiato in `utenti/{uid}.areaRicerca`, leggibile solo da te (§4.4, BUG-014) | Gli altri papà: città, quartiere se mostrato, distanza per fasce |
| Quando si cambia | In qualsiasi momento, senza limiti | Al massimo una volta ogni 24 ore (anti-profili falsi); rimuoverla è sempre possibile |
| Obbligatoria | No (senza, si sceglie al primo ingresso) | No: senza, non si compare nell'elenco dei vicini |

Storie utente:
- Come papà voglio vedere subito in alto in che città sto cercando **per** capire che cosa sto
  guardando.
- Come papà voglio cercare un'altra città scrivendo poche lettere **per** vedere papà ed eventi
  dove andrò in vacanza o dove abitano i nonni.
- Come papà voglio tornare con un tocco alla mia posizione o alle città usate di recente **per**
  non riscriverle ogni volta.
- Come papà voglio che guardare un'altra città non dica a nessuno dove sono **per** sentirmi
  libero di curiosare.
- Come papà voglio decidere io se e da quale zona farmi trovare **per** controllare cosa sanno
  gli altri di me.

### 1.1 Spunti da app simili (studiati, non copiati)
- **WeMeet (WeRoad)**: la schermata "Scopri" mostra gli eventi della città scelta, con filtri per
  periodo, distanza, prezzo e tipo; la città è il primo filtro, non un dato del profilo.
- **Meetup**: posizione predefinita nel profilo ma ricerca per luogo da qualsiasi pagina, con
  "posizione attuale" e ricerca di una città; il raggio è un'impostazione separata.
- **Eventbrite**: barra del luogo in cima alla pagina di esplorazione con "Usa la posizione
  attuale", ricerca della città e cambio in qualsiasi momento.
- **Peanut**: la posizione serve a proporre persone vicine; distanza mostrata in modo approssimato.

Cosa prendiamo: la città come **filtro in alto, sempre visibile e cambiabile**; "Usa la mia
posizione" come prima voce; città recenti. Cosa evitiamo: la posizione GPS precisa sempre attiva
(Meetup) e la città pubblica che coincide con quella che si guarda.

## 2. Perimetro

| Funzionalità | In P5.0 | Note |
|---|---|---|
| Barra della città in Papà vicini | Sì | §3.1 |
| Barra della città in Eventi | Sì, quando arriva M5 | Stesso componente e **stesso** luogo attivo ([eventi.md](eventi.md) §3.1) |
| Ricerca tra i comuni italiani, senza rete | Sì | Elenco incluso nell'app (§5) |
| "Usa la mia posizione" senza servizi esterni | Sì | Comune più vicino calcolato sul telefono (§4.2) |
| Città recenti (fino a 5) | Sì | Solo sul telefono |
| Zona di casa facoltativa, fuori dall'onboarding | Sì | §3.4, §3.5 |
| Città estere | No | Limite temporaneo già deciso da Bruno; l'elenco si potrà estendere (§5.4) |
| Sincronizzazione del luogo attivo tra telefoni | No | Il luogo scelto non si sincronizza; sul server c'è solo la cella `areaRicerca` (§4.4), non il nome del comune |

## 3. Flusso schermata per schermata

Testi indicativi, rifiniti dal designer; i messaggi di §8 sono vincolanti nel contenuto.

### 3.1 Barra della città (componente condiviso)
In cima a Papà vicini (e a Eventi), sotto il titolo, una riga toccabile larga quanto lo schermo
(altezza minima 48 dp) con icona del segnaposto, il **nome del luogo attivo** e una freccia:
- luogo da zona di casa: "**Milano · Brera**" con sotto, piccolo, "La tua zona";
- luogo da posizione: "**Vicino a te** · Milano";
- luogo da ricerca: "**Roma**" (con sigla della provincia solo se ci sono omonimi: "Calliano (TN)").
- nessun luogo: "**Scegli una città**".
Etichetta per il lettore di schermo: "Città: Roma. Tocca per cambiare."
Tocco → foglio "Dove cerchi?" (§3.2). Il luogo attivo è **unico per l'app**: cambiarlo in Papà
vicini lo cambia anche in Eventi e viceversa.

### 3.2 Foglio "Dove cerchi?"
Foglio a tutta altezza con:
1. **Campo di ricerca** con il fuoco e la tastiera aperta: "Cerca un comune". Dopo **2 caratteri**
   (nessuna attesa: la ricerca è sul telefono) compaiono fino a **8 suggerimenti** "Nome
   (Sigla provincia)", ordinati come in §5.3. Testo di aiuto fisso: "Per ora puoi cercare solo
   comuni italiani."
2. Sotto il campo, quando è vuoto:
   - "**Usa la mia posizione**" (icona mirino) → §4.2;
   - "**La mia zona di casa** · Milano · Brera" (solo se impostata);
   - "**Recenti**": fino a 5 comuni scelti con la ricerca, dal più recente; tocco lungo o
     pulsante "x" per toglierne uno; "Cancella recenti" in fondo.
3. Toccando un suggerimento o una voce: il foglio si chiude, la barra mostra il nuovo luogo,
   l'elenco (vicini o eventi) si rilancia da capo. Il comune scelto va in testa ai recenti (senza
   doppioni).
4. "Chiudi" (o indietro) lascia il luogo invariato.

### 3.3 Primo ingresso senza luogo
Se non c'è un luogo attivo salvato e non c'è una zona di casa (tipico dopo un nuovo onboarding),
Papà vicini mostra al posto dell'elenco una scheda "Dove vuoi cercare papà?" con "Usa la mia
posizione" e il campo "Cerca un comune" (lo stesso foglio di §3.2, aperto in linea). Nessuna
richiesta di permesso finché il papà non tocca "Usa la mia posizione". Se c'è una zona di casa, il
primo luogo attivo è la zona di casa (così i papà già iscritti in M1–M4 non vedono differenze).

### 3.4 Invito a impostare la zona di casa
Se il papà non ha una zona di casa, in cima all'elenco dei vicini c'è una scheda compatta (non
eliminabile, ma piccola): "Non compari ancora tra i papà vicini. **Imposta la tua zona di casa**"
→ `/zona-casa`. Nel Profilo c'è la riga "Zona di casa: non indicata" con lo stesso collegamento.

### 3.5 Schermata "Zona di casa" (`/zona-casa`)
Raggiungibile da Profilo (riga "Zona di casa", sostituisce la sezione Zona di Modifica profilo) e
dall'invito di §3.4. Contenuto:
- Spiegazione: "La zona di casa serve agli altri papà per trovarti. Vedranno solo la città, il
  quartiere se vuoi e una distanza approssimata. Non salviamo mai la tua posizione esatta.
  Puoi toglierla quando vuoi." + link "Informativa privacy".
- Stato attuale: "Milano · Brera, dalla posizione" / "Milano, scelta da te" / "Non indicata".
- "**Usa la mia posizione**" → flusso di profilo.md §3.2 e §4.1–§4.3 (permesso, una lettura,
  geohash 5, conferma "Sei a Milano, zona Brera" con l'interruttore "Mostra il mio quartiere").
  Unica differenza: se la geocodifica della piattaforma non trova la città, si usa il **comune
  più vicino** dell'elenco (§4.2) senza quartiere, invece dell'errore.
- "**Cerca il tuo comune**" → stesso campo di ricerca di §3.2 (elenco dei comuni, §5): si
  salva il comune con il geohash 5 del suo centro e `cittaManuale: true` (precisione "di città",
  come oggi). Questo **sostituisce la geocodifica diretta** di profilo.md §4.4.
- "**Togli la zona di casa**" (solo se impostata) → conferma "Non comparirai più tra i papà
  vicini. Potrai rimetterla quando vuoi." → scrittura immediata, senza limite di 24 ore.
- Limite: impostare o cambiare la zona si può una volta ogni 24 ore (§6.1, RR5); se il limite non
  è scaduto i pulsanti sono disattivati con "Potrai cambiare la zona dopo il [data e ora]."
  Togliere la zona è sempre possibile.
- Dopo il salvataggio: "Zona di casa aggiornata." e ritorno alla schermata di provenienza. Se il
  luogo attivo era "La mia zona di casa", la barra mostra la nuova zona.

### 3.6 Onboarding: il passo "La tua zona" si toglie
L'onboarding passa da 5 a **4 passi**: (1) nome e foto, (2) interessi, (3) figli, (4)
presentazione e anteprima. L'anteprima non mostra la città. Il profilo si crea senza zona (§6).
Motivo della scelta in §9.1. Questo elimina anche, per costruzione, il bug del prototipo
("Inserisco la città a mano" porta agli interessi senza far scegliere la città).

### 3.7 Modifica profilo e Il mio profilo
- Modifica profilo: la sezione **Zona** si toglie; al suo posto una riga "Zona di casa · Milano ·
  Brera" che apre `/zona-casa`. Il limite di 24 ore di Modifica profilo resta solo sul nome.
- Il mio profilo e la scheda pubblica mostrano città e quartiere solo se c'è una zona di casa;
  altrimenti la riga non compare (nessun "Città non indicata" pubblico).

### 3.8 Papà vicini: cosa cambia rispetto a papa-vicini.md
- L'intestazione "Da Milano · Brera" (§3.1 di papa-vicini.md) è sostituita dalla barra di §3.1;
  il tocco non apre più Modifica profilo.
- **Punto di partenza** della query (papa-vicini.md §4.1): il centro del luogo attivo (§4.1),
  non più obbligatoriamente la propria cella. Celle, fasce, raggio, filtri, paginazione,
  esclusioni e costi restano identici.
- Le fasce si leggono rispetto al luogo attivo. Sotto il selettore del raggio la riga fissa diventa:
  "Distanze approssimate da [Milano · Brera / la tua posizione / il centro di Roma]. Nessuno vede
  dove abiti."
- Scheda di un papà: la fascia ("a meno di 5 km") è calcolata dallo **stesso** luogo attivo
  dell'elenco e dice da dove: "a meno di 5 km dal centro di Roma" / "da te" (zona di casa o
  posizione).
- Il proprio profilo resta escluso dall'elenco in qualsiasi città (già oggi).

## 4. Il luogo attivo

### 4.1 Tipi e punto di partenza
| Tipo | Quando | Punto di partenza (centro della ricerca) | Testo della barra |
|---|---|---|---|
| `casa` | "La mia zona di casa" | Centro della cella del proprio `profili.geohash` (come M2) | "Milano · Brera" + "La tua zona" |
| `posizione` | "Usa la mia posizione" | Centro della cella geohash 5 della lettura | "Vicino a te · [comune più vicino]" |
| `comune` | Ricerca o recenti | Centro del comune dall'elenco (§5) | "[Comune]" |

Il punto di partenza è sempre il centro di una cella di 5 caratteri o il centro di un comune: mai
una coordinata letta dal GPS.

### 4.2 "Usa la mia posizione" nella barra
1. Stesse regole di lettura di profilo.md §4.1: solo al tocco, app in primo piano, precisione
   bassa, 15 s al massimo, una lettura; spiegazione prima del permesso del sistema se non è mai
   stato chiesto ("Usiamo la posizione solo adesso, per cercare vicino a te. Non la salviamo e
   nessuno la vede.").
2. Arrotondamento immediato al **geohash 5**; le coordinate lette si scartano subito.
3. Il nome si ricava **sul telefono**: il comune dell'elenco il cui centro è più vicino al centro
   della cella (haversine). **Nessuna geocodifica esterna**: niente esce dal telefono.
4. Il luogo attivo diventa `posizione` con il geohash 5 e il nome del comune. Non va nei recenti.
5. Errori: §8 (permesso negato, servizi spenti, tempo scaduto) → messaggio e foglio di ricerca
   aperto: nessun vicolo cieco.

### 4.3 Dove si salva
Solo sul telefono, con `shared_preferences` (nuova dipendenza, gratuita):
- `luogoAttivo`: `{tipo: 'casa'}` oppure `{tipo: 'comune', codice: '015146'}` oppure
  `{tipo: 'posizione', geohash5: 'u0nd9', codice: '015146'}`;
- `comuniRecenti`: lista di al massimo 5 codici ISTAT.
Le chiavi sono **legate all'uid** (es. `luogoAttivo_<uid>`) e si **cancellano all'uscita
dall'account** e all'eliminazione dell'account (M6). Nessun campo in Firestore, nessun log con
codici o geohash. Se il valore salvato non è valido (codice sconosciuto, `casa` senza zona di
casa), si torna a §3.3.

### 4.4 Eccezione: `areaRicerca` sul server (correzione dopo BUG-014)
Le regole Firestore non possono verificare che le celle di una query siano vicine tra loro, quindi,
prima di cercare, il telefono dichiara in `utenti/{uid}.areaRicerca` (geohash di 5 caratteri, cella
di circa 5 km) il centro dell'area che sta guardando; le regole accettano solo celle entro 29 km da
quel centro. Conseguenze, da dichiarare nell'informativa ([informativa-P5.md](informativa-P5.md)):
- il luogo attivo **non** è più "solo sul telefono": la sua versione approssimata (cella, mai il
  nome del comune e mai coordinate) è salvata sul server;
- il campo è **privato**: lo legge e lo scrive solo il proprietario, nessun altro papà lo vede;
- si sovrascrive a ogni cambio di area (nessuna cronologia) e si cancella con l'account;
- non è usato per altro che per far funzionare la ricerca. Le frasi "resta solo sul telefono" e
  "nessun dato in più sul server" di §2, §4.3, §7 e §9.2 vanno lette con questa eccezione.

## 5. Elenco dei comuni (fonte dei nomi, senza costi)

### 5.1 Scelta
Un file **incluso nell'app** (`assets/comuni/comuni_it.json`), generato una volta dallo
sviluppatore con uno script in `tool/` e rigenerato quando ISTAT aggiorna i comuni (circa una volta
l'anno). Nessuna API, nessuna chiave, nessuna spesa, funziona senza rete, nessun dato di ricerca
esce dal telefono.

### 5.2 Fonti e licenza
- **Nomi, codici e sigle di provincia**: "Elenco dei comuni italiani" di ISTAT (file xlsx con
  collegamento permanente).
- **Centro del comune**: calcolato dallo script come **punto interno** del poligono (non il
  baricentro, che per comuni a forma irregolare può cadere fuori dal confine o in mare) dai
  "Confini delle unità amministrative a fini statistici" di ISTAT, versione generalizzata, WGS84.
- **Popolazione** (solo per ordinare i suggerimenti): bilancio demografico ISTAT.
- **Licenza**: i contenuti ISTAT sono pubblicati salvo diversa indicazione con **CC BY 4.0**
  (attribuzione). Lo sviluppatore **verifica** la licenza sulle pagine di download al momento
  dello scarico e la annota in `assets/comuni/FONTE.md`; l'app mostra l'attribuzione ("Elaborazione
  su dati ISTAT, CC BY 4.0") nella pagina Informazioni/licenze. Se la licenza dei confini non fosse
  confermata, alternativa: coordinate dei luoghi abitati di **GeoNames** (CC BY 4.0) abbinate per
  nome e provincia. Da evitare: dati derivati da OpenStreetMap (ODbL, condivisione allo stesso modo
  sul database) e API di geocodifica a pagamento.

### 5.3 Formato e ricerca
- Una voce per comune: `c` codice ISTAT (6 cifre, testo), `n` nome ufficiale (per i bilingui, la
  forma italiana seguita da quella straniera come in ISTAT: "Bolzano/Bozen"), `p` sigla della
  provincia, `lat`, `lng` (4 decimali, ~10 m: è il centro del comune, dato pubblico), `ab`
  abitanti. Dimensione attesa ~400 KB; si carica una volta, in un isolate se serve, e resta in
  memoria.
- Confronto senza maiuscole, accenti e apostrofi ("sant'agata" = "Sant Agata" = "santagata";
  "forli" trova "Forlì"); la corrispondenza può partire dall'inizio di qualsiasi parola del
  nome ("giovanni" trova "Sesto San Giovanni").
- Ordine: prima i nomi che **iniziano** con il testo, poi quelli con una parola che inizia con il
  testo; a parità, più abitanti prima. Esempio di riferimento: "rom" → "Roma (RM)" primo.
- Omonimi: la sigla di provincia li distingue sempre nei suggerimenti.

### 5.4 Estensione futura all'estero
Il luogo attivo salva solo un codice e il paese è implicito (`IT`); per altri paesi si aggiungerà
un file per paese e il prefisso del paese nel codice. Nessuna migrazione di Firestore.

## 6. Dati e regole

### 6.1 `profili/{uid}`: la zona diventa facoltativa
| Campo | Prima | Ora |
|---|---|---|
| `citta` | string 1–60, obbligatorio | string 1–60 **oppure `null`** |
| `paese` | string `[A-Z]{2}`, obbligatorio | string `[A-Z]{2}` **oppure `null`** |
| `geohash` | string di 5, obbligatorio | string di 5 **oppure `null`** |
| `quartiere` | string 1–60 o `null` | invariato, ma `null` se `citta` è `null` |
| `zonaCambiataIl` | — | **nuovo**, timestamp o `null` (assente nei documenti esistenti = `null`) |
| `identitaCambiataIl` | cambia con nome, città, paese, geohash | cambia **solo con il nome** |

- **Gruppo coerente**: `citta`, `paese` e `geohash` sono tutti e tre valorizzati (zona di casa
  presente) o tutti e tre `null` (nessuna zona). I campi restano sempre presenti nel documento.
- **Impostare o cambiare la zona** (da `null` a valori, o valori diversi): `zonaCambiataIl ==
  request.time` e, se il valore precedente non è `null`, almeno 24 ore dopo il precedente.
- **Togliere la zona** (tutti a `null`): sempre consentito; `zonaCambiataIl` resta com'era (così
  "togli e rimetti" non aggira le 24 ore).
- **Creazione**: zona assente (`null`) con `zonaCambiataIl == null`, oppure presente con
  `zonaCambiataIl == request.time` (la seconda serve solo ai dati di prova e alle versioni vecchie
  dell'app: l'onboarding nuovo crea sempre senza zona).
- Una query dei vicini interroga `geohash in [celle]`: un profilo senza zona **non compare mai**
  in nessun elenco, senza filtri aggiuntivi.
- Documenti esistenti: restano validi così come sono (hanno la zona). Nessuna migrazione.

### 6.2 `utenti/{uid}`
- `cittaManuale` resta (origine della zona di casa); si **cancella** quando si toglie la zona.
- **Nessun** nuovo campo: luogo attivo e recenti non sono in Firestore.

### 6.3 Affidabilità
Il segnale S3 di [affidabilita.md](affidabilita.md) ("interessi e zona sempre presenti") diventa
"interessi sempre presenti": la zona non conta per il livello (non si penalizza chi non la mette).

### 6.4 Regole Firestore attese
| # | Caso | Atteso |
|---|---|---|
| RR1 | A crea `profili/A` con `citta`, `paese`, `geohash`, `quartiere` a `null` e `zonaCambiataIl: null` | Consentito |
| RR2 | A crea o aggiorna `profili/A` con `citta` valorizzata e `geohash` `null` (o il contrario, o `paese` `null` da solo) | Negato |
| RR3 | A crea `profili/A` con `quartiere` valorizzato e `citta` `null` | Negato |
| RR4 | A, senza zona, aggiorna `profili/A` impostando `citta`, `paese`, `geohash` validi e `zonaCambiataIl == request.time` | Consentito |
| RR5 | A cambia la zona con `zonaCambiataIl` precedente di 23 ore fa | Negato; con 25 ore fa → consentito |
| RR6 | A toglie la zona (tutti `null`) con `zonaCambiataIl` di 1 ora fa, lasciandolo invariato | Consentito |
| RR7 | A toglie la zona e cambia `zonaCambiataIl` | Negato |
| RR8 | A cambia la zona senza aggiornare `zonaCambiataIl` | Negato |
| RR9 | A cambia la zona e `identitaCambiataIl` di 1 ora fa resta invariato | Consentito (il limite del nome non vale più per la zona) |
| RR10 | A cambia `nomeVisualizzato` con `identitaCambiataIl` di 1 ora fa | Negato (invariato rispetto a RP) |
| RR11 | A aggiorna `utenti/A` aggiungendo `luogoAttivo`, `comuniRecenti` o qualsiasi campo di città cercata | Negato |
| RR12 | A senza zona esegue la query dei vicini (RV1) con le celle di Roma | Consentito |
| RR13 | B esegue la query dei vicini sulle celle di Milano: il profilo di A senza zona non è nei risultati | Verificato (dato atteso) |
| RR14 | A aggiorna `utenti/A` cancellando `cittaManuale` | Consentito |

Le regole RP esistenti che chiedono la zona obbligatoria (creazione e aggiornamento di `profili`)
si aggiornano di conseguenza; le altre restano verdi.

## 7. Privacy e sicurezza

- **Cercare un'altra città non rivela la propria posizione**: il luogo attivo (nome del comune) non si scrive in
  Firestore né in Storage; si salva solo la cella approssimata `areaRicerca`, privata (§4.4), non si invia a servizi esterni (ricerca e comune più vicino sono sul
  telefono), non compare nei log. Le query a Firestore contengono le celle del luogo cercato: le
  vede solo il backend, come oggi.
- **Essere trovati dipende solo dalla zona di casa**: guardare Roma non fa comparire nessuno tra i
  papà di Roma. Il punto di partenza non cambia ciò che gli altri vedono di me.
- **I vicini mostrati** restano come in papa-vicini.md §10: città, quartiere se mostrato, fascia
  di distanza; mai distanza numerica, geohash o coordinate.
- **Triangolazione**: la barra permette di cambiare il punto di partenza tra i centri dei comuni e
  le celle; le fasce sono già calcolabili da chiunque dal geohash 5 pubblico (rischio accettato in
  papa-vicini.md §10.2). **Nessuna informazione nuova** esce dalla barra.
- **Raccolta in massa**: guardare altre città diventa normale e non più un abuso; il rischio
  residuo di scraping è lo stesso di papa-vicini.md §10.2 (limite 50 per query, query filtrate,
  App Check da valutare). Nessun limite aggiuntivo in P5.0; se i costi di lettura salgono si
  valuterà un tetto di cambi di città per ora.
- **Minimizzazione e GDPR**: la zona di casa diventa facoltativa (più minimizzazione); la
  posizione si chiede solo nel momento in cui serve, con spiegazione. L'**informativa** va
  aggiornata (nuova versione, §10): luogo attivo e recenti solo sul telefono, comune più vicino
  calcolato sul telefono, zona di casa facoltativa e rimovibile, attribuzione ISTAT.

## 8. Errori e casi limite

| Caso | Dove | Comportamento |
|---|---|---|
| Nessun comune trovato | Ricerca | "Nessun comune trovato. Controlla il nome." (aiuto: solo comuni italiani) |
| Meno di 2 caratteri | Ricerca | Nessun suggerimento; si vedono posizione, zona di casa e recenti |
| Permesso negato (questa volta) | Barra | "Va bene, cerca il comune per nome." e il campo di ricerca resta aperto |
| Permesso negato per sempre / servizi spenti | Barra | "La posizione è disattivata per POPI. Puoi attivarla nelle impostazioni o cercare il comune per nome." + "Apri impostazioni" |
| Posizione non trovata in 15 s | Barra | "Non riusciamo a trovare la tua posizione. Riprova o cerca il comune per nome." |
| Posizione fuori dall'Italia | Barra | Il luogo diventa `posizione` con il comune italiano più vicino come nome solo se dista ≤ 30 km dal centro della cella; altrimenti "Per ora POPI funziona solo in Italia. Cerca un comune italiano." |
| Nessuna rete | Barra, ricerca | La ricerca funziona (elenco sul telefono); l'elenco mostra lo stato offline di papa-vicini.md §9 |
| Luogo salvato non più valido | Avvio | Si torna a §3.3, senza errore |
| Comune soppresso o rinominato dopo un aggiornamento dell'elenco | Recenti | Si toglie in silenzio dai recenti |
| Zona di casa tolta mentre il luogo attivo è `casa` | Zona di casa | Il luogo attivo diventa il comune della zona tolta (`comune`, se trovato nell'elenco), altrimenti §3.3 |
| Cambio di zona entro 24 ore | Zona di casa | Pulsanti disattivati con la data; se la regola rifiuta comunque: "Qualcosa è andato storto. Riprova." |
| Cambi rapidi di città | Barra | Vale l'ultima scelta; le risposte di ricerche superate si scartano (come papa-vicini.md §9) |
| Uscita dall'account e accesso con un altro | Telefono | Il secondo account non vede luogo attivo e recenti del primo |
| Utente bloccato | Elenco | Esclusioni invariate (sicurezza.md §5.3) in qualsiasi città |

## 9. Decisioni (in vece di Bruno)

### 9.1 Zona di casa tolta dall'onboarding (non solo facoltativa)
Alternative: (a) passo obbligatorio come oggi; (b) passo facoltativo nell'onboarding; (c) tolto
dall'onboarding, con invito in Papà vicini e riga nel Profilo. Scelta: **(c)**.
- Più semplice: un passo in meno da realizzare e da provare; nessun ramo "salta" nell'onboarding;
  il bug del prototipo sparisce per costruzione.
- Più sicura: il permesso di posizione si chiede nel momento in cui serve, con il contesto;
  pubblicare la zona è un gesto separato e consapevole ("fatti trovare").
- Rispetta la richiesta di Bruno: la città non è un campo del profilo da compilare ma si sceglie
  dalla barra.
- Rischio: meno papà con la zona di casa → elenchi più vuoti. Mitigazione: invito sempre visibile
  in cima all'elenco finché la zona manca; da misurare in beta (quota di profili con zona).

### 9.2 Luogo attivo solo sul telefono
Alternative: campo privato in `utenti/{uid}`. Scelta: solo sul telefono. Nessun nome di città sul
server (resta solo la cella privata `areaRicerca`, §4.4, aggiunta per BUG-014), nessun rischio che un errore di regole lo esponga; il prezzo è che
non si sincronizza tra due telefoni (accettabile).

### 9.3 Elenco dei comuni incluso nell'app
Alternative: geocodifica della piattaforma (oggi, Google/Apple: risultati variabili, serve rete,
il testo cercato esce dal telefono), API Google Places (a pagamento, chiave), Nominatim di
OpenStreetMap (vietato l'autocompletamento dalla sua policy d'uso). Scelta: elenco ISTAT incluso.

### 9.4 Un unico luogo attivo per Vicini ed Eventi
Il papà sceglie "dove sono" una volta; due barre indipendenti confonderebbero.

## 10. Informativa
Nuova versione `2027-01-citta-provvisoria` in `VersioniConsensi` (meccanismo di riaccettazione
già presente) con i punti di §7. Testo scritto dallo sviluppatore insieme alle costanti, rivisto
dal project-manager.

## 11. Criteri di accettazione

Legenda: (U) test unitario, (W) widget test, (E) emulatori, (M) verifica manuale/codice.
Formato "Dato… quando… allora…" (riscrittura del project-manager del 2026-12-03, senza
cambiare il significato né la numerazione dei criteri già verificati in P5.0d).

**Barra e luogo attivo**
- CR1 (W) Dato un luogo attivo di ciascuno dei tre tipi di §4.1, oppure nessun luogo, quando si
  apre Papà vicini, allora la barra mostra il luogo attivo (o "Scegli una città" se manca) e la
  sua etichetta per il lettore di schermo contiene il nome e "Tocca per cambiare".
- CR2 (W) Dato Papà vicini aperto, quando il papà tocca la barra, allora si apre "Dove cerchi?"
  con il campo di ricerca, "Usa la mia posizione", "La mia zona di casa" (solo se impostata) e i
  recenti.
- CR3 (U) Dato l'elenco dei comuni, quando si cerca "rom", allora il primo risultato è "Roma
  (RM)"; quando si cerca "forli", allora si trova "Forlì"; quando si cerca "sant agata", allora
  si trovano i comuni "Sant'Agata..."; in ogni caso i risultati sono al massimo 8; quando si
  scrive 1 solo carattere, allora non c'è nessun risultato.
- CR4 (U) Dati due comuni omonimi, quando si cerca il loro nome, allora compaiono entrambi, con
  sigle diverse.
- CR5 (W) Dato il foglio "Dove cerchi?", quando il papà sceglie "Roma", allora la barra mostra
  "Roma", l'elenco si rilancia e la query usa le celle attorno al centro di Roma dell'elenco
  (verificato con il repository finto).
- CR6 (U) Dati i comuni scelti di recente, quando se ne aggiungono altri, allora i recenti sono al
  massimo 5, senza doppioni e con il più recente in testa; quando si tocca "x" su uno, allora
  quello sparisce; quando si tocca "Cancella recenti", allora l'elenco si svuota.
- CR7 (W) Dato un luogo attivo scelto in Papà vicini, quando si apre Eventi, allora la barra di
  Eventi legge lo stesso luogo (stesso provider).
- CR8 (W) Dati un luogo attivo e dei recenti salvati, quando il papà riavvia l'app, allora restano
  uguali; quando invece fa "Esci" e accede con un altro account, allora non ci sono.
- CR9 (U) Dato un luogo salvato non valido (codice inesistente, `casa` senza zona), quando l'app
  lo legge, allora mostra lo stato "Dove vuoi cercare papà?" senza errori.

**Posizione nella barra**
- CR10 (U) Data la posizione finta 45.4642035, 9.189982, quando il papà tocca "Usa la mia
  posizione", allora il luogo attivo è di tipo `posizione` con geohash `u0nd9` e nome "Milano" e
  il servizio di geocodifica **non** viene chiamato (contatore del finto a 0).
- CR11 (U) Data una posizione letta dal telefono, quando il luogo viene salvato e registrato nei
  log, allora le coordinate non compaiono né nel luogo salvato né nelle preferenze né nei log
  (solo geohash 5 e codice del comune).
- CR12 (W) Dato il permesso negato, negato per sempre, i servizi di posizione spenti o il tempo
  scaduto, quando il papà tocca "Usa la mia posizione", allora vede il testo corrispondente di §8
  e la ricerca resta utilizzabile.
- CR13 (U) Data una posizione a più di 30 km da ogni comune italiano, quando il papà tocca "Usa
  la mia posizione", allora vede il messaggio "solo in Italia" e il luogo attivo non cambia.

**Zona di casa**
- CR14 (W) Dato un papà appena registrato, quando fa l'onboarding, allora i passi sono 4 (nome e
  foto, interessi, figli, presentazione) e nessuno chiede la città né la posizione.
- CR15 (E) Dato un papà che completa l'onboarding, quando si legge il suo profilo, allora
  `citta`, `paese`, `geohash`, `quartiere` e `zonaCambiataIl` valgono `null`.
- CR16 (E) Dato un profilo senza zona, quando qualunque altro utente esegue la query dei vicini,
  allora quel profilo non compare.
- CR17 (W) Dato un papà senza zona di casa, quando apre Papà vicini, allora in cima all'elenco c'è
  l'invito che apre `/zona-casa`; dato un papà con la zona impostata, allora l'invito non c'è.
- CR18 (E) Dato `/zona-casa`, quando il papà usa "Cerca il tuo comune" e sceglie "Milano", allora
  il profilo salva `citta: "Milano"`, `paese: "IT"`, il geohash 5 del centro di Milano
  dell'elenco, `cittaManuale: true` e `zonaCambiataIl` uguale all'ora del server.
- CR19 (E) Dato `/zona-casa` e la posizione di riferimento, quando il papà tocca "Usa la mia
  posizione", allora il profilo salva `geohash: "u0nd9"` e la città; quando la geocodifica finta
  non trova la città, allora salva il comune più vicino dell'elenco senza quartiere.
- CR20 (E) Dato un papà con la zona di casa, anche cambiata da meno di 24 ore, quando tocca
  "Togli la zona di casa", allora i tre campi e il quartiere diventano `null`, `cittaManuale` è
  cancellato e `zonaCambiataIl` resta invariato.
- CR21 (W) Dato un papà che ha cambiato zona da meno di 24 ore (`zonaCambiataIl`), quando apre
  `/zona-casa`, allora i pulsanti di impostazione sono disattivati con la data e "Togli" resta
  attivo.
- CR22 (W) Dato un papà in Modifica profilo, quando la apre, allora non c'è più la sezione Zona ma
  la riga che apre `/zona-casa`, e il nome resta soggetto al limite di 24 ore.
- CR23 (W) Dato un papà senza zona, quando si guardano Il mio profilo e la sua scheda pubblica,
  allora non compare alcuna riga di città; dato un papà con la zona, allora compare
  "Milano · Brera".

**Fasce e scheda**
- CR24 (U) Dato il luogo attivo `comune` Roma e un profilo nella cella del centro di Roma, quando
  si calcola la fascia, allora è "entro 5 km" e la scheda dice "a meno di 5 km dal centro di
  Roma".
- CR25 (W) Dato un luogo attivo di ciascuno dei tre tipi, quando si guarda la riga sotto il
  raggio, allora dice da dove sono calcolate le distanze.

**Privacy e regole**
- CR26 (E) Dato un papà in Papà vicini, quando cambia città nella barra, allora non avviene alcuna
  scrittura in Firestore (registro delle scritture del finto vuoto; nessun documento cambiato
  sull'emulatore).
- CR27 (E) Date le regole RR1–RR14 e le precedenti, quando si esegue la suite sugli emulatori,
  allora RR1–RR14 hanno l'esito atteso e le regole R, RP, RS, RV, RC, RB, RG, RM restano verdi
  (aggiornando solo i casi RP che chiedevano la zona obbligatoria).
- CR28 (M) Dato l'elenco dei comuni incluso nell'app, quando si controllano il repository e
  l'app, allora `assets/comuni/FONTE.md` riporta fonte, data, licenza verificata e script, e la
  pagina delle licenze dell'app mostra l'attribuzione.
- CR29 (W) Dato un utente che aveva accettato l'informativa precedente, quando accede per la
  prima volta dopo l'aggiornamento, allora deve riaccettare l'informativa nuova.
- CR30 (M) Dato l'uso della barra e della zona di casa, quando si leggono i log, allora non
  contengono codici di comune cercati, geohash né coordinate.

## 12. Suddivisione dei compiti

| Agente | Compiti |
|---|---|
| sviluppatore | Script `tool/` di generazione dell'elenco (fonte, punto interno, popolazione, `FONTE.md`); asset; `RepositoryComuni` (caricamento, ricerca e ordinamento di §5.3, comune più vicino); modello `LuogoAttivo` e provider unico con salvataggio in `shared_preferences` per uid e pulizia all'uscita; recenti; punto di partenza del provider dei vicini dal luogo attivo; fascia della scheda dal luogo attivo; `ServizioZona` senza geocodifica diretta (ricerca dall'elenco) e con ripiego sul comune più vicino; zona facoltativa in `Profilo`, `BozzaProfilo` senza zona, `zonaCambiataIl`; repository della zona (imposta/togli); regole RR1–RR14 e aggiornamento delle RP; versione dell'informativa; finti per designer e tester; capitolo del manuale |
| designer | Barra della città (componente in `lib/features/vicini/widgets/` riusato da Eventi); foglio "Dove cerchi?"; stato "Dove vuoi cercare papà?"; invito alla zona di casa; schermata `/zona-casa` (riusa il flusso di conferma di M1); onboarding a 4 passi; Modifica profilo con la riga Zona di casa; Il mio profilo e scheda senza città; righe delle distanze; pagina licenze con attribuzione; prototipo HTML (consegna P5.0, sezione Prototipo) |
| tester | Test di RR1–RR14 e aggiornamento dei test RP; test unitari della ricerca (CR3–CR4, CR6, CR9–CR13); widget test (CR1–CR2, CR5, CR8, CR12, CR14, CR17, CR21–CR25, CR29); emulatori (CR15–CR20, CR26–CR27); regressione M1–M4; bug in BUG.md |
| project-manager | Informativa (revisione), chiusura del passo, aggiornamento di profilo.md e papa-vicini.md con rimandi a questa specifica alla chiusura |
