# Specifica — Profilo e posizione

Passo P1.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M1 · Autore: project-manager
Dati e regole di riferimento: [modello-dati.md](modello-dati.md) §4 (aggiornato da questa specifica).
Prerequisito: [autenticazione.md](autenticazione.md) (stati S0–S4).

> **Decisioni di Bruno del 2026-12-02** (vedi DECISIONI): liste di interessi (§5.3) e fasce
> d'età (§5.4) confermate; geohash pubblico a **5 caratteri** (~5 km); nessuna reciprocità
> (un profilo incompleto può vedere quelli altrui); misure contro i profili falsi (§7.8);
> città a mano solo in Italia come **limite temporaneo** con modello dati pronto per
> l'estero (§5.5, §3.3); profilo nascondibile (campo `visibile`, interruttore in M1, §3.8).

## 1. Obiettivo e storie utente

Dopo l'accesso ogni papà completa un profilo breve e indica la sua zona, così in M2 potrà
trovare e farsi trovare dagli altri papà della città. La posizione esatta non lascia mai il
telefono e non viene mai salvata: si salva solo una cella di circa 5 km (geohash di 5
caratteri) e il nome della città, più il quartiere se il papà vuole mostrarlo.

- Come papà voglio scegliere un nome e una foto **per** farmi riconoscere senza dare il mio
  nome completo.
- Come papà voglio indicare la mia zona con un tocco **per** non dover scrivere l'indirizzo,
  sapendo che nessuno vedrà dove abito.
- Come papà che non vuole condividere la posizione voglio scrivere la mia città a mano
  **per** usare comunque l'app.
- Come papà voglio scegliere i miei interessi da un elenco **per** trovare papà con cui fare
  le cose che mi piacciono.
- Come papà voglio dire, se mi va, quanti figli ho e di che età **per** trovare papà con
  bambini coetanei, senza dare nomi né foto.
- Come papà voglio vedere come gli altri vedono il mio profilo e modificarlo **per** tenerlo
  aggiornato e controllare cosa mostro.
- Come papà voglio poter nascondere il mio profilo **per** non comparire a nessuno quando
  mi serve una pausa, senza cancellare l'account.
- Come papà voglio essere sicuro che i profili che vedo siano di persone vere **per** fidarmi
  ad incontrarle (misure minime in §7.8).

### Perimetro di M1

| Funzione | In M1 | Note |
|---|---|---|
| Onboarding a passi dopo l'accesso | Sì | Blocca l'app finché i campi obbligatori non sono salvati |
| Foto profilo su Storage | Sì | Facoltativa, ritaglio quadrato automatico, metadati rimossi |
| Zona da posizione (geohash 5 + città/quartiere + paese) | Sì | Lettura solo su richiesta del papà, ad app aperta |
| Città inserita a mano | Sì | Se il permesso è negato o il papà preferisce. **Limite temporaneo: solo città italiane** (§3.3) |
| Il mio profilo e modifica | Sì | |
| Profilo pubblico di un altro papà | No | Schermata in M2 (`papa-vicini.md`); le regole di lettura sono già in M1 |
| Aggiornamento automatico della zona all'apertura | No | Scelta di privacy, vedi §7 e DECISIONI |
| Nascondere il profilo (`visibile`) | Sì | Campo e regole in M1; interruttore in Modifica profilo (§3.8). Effetto visibile agli altri da M2 |
| Misure anti-profilo-falso | In parte | Email verificata, controlli sul nome, limiti di modifica: M1. Segnalazione "profilo falso": M3. Verifica d'identità: P5 (§7.8) |
| Eliminazione del profilo e della foto | No | Con l'eliminazione account in M6 (si può già togliere la foto) |

Tutto si prova sull'Emulator Suite (`demo-popi`, Auth, Firestore e **Storage**); posizione e
geocodifica si provano con servizi finti (§9).

## 2. Stati e reindirizzamento

Lo stato S4 di [autenticazione.md §2](autenticazione.md) si divide in due. Le regole di S0–S3
non cambiano.

| Stato | Condizione | Schermate consentite | Destinazione |
|---|---|---|---|
| S4 Profilo da completare | Email verificata, consensi correnti, documento `profili/{uid}` assente o con `completo != true` | Onboarding (tutti i passi), Informativa, Termini | Onboarding |
| S5 Attivo | Come S4 e `profili/{uid}.completo == true` | Home, Il mio profilo, Modifica profilo, Informativa, Termini | Home |

- Percorsi proposti (contratto sviluppatore ↔ designer): `/onboarding`, `/profilo`,
  `/profilo/modifica`. I passi dell'onboarding sono stati interni della stessa schermata,
  non percorsi separati (il tasto indietro torna al passo precedente; dal primo passo chiede
  "Vuoi uscire da POPI?").
- Se la lettura di `profili/{uid}` non arriva entro 10 secondi si resta su Avvio con
  "Non riusciamo a collegarci. Controlla la rete." e "Riprova" (stesso comportamento di
  autenticazione §3.1). L'app **non** deve mandare in onboarding un utente che ha già un
  profilo solo perché la lettura è fallita.
- La Home resta un segnaposto: in M1 aggiunge il saluto con il nome visualizzato e
  l'accesso a "Il mio profilo" (oltre a "Esci").

## 3. Flusso schermata per schermata

Testi indicativi: il designer li rifinisce. I messaggi di errore di §6 sono vincolanti nel
contenuto. In ogni passo dell'onboarding: indicatore "Passo n di 5", pulsante "Avanti"
(disattivato finché il passo non è valido), "Indietro", e nel menu "Esci" (con conferma).
I dati inseriti restano **solo in memoria** fino al passo 5: se l'app viene chiusa
l'onboarding riparte dal passo 1 (accettato in M1, sono pochi campi).

### 3.1 Passo 1 — Nome e foto
- **Nome visualizzato** (obbligatorio): "Come vuoi che ti chiamino gli altri papà? Basta il
  nome o un soprannome." Regole in §5.1.
- **Foto** (facoltativa): cerchio con iniziale del nome; "Aggiungi foto" apre un foglio con
  "Scatta una foto" e "Scegli dalla galleria" (e "Rimuovi foto" se già scelta). Nota sotto:
  "Metti una foto di te. Non pubblicare foto dei tuoi figli." Dopo la scelta la foto si
  vede già ritagliata nel cerchio (anteprima del file elaborato, §5.2).
- Il permesso fotocamera/galleria si chiede solo al tocco; se negato: messaggio di §6 e il
  passo resta completabile senza foto.

### 3.2 Passo 2 — La tua zona
**Schermata di spiegazione** (prima di qualsiasi richiesta di permesso del sistema):
- Titolo: "Trova i papà vicino a te".
- Testo: "Usiamo la posizione del telefono una sola volta, adesso, per capire in che città e
  quartiere vivi. Non salviamo mai la tua posizione esatta: teniamo solo una zona di circa
  5 km. Gli altri papà vedranno solo città, quartiere e una distanza approssimata."
