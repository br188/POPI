# Specifica — Accesso (autenticazione)

Passo P0.1 di [PIANO-SVILUPPO.md](../PIANO-SVILUPPO.md) · Milestone M0 · Autore: project-manager
Dati e regole di riferimento: [modello-dati.md](modello-dati.md).

## 1. Obiettivo e storie utente

Permettere a un papà di creare un account, dimostrare che l'email è sua, accedere, uscire
e recuperare la password, accettando prima informativa privacy e termini e dichiarando di
essere maggiorenne. Nessuna schermata interna è raggiungibile senza tutto questo.

- Come papà voglio registrarmi con email e password **per** avere un mio account su POPI.
- Come papà voglio confermare la mia email **per** dimostrare che è mia e poter recuperare l'account.
- Come papà voglio accedere e uscire **per** usare POPI dal mio telefono e lasciarlo pulito
  quando lo presto.
- Come papà che ha dimenticato la password voglio riceverne una nuova via email **per** non
  perdere l'account.
- Come papà voglio sapere a cosa acconsento **per** fidarmi dell'app.
- Come Bruno voglio che solo maggiorenni che hanno accettato i termini usino l'app **per**
  rispettare legge e regole della community.

### Perimetro di questo giro (giro integrato M0, 2026-12-02)

| Funzione | In questo giro | Note |
|---|---|---|
| Registrazione email e password | Sì | |
| Verifica dell'email | Sì | Sull'emulatore Auth il link si legge dall'emulatore |
| Login e logout email | Sì | |
| Recupero password | Sì | Il cambio password avviene sulla pagina di Firebase, fuori dall'app |
| 18+ e consensi | Sì | Testi provvisori |
| Login con Google | **No** | Descritto in §3.8; richiede il progetto reale `popi-dev` (P0.4, P0.14) |
| Login con Apple | No | M7 |

Tutto si prova sulla Firebase Emulator Suite con il progetto dimostrativo `demo-popi`.

## 2. Stati di accesso e reindirizzamento

L'app ricava sempre uno di questi stati e mostra solo le schermate consentite.
Qualunque percorso non consentito (anche digitato a mano o da link) porta alla schermata
indicata nella colonna "Destinazione".

| Stato | Condizione | Schermate consentite | Destinazione |
|---|---|---|---|
| S0 Caricamento | Stato di accesso non ancora noto | Avvio | Avvio |
| S1 Ospite | Nessun utente autenticato | Benvenuto, Accedi, Registrati, Recupero password | Benvenuto |
| S2 Da verificare | Autenticato con email e password, email non verificata | Verifica email | Verifica email |
| S3 Senza consensi | Email verificata, ma documento `utenti/{uid}` assente oppure con consensi mancanti o di versione diversa da quella corrente | Consensi | Consensi |
| S4 Attivo | Email verificata e consensi correnti | Home (segnaposto in M0; in M1 onboarding e profilo) | Home |

Nota: per gli account Google (futuri) l'email risulta già verificata, quindi passano da S1 a S3.

## 3. Flusso schermata per schermata

Testi indicativi: il designer li rifinisce nel tono del design system mantenendone il
significato. I **messaggi di errore** di §4 invece sono vincolanti nel contenuto.

### 3.1 Avvio
Logo e indicatore di caricamento mentre si legge lo stato di accesso. Nessuna azione.
Se lo stato non arriva entro 10 secondi: messaggio "Non riusciamo a collegarci. Controlla
la rete." e pulsante "Riprova".

### 3.2 Benvenuto (S1)
- Nome dell'app e una frase sul suo scopo.
- Pulsante principale "Crea un account" → Registrati.
- Pulsante secondario "Accedi" → Accedi.
- (Fuori da questo giro: "Continua con Google".)

### 3.3 Registrati (S1)
Campi:
- **Email** — obbligatoria; spazi iniziali e finali rimossi e convertita in minuscolo prima
  dell'invio; massimo 254 caratteri; formato valido (`qualcosa@dominio.estensione`).
- **Password** — obbligatoria; da 8 a 128 caratteri; almeno una lettera e una cifra;
  pulsante per mostrarla/nasconderla.