- Pulsante principale "Usa la mia posizione" → richiesta del permesso del sistema (§7.2).
- Pulsante secondario "Inserisco la città a mano" → §3.3.
- Link "Informativa privacy".

**Con permesso concesso**: indicatore "Sto cercando la tua zona..." (al massimo 15 s), poi
**schermata di conferma**:
- "Sei a **Milano**, zona **Brera**" (oppure solo "Sei a **Milano**" se il quartiere non è
  disponibile).
- Interruttore "Mostra il mio quartiere" (attivo di predefinito se il quartiere esiste):
  spento, si salva solo la città.
- Pulsanti "Conferma" (→ passo 3), "Non è giusto, la inserisco a mano" (→ §3.3).

**Con permesso negato, negato per sempre, servizi di localizzazione spenti o tempo scaduto**:
messaggio di §6 e passaggio diretto a §3.3; per "negato per sempre" e "servizi spenti" c'è
anche "Apri impostazioni". Nessun vicolo cieco: il passo si completa sempre a mano.

### 3.3 Città a mano
- Campo "La tua città" con ricerca: dopo almeno 2 caratteri e 500 ms di pausa compaiono
  fino a 5 risultati nella forma "Comune (Provincia)".
- **Limite temporaneo (decisione di Bruno): la ricerca a mano cerca solo in Italia.** Non è
  un limite del modello dati né delle regole, che accettano già qualsiasi paese (`paese`,
  codice ISO, §5.5); è un filtro nel servizio di geocodifica (costante unica, §5.7) che si
  toglierà quando si aprirà l'app all'estero. Un'estensione non richiederà migrazioni.
- Il papà sceglie un risultato (non si può confermare un testo libero non scelto).
- Il risultato scelto fornisce anche `paese` (qui sempre `IT`).
- Il quartiere non si inserisce a mano in M1 (resta vuoto).
- "Conferma" → passo 3.

### 3.4 Passo 3 — Interessi
- "Cosa ti piace fare?" — griglia di etichette selezionabili dalla lista di §5.3.
- Da 1 a 10 scelte; contatore "3 di 10". All'undicesimo tocco l'etichetta non si seleziona
  e compare "Puoi scegliere al massimo 10 interessi."

### 3.5 Passo 4 — Figli (facoltativo)
- Testo: "Se vuoi, dicci quanti figli hai e di che età. Non chiediamo mai nomi né foto."
- **Quanti figli hai?**: selettore 0–10 oppure "Preferisco non dirlo" (predefinito).
- **Fasce d'età** (selezione multipla, §5.4): etichette selezionabili, nessuna obbligatoria.
- Pulsanti "Avanti" e "Salta" (che svuota il passo).
- Nessun campo di testo libero in questo passo.

### 3.6 Passo 5 — Presentazione e anteprima
- **Presentazione** (facoltativa): "Raccontati in poche righe", 0–300 caratteri, contatore.
- **Anteprima** "Così ti vedranno gli altri papà": foto (o iniziale), nome, città (e
  quartiere se mostrato), interessi, figli (es. "2 figli · 3–5 anni, 6–10 anni"),
  presentazione. Nessuna distanza (arriva in M2), nessuna email.
- Nota: "Potrai nascondere il tuo profilo quando vuoi da Modifica profilo." Alla creazione
  `visibile` è `true`.
- Pulsante "Completa il profilo":
  1. Disattivato con indicatore durante l'operazione.
  2. Se c'è una foto: caricamento su Storage (`profili/{uid}/foto.jpg`).
  3. Scrittura in un'unica operazione (batch) di `profili/{uid}` con `completo: true` e
     di `utenti/{uid}.cittaManuale` (§5.6), con `visibile: true`, `sospeso: false` e
     `identitaCambiataIl` uguale a `creatoIl`.
  4. Lo stato passa a S5 e si arriva a Home.
- Se il caricamento della foto fallisce: "Non siamo riusciti a caricare la foto." con
  "Riprova" e "Continua senza foto" (che salva il profilo senza foto).
- Se la scrittura fallisce: messaggio di §6, i dati restano in memoria, il pulsante torna
  attivo. Una foto già caricata resta su Storage e viene riusata al nuovo tentativo.

### 3.7 Il mio profilo (S5)
Mostra il profilo con la stessa impaginazione dell'anteprima (§3.6), con la nota "Così ti
vedono gli altri papà" oppure, se `visibile == false`, il banner "Il tuo profilo è nascosto:
non compare a nessun altro papà." Azioni: "Modifica profilo" e "Indietro". Nessun dato privato
(email, `cittaManuale`) è mostrato come parte del profilo pubblico; l'email può comparire
solo in un'area "Account" chiaramente separata, se il designer la prevede.

### 3.8 Modifica profilo (S5)
Un'unica schermata con le sezioni dell'onboarding, precompilate:
- Nome, foto ("Cambia foto", "Rimuovi foto"), presentazione, interessi, figli: stesse regole.
- **Zona**: mostra "Milano · Brera" e l'origine ("dalla posizione" / "inserita a mano"), con
  - "Aggiorna dalla posizione" → stesso flusso di §3.2 (spiegazione solo se il permesso non
    è mai stato chiesto), poi conferma;
  - "Inserisci la città a mano" → §3.3;
  - interruttore "Mostra il mio quartiere" (solo se la zona viene dalla posizione e il
    quartiere esiste: riattivarlo rimette il quartiere ricavato all'ultimo aggiornamento,
    che quindi resta in memoria finché la schermata è aperta; se non è più disponibile
    serve "Aggiorna dalla posizione").
- **Visibilità**: interruttore "Mostra il mio profilo agli altri papà" (predefinito attivo)
  con testo "Se lo spegni, nessuno potrà vedere il tuo profilo. Tu continui a vedere quello
  degli altri." Il cambio si salva subito con "Salva" come gli altri campi, e non è soggetto
  al limite di §7.8. Spento, `visibile == false`.
- **Limiti di modifica**: nome e zona (città, paese, geohash) si possono cambiare al massimo
  una volta ogni 24 ore (§7.8). Se il limite non è scaduto, i campi sono disattivati con
  "Potrai cambiare nome e zona dopo il [data e ora]." (calcolata da `identitaCambiataIl`).
- "Salva" attivo solo se qualcosa è cambiato e tutto è valido; scrive i campi cambiati e
  `aggiornatoIl`; poi torna a Il mio profilo con "Profilo aggiornato."
- Uscendo con modifiche non salvate: "Vuoi uscire senza salvare?" (Esci / Resta).
- "Rimuovi foto": cancella il file su Storage e mette `fotoAggiornataIl` a `null`.

## 4. Posizione: come si ottiene la zona

Questa sezione è vincolante per lo sviluppatore (P1.2) e verificata dal tester.

1. **Lettura** con `geolocator`, solo dopo un tocco esplicito del papà ("Usa la mia
   posizione" / "Aggiorna dalla posizione"), con app in primo piano, precisione bassa
   (`LocationAccuracy.low`) e tempo massimo 15 s. Mai in background, mai all'avvio, mai a
   intervalli. Una sola lettura per tocco.
2. **Arrotondamento sul dispositivo, subito**: latitudine e longitudine diventano prima il
   geohash di 6 caratteri (cella di circa 1,2 × 0,6 km, **solo in memoria**, serve a
   ricavare bene la città) e da questo il **geohash di 5 caratteri**, che è l'unico valore
   salvato. Da qui in poi si usa solo il centro della cella di 6 caratteri (ricalcolato dal
   geohash). Le coordinate lette e il geohash di 6 caratteri non si salvano, non si scrivono
   nei log, non si passano ad altri servizi, non restano in variabili dopo il calcolo.
3. **Città, quartiere e paese**: geocodifica inversa del **centro della cella di 6
   caratteri** (non della posizione letta) con il geocoder della piattaforma (pacchetto
   `geocoding`: Google su Android, Apple su iOS). Città = località (`locality`, in mancanza
   `subAdministrativeArea`); quartiere = `subLocality` (può mancare); paese = codice ISO
   3166-1 alfa-2 (`isoCountryCode`, maiuscolo). Escono dal telefono solo le coordinate di quel
   centro (precisione ~1 km), verso il fornitore del sistema operativo; va scritto
   nell'informativa. Si usa la cella di 6 e non quella di 5 perché a 5 km di cella il centro
   potrebbe cadere in un altro comune.
4. **Città a mano**: geocodifica diretta del testo con la stessa libreria; **limite
   temporaneo: solo risultati in Italia** (filtro `paese == "IT"` nel servizio, costante
   unica). Per il risultato scelto si salvano `citta`, `paese` e il geohash 5 del punto
   restituito (il centro del comune secondo il geocoder). Così anche chi non dà la posizione
   ha una zona per M2, con precisione "di città".
5. **Esempio di riferimento** (per i test): la posizione 45.4642035, 9.189982 (Milano,
   piazza del Duomo) dà il geohash di 6 caratteri `u0nd9h` (centro 45.464172, 9.190063) e il
   geohash salvato di 5 caratteri `u0nd9` (il cui centro, 45.461426, 9.206543, non si usa).
6. Il geohash di 5 caratteri corrisponde a una cella di circa 4,9 km di lato in latitudine e
   3,5 km in longitudine (a 45° di latitudine). Le distanze mostrate in M2 si calcoleranno tra
   centri di celle e per fasce non più strette di quanto la cella consenta (la più piccola
   sarà "meno di 5 km").

## 5. Dati

### 5.1 Nome visualizzato
- Obbligatorio, da 2 a 30 caratteri dopo aver tolto gli spazi iniziali e finali; spazi
  multipli ridotti a uno; niente a capo né caratteri di controllo.
- Deve contenere almeno una lettera e non può contenere indirizzi email, link (`http`, `www`)
  né sequenze di 6 o più cifre (anti-spam e anti-falso, §7.8). Lo stesso divieto di email,
  link e sequenze di 6 o più cifre vale per la presentazione.
- Lunghezze contate in caratteri Unicode (`runes.length` in Dart), come `size()` nelle regole.

### 5.2 Foto
- Sorgente: fotocamera o galleria (`image_picker`), qualsiasi formato letto dal sistema
  (anche HEIC su iOS); file sorgente oltre 20 MB rifiutato.
- Elaborazione **sul dispositivo** prima del caricamento: ritaglio quadrato centrato,
  ridimensionamento a 512 × 512 px, ricodifica in JPEG qualità 85. La ricodifica deve
  eliminare **tutti i metadati EXIF** (in particolare la posizione GPS dello scatto).
  Nessun editor di ritaglio in M1.
- Destinazione unica: `profili/{uid}/foto.jpg`, `contentType` `image/jpeg`, al massimo 1 MB
  (dopo l'elaborazione pesa tipicamente meno di 150 KB). Un nuovo caricamento sostituisce il
  precedente.
- Visualizzazione: URL ottenuto con `getDownloadURL` dell'SDK; la cache dell'immagine usa
  come chiave `uid` + `fotoAggiornataIl`, così una foto cambiata si aggiorna.

### 5.3 Interessi — lista chiusa (confermata da Bruno, 2026-12-02)
Si salvano i **codici**; le etichette sono testi dell'interfaccia (designer). Da 1 a 10.

| Codice | Etichetta | Codice | Etichetta |
|---|---|---|---|
| `calcio` | Calcio e calcetto | `lettura` | Lettura |
| `corsa` | Corsa | `musica` | Musica |
| `bici` | Bici | `cinemaSerie` | Cinema e serie TV |
| `escursioni` | Escursioni e montagna | `giochiDaTavolo` | Giochi da tavolo |
| `nuoto` | Nuoto | `videogiochi` | Videogiochi |
| `palestra` | Palestra e fitness | `faiDaTe` | Fai da te |
| `parchi` | Parchi e giochi all'aperto | `tecnologia` | Tecnologia |
| `natura` | Natura e animali | `fotografia` | Fotografia |
| `cucina` | Cucina e grigliate | `museiCultura` | Musei e cultura |
| `viaggi` | Viaggi e gite | `sportInTv` | Sport in TV |

Scelte di progetto: 20 voci adatte a fare cose insieme, con o senza figli; nessuna voce che
riveli dati sensibili o situazioni personali (es. "papà separati", religione, politica):
quelle saranno eventualmente gruppi post-MVP, non etichette del profilo.

### 5.4 Figli — numero e fasce d'età (confermate da Bruno, 2026-12-02)
- `figliNumero`: intero da 0 a 10, oppure assente/`null` = "Preferisco non dirlo".
- `figliFasce`: insieme (senza ripetizioni) di codici, da 0 a 6 elementi:

| Codice | Etichetta |
|---|---|
| `inArrivo` | In arrivo |
| `0-2` | 0–2 anni |
| `3-5` | 3–5 anni |
| `6-10` | 6–10 anni |
| `11-14` | 11–14 anni |
| `15-17` | 15–17 anni |

- Le fasce sono un insieme, non una per figlio: dicono "ho figli in queste fasce", non
  quanti in ciascuna (meno dettagli = più privacy). Numero e fasce sono indipendenti e
  facoltativi; l'interfaccia non impone coerenza (es. 0 figli con "In arrivo" è valido).
- Nessuna fascia 18+: i figli maggiorenni non servono allo scopo dell'app.
- Nessun nome, data di nascita, sesso, scuola o foto dei figli, in nessun campo.

### 5.5 `profili/{uid}` — pubblico tra utenti autenticati (definitivo per M1)
Sostituisce la tabella di modello-dati §4.1.

| Campo | Tipo | Obbligatorio | Regole |
|---|---|---|---|
| `nomeVisualizzato` | string | sì | 2–30 caratteri (§5.1) |
| `fotoAggiornataIl` | timestamp o null | sì | `null` = nessuna foto; se cambia, `== request.time` |
| `presentazione` | string | sì | 0–300 caratteri (stringa vuota ammessa) |
| `interessi` | list di string | sì | 1–10 codici di §5.3, senza ripetizioni |
| `figliNumero` | int o null | sì | `null` oppure 0–10 |
| `figliFasce` | list di string | sì | 0–6 codici di §5.4, senza ripetizioni |
| `citta` | string | sì | 1–60 caratteri |
| `quartiere` | string o null | sì | `null` oppure 1–60 caratteri |
| `paese` | string | sì | Codice ISO 3166-1 alfa-2, due lettere maiuscole (es. `IT`). Il modello e le regole accettano qualsiasi paese; in questa fase la ricerca a mano produce solo `IT` (§3.3) |
| `geohash` | string | sì | Esattamente **5** caratteri dell'alfabeto geohash (`0-9`, `b-h`, `j`, `k`, `m`, `n`, `p-z`) |
| `visibile` | bool | sì | `true` alla creazione; `false` = profilo nascosto: non lo legge nessun altro (§7.8, §7.5) |
| `sospeso` | bool | sì | `false` alla creazione; il client non lo cambia mai. Lo mette a `true` Bruno dalla console dopo una segnalazione (M3); un profilo sospeso non lo legge nessun altro |
| `completo` | bool | sì | Sempre `true` in M1 (il documento si crea solo a fine onboarding) |
| `creatoIl` | timestamp | sì | `== request.time` alla creazione, poi immutabile |
| `aggiornatoIl` | timestamp | sì | `== request.time` a ogni scrittura |
| `identitaCambiataIl` | timestamp | sì | Uguale a `creatoIl` alla creazione; `== request.time` quando cambiano `nomeVisualizzato`, `citta`, `paese` o `geohash`, e in quel caso almeno 24 ore dopo il valore precedente (§7.8) |

Nessun altro campo ammesso: in particolare nessun `GeoPoint`, `lat`, `lng`, `latitudine`,
`longitudine`, email o dato sui figli diverso da quelli sopra. `sospeso` non è scrivibile dal
client dopo la creazione (e lì solo `false`). Il percorso della foto non
si salva: è sempre `profili/{uid}/foto.jpg`.

### 5.6 Campo privato aggiunto a `utenti/{uid}` in M1
| Campo | Tipo | Obbligatorio | Note |
|---|---|---|---|
| `cittaManuale` | bool | no (assente nei documenti di M0) | `true` se la zona è stata scelta a mano, `false` se viene dalla posizione |

Rispetto alla bozza di modello-dati §4.2 si tolgono `posizioneConsentita` (lo stato del
permesso lo sa già il sistema operativo: salvarlo non serve) e `raggioKm` (lo definisce
`papa-vicini.md` in M2).

### 5.7 Costanti
Lista interessi, fasce, limiti di lunghezza, precisione del geohash (5) e del geohash
intermedio (6, solo in memoria), intervallo minimo di modifica (24 ore), distanza minima tra
due scritture (10 s) e filtro dei paesi della ricerca a mano (`['IT']`, limite temporaneo)
sono costanti in un
solo file del modello (sviluppatore), usate da validatori, servizi e interfaccia; le regole
Firestore riportano gli stessi valori (un commento nelle regole rimanda al file).

## 6. Errori e casi limite

| Situazione | Dove | Comportamento / messaggio (contenuto vincolante) |
|---|---|---|
| Nome vuoto o di 1 carattere | Passo 1, Modifica | "Il nome deve avere almeno 2 caratteri." |
| Nome oltre 30 caratteri | Passo 1, Modifica | Il campo non accetta altri caratteri; contatore "30/30" |
| Permesso fotocamera/galleria negato | Foto | "Per aggiungere una foto consenti l'accesso a fotocamera o galleria nelle impostazioni." + "Apri impostazioni" |
| File non leggibile o oltre 20 MB | Foto | "Non riusciamo a usare questa immagine. Prova con un'altra." |
| Caricamento foto fallito | Passo 5, Modifica | "Non siamo riusciti a caricare la foto." + "Riprova" / "Continua senza foto" |
| Permesso posizione negato (questa volta) | Passo 2, Modifica | "Va bene, inserisci la tua città a mano." → §3.3 |
| Permesso negato per sempre | Passo 2, Modifica | "La posizione è disattivata per POPI. Puoi attivarla nelle impostazioni o inserire la città a mano." + "Apri impostazioni" / "Inserisco a mano" |
| Servizi di localizzazione spenti | Passo 2, Modifica | "La localizzazione del telefono è spenta. Accendila o inserisci la città a mano." + "Apri impostazioni" / "Inserisco a mano" |
| Posizione non ottenuta entro 15 s | Passo 2, Modifica | "Non riusciamo a trovare la tua posizione. Riprova o inserisci la città a mano." |
| Geocodifica senza risultato o senza città | Passo 2, Modifica | "Non riusciamo a capire in che città sei. Inserisci la città a mano." |
| Ricerca città senza risultati | §3.3 | "Nessuna città trovata. Controlla il nome." (in questa fase la ricerca copre solo l'Italia: il testo di aiuto dice "Per ora puoi cercare solo città italiane.") |
| Nome con email, link o 6+ cifre, o senza lettere | Passo 1, Modifica | "Nel nome usa solo il tuo nome o un soprannome, senza link, email o numeri di telefono." |
| Presentazione con email, link o 6+ cifre | Passo 5, Modifica | "Non inserire link, email o numeri di telefono." |
| Cambio di nome o zona prima di 24 ore dall'ultimo | Modifica | Campi disattivati con "Potrai cambiare nome e zona dopo il [data e ora]."; se la regola rifiuta comunque, "Qualcosa è andato storto. Riprova." |
| Scritture ravvicinate (meno di 10 s) | Modifica | Rifiutate dalle regole; l'interfaccia disattiva "Salva" durante il salvataggio e al rifiuto mostra "Attendi qualche secondo e riprova." |
| Profilo nascosto | Il mio profilo | Banner "Il tuo profilo è nascosto"; l'utente vede comunque i profili altrui |
| Posizione fuori dall'Italia | Passo 2 | Accettata (si salva quello che dà il geocoder, con il suo `paese`); il limite all'Italia vale solo per la ricerca a mano e solo in questa fase |
| Nessuna rete (geocodifica, ricerca, salvataggio, timeout 15 s) | ovunque | "Nessuna connessione. Controlla la rete e riprova." I dati inseriti restano |
| Più di 10 interessi | Passo 3, Modifica | "Puoi scegliere al massimo 10 interessi." (l'undicesimo non si seleziona) |
| Nessun interesse | Passo 3, Modifica | "Avanti"/"Salva" disattivato e testo "Scegli almeno un interesse." |
| Presentazione oltre 300 caratteri | Passo 5, Modifica | Il campo non accetta altri caratteri; contatore "300/300" |
| Scrittura rifiutata dalle regole (`permission-denied`) | Passo 5, Modifica | "Qualcosa è andato storto. Riprova." (dettaglio solo nel log) |
| Doppio tocco su "Completa"/"Salva" | ovunque | Il secondo tocco è ignorato (pulsante disattivato) |
| App chiusa a metà onboarding | Onboarding | Alla riapertura si riparte dal passo 1; nulla è stato scritto (salvo eventualmente la foto, sovrascritta al caricamento successivo) |
| Profilo cancellato o reso incompleto dalla console | ovunque | Al successivo aggiornamento dello stato l'utente torna in Onboarding |
| Lettura di `profili/{uid}` fallita all'avvio | Avvio | Si resta su Avvio con "Riprova" (§2), mai onboarding |
| Utente che revoca il permesso dalle impostazioni dopo l'onboarding | — | Nessun effetto: la posizione non si legge mai in automatico; la zona salvata resta finché il papà non la cambia |

## 7. Privacy e sicurezza

### 7.1 Posizione
- La posizione esatta non si salva mai (né in Firestore, né in Storage, né in preferenze
  locali, né nei log) e non esce dal telefono: verso il geocoder del sistema operativo esce
  solo il centro della cella geohash.
- Nessun aggiornamento automatico della zona: si legge la posizione solo al tocco del papà.
  Se la zona si aggiornasse a ogni apertura, gli altri potrebbero seguire gli spostamenti di
  un papà (casa, lavoro) a livello di cella: la zona deve essere "dove vivo", scelta e
  confermata da lui (vedi DECISIONI).
- Gli altri utenti vedono (in M2) solo città, quartiere se mostrato e una distanza per
  fasce. Il campo `geohash` è comunque leggibile tramite le API da chi può leggere il
  profilo: per questo è di **5 caratteri (~5 km)** per tutti (decisione di Bruno), così
  anche in zone poco abitate la cella contiene molte abitazioni. Ne consegue che in M2 le
  distanze sono grossolane (la fascia minima è "meno di 5 km").
- Il papà può nascondere il quartiere, può in ogni momento passare alla città a mano e può nascondere l'intero profilo (`visibile`).

### 7.2 Permessi del sistema operativo
- Android: solo `ACCESS_COARSE_LOCATION` (posizione approssimativa); niente
  `ACCESS_FINE_LOCATION`, niente `ACCESS_BACKGROUND_LOCATION`.
- iOS: solo `NSLocationWhenInUseUsageDescription` ("POPI usa la tua posizione solo quando
  lo chiedi tu, per capire la tua città e la tua zona. La posizione esatta non viene
  salvata."); va bene la posizione approssimativa; nessuna chiave "Always".
- Fotocamera/galleria: richieste solo al tocco su "Aggiungi foto", con testi di
  spiegazione equivalenti.
- La spiegazione in app (§3.2) precede sempre la richiesta del sistema.

### 7.3 Figli e foto
- Dati sui figli minimi e facoltativi (§5.4); nessun campo di testo libero nel passo figli.
- Il testo della presentazione è libero: l'interfaccia ricorda "Non scrivere i nomi dei tuoi
  figli né il tuo indirizzo." (moderazione e segnalazioni in M3).
- Foto: nota "Metti una foto di te. Non pubblicare foto dei tuoi figli."; metadati EXIF
  rimossi prima del caricamento.

### 7.4 GDPR e informativa
- Base del trattamento della posizione: consenso (spiegazione in app + permesso del
  sistema), revocabile passando alla città a mano o togliendo il permesso.
- L'informativa provvisoria va aggiornata con: dati del profilo e chi li vede, zona
  arrotondata e geocoder del sistema operativo (Google/Apple), foto e rimozione dei metadati,
  dati facoltativi sui figli, nascondere il profilo, segnalazione dei profili falsi e sospensione. La nuova versione è `2026-12-profilo-provvisoria`: gli utenti
  di M0 passano di nuovo da Consensi (meccanismo già esistente, autenticazione §3.7).
- Minimizzazione: niente email nel profilo, niente stato del permesso salvato, niente
  coordinate.
- Eliminazione di profilo e foto: Cloud Function di eliminazione account (M6). In M1 la foto
  si può già rimuovere.

### 7.5 Regole Firestore attese (`profili/{uid}` e `utenti/{uid}`)
Ogni riga è un caso di test sull'emulatore (P1.3). "Verificato" = token con
`email_verified == true`. "Profilo valido" = tutti i campi di §5.5 validi, `visibile` e
`sospeso` booleani (`sospeso == false` alla creazione) e date = ora del server. "Visibile"
= `completo == true`, `visibile == true`, `sospeso == false`. Il lettore ha **solo** bisogno
di essere verificato (nessuna reciprocità, decisione di Bruno).

| # | Caso | Esito atteso |
|---|---|---|
| RP1 | Non autenticato legge `profili/{qualsiasi}` | Negato |
| RP2 | A non verificato legge `profili/B` | Negato |
| RP3 | A verificato legge il proprio `profili/A` (anche se incompleto o assente) | Consentito |
| RP4 | A verificato legge `profili/B` visibile | Consentito |
| RP5 | A verificato **senza** profilo completo (o senza alcun documento) legge `profili/B` visibile | Consentito (nessuna reciprocità) |
| RP6 | A verificato esegue una query su `profili` filtrata `completo == true`, `visibile == true`, `sospeso == false` | Consentito |
| RP7 | A verificato crea `profili/A` con profilo valido | Consentito |
| RP8 | A non verificato crea `profili/A` valido | Negato |
| RP9 | A crea o aggiorna `profili/B` | Negato |
| RP10 | A crea `profili/A` con un campo non previsto (es. `lat`, `lng`, `posizione` GeoPoint, `email`, `nomiFigli`) | Negato |
| RP11 | A crea `profili/A` con `geohash` di 4 o 6 caratteri, o con un carattere fuori alfabeto (`a`, `i`, `l`, `o`) | Negato |
| RP12 | A crea `profili/A` con `nomeVisualizzato` di 1 o 31 caratteri | Negato |
| RP13 | A crea `profili/A` con `presentazione` di 301 caratteri | Negato |
| RP14 | A crea `profili/A` con 0 o 11 interessi, con un codice fuori lista o con un codice ripetuto | Negato |
| RP15 | A crea `profili/A` con `figliNumero` 11 o -1, o con una fascia fuori lista o ripetuta | Negato |
| RP16 | A crea `profili/A` con `figliNumero: null` e `figliFasce: []` | Consentito |
| RP17 | A crea `profili/A` con `completo: false` o senza un campo obbligatorio | Negato |
| RP18 | A scrive date diverse dall'ora del server (`aggiornatoIl`, `creatoIl`, `fotoAggiornataIl` cambiata) | Negato |
| RP19 | A aggiorna il proprio profilo valido (es. nuova presentazione) | Consentito |
| RP20 | A modifica `creatoIl` del proprio profilo | Negato |
| RP21 | A cancella `profili/A` | Negato |
| RP22 | A aggiorna `utenti/A` aggiungendo `cittaManuale` (bool) | Consentito |
| RP23 | A aggiorna `utenti/A` con `cittaManuale` non bool, o con `posizioneConsentita`/`raggioKm`/`lat` | Negato |
| RP24 | I casi R1–R16 di modello-dati §6 | Invariati |
| RP25 | A verificato legge `profili/B` con `visibile == false` | Negato |
| RP26 | A verificato legge `profili/B` con `sospeso == true` | Negato |
| RP27 | A verificato legge `profili/B` con `completo == false` | Negato |
| RP28 | A verificato esegue una query su `profili` senza il filtro `visibile == true` (o senza `sospeso == false`) | Negato |
| RP29 | A legge il proprio `profili/A` con `visibile == false` o `sospeso == true` | Consentito |
| RP30 | A aggiorna `visibile` del proprio profilo (true/false), almeno 10 s dopo l'ultima scrittura, senza toccare nome e zona | Consentito |
| RP31 | A crea `profili/A` con `visibile: false`/`true`, `paese: "IT"`, `paese: "FR"` | Consentito |
| RP32 | A crea `profili/A` con `paese` assente, minuscolo (`it`), di 1 o 3 caratteri, o con cifre | Negato |
| RP33 | A crea `profili/A` con `sospeso: true`, o aggiorna `sospeso` (anche da `true` a `false`) | Negato |
| RP34 | A non verificato legge `profili/B` visibile | Negato (già RP2) |
| RP35 | A cambia `nomeVisualizzato` o `geohash` meno di 24 ore dopo `identitaCambiataIl`; o li cambia senza mettere `identitaCambiataIl == request.time` | Negato |
| RP36 | A cambia `nomeVisualizzato` o `geohash` 24 ore o più dopo `identitaCambiataIl`, con `identitaCambiataIl == request.time` | Consentito |
| RP37 | A aggiorna il profilo meno di 10 s dopo `aggiornatoIl` | Negato |
| RP38 | A crea `profili/A` con `nomeVisualizzato` senza lettere, o con `@`, `http`, `www` o 6+ cifre consecutive (stessi divieti per `presentazione`) | Negato (se il motore delle regole non supporta la classe `\p{L}`, il controllo "almeno una lettera" resta solo nel validatore e il test lo documenta) |
| RP39 | A cambia solo `quartiere`, `presentazione`, `interessi` o figli entro le 24 ore | Consentito (il limite riguarda solo nome e zona) |

### 7.6 Regole Storage attese
| # | Caso | Esito atteso |
|---|---|---|
| RS1 | Non autenticato legge o scrive `profili/{uid}/foto.jpg` | Negato |
| RS2 | A verificato legge `profili/B/foto.jpg` | Consentito |
| RS3 | A non verificato legge `profili/B/foto.jpg` | Negato |
| RS4 | A carica `profili/A/foto.jpg`, `image/jpeg`, < 1 MB | Consentito |
| RS5 | A carica `profili/B/foto.jpg` | Negato |
| RS6 | A carica `profili/A/foto.jpg` di 1 MB o più | Negato |
| RS7 | A carica `profili/A/foto.jpg` con `contentType` diverso da `image/jpeg` (es. `image/png`, `text/plain`) | Negato |
| RS8 | A carica `profili/A/altro.jpg` o qualsiasi altro percorso | Negato |
| RS9 | A cancella `profili/A/foto.jpg` | Consentito |
| RS10 | A cancella `profili/B/foto.jpg` | Negato |

Nota: in Storage le regole di lettura non possono controllare il blocco tra utenti (M3) in
modo semplice; se servirà lo deciderà `sicurezza.md`.

### 7.8 Profili falsi e visibilità: misure proporzionate per l'MVP

Obiettivo: rendere costoso creare profili finti in serie e dare a Bruno uno strumento per
toglierli, **senza** verifica d'identità (che resta a P5 della roadmap). Nessuna reciprocità:
chi ha un profilo incompleto vede comunque quelli altrui.

| Misura | Dove | Stato |
|---|---|---|
| Email verificata obbligatoria per leggere o scrivere qualsiasi profilo (RP2, RP8, RS3) | M0/M1 | Nell'MVP, già prevista |
| Un solo profilo per account (`profili/{uid}`, mai cancellabile dal client) e 18+ dichiarato | M0/M1 | Nell'MVP, già prevista |
| Nome: almeno una lettera, niente email, link o sequenze di 6+ cifre; stesso divieto nella presentazione (RP38) | M1 | Nell'MVP |
| Compare nelle liste solo chi ha `completo == true`, `visibile == true`, `sospeso == false`: quindi con nome valido e zona (la foto resta facoltativa, vedi domanda 1 in §10) | M1 regole, M2 liste | Nell'MVP |
| Limite alla frequenza di modifica: nome e zona al massimo una volta ogni 24 ore (`identitaCambiataIl`); due scritture del profilo distanziate di almeno 10 s (RP35–RP37) | M1 | Nell'MVP. Impedisce di cambiare identità o "saltare" tra zone di continuo |
| Sospensione (`sospeso`): Bruno dalla console mette `sospeso: true` a un profilo; scompare per tutti, il proprietario è informato in M3 | campo e regole M1, informazione all'utente M3 | Nell'MVP (manuale) |
| Segnalazione "profilo falso" (motivo `profiloFalso` in `segnalazioni`, vedi modello-dati §5) dal profilo di un altro papà | M3 (`sicurezza.md`) | Nell'MVP, ma in M3: M1 non ha ancora alcun profilo altrui da segnalare |
| Verifica d'identità (documento o selfie), badge "verificato", rilevamento automatico di foto rubate o duplicate, limiti per dispositivo, pannello di moderazione, sospensione automatica a soglia di segnalazioni | P5 | **Post-MVP**, non anticipato |

Note:
- L'interfaccia non mostra mai un'etichetta "verificato": la sola email verificata non
  garantisce che la persona sia vera e non va presentata come tale. L'informativa dice che i
  profili non sono verificati d'identità.
- Nascondere il profilo (`visibile == false`): il profilo non compare a nessun altro; il
  proprietario continua a vederlo e a vedere gli altri. Non è una misura anti-falso, ma
  protegge chi ha bisogno di una pausa. Si può cambiare quando si vuole (non soggetto al
  limite di 24 ore). Come si comporta con contatti già accettati, chat ed eventi lo decide
  `sicurezza.md` / `contatti.md` (domanda 3 in §10).
- Il limite di 24 ore va riconsiderato dopo la beta se risulta troppo rigido.

## 8. Criteri di accettazione

Metodo: **E** = sull'emulatore (Auth, Firestore, Storage, anche via REST), **W** =
widget/unit test con servizi finti (posizione, geocoder, selettore immagini), **C** =
controllo del codice o del repository. Il database dell'emulatore si legge con
`GET http://127.0.0.1:8080/v1/projects/demo-popi/databases/(default)/documents/<percorso>`.

**Accesso all'app e onboarding** (roadmap M1, criterio 1)
- CP1 (W+E) Un utente verificato con consensi correnti e senza `profili/{uid}` arriva in
  Onboarding; ogni percorso interno (`/home`, `/profilo`, `/profilo/modifica`) lo riporta a
  Onboarding.
- CP2 (W) "Avanti" del passo 1 è disattivato con nome vuoto o di 1 carattere, attivo con 2;
  il campo non accetta il 31° carattere; `"  Gian   Luca  "` diventa `"Gian Luca"`.
- CP3 (W) "Avanti" del passo 3 è disattivato senza interessi; l'undicesimo interesse non si
  seleziona e compare "Puoi scegliere al massimo 10 interessi."
- CP4 (W) Il passo 4 e la presentazione si possono lasciare vuoti ("Salta"): si arriva
  comunque a "Completa il profilo".
- CP5 (W+E) Dopo "Completa il profilo" esiste `profili/{uid}` con `completo == true`, tutti
  i campi di §5.5 e solo quelli, e l'utente arriva a Home con il saluto che contiene il nome.
- CP6 (W) Due tocchi rapidi su "Completa il profilo" producono una sola scrittura.
- CP7 (W) Senza rete al passo 5 compare "Nessuna connessione. Controlla la rete e riprova."
  e, ripristinata la rete, "Completa il profilo" riesce senza reinserire i dati.
- CP8 (W) Se la lettura del profilo non arriva entro 10 s, l'utente resta su Avvio con
  "Riprova" e non vede l'Onboarding.
- CP9 (W) Dal passo 1, il tasto indietro chiede "Vuoi uscire da POPI?"; confermando si
  torna a Benvenuto.

**Posizione e zona** (roadmap M1, criteri 2 e 3)
- CP10 (W) Prima della richiesta del permesso del sistema si vede la spiegazione di §3.2; il
  servizio finto registra che la richiesta parte solo dopo "Usa la mia posizione".
- CP11 (W) Con il servizio finto che restituisce 45.4642035, 9.189982 il dato pronto per la
  scrittura ha `geohash == "u0nd9"` (5 caratteri), e il geocoder finto riceve le coordinate del centro
  della cella di 6 caratteri (45.464172, 9.190063 con tolleranza 1e-5), non quelle lette;
  `paese` è il codice restituito dal geocoder finto (es. `IT`).
- CP12 (W, test unitario dello sviluppatore) Per almeno 20 posizioni casuali, la mappa
  scritta dal servizio profilo non contiene alcun valore `double`, `GeoPoint` o stringa con
  le coordinate lette, e il geohash ha 5 caratteri e contiene la posizione di partenza; il geohash di 6 caratteri
  non compare in nessun campo scritto.
- CP13 (E) Dopo un onboarding completo con posizione (servizio finto), nell'emulatore i
  documenti `profili/{uid}` e `utenti/{uid}` non contengono campi di tipo `geoPointValue` né
  `doubleValue`, né campi di nome `lat`, `lng`, `latitudine`, `longitudine`, `posizione`.
- CP14 (W) Con permesso negato, negato per sempre, servizi spenti o tempo scaduto compare il
  messaggio di §6 corrispondente e si arriva alla città a mano; per "negato per sempre" e
  "servizi spenti" c'è "Apri impostazioni".
- CP15 (W+E) Con permesso negato il papà sceglie "Milano (MI)" dalla ricerca (geocoder
  finto), completa l'onboarding e nell'emulatore il profilo ha `citta == "Milano"`,
  `quartiere == null`, `paese == "IT"`, un geohash di 5 caratteri, e
  `utenti/{uid}.cittaManuale == true`.
- CP16 (W) Nella ricerca a mano non si può confermare un testo che non sia uno dei risultati.
- CP36 (W+C) Con un geocoder finto che restituisce anche risultati fuori dall'Italia (es.
  "Nizza", `FR`), la ricerca a mano mostra solo quelli con `paese == "IT"`; il filtro è una
  costante unica; il testo di aiuto dice che per ora si cercano solo città italiane.
- CP37 (E) Scrivendo direttamente sull'emulatore un profilo con `paese: "FR"` e geohash di 5
  caratteri la regola lo accetta (il limite all'Italia non è nelle regole né nel modello).
- CP17 (W+E) Con "Mostra il mio quartiere" spento il profilo salvato ha `quartiere == null`;
  acceso, ha il quartiere restituito dal geocoder finto.
- CP18 (C) `AndroidManifest.xml` non contiene `ACCESS_FINE_LOCATION` né
  `ACCESS_BACKGROUND_LOCATION`; `Info.plist` non contiene chiavi `...AlwaysUsageDescription`;
  il servizio posizione non è chiamato all'avvio né da timer o listener di ciclo di vita
  (nessun uso di `getPositionStream`).
- CP19 (C) Nessun log (`print`, `debugPrint`, `log`) contiene coordinate: il servizio
  posizione non registra latitudine né longitudine.

**Foto**
- CP20 (W) Il file passato al caricamento, a partire da un'immagine di prova 1200 × 800 con
  EXIF GPS, è un JPEG 512 × 512 senza blocco EXIF (verificato decodificandolo nel test).
- CP21 (E) Dopo l'onboarding con foto esiste `profili/{uid}/foto.jpg` nell'emulatore Storage
  con `contentType` `image/jpeg`, e `fotoAggiornataIl` del profilo non è `null`.
- CP22 (W+E) "Rimuovi foto" in Modifica cancella il file e mette `fotoAggiornataIl` a `null`;
  il profilo mostra l'iniziale.
- CP23 (W) Se il caricamento fallisce compaiono "Riprova" e "Continua senza foto";
  la seconda salva il profilo con `fotoAggiornataIl == null`.

**Figli** (roadmap M1, criterio 5)
- CP24 (C+W) Il passo figli e la sezione figli della Modifica non contengono campi di testo
  né selettori di immagine; le sole opzioni sono il numero (0–10 o "Preferisco non dirlo") e
  le fasce di §5.4.
- CP25 (W+E) Con "Preferisco non dirlo" e nessuna fascia, il profilo salvato ha
  `figliNumero == null` e `figliFasce == []`; con 2 figli e fasce 3–5 e 6–10 ha
  `figliNumero == 2` e `figliFasce` con i due codici.

**Il mio profilo e modifica**
- CP26 (W) Il mio profilo mostra nome, città (e quartiere se presente), interessi, figli,
  presentazione e foto, e non mostra email né coordinate né geohash.
- CP27 (W+E) In Modifica, cambiando la presentazione e salvando, il documento ha la nuova
  presentazione e `aggiornatoIl` più recente; "Salva" è disattivato se nulla è cambiato.
- CP28 (W) Uscendo dalla Modifica con modifiche non salvate compare "Vuoi uscire senza
  salvare?"; "Resta" mantiene le modifiche.
- CP38 (W+E) In Modifica, "Mostra il mio profilo agli altri papà" spento salva
  `visibile == false` e il Mio profilo mostra il banner "Il tuo profilo è nascosto"; riacceso
  salva `true`. Il profilo creato a fine onboarding ha `visibile == true` e `sospeso == false`.
- CP39 (E) Con `visibile == false` un secondo utente verificato (anche senza profilo) non
  riesce a leggere il documento né a includerlo in una query; il proprietario sì.
- CP40 (W+E) Un utente verificato **senza** profilo completo riesce a leggere un profilo
  visibile altrui (nessuna reciprocità).
- CP41 (W) Il nome `"mario.rossi@mail.it"`, `"www.sito.it"`, `"3331234567"` e `"---"` è
  rifiutato con il messaggio di §6; lo stesso testo (con link, email o 6+ cifre) nella
  presentazione.
- CP42 (W+E) In Modifica, dopo aver cambiato il nome, un secondo cambio di nome o zona entro
  24 ore è disattivato con "Potrai cambiare nome e zona dopo il ..."; sull'emulatore la
  scrittura diretta è rifiutata; cambiare la presentazione resta possibile. Con
  `identitaCambiataIl` portato a più di 24 ore fa (scrittura con regole disattivate nel test),
  il cambio riesce.
- CP43 (C) Nessun elemento dell'interfaccia presenta il profilo come "verificato"; non esiste
  alcuna schermata di verifica d'identità (P5).
- CP29 (W+E) "Inserisci la città a mano" in Modifica su un profilo con zona da posizione
  salva la nuova città, `quartiere == null` e `cittaManuale == true`; "Aggiorna dalla
  posizione" riporta `cittaManuale == false`.

**Regole e sicurezza** (roadmap M1, criterio 4)
- CP30 (E) Tutti i casi RP1–RP39 di §7.5 passano.
- CP31 (E) Tutti i casi RS1–RS10 di §7.6 passano.
- CP32 (C) Le schermate non importano `cloud_firestore`, `firebase_storage`, `geolocator`,
  `geocoding` né `image_picker`: usano solo provider.
- CP33 (C) L'informativa provvisoria ha la versione `2026-12-profilo-provvisoria` e contiene
  le voci di §7.4; un utente di M0 con la versione precedente arriva a Consensi.

**Qualità**
- CP34 (C) `flutter analyze` senza problemi, `flutter test` verde, `flutter build web` senza
  errori (posizione e geocoder possono essere finti sul web).
- CP35 (W) Onboarding (tutti i passi e gli stati di errore), Il mio profilo e Modifica si
  visualizzano senza overflow a 360 × 640 dp, in tema chiaro e scuro e con testo al 130%.

Corrispondenza con la roadmap M1: criterio 1 → CP1, CP5, CP8; 2 → CP11–CP13, CP19, CP20;
3 → CP14, CP15, CP36; 4 → CP30, CP31, CP39, CP40, CP42; 5 → CP24, CP25.

Da provare su dispositivo (con P0.14 / P0.15-R1, non bloccanti per l'emulatore): permesso
reale Android/iOS, geocoder reale su una posizione nota, foto da fotocamera e da galleria
(anche HEIC).

## 9. Suddivisione dei compiti

| Agente | Passo | Compiti |
|---|---|---|
| sviluppatore | P1.2 | Dipendenze `firebase_storage`, `geolocator`, `geocoding`, `image_picker`, `image` (DECISIONI); file delle costanti (§5.7); modello `Profilo` con `fromMap`/`toMap`; validatori puri (nome, presentazione, interessi, figli, `paese`); utilità geohash (codifica a 5 e 6 caratteri, centro cella) con test; interfacce astratte `ServizioPosizione` (permesso, lettura una tantum, stato servizi), `ServizioGeocodifica` (inversa sul centro della cella di 6 caratteri, con `paese`; diretta con filtro paesi `['IT']` in una costante, limite temporaneo), `ServizioFoto` (scelta, elaborazione 512 px senza EXIF), repository profilo (Firestore + Storage, batch con `utenti.cittaManuale`) e i rispettivi finti per i test; provider: profilo dell'utente, stato S4/S5 nel calcolo dello stato di accesso, bozza dell'onboarding in memoria, azioni (leggi zona, cerca città, scegli/rimuovi foto, completa, salva modifiche); router con `/onboarding`, `/profilo`, `/profilo/modifica` e segnaposto per il designer; permessi Android/iOS di §7.2; regole Firestore e Storage di §7.5–7.6 (campi `paese`, `visibile`, `sospeso`, `identitaCambiataIl`; lettura senza reciprocità; limiti di §7.8); `firebase.json` con l'emulatore Storage; test unitari (CP11, CP12, CP20); capitolo del manuale; versione dell'informativa |
| designer | P1.4 | Onboarding in 5 passi con tutti gli stati di §6 (caricamento, permesso negato, servizi spenti, rete assente), spiegazione della posizione, conferma della zona con interruttore del quartiere, ricerca città, griglia interessi, passo figli, anteprima; Il mio profilo; Modifica; saluto in Home; testi in `lib/core/testi/` (etichette di interessi e fasce, messaggi di §6, testo aggiornato dell'informativa provvisoria); `Key` stabili per i test; chiaro/scuro, 360 dp |
| tester | P1.3, P1.5 | P1.3: test delle regole RP1–RP39 e RS1–RS10 sull'emulatore (abilitare Storage nella base di test) e dei dati scritti dal repository profilo (CP13). P1.5: widget e integrazione registrazione → onboarding con e senza permesso → profilo → modifica; lettura del database dell'emulatore per cercare coordinate; tabella CP1–CP43; bug in `BUG.md` |
| project-manager | P1.6, P1.7 | Aggiornamento di backlog e roadmap; in `sicurezza.md` (M3): segnalazione `profiloFalso`, avviso al proprietario di un profilo sospeso, effetto di `visibile == false` su contatti e chat; `papa-vicini.md` (decide anche se serve un `GeoPoint` del centro cella per `geoflutterfire_plus`) |

## 10. Decisioni di Bruno e domande aperte

Decisioni del 2026-12-02 (registrate in DECISIONI): interessi e fasce confermati; geohash a 5
caratteri; nessuna reciprocità; città a mano solo in Italia come limite temporaneo, con
modello e regole già pronti per l'estero; profilo nascondibile.

Scelte del project-manager da far confermare (non bloccano P1.2):

1. **Foto obbligatoria per comparire nelle liste?** Proposta: no, resta facoltativa (chi non
   vuole mostrare il viso non è escluso; più profili finti hanno la foto che non gli onesti
   che la omettono). Se sì, `fotoAggiornataIl` non potrebbe essere `null` per `completo`.
2. **Limite di 24 ore** per cambiare nome e zona: va bene o preferisci un valore diverso
   (es. 7 giorni per il nome)? È una costante.
3. **Profilo nascosto e contatti già esistenti**: un papà con cui ho già una chat o un
   evento in comune vede comunque il mio nome e la mia foto? Proposta: sì, solo per chi ha un
   contatto accettato o partecipa a un mio evento (da decidere in `sicurezza.md`, M3);
   in M1 la regola è "non compare a nessun altro".