- **Conferma password** — deve coincidere.
- Casella **"Dichiaro di avere almeno 18 anni"** — obbligatoria.
- Casella **"Ho letto e accetto l'informativa privacy e i termini d'uso"** — obbligatoria,
  con due link che aprono i testi provvisori (schermata o foglio interno all'app).

Pulsante "Crea account":
1. Convalida i campi sul dispositivo; gli errori compaiono sotto il campo interessato e
   nessuna richiesta parte finché ci sono errori.
2. Durante l'operazione il pulsante è disattivato e mostra un indicatore (niente doppi invii).
3. Crea l'utente su Firebase Auth.
4. Scrive `utenti/{uid}` con dichiarazione 18+ e consensi (versione e data, vedi modello dati).
5. Invia l'email di verifica.
6. Porta a Verifica email.

Se il passo 4 fallisce (es. rete persa), l'account resta creato: al successivo ingresso
l'utente arriverà allo stato S3 e gli verrà chiesto di nuovo il consenso (§3.7).
Se il passo 5 fallisce, la schermata Verifica email permette di inviare di nuovo l'email.

Link in fondo: "Hai già un account? Accedi".

### 3.4 Verifica email (S2)
- Testo: "Ti abbiamo inviato un link a **<email>**. Aprilo per confermare il tuo indirizzo."
- Pulsante "Ho confermato": ricarica lo stato dell'utente; se l'email è verificata l'app
  prosegue (S3 o S4); altrimenti mostra "L'email non risulta ancora confermata."
- Pulsante "Invia di nuovo l'email": invia un nuovo link; poi resta disattivato per 60
  secondi mostrando il conto alla rovescia; conferma "Email inviata di nuovo." Il conto
  alla rovescia parte già all'arrivo nella schermata (la prima email è già stata inviata
  all'iscrizione), quindi il pulsante è disattivato fin dalla prima apertura.
- Pulsante "Esci" (per usare un'altra email): chiede conferma con un dialogo con i
  pulsanti "Annulla" e "Esci" (chiavi `verifica_esci_annulla`, `verifica_esci_conferma`).
  "Esci" nel dialogo fa logout → Benvenuto; "Annulla" chiude il dialogo senza effetti.

### 3.5 Accedi (S1)
- Campi Email (stesse regole di pulizia) e Password (con mostra/nascondi); entrambi obbligatori.
- Pulsante "Accedi" (disattivato con indicatore durante l'operazione).
- Link "Password dimenticata?" → Recupero password, con l'email già inserita se presente.
- Link "Non hai un account? Registrati".
- Dopo l'accesso l'app va nello stato corrispondente (S2, S3 o S4).

### 3.6 Recupero password (S1)
- Campo Email.
- Pulsante "Invia link".
- Dopo l'invio mostra **sempre lo stesso messaggio**, che l'account esista o no:
  "Se c'è un account con questa email, ti abbiamo inviato un link per scegliere una nuova
  password." (evita di rivelare quali email sono registrate).
- Pulsante "Torna all'accesso".

### 3.7 Consensi (S3)
Mostrata quando mancano i consensi o la loro versione non è quella corrente (es. nuova
informativa). Contiene le stesse due caselle obbligatorie della registrazione, i link ai
testi e il pulsante "Continua", che scrive o aggiorna `utenti/{uid}` e porta a Home.
Pulsante "Esci" → logout → Benvenuto. Non c'è modo di proseguire senza spuntare entrambe.

### 3.8 Login con Google (fuori da questo giro)
Pulsante "Continua con Google" su Benvenuto e Accedi. Al primo accesso l'utente non ha
`utenti/{uid}` e va in S3 (Consensi). Se l'utente annulla la finestra di Google non succede
nulla e non compare alcun errore. Se esiste già un account email con la stessa email,
Firebase collega o rifiuta secondo l'impostazione "un account per email": messaggio
"Esiste già un account con questa email. Accedi con email e password." Realizzazione e
criteri G1–G3 in P0.14.

### 3.9 Home segnaposto (S4) e logout
In M0 la Home è un segnaposto con il saluto e il pulsante "Esci". "Esci" chiede conferma
("Vuoi uscire da POPI?"), poi fa logout e porta a Benvenuto; il tasto indietro non riporta
a schermate interne. In M1 la Home sarà preceduta dall'onboarding.

## 4. Errori e casi limite

| Situazione | Dove | Messaggio (contenuto vincolante) |
|---|---|---|
| Email vuota | Registrati, Accedi, Recupero | "Inserisci la tua email." |
| Email non valida (sul dispositivo o `invalid-email`) | Registrati, Accedi, Recupero | "Indirizzo email non valido." |
| Password vuota | Registrati, Accedi | "Inserisci la password." |
| Password non conforme | Registrati | "La password deve avere almeno 8 caratteri, con almeno una lettera e un numero." |
| Password oltre 128 caratteri | Registrati | "La password può avere al massimo 128 caratteri." |
| Conferma diversa | Registrati | "Le due password non coincidono." |
| Casella 18+ non spuntata | Registrati, Consensi | "Per usare POPI devi essere maggiorenne." |
| Casella consensi non spuntata | Registrati, Consensi | "Per continuare devi accettare informativa e termini." |
| Email già registrata (`email-already-in-use`) | Registrati | "Esiste già un account con questa email. Prova ad accedere." |
| Credenziali errate (`invalid-credential`, `wrong-password`, `user-not-found`) | Accedi | "Email o password non corretti." (stesso messaggio in tutti i casi) |
| Account disattivato (`user-disabled`) | Accedi | "Questo account è stato disattivato." |
| Troppi tentativi (`too-many-requests`) | ovunque | "Troppi tentativi. Riprova tra qualche minuto." |
| Nessuna rete (`network-request-failed` o timeout di 15 s) | ovunque | "Nessuna connessione. Controlla la rete e riprova." |
| Errore imprevisto | ovunque | "Qualcosa è andato storto. Riprova." (il dettaglio tecnico va nel log, mai all'utente) |
| Doppio tocco sui pulsanti | ovunque | Nessun messaggio: il secondo tocco è ignorato perché il pulsante è disattivato |
| Utente eliminato o disattivato mentre è dentro l'app | ovunque | Al successivo controllo dello stato l'app torna a Benvenuto |

Dopo un errore i campi già compilati restano compilati, tranne le password se l'errore è
"credenziali errate".

## 5. Dati

Collezione `utenti/{uid}` (privata) con i campi della dichiarazione 18+ e dei consensi:
vedi [modello-dati.md §3](modello-dati.md). L'email **non** si copia in Firestore: resta
solo in Firebase Auth. Le versioni correnti dei testi sono costanti nel codice:
`informativa = "2026-12-provvisoria"`, `termini = "2026-12-provvisori"`.

## 6. Privacy e sicurezza

- Nessuna enumerazione degli account da Accedi e Recupero password (messaggi identici).
- Le password non si salvano, non si registrano nei log e non compaiono nei messaggi di errore.
- Dichiarazione 18+ e consensi registrati con versione e data/ora del server, per poter
  dimostrare il consenso (GDPR) e richiederlo di nuovo se i testi cambiano.
- Regole Firestore: ognuno legge e scrive solo il proprio `utenti/{uid}`; nessuno può
  cancellarlo dal client; tutto il resto è negato (modello-dati §5).
- Nessuna chiave reale nel repository: con `demo-popi` le opzioni Firebase sono valori
  fittizi, ammessi perché i progetti `demo-` funzionano solo sugli emulatori.
- I testi di informativa e termini sono provvisori e marcati come tali; i definitivi in M7.

## 7. Criteri di accettazione

Metodo di verifica: **E** = sull'emulatore (Auth e Firestore, anche via API REST
dell'emulatore), **W** = widget/unit test con servizi finti, **C** = controllo del codice
o del repository. Le email di verifica e di recupero si leggono dall'endpoint dell'emulatore
`GET http://127.0.0.1:9099/emulator/v1/projects/demo-popi/oobCodes`.

**Registrazione**
- CA1 (E) Con email valida, password conforme e le due caselle spuntate, la registrazione
  crea l'utente nell'emulatore Auth e un documento `utenti/{uid}` con `maggiorenne == true`,
  le due versioni correnti e le date valorizzate.
- CA2 (E) Subito dopo la registrazione nell'emulatore esiste un codice `VERIFY_EMAIL` per
  quell'email.
- CA3 (W) Per ciascuna riga di validazione di §4 (email vuota/non valida, password
  vuota/non conforme/troppo lunga, conferme diverse, caselle non spuntate) compare il
  messaggio indicato e nessuna chiamata al servizio di accesso viene effettuata.
- CA4 (W) Con email già registrata compare "Esiste già un account con questa email. Prova ad accedere."
- CA5 (E) L'email `  Papa@Esempio.IT ` viene registrata come `papa@esempio.it`.
- CA6 (W) Durante la registrazione il pulsante è disattivato: due tocchi rapidi producono
  una sola chiamata di registrazione.

**Verifica email**
- CA7 (W+E) Un utente con email non verificata, comunque navighi, vede solo Verifica email.
- CA8 (E+W) Dopo aver applicato il codice `VERIFY_EMAIL` sull'emulatore, "Ho confermato"
  porta l'utente a Home (consensi presenti) o a Consensi (consensi assenti).
- CA9 (W) "Ho confermato" senza verifica mostra "L'email non risulta ancora confermata."
- CA10 (W+E) Alla prima apertura di Verifica email "Invia di nuovo l'email" è disattivato
  e mostra il conto alla rovescia da 60 secondi. Allo scadere è attivo; premendolo genera
  un nuovo codice e il pulsante torna disattivato per 60 secondi con il conto alla rovescia visibile.

**Accesso e uscita**
- CA11 (E+W) Con credenziali corrette di un utente verificato e con consensi correnti,
  "Accedi" porta a Home.
- CA12 (W) Password sbagliata ed email inesistente producono lo stesso messaggio "Email o
  password non corretti."; il campo password viene svuotato.
- CA13 (W) Senza rete compare "Nessuna connessione. Controlla la rete e riprova." e i
  campi restano compilati.
- CA14 (W) "Esci" con conferma porta a Benvenuto; dopo l'uscita il tasto indietro e la
  navigazione diretta a `/home` riportano a Benvenuto.
- CA15 (W) Da ospite, ogni percorso interno (es. `/home`, `/consensi`, `/verifica-email`)
  porta a Benvenuto.
- CA16 (W) Se all'avvio il servizio di accesso restituisce già un utente autenticato,
  verificato e con consensi correnti, l'app passa da Avvio a Home senza mostrare Accedi.

**Recupero password**
- CA17 (E+W) Per un'email registrata viene creato un codice `PASSWORD_RESET`
  nell'emulatore e compare il messaggio di §3.6.
- CA18 (W+E) Per un'email non registrata compare lo stesso identico messaggio e non si
  vede alcun errore.
- CA19 (E) Dopo aver applicato il codice di reset con una nuova password, l'accesso con la
  nuova password riesce e con la vecchia fallisce.

**Consensi**
- CA20 (W+E) Un utente verificato senza `utenti/{uid}` arriva a Consensi e non raggiunge
  Home finché non spunta entrambe le caselle; dopo "Continua" il documento esiste con i
  valori correnti e si arriva a Home.
- CA21 (E+W) Un utente il cui documento ha una versione dell'informativa diversa da quella
  corrente viene portato a Consensi; dopo l'accettazione la versione è aggiornata.

**Sicurezza e privacy**
- CA22 (E) I test delle regole di [modello-dati.md §6](modello-dati.md) passano tutti.
- CA23 (C) Nessun file del repository contiene password, chiavi reali,
  `google-services.json` o `GoogleService-Info.plist`; il documento `utenti/{uid}` non
  contiene l'email.
- CA24 (C+W) Le schermate non chiamano Firebase direttamente: usano solo i provider
  (nessun import di `firebase_auth` o `cloud_firestore` in `lib/features/`).

**Qualità**
- CA25 (C) `flutter analyze` senza problemi e `flutter test` verde.
- CA26 (C) `flutter build web` termina senza errori.
- CA27 (W) Le schermate di accesso si visualizzano senza overflow a 360x640 dp, in tema
  chiaro e scuro e con testo ingrandito al 130%.
- CA28 (W) In Verifica email "Esci per usare un'altra email" apre un dialogo con "Annulla" e
  "Esci": "Annulla" lo chiude senza logout e l'utente resta in Verifica email; "Esci" fa
  logout e porta a Benvenuto.

Criteri rinviati a P0.14 (richiedono `popi-dev`): G1 il login con Google crea l'utente e
porta a Consensi; G2 annullando la finestra di Google non compare alcun errore; G3 con email
già registrata compare il messaggio di §3.8.

## 8. Suddivisione dei compiti

| Agente | Passo | Compiti |
|---|---|---|
| sviluppatore | P0.11 (con P0.5, P0.7) | Servizio di accesso dietro un'interfaccia astratta (così i test usano un finto); traduzione dei codici di errore Firebase negli errori di §4; repository di `utenti/{uid}` con versioni correnti dei consensi; provider: stato di accesso (S0–S4), azioni registra/accedi/esci/invia verifica/ricarica utente/recupero/salva consensi; router con le regole di §2; regole Firestore di modello-dati §5; test unitari di traduzione errori, calcolo dello stato e servizio con finti |
| designer | P0.10 (provvisorio), P0.13 | Schermate di §3.1–3.7 e 3.9 con stati di caricamento, errore e rete assente; testi in `lib/core/testi/`; testi provvisori di informativa e termini; `Key` stabili sui campi e pulsanti principali per i test |
| tester | P0.9, P0.12, P0.15 | Base di test; test delle regole con l'emulatore; verifica di CA1–CA28 con tabella superato/fallito; bug in `BUG.md` |
| project-manager | P0.16 | Revisione delle consegne, backlog e chiusura |
