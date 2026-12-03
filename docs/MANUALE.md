# Manuale passo-passo di POPI

Ogni capitolo spiega come realizzare da zero una parte dell'app.
Viene aggiornato da chi scrive il codice al termine di ogni funzionalità.

## P0.5 — Progetto ed emulatori

Obiettivo: avere un progetto Flutter che parte, collegato a Firebase **senza** account
reali, usando la Firebase Emulator Suite sul computer.

### 1. Creare il progetto senza rovinare i file esistenti
Il repository conteneva già `README.md` e `.gitignore`. Per non sovrascriverli abbiamo
creato il progetto in una cartella temporanea e copiato solo ciò che serve:

```bash
flutter create --org it.popi --project-name popi --platforms android,ios,web /tmp/popi
cp -r /tmp/popi/{android,ios,web,lib,test,.metadata,analysis_options.yaml,pubspec.yaml} .
```
Poi abbiamo **aggiunto** in fondo al `.gitignore` le righe del template che mancavano, più
`google-services.json` e `GoogleService-Info.plist` (file con chiavi reali: mai nel repository).
La piattaforma web serve solo per controllare che tutto compili (`flutter build web`).

Nota su Flutter 3.50: i widget Material ora si importano con
`import 'package:material_ui/material_ui.dart';` (il vecchio `package:flutter/material.dart`
è deprecato).

### 2. Dipendenze
```bash
flutter pub add flutter_riverpod go_router firebase_core firebase_auth cloud_firestore
flutter pub add --dev fake_async
```
Solo quello che serve adesso; ogni scelta è motivata in `docs/DECISIONI.md`.

### 3. Cartelle
```
lib/core/       app, router, validazione (sviluppatore); theme, testi (designer)
lib/models/     classi dati pure Dart
lib/services/   UNICO posto che parla con Firebase
lib/providers/  provider Riverpod
lib/features/   schermate e widget (designer)
```

### 4. Emulator Suite con un progetto "demo"
`firebase.json` dichiara gli emulatori (Auth 9099, Firestore 8080, interfaccia 4000) e i
file delle regole; `.firebaserc` sceglie il progetto `demo-popi`. I progetti il cui nome
inizia con `demo-` esistono **solo** sugli emulatori: non serve login né chiave reale.

```bash
firebase emulators:start --project demo-popi --only auth,firestore
# interfaccia web: http://127.0.0.1:4000
```

### 5. Opzioni Firebase fittizie e collegamento agli emulatori
`lib/services/opzioni_firebase_demo.dart` contiene opzioni finte (`apiKey: 'demo-api-key'`,
`projectId: 'demo-popi'`): non sono segreti. `lib/services/inizializzazione_firebase.dart`
chiama `Firebase.initializeApp` e poi `useFirestoreEmulator` e `useAuthEmulator`.
`main.dart` legge due impostazioni di compilazione:

```bash
flutter run                                          # emulatori su 127.0.0.1 (predefinito)
flutter run --dart-define=HOST_EMULATORI=10.0.2.2    # dall'emulatore Android
flutter run --dart-define=USA_EMULATORI=false        # solo con un progetto reale (P0.14)
```
Per Android abbiamo consentito il traffico HTTP in chiaro **solo nella build di debug**
(`android/app/src/debug/AndroidManifest.xml`), perché gli emulatori non usano HTTPS.

`storage.rules` per ora nega tutto: in M0 non si caricano file.

## P0.7 — Router

Obiettivo: ogni utente vede solo le schermate adatte al suo stato (spec autenticazione §2),
qualunque percorso provi a aprire.

### 1. Gli stati
`lib/models/stato_accesso.dart` definisce `FaseAccesso` (S0 caricamento, S1 ospite,
S2 da verificare, S3 senza consensi, S4 attivo) e la funzione pura
`calcolaStatoAccesso(utente, documento)`.

### 2. La regola di reindirizzamento come funzione pura
`lib/core/router/reindirizzamento.dart` contiene due tabelle (schermate consentite e
destinazione per ogni fase) e la funzione:

```dart
String? reindirizzamento(StatoAccesso stato, String percorso) {
  final consentiti = percorsiConsentiti[stato.fase]!;
  if (consentiti.contains(percorso)) return null;   // resta dove sei
  return destinazione[stato.fase]!;                 // vai alla schermata della fase
}
```
Essendo pura, si prova con semplici test (`test/core/router_test.dart`), senza widget.

### 3. go_router collegato a Riverpod
`lib/core/router/router_app.dart` crea il `GoRouter` dentro un provider. Il trucco è
`refreshListenable`: un `ValueNotifier` che aggiorniamo con `ref.listen` ogni volta che
cambia `statoAccessoProvider`. go_router allora ricalcola il `redirect` del percorso
corrente: per esempio, dopo "Esci" lo stato diventa S1 e l'utente finisce su Benvenuto,
senza che la schermata Home debba navigare da sola.

Attenzione (Riverpod 3): un provider solo *letto* con `ref.read` viene messo in pausa e
non riceve più gli aggiornamenti. `PopiApp` usa `ref.watch(routerProvider)`; nei test
bisogna ascoltarlo con `container.listen`.

### 4. Segnaposto
Le schermate (`lib/features/.../screens/`) sono del designer: lo sviluppatore ha creato
solo classi minime marcate `// SEGNAPOSTO`, con i nomi concordati, così il router compila.
Lo stesso per `lib/core/theme/tema_app.dart` (`temaChiaro()`, `temaScuro()`).

## P0.11 — Servizio di accesso e regole

### 1. Interfacce astratte
`ServizioAccesso` (registrazione, verifica email, ricarica, accesso, uscita, recupero) e
`RepositoryUtenti` (osserva e salva `utenti/{uid}`) sono interfacce in `lib/services/`.
Le implementazioni vere (`FirebaseServizioAccesso`, `FirestoreRepositoryUtenti`) ricevono
`FirebaseAuth`/`FirebaseFirestore` nel costruttore: così nei test possiamo passare dei finti.
I provider `servizioAccessoProvider` e `repositoryUtentiProvider` si sostituiscono con
`ProviderScope(overrides: [...overrideWithValue(finto)])`.

### 2. Errori: codici, non testi
`lib/services/traduzione_errori.dart` è l'unico posto che conosce i codici di Firebase:
`traduciCodiceErrore('email-already-in-use')` restituisce `ErroreAccesso.emailGiaRegistrata`.
La funzione `eseguiProtetto` avvolge ogni chiamata:
- timeout di 15 s (poi `nessunaRete`);
- registra nel log il codice tecnico (mai password né messaggi con l'email);
- rilancia sempre un `EccezioneAccesso`.
Le schermate ricevono solo `ErroreAccesso` e mostrano il testo scelto dal designer.
Per non rivelare quali email sono registrate, "password sbagliata" e "utente inesistente"
diventano lo stesso valore, e il recupero password ignora "utente inesistente".

### 3. Validatori puri
`lib/core/validazione/validatori_accesso.dart`: `validaEmail`, `validaPasswordNuova`,
`validaPasswordAccesso`, `validaConfermaPassword`, `validaMaggiorenne`, `validaConsensi`.
Restituiscono `null` oppure un `ErroreCampo`. `pulisciEmail` (trim + minuscolo) la usa il
servizio prima di chiamare Firebase.

### 4. Lo stato di accesso come flusso
`flussoStatoAccesso` (in `lib/providers/`) combina due flussi: l'utente di Firebase Auth e,
se ha verificato l'email, il suo documento `utenti/{uid}`. A ogni cambiamento calcola lo
stato. Se in 10 secondi non arriva nulla emette "caricamento con errore nessunaRete" (la
schermata Avvio mostrerà "Riprova"), ma continua ad ascoltare.

### 5. Le azioni
Ogni azione è un `Notifier` con uno `StatoOperazione` (`inCorso`, `errore`, `riuscita`).
La classe base ignora una seconda chiamata mentre la prima è in corso: due tocchi rapidi
producono una sola richiesta. La registrazione fa tre passi (crea account, salva consensi,
invia verifica) e fallisce solo se fallisce il primo, come chiede la specifica.

### 6. Regole Firestore
`firestore.rules` realizza R1–R16 di `modello-dati.md §6`:
- `allow get` solo al proprietario e `allow list: if false` (nessuna query sulla collezione);
- in creazione tutti e soli gli 8 campi, `maggiorenne == true`, versioni di 1–40 caratteri
  e tutte le date uguali a `request.time` (cioè scritte con `FieldValue.serverTimestamp()`);
- in aggiornamento `creatoIl` non cambia, `aggiornatoIl == request.time` e, se cambia una
  versione, anche la sua data deve essere l'ora del server;
- `allow delete: if false`; ogni altro percorso non ha regole, quindi è negato.

Per provarle a mano abbiamo usato l'API REST degli emulatori: si crea un utente con
`POST http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:signUp?key=demo-api-key`,
si prende l'`idToken` e si chiama Firestore con `Authorization: Bearer <idToken>`
(per le date del server: `documents:commit` con `updateTransforms` e
`setToServerValue: REQUEST_TIME`). Tutto dentro:

```bash
firebase emulators:exec --project demo-popi --only auth,firestore "node prova_regole.mjs"
```

### 7. Test
```bash
flutter test     # modelli, validatori, traduzione errori, servizi con finti, provider, router
```
I finti riutilizzabili sono in `test/providers/finti_accesso.dart`.

### Ricontrollo automatico della verifica email (P0.15-O3)

Chi si registra apre il link nell'app di posta e poi torna in POPI: senza aiuto
dovrebbe premere "Ho confermato". Per evitarlo, `lib/providers/ricontrollo_verifica_provider.dart`
contiene un `WidgetsBindingObserver` che ascolta il ciclo di vita dell'app. Quando l'app torna
in primo piano (`AppLifecycleState.resumed`) e la fase è `daVerificare` (S2), chiama
`ricaricaUtente()`: se `emailVerified` è diventato `true`, il flusso di stato cambia e il router
porta avanti da solo. Regole: una sola chiamata per ripresa, nessuna se ce n'è già una in corso,
errori (rete assente) ignorati in silenzio. Il provider è tenuto vivo da `statoAccessoProvider`
(che il router già osserva), quindi non serve toccare schermate né `main.dart`. La logica è
separata in una classe con funzioni iniettate, così si prova nei test senza Firebase.

## P0.10 e P0.13 — Tema provvisorio e schermate di accesso

Obiettivo: dare all'app un aspetto sobrio e coerente e realizzare le schermate di accesso
collegate ai provider, senza chiamare Firebase dalle schermate.

1. **Raccogli le scelte di stile in costanti.** In `lib/core/theme/` crea `colori_app.dart`
   (palette chiara e scura), `spaziature_app.dart` (multipli di 4 dp, area minima 48 dp),
   `tipografia_app.dart` (pesi e altezze di riga). Nessun colore o misura "a mano" nelle schermate.
2. **Costruisci il tema.** In `tema_app.dart` le funzioni `temaChiaro()` e `temaScuro()` creano un
   `ColorScheme` esplicito e personalizzano pulsanti, campi, caselle e dialoghi con un'unica
   funzione `_costruisci`. Controlla che il contrasto del testo sia almeno 4,5:1.
3. **Centralizza i testi.** In `lib/core/testi/`: `testi_auth.dart` (etichette e titoli),
   `testi_errori.dart` (messaggi di spec §4: `perCampo(ErroreCampo)` e `perAccesso(ErroreAccesso)`),
   `testi_legali.dart` (informativa e termini provvisori). Così la localizzazione futura tocca un solo posto.
4. **Crea i widget piccoli** in `lib/features/auth/widgets/`: struttura scorrevole, campi, caselle,
   pulsante con indicatore, riquadro messaggi. Le schermate li compongono.
5. **Collega le schermate ai provider** con `ConsumerWidget`/`ConsumerStatefulWidget`:
   `ref.watch(registrazioneProvider)` per leggere "in corso" ed errore, `ref.read(...notifier)` per
   lanciare l'azione. Prima di ogni azione convalida i campi con i validatori e mostra l'errore sotto
   il campo: se c'è un errore, l'azione non parte.
6. **Non navigare a mano dopo le azioni**: il router porta alla schermata della nuova fase.
7. **Gestisci i dettagli:** password svuotata dopo "credenziali errate"; conto alla rovescia di 60 s
   (un `Timer.periodic` cancellato in `dispose`) per "Invia di nuovo l'email"; conferma prima di "Esci".
8. **Verifica:** `flutter analyze`, `flutter test`, `flutter build web`; prova ogni schermata in chiaro e
   scuro a 360x640 dp con testo al 130% per escludere overflow.

## P1.2 — Profilo: backend

Obiettivo: tutto ciò che serve alle schermate del profilo (onboarding, Il mio profilo,
Modifica) senza che le schermate tocchino Firebase, la posizione o la fotocamera; e regole
di sicurezza che proteggono la privacy anche se qualcuno scrive direttamente sulle API.
Riferimento: `docs/specifiche/profilo.md` (§4 posizione, §5 dati, §7 regole).

### 1. Dipendenze e permessi
```bash
flutter pub add firebase_storage geolocator geocoding image_picker image
```
Ognuna è motivata in `docs/DECISIONI.md`. Poi i permessi minimi (§7.2):
- **Android** (`android/app/src/main/AndroidManifest.xml`): solo `ACCESS_COARSE_LOCATION`.
  Attenzione: il plugin `geolocator` aggiunge da solo `ACCESS_FINE_LOCATION` e altri permessi
  al manifest finale. Per toglierli si dichiara `xmlns:tools` e si scrive
  `<uses-permission android:name="..." tools:node="remove" />`.
- **iOS** (`ios/Runner/Info.plist`): solo `NSLocationWhenInUseUsageDescription` (mai "Always"),
  più i testi per fotocamera e galleria.
- `firebase.json`: emulatore Storage sulla porta 9199; in `inizializzazione_firebase.dart`
  `FirebaseStorage.instance.useStorageEmulator(host, 9199)`.

### 2. Costanti in un solo posto
`lib/models/costanti_profilo.dart` contiene interessi, fasce, limiti di lunghezza, precisione
del geohash (5 salvato, 6 solo in memoria), 24 ore, 10 secondi, dimensioni della foto e il
filtro `paesiRicercaManuale = ['IT']`. Le regole Firestore ripetono gli stessi valori (un
commento lo ricorda): se ne cambi uno, cambialo in entrambi.

### 3. Il geohash spiegato con il codice
`lib/core/geo/geohash.dart` è puro Dart. L'idea: si dimezza a turno l'intervallo della
longitudine e quello della latitudine; ogni dimezzamento dà un bit, ogni 5 bit un carattere
dell'alfabeto `0123456789bcdefghjkmnpqrstuvwxyz`. Prova con l'esempio della specifica:
```dart
codificaGeohash(Punto(45.4642035, 9.189982), 6); // 'u0nd9h'
centroGeohash('u0nd9h');                          // 45.464172, 9.190063
```
`Punto.toString()` non stampa le coordinate: così non finiscono nei log per sbaglio.

### 4. Modelli e validatori
- `Profilo` (`fromMap`/`toMap`, 16 campi): un documento rotto diventa "non completo, non
  visibile, sospeso", mai un profilo valido per errore.
- `Zona`: città, quartiere, paese, geohash 5 e origine (posizione o a mano). Nessuna coordinata.
- `BozzaProfilo`: i dati dell'onboarding in memoria, immutabile (`copia(...)`), con un getter di
  errore per ogni passo e `dati()` che restituisce i valori puliti pronti per la scrittura.
- `validatori_profilo.dart`: stessi controlli delle regole. Le lunghezze si contano con
  `runes.length` (caratteri Unicode); "almeno una lettera" usa `RegExp(r'\p{L}', unicode: true)`.

### 5. Servizi dietro interfacce
Per ogni cosa "esterna" c'è un'interfaccia astratta e un'implementazione:

| Interfaccia | Implementazione | Cosa fa |
|---|---|---|
| `ServizioPosizione` | `GeolocatorServizioPosizione` | permesso, servizi accesi, UNA lettura `LocationAccuracy.low` entro 15 s |
| `ServizioGeocodifica` | `PiattaformaServizioGeocodifica` | geocodifica inversa e diretta con il geocoder del telefono |
| `SelettoreImmagini` | `ImagePickerSelettore` | fotocamera o galleria |
| `RepositoryProfili` | `FirebaseRepositoryProfili` | `profili/{uid}` su Firestore e la foto su Storage |

Sopra le interfacce c'è la logica pura, provata con i finti (`test/providers/finti_profilo.dart`):
- **`ServizioZona.zonaDallaPosizione()`**: servizi accesi? → permesso (chiesto solo se serve) →
  lettura → `arrotonda(punto)` → geocodifica del **centro della cella 6**. Il punto letto entra
  in `arrotonda` ed esce solo come geohash 5 + centro della cella: non viene salvato né
  registrato. Gli errori diventano codici `ErroreProfilo` (permesso negato, negato per sempre,
  localizzazione spenta, tempo scaduto, città non riconosciuta, nessuna rete).
- **`ServizioZona.cercaCitta(testo)`**: geocodifica diretta, poi tiene solo i paesi della
  costante (oggi l'Italia), toglie i doppioni e ne restituisce al massimo 5.
- **`elaboraFoto(byte)`**: decodifica, applica l'orientamento EXIF ai pixel
  (`bakeOrientation`), ritaglia il quadrato centrale, riduce a 512 × 512, **svuota i metadati**
  (`exif = ExifData()`) e ricodifica in JPEG 85. Il test CP20 parte da un JPEG con GPS e
  controlla che il risultato non abbia più il segmento APP1.

### 6. Scritture su Firestore
- Creazione (fine onboarding): un **batch** con `set` di `profili/{uid}` (tutti i 16 campi,
  `completo: true`, `sospeso: false`, date = `FieldValue.serverTimestamp()`) e `update` di
  `utenti/{uid}` con `cittaManuale` e `aggiornatoIl`. O riescono entrambe o nessuna.
- Modifica: `modificheProfilo(originale, nuovi)` calcola solo i campi cambiati; se cambiano
  nome, città, paese o geohash aggiunge `identitaCambiataIl`.
- Lettura: `snapshots(includeMetadataChanges: true)` e si scarta il "documento assente" che
  arriva solo dalla cache (senza rete): mai mandare in onboarding chi ha già un profilo.

### 7. Stati e router
`FaseAccesso` ha ora `profiloDaCompletare` (S4) e `attivo` (S5). `flussoStatoAccesso` ascolta
utente → documento → profilo: finché il profilo non è arrivato non emette nulla di nuovo, e
dopo 10 s senza risposta torna su Avvio con "Riprova". Nel router: `/onboarding` in S4;
`/profilo` e `/profilo/modifica` (rotta figlia) in S5. Le tre schermate sono segnaposto
marcati `// SEGNAPOSTO` che il designer riscrive.

### 8. Provider per le schermate
`profiloUtenteProvider`, `urlFotoProfiloProvider`, `bozzaOnboardingProvider`,
`completamentoProfiloProvider`, `letturaZonaProvider`, `ricercaCittaProvider` (pausa di
500 ms con un `Timer`, risposte vecchie ignorate), `sceltaFotoProvider`,
`modificaProfiloProvider`. Regola comune: una seconda chiamata mentre la prima è in corso è
ignorata e gli errori finiscono nello stato, mai come eccezioni. Prima di scrivere, la
Modifica controlla da sé i limiti di 10 s e 24 ore per mostrare il messaggio giusto
(le regole li controllano comunque). L'ora viene da `orologioProvider`, sostituibile nei test.

### 9. Regole di sicurezza
In `firestore.rules`:
- `profili/{uid}` si legge se si è verificati e il profilo è del lettore oppure
  `completo && visibile && !sospeso`; le query (`list`) devono avere quei tre filtri.
- Creazione e aggiornamento: `keys().hasOnly(...)` e `hasAll(...)` (tutti e soli i campi),
  liste senza ripetizioni (`lista.toSet().size() == lista.size()`), geohash con
  `matches('[0-9b-hjkmnp-z]{5}')`, nome con `matches('(?s).*\\p{L}.*')` e senza
  `matches('(?si).*(@|http|www|[0-9]{6}).*')`.
- Tempo: `request.time >= resource.data.aggiornatoIl + duration.value(10, 's')` e, se
  `diff(...).affectedKeys().hasAny([nome, città, paese, geohash])`, 24 ore da
  `identitaCambiataIl`. `sospeso` e `creatoIl` non cambiano mai dal client.
- `utenti/{uid}` ammette in più solo `cittaManuale` booleano.

In `storage.rules` si apre solo `profili/{uid}/foto.jpg`: lettura ai verificati, scrittura al
proprietario con `request.resource.size < 1024 * 1024` e `contentType == 'image/jpeg'`.

### 10. Verifica
```bash
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"
```
In P1.2 c'era anche uno script Python di prova delle regole (`tool/prova_regole_profilo.py`):
è stato tolto in P2.1 perché i casi RP/RS sono ormai nei test Dart di `test/regole/`. I test
usano token JWT non firmati (l'emulatore li accetta) e l'amministratore (`Bearer owner`) per
preparare documenti con date nel passato, così si provano i limiti di 10 s e 24 ore.
## P0.10 — Design system

Obiettivo: trasformare la direzione visiva scelta (A "Focolare") in un tema Flutter riutilizzabile,
cambiando solo `lib/core/theme/`.

1. **Colori.** In `colori_app.dart` ogni ruolo (primario, sfondo, superficie, testo, bordo, errore)
   ha una costante per il tema chiaro e una per lo scuro. Prima di scriverli, calcola i contrasti
   (testo 4,5:1, bordi 3:1) e annotali nel commento della classe.
2. **Font come asset.** Scarica `Fraunces` e `Inter` (file .ttf variabili) da github.com/google/fonts
   (cartella `ofl/`), mettili in `assets/fonts/` con i file di licenza OFL, poi dichiarali nella sezione
   `fonts:` di `pubspec.yaml`. Non usare `google_fonts`: scaricherebbe i font a runtime, contro privacy e uso offline.
3. **Tipografia.** In `tipografia_app.dart` applica Inter a tutto il `TextTheme` e Fraunces ai titoli
   (`copyWith(fontFamily: ...)`), con pesi e altezze di riga.
4. **Forme e spaziature.** `spaziature_app.dart` tiene la scala a multipli di 4 e il raggio (14 dp);
   `tema_app.dart` li applica a pulsanti, campi e dialoghi, e mantiene `temaChiaro()`/`temaScuro()`.
5. **Logo.** `LogoPopi` disegna la P-tetto con `CustomPaint`: un `Path` con asta, tetto e base
   dell'occhiello, tratto arrotondato, più un puntino ocra. Nessuna immagine esterna.
6. **Verifica.** `flutter analyze`, `flutter test` (incluso layout a 360x640 e testo 130%/200%),
   `flutter build web --no-web-resources-cdn`. Per lo screenshot: un punto d'ingresso temporaneo che sostituisce
   `statoAccessoProvider` con "ospite" (così non serve Firebase), Playwright con viewport 360 px,
   `deviceScaleFactor` 2 e `colorScheme` chiaro/scuro, poi `montage` per comporre l'immagine.

## P1.4 — Profilo: schermate

Obiettivo: realizzare Onboarding, Il mio profilo e Modifica profilo collegandole ai provider
dello sviluppatore (P1.2), senza chiamare Firebase dalle schermate e senza mostrare posizioni esatte.

1. **Testi.** Crea `lib/core/testi/testi_profilo.dart`: tutte le frasi, le etichette di interessi e
   fasce d'età (mappe codice -> etichetta), `perCampo(ErroreCampoProfilo)` e `perErrore(ErroreProfilo)`
   con i messaggi vincolanti di profilo.md §6, e `riepilogoFigli` ("2 figli · 3–5 anni, 6–10 anni").
2. **Widget piccoli in `lib/features/profilo/widgets/`.** `AvatarProfilo` (foto o iniziale; la variante
   `AvatarProfiloUtente` legge l'URL da `urlFotoProfiloProvider`), `SchedaProfilo` (impaginazione unica
   per anteprima e "Il mio profilo"), `SelettoreFoto` (foglio con fotocamera/galleria, "Rimuovi foto",
   errori e "Apri impostazioni"), `CampoNome` e `CampoPresentazione` (contatori), `SelettoreInteressi`
   (contatore "3 di 10", messaggio all'undicesimo), `SelettoreFigli`, `RicercaCitta` e `PassoZona`.
3. **Un solo flusso per la zona.** `PassoZona` ha quattro fasi (spiegazione, lettura, conferma, città a
   mano) e non scrive nulla: chiama `onConfermata(zona, mostraQuartiere)`. Lo usano l'onboarding (passo 2)
   e Modifica (pagina "Cambia zona"). Con permesso negato, negato per sempre, localizzazione spenta o
   posizione non trovata passa alla città a mano con il messaggio giusto; con rete assente resta in
   spiegazione e permette di riprovare. Nessun vicolo cieco.
4. **Condividere la bozza.** Onboarding e Modifica hanno la stessa bozza (`MetodiBozza`): i widget
   ricevono `BozzaProfilo` e `MetodiBozza`, così si scrivono una volta sola.
5. **Onboarding.** Stato locale `_passo` (0-4), barra con "Passo n di 5", menu "Esci" con conferma,
   `PopScope` per tornare al passo precedente, piede con "Avanti" disattivato finché il passo non è
   valido. Al passo 5 "Completa il profilo" chiama `completamentoProfiloProvider.completa()`; se la foto
   fallisce compaiono "Riprova" e "Continua senza foto". Poi non si naviga: lo fa il router.
6. **Il mio profilo.** `profiloUtenteProvider.when(...)`: caricamento, errore con "Riprova", dati.
   Se `visibile == false` appare il riquadro "Il tuo profilo è nascosto". Solo città e quartiere.
7. **Modifica.** Controller creati quando la bozza è caricata; "Salva" attivo solo con `puoSalvare`;
   nome e zona disattivati con "Potrai cambiare nome e zona dopo il ..." se il limite di 24 ore non è
   scaduto; `PopScope` con "Vuoi uscire senza salvare?"; dopo il salvataggio snackbar "Profilo aggiornato." e ritorno.
8. **Home.** Saluto con `nomeVisualizzato` e pulsante "Il mio profilo" (`context.push(Percorsi.profilo)`).
9. **Verifica.** `flutter analyze`, `flutter test`, `flutter build web --no-web-resources-cdn`; un test
   temporaneo a 360x640 con testo al 130%, chiaro e scuro, per ogni schermata e per `PassoZona`.
   Screenshot (`docs/design/screenshot-profilo.png`) con un entry point temporaneo che sostituisce i
   provider con valori finti, Playwright a 360 px e scala 2, poi si cancella l'entry point.

10. **Scheda "Come crescere".** Widget `SchedaComeCrescere` sotto la scheda profilo: calcola i giorni da
    `profilo.creatoIl` e conta quanti elementi tra foto, presentazione e figli sono presenti (ne bastano 2).
    È privata, solo informativa, testi in `TestiCrescere`. Il livello vero arriverà in M2 dal backend.

## P2.1 — Papà vicini: backend

Obiettivo: mostrare i papà della propria zona **senza conoscere la posizione di nessuno**.
Specifica: [papa-vicini.md](specifiche/papa-vicini.md). Nessuna dipendenza nuova.

### 1. L'idea: distanze tra celle, non tra persone
Ogni profilo ha solo un geohash di 5 caratteri (una cella di circa 4,9 × 3,5 km). La
"distanza" tra due papà è quella tra i **centri** delle due celle, calcolata con la formula
dell'emisenoverso (haversine) e raggio terrestre 6371 km. Siccome nel database non esiste una
posizione più precisa, nessuna combinazione di distanze può rivelare più della cella.
All'utente arriva solo una **fascia**: meno di 5 km, 5–10 km, 10–25 km (`FasciaDistanza`).

### 2. Le costanti in un file
`lib/models/costanti_vicini.dart`: raggi 5/10/25 (predefinito 10), soglie delle fasce, raggio
terrestre, celle per query, pagina da 20, 10 schede o 100 letture per caricamento, `limit` ≤ 50
delle regole, attesa di 15 s; in `CostantiAffidabilita` le soglie del livello (14 giorni, 2 su 3).

### 3. Funzioni pure (`lib/core/geo/vicinanza.dart`)
1. `distanzaHaversineKm(a, b)` e `distanzaTraCelleKm(c1, c2)`: la formula, scritta per esteso.
2. `fasciaPerDistanza(km)`: `< 5` → `entro5`, `< 10` → `da5a10`, `≤ 25` → `da10a25`, oltre `null`.
3. `celleEntroRaggio(cella, raggio)`: tutte le celle di 5 caratteri hanno lo stesso lato in
   gradi (180/4096 = 0,0439°). Partendo dal centro della mia cella si sposta il punto di `i`
   righe e `j` colonne, si misura la distanza dal centro e la si tiene se è entro il raggio;
   il codice della cella si ottiene codificando il punto spostato (`codificaGeohash`). Lungo
   una riga la distanza cresce allontanandosi dal centro, quindi ci si ferma al primo centro
   fuori raggio. Risultato per Milano (`u0nd9`): 5, 17 e 117 celle.
4. `pianoQuery(cella, raggio)`: le celle raggruppate per fascia, a gruppi di massimo 24.

**Perché 24 e non 30.** L'operatore `in` ammette 30 valori, ma Firestore trasforma la query in
"forma normale disgiuntiva": per ogni cella un ramo `completo AND visibile AND sospeso AND
geohash == cella`, cioè 4 filtri per cella, più l'ordinamento. Il totale non può superare 100:
con 25 celle sono 101 e l'emulatore risponde HTTP 400. Con 24 celle sono 97. A 25 km le query
sono quindi 7 (5, 12, 24, 24, 24, 24, 4 celle) invece delle 6 previste.

### 4. Il livello di affidabilità come funzione pura
`lib/models/affidabilita.dart`: `livelloAffidabilita(profilo, ora)` restituisce `nuovo` o
`attivo` (almeno 14 giorni da `creatoIl` e 2 su 3 tra foto, presentazione non vuota, figli
indicati con numero o fasce). `ora` è un parametro: nei test si simula l'orologio. La scheda
"Come crescere" usa la stessa funzione: nessuna soglia ripetuta nei widget.

### 5. Modelli
- `PapaVicino`: uid, profilo e fascia. Il costruttore **svuota il geohash** del profilo: così
  un widget non può mostrarlo nemmeno per errore. `toString` non contiene l'uid (log puliti).
- `FiltriVicini`: insiemi di fasce d'età e interessi; `passa(profilo)` applica "OR dentro la
  categoria, AND tra le categorie"; con le fasce attive chi non le ha indicate è escluso.
- `filtraPapaVicini(papa, filtri:, uidEsclusi:)`: toglie gli esclusi e applica i filtri.
- `DocumentoUtente.raggioKm` e `raggioKmEffettivo` (valori non ammessi → 10).

### 6. Il repository (`RepositoryVicini` → `FirestoreRepositoryVicini`)
```dart
_db.collection('profili')
    .where('completo', isEqualTo: true)
    .where('visibile', isEqualTo: true)
    .where('sospeso', isEqualTo: false)
    .where('geohash', whereIn: celle)        // al massimo 24
    .orderBy(FieldPath.documentId)            // ordine stabile per uid
    .limit(20)
    .startAfter([ultimoUid])                  // solo dalla seconda pagina
    .get();                                   // una tantum, non in tempo reale
```
- I tre filtri sono obbligatori: le regole negano una query che potrebbe restituire profili
  nascosti, sospesi o incompleti.
- `get()` legge dal server o, senza rete, dalla cache: `metadata.isFromCache` diventa
  `PaginaVicini.daCache` (banner "Sei offline").
- `PaginaVicini.letti` e `ultimoUid` sono calcolati **prima** del doppio controllo sul telefono,
  così la paginazione non salta documenti.
- `leggiProfilo(uid)`: `get` della scheda; `permission-denied` (profilo nascosto/sospeso)
  diventa `null` = "non più disponibile".
- `salvaRaggio(uid, km)`: `update` di `raggioKm` con `aggiornatoIl` = ora del server.
- Errori: sempre `EccezioneProfilo` (`nessunaRete` anche dopo 15 s, `sconosciuto` per il resto);
  nel log solo il tipo di errore, mai celle, uid o filtri.

### 7. I provider (`lib/providers/vicini_provider.dart`)
1. `raggioViciniProvider`: parte da `utenti/{uid}.raggioKm`; `imposta(km)` cambia subito il
   raggio e salva; se il salvataggio fallisce la ricerca usa comunque il nuovo raggio.
2. `filtriViciniProvider`: solo in memoria (si azzerano al riavvio, mai in Firestore).
3. `uidEsclusiProvider`: oggi solo il proprio uid; in M3 conterrà i bloccati.
4. `elencoViciniProvider`: il cuore. In `build` legge utente, cella del proprio profilo,
   raggio; azzera tutto e calcola il piano delle query. Poi `_carica` interroga un gruppo alla
   volta: se una pagina ha meno di 20 documenti il gruppo è finito e si passa al successivo
   (fasce sempre in ordine), altrimenti si prosegue con `startAfter`. Un caricamento si ferma
   quando ha mostrato 10 nuove schede o letto 100 documenti: in quel caso `serveCaricaAltri`
   chiede un tocco esplicito. Filtri ed esclusioni si applicano **prima** di aggiornare lo stato.
   Un numero di "generazione" scarta le risposte di ricerche superate (cambi rapidi di raggio).
   Cambiare i filtri rifiltra le pagine in memoria senza rileggerle.
5. `schedaPapaProvider(uid)`: rilegge il profilo; se non è più visibile restituisce `null` e
   lo toglie dall'elenco. Nessun nuovo tentativo automatico (`retry: null`): decide il papà.

### 8. Regole (`firestore.rules`)
```
function raggioValido(valore) { return valore is int && valore in [5, 10, 25]; }
// utenti: campi ammessi + 'raggioKm', controllato con raggioValido (RV11, RV12)
allow list: if verificato() && profiloVisibile(resource.data)
  && request.query.limit <= 50;   // senza limit il valore è null: negata (RV5)
```
`is int` serve perché `10.5` e `"10"` non devono passare. Nessun indice composto: la query usa
solo uguaglianze e l'ordine per documento (da confermare sul progetto reale, CV31).

### 9. Dati di prova e verifica
```bash
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"
# Dati di §12.1 nell'emulatore acceso (accesso: cercatore@prova.it / Password1):
dart run tool/dati_prova_vicini.dart            # aggiungere --molti per 45 papà nella stessa cella
```
I test unitari sono in `test/core/vicinanza_test.dart` (celle e fasce), `test/models/
vicini_modelli_test.dart` (livello, filtri, raggio) e `test/providers/vicini_provider_test.dart`
(paginazione, tetto di letture, esclusioni, errori), con il finto `test/providers/finti_vicini.dart`.

## P2.3 — Papà vicini: schermate

Questo capitolo spiega come costruire, partendo dai provider di P2.1, le tre schermate di
"Papà vicini": l'elenco (Home), la scheda di un papà e "Come funziona l'affidabilità". Il
riferimento visivo è l'anteprima M2 del prototipo; il comportamento è quello di
`docs/specifiche/papa-vicini.md`. Anteprima: `docs/design/screenshot-vicini.png`.

### 1. Regola d'oro: le schermate non conoscono Firebase
Le schermate usano solo `ref.watch` e `ref.read` sui provider di `lib/providers/vicini_provider.dart`
(`elencoViciniProvider`, `raggioViciniProvider`, `filtriViciniProvider`, `schedaPapaProvider`).
Nessun `import` di Firestore, `geolocator` o del geocoder. Il widget riceve da `PapaVicino` solo la
**fascia** di distanza (mai i chilometri) e il profilo senza geohash: la privacy è garantita dal tipo.

### 2. I testi in un solo file
`lib/core/testi/testi_vicini.dart` raccoglie ogni frase (titoli, fasce, stati vuoti, errori). Le frasi
parametriche sono funzioni (`TestiVicini.vuotoSenzaFiltri(10)`, `TestiVicini.interessiInComune(2)`).
Così la futura localizzazione tocca un file solo e le schermate restano pulite.

### 3. Piccoli widget (`lib/features/vicini/widgets/`)
- `chip_livello.dart`: "Nuovo" / "Attivo" con testo e icona, non solo colore; con `onTap` apre la pagina
  dell'affidabilità (area toccabile 48 dp).
- `etichetta_interesse.dart`: interesse normale o "in comune" (colore, spunta e grassetto).
- `avatar_papa.dart`: foto da `urlFotoProfiloProvider` oppure l'iniziale (riusa `AvatarProfilo`).
- `scheda_papa_vicino.dart`: la card dell'elenco. Interessi in comune per primi, al massimo 3, poi "+N".
  `Semantics` con la frase del lettore di schermo di §9 ("Luca, Attivo, Milano Brera, meno di 5 chilometri…").
- `selettore_raggio.dart`: `SegmentedButton` 5/10/25 km.
- `foglio_distanze.dart`: riga sulla privacy e foglio "Come calcoliamo le distanze".
- `barra_filtri.dart` e `foglio_filtri.dart`: pulsante "Filtri · N", chip rimovibili e foglio con
  "Applica" / "Azzera" / "I miei interessi". Il foglio lavora su una copia locale e scrive nel provider
  solo con "Applica".
- `stati_elenco.dart`: scheletro, messaggio (vuoto o errore) e banner (offline, profilo nascosto).
- `intestazione_vicini.dart`: titolo, zona (tocco → Modifica profilo), "Il mio profilo", raggio e filtri.
- `elenco_vicini.dart`: l'elenco scorrevole.

### 4. L'elenco
`elenco_vicini.dart` è un `CustomScrollView` dentro un `RefreshIndicator` (trascinando si chiama
`ricomincia()`). Il corpo dipende dallo stato, nell'ordine: scheletri (`caricamentoIniziale`), errore a
schermo intero (`erroreSchermoIntero`: "Nessuna connessione…" oppure "Qualcosa è andato storto…" con
"Riprova"), vuoto (con filtri / senza filtri, con "Cerca entro 25 km" se `puoAllargare`), poi le sezioni per
fascia con le schede e la coda (indicatore, errore in coda, "Carica altri" al tetto di letture, "Hai visto
tutti i papà entro N km."). Un `NotificationListener<ScrollNotification>` chiama `caricaAltri()` quando
mancano meno di 600 px alla fine. I banner "Sei offline…" e "Il tuo profilo è nascosto…" stanno
nell'intestazione.

### 5. La scheda e la pagina dell'affidabilità
`SchedaPapaScreen(uid)` osserva `schedaPapaProvider(uid)`: mentre carica mostra subito i dati già presenti
nell'elenco; `AsyncData(null)` mostra "Questo profilo non è più disponibile." con "Torna all'elenco";
l'errore ha "Riprova" (`ref.invalidate`). Se `fascia` è `null` la riga della distanza non compare. Sotto il
contenuto non ci sono pulsanti: lo spazio è per le azioni di M3. `AffidabilitaScreen` è solo testo, senza
numeri oltre alle soglie.

### 6. Router
In `router_app.dart` due nuove `GoRoute`: `Percorsi.papa` (con `redirect` che porta il proprio uid a
`/profilo`, prima di ogni lettura) e `Percorsi.affidabilita`. In `reindirizzamento.dart` il percorso
`/papa/<uid>` è consentito solo con profilo completo. "Esci", che prima stava nella Home segnaposto, ora
è in fondo a "Il mio profilo" (stessi tasti).

### 7. Informativa
`TestiLegali.informativa` ha le frasi di §8.4 (raggio come preferenza privata, livello informativo, "solo se
rientri nel loro raggio"). La versione `2026-12-vicini-provvisoria` era già in `versioni_consensi.dart`:
ora testo e versione coincidono.

### 8. Come verificare
`flutter analyze`, `flutter test`, `flutter build web --no-web-resources-cdn`. Per l'aspetto: un entry point
temporaneo con provider finti (`overrideWith` su `elencoViciniProvider`, `profiloUtenteProvider`,
`schedaPapaProvider`), poi nessun overflow a 360×640 con testo al 130%, in tema chiaro e scuro. Gli
screenshot si ottengono con `flutter build web -t <entry point>` e Chrome senza interfaccia
(`--screenshot --force-device-scale-factor=2`).

## P3.2–P4.2 — Contatti, blocchi e chat senza Cloud Functions

Obiettivo: richieste di contatto, blocchi, segnalazioni e chat 1:1 con contatore dei non
letti, **senza codice sul server**. Tutto ciò che di solito farebbe una Cloud Function
(contare, creare la chat all'accettazione, aggiornare l'anteprima) lo fa il telefono, e le
regole di Firestore controllano che lo abbia fatto bene. Specifiche: `docs/specifiche/
contatti.md`, `sicurezza.md`, `chat.md`.

### 1. L'idea chiave: scritture multiple atomiche + `getAfter`
Quando un papà accetta una richiesta servono quattro scritture: il contatto diventa
`accettata`, nasce `chat/{idCoppia}` e nascono i due riepiloghi privati
`utenti/{uid}/conversazioni/{idCoppia}`. Se una sola fallisse avremmo dati incoerenti
(contatto accettato senza chat). Per questo si scrivono **insieme**, in un batch o in una
transazione: o passano tutte o nessuna.

Le regole vedono una scrittura alla volta, ma possono guardare lo stato **dopo** l'intero
batch con `getAfter(percorso)` ed `existsAfter(percorso)`. Esempio: la chat si può creare
solo se, alla fine dello stesso batch, il contatto è `accettata` e i due riepiloghi esistono:
```
allow create: if ...
  && getAfter(/databases/$(database)/documents/contatti/$(chatId)).data.stato == 'accettata'
  && existsAfter(percorsoRiepilogo(request.resource.data.membri[0], chatId))
  && existsAfter(percorsoRiepilogo(request.resource.data.membri[1], chatId));
```
Così nessuno può creare una chat "a mano" con chi non ha accettato.

**Transazioni o batch?** Contatti, blocchi e segnalazioni usano `runTransaction`: devono
prima **leggere** (esiste già una richiesta? l'altro mi ha chiesto il contatto nello stesso
momento? quante richieste ho fatto oggi?) e le transazioni funzionano solo online. Per
questo le azioni hanno un'attesa massima di 10 s e senza rete danno subito "Nessuna
connessione": non resta in coda un'azione che l'utente crede fallita. I messaggi invece
usano un `WriteBatch` senza letture: senza rete restano nella coda di Firestore ("In invio")
e partono da soli al ritorno della rete.

### 2. L'id della coppia
`lib/models/coppia.dart`: `idCoppia(a, b)` mette i due uid in ordine e li unisce con `_`
(`aaa_bbb`). Lo stesso id serve al contatto e alla chat 1:1: una sola relazione per coppia,
e le regole ricavano i membri con `chatId.split('_')` senza leggere nulla.

### 3. Il contatore delle 20 richieste al giorno
Nessun server conta per noi, quindi il contatore sta nel documento privato
`utenti/{me}` (`richiesteGiorno` = mezzanotte UTC, `richiesteNelGiorno`). La transazione di
`chiedi` scrive la richiesta **e** il contatore aumentato. Due regole lo rendono non
aggirabile:
1. la regola di `contatti` (create) pretende che, dopo il batch, il contatore sia
   aumentato di 1 rispetto a prima (`getAfter` contro `get`): niente richiesta senza
   conteggio;
2. la regola di `utenti` (update) accetta il contatore solo se resta uguale oppure diventa
   "oggi" (`request.time.date()`, mezzanotte UTC del server) con il numero di oggi + 1,
   mai oltre 20. Il telefono non può barare sull'ora né tornare indietro.

La funzione pura `contatoreDopoRichiesta(giorno:, nelGiorno:, ora:)` calcola lo stesso valore
sul telefono (cambio di giorno → si riparte da 1; al limite restituisce `null` →
"Hai raggiunto il limite di richieste per oggi").

### 4. Blocchi: due versi e nessun "lampo"
`blocchi/{bloccante}_{bloccato}`. Il blocco, nella stessa transazione, chiude un eventuale
contatto aperto (la regola `contattoNonApertoDopo` lo pretende con `existsAfter`/`getAfter`).
`uidEsclusiProvider` unisce chi ho bloccato e chi mi ha bloccato: da quel momento il papà
sparisce da Vicini, contatti e Messaggi. `esclusioniPronteProvider` dice quando le due liste
sono arrivate: elenchi e schede **aspettano** quel momento, così un papà bloccato non compare
per un istante all'avvio. Le regole fanno lo stesso con `bloccoTra(a, b)` su profili, chat,
messaggi e foto (in `storage.rules` con `firestore.exists`).

### 5. Il motore della chat
`RepositoryChat` (`lib/services/repository_chat.dart`) è generico su `chatId`: in M5 servirà
anche alla chat dell'evento. L'unica parte specifica è la **strategia** dei riepiloghi:
`RiepilogoDiretta` aggiunge al batch del messaggio l'aggiornamento dei due riepiloghi.
```dart
final batch = db.batch()
  ..set(messaggi.doc(id), {'autore': me, 'testo': testo, 'inviatoIl': FieldValue.serverTimestamp()});
// mio riepilogo: ultimoMessaggio e aggiornataIl; quello dell'altro anche:
//   'nonLetti': FieldValue.increment(1)
await batch.commit();   // nessun timeout: coda offline
```

**Come è garantito il contatore dei non letti.** `FieldValue.increment(1)` è applicato dal
server: due messaggi ravvicinati di due telefoni diversi danno +2, mai un valore letto e
riscritto. La regola `aggiornamentoDiInvio` accetta un riepilogo solo se:
- punta a un messaggio che **nasce in questa scrittura** (`!exists` prima, `getAfter` dopo),
  scritto da chi scrive, con testo e ora copiati esattamente;
- il riepilogo di chi scrive non cambia i non letti, quello dell'altro li aumenta di **1
  esatto**.
E la regola del messaggio pretende che entrambi i riepiloghi puntino a quel messaggio
(`riepiloghiAggiornati`). Quindi non esiste un messaggio senza +1 né un +1 senza messaggio.
L'azzeramento (`nonLetti: 0`) è permesso solo al proprietario; il provider lo fa mentre la
conversazione è aperta e l'app in primo piano, al massimo una volta al secondo.

### 6. Paginazione e stati dei messaggi
- Ascoltatore in tempo reale sulle **ultime 30** (`orderBy inviatoIl desc, __name__ desc`,
  `limit 30`; le regole vogliono `limit ≤ 50`); le pagine più vecchie con
  `startAfterDocument` una tantum.
- `unisciMessaggi` unisce per id: un messaggio che passa dall'ascoltatore a una pagina vecchia
  non compare due volte.
- `snapshots(includeMetadataChanges: true)` + `hasPendingWrites` → "In invio" finché il
  server conferma. cloud_firestore 7 non dà l'ora stimata dei messaggi in sospeso
  (`inviatoIl` è `null`): il provider usa l'ora locale d'invio solo per ordinarli.
- Se il server rifiuta il batch (es. contatto chiuso nel frattempo), il messaggio diventa
  "Non inviato": "Riprova" lo rimanda con un id nuovo, "Elimina" lo toglie.

### 7. I provider per le schermate
- `contatti_provider.dart`: `relazioneProvider(uid)`, `azioneContattoProvider(uid)`,
  `richiesteRicevuteProvider`, `richiesteInviateProvider`, `contattiProvider`,
  `numeroRichiesteRicevuteProvider`.
- `sicurezza_provider.dart`: `uidEsclusiProvider`, `bloccatiProvider`,
  `azioniSicurezzaProvider`, `profiloSospesoProvider`.
- `chat_provider.dart`: `conversazioniProvider`, `totaleDaLeggereProvider`,
  `conversazioneProvider(chatId)`, `chatDirettaConProvider(uid)`.
Le azioni restituiscono un codice d'errore (`ErroreContatti?`, `ErroreSicurezza?`) invece di
lanciare eccezioni: la schermata sceglie il testo. Il doppio tocco è ignorato.

### 8. Dati di prova e verifica
```bash
flutter analyze && flutter test
# regole (gli emulatori vanno avviati SENZA le variabili del proxy, vedi sotto)
firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"
# con gli emulatori accesi:
dart run tool/dati_prova_contatti.dart   # A↔C accettata, C→B in attesa, B↔H chiusa
dart run tool/dati_prova_chat.dart       # A↔B 75 messaggi (A ha 3 non letti), A↔C vuota, B↔H chiusa
```
Gli script sono idempotenti: rilanciati riportano i dati allo stato iniziale.

**Attenzione al proxy.** Le regole di Storage leggono Firestore (`firestore.exists`). Se
l'emulatore di Storage eredita una variabile `HTTPS_PROXY`, quella lettura fallisce e il
controllo dei blocchi sulle foto non funziona nell'emulatore. In quel caso avviare gli
emulatori con `env -u HTTPS_PROXY -u https_proxy firebase emulators:exec ...`. Sul progetto
reale, al primo deploy di `storage.rules`, la console chiede di autorizzare Storage a leggere
Firestore: va accettato.

## P3.4–P4.4 — Contatti, sicurezza e chat: le schermate

Obiettivo: dare un volto ai provider di P3.2–P4.2 senza mai toccare Firebase dalle schermate.
Anteprima: `docs/design/screenshot-messaggi.png` (Messaggi e conversazione, chiaro e scuro).

### 1. Testi e formati
Tutti i testi stanno in `lib/core/testi/` (`testi_contatti.dart`, `testi_sicurezza.dart`,
`testi_chat.dart`), con i messaggi vincolanti delle specifiche. Le date in italiano ("2 dicembre",
"ieri", "lunedì 30 novembre") sono in `formati_data.dart`, senza il pacchetto `intl`. L'informativa
(`testi_legali.dart`) ha le frasi di sicurezza §8.3.

### 2. Barra di navigazione e router
Le tre voci (Papà vicini, Messaggi, Profilo) stanno in un `ShellRoute` di go_router: il guscio
`GuscioApp` mostra la `NavigationBar`, con un `Badge` sulla voce Messaggi alimentato da
`totaleDaLeggereProvider` ("99+" oltre 99, etichetta per il lettore di schermo "Messaggi, 3 da
leggere"). Le schermate a tutto schermo (scheda, conversazione, contatti, bloccati, modifica
profilo) sono rotte "sorelle" fuori dal guscio. In `reindirizzamento.dart` `/messaggi`, `/contatti`,
`/bloccati` e `/chat/<id>` sono consentite solo con profilo completo.

### 3. Scheda del papà
`AreaAzioniContatto` legge `relazioneProvider(uid)` e mostra il pulsante giusto per ogni stato
(Chiedi il contatto, Richiesta inviata + Ritira, saluto + Accetta/Rifiuta, Scrivi a Luca, attesa con
data, non disponibile). Sta subito sotto nome e zona: a 360x640 deve vedersi senza scorrere. Il menu
⋯ (`MenuSchedaPapa`) ha Rimuovi (solo se contatto), Segnala, Blocca. Dialoghi e snackbar sono in
funzioni riusabili (`azioni_contatti.dart`, `dialoghi_sicurezza.dart`): catturano
`ScaffoldMessenger` prima di ogni `await`, così funzionano anche se la riga sparisce.

### 4. Messaggi, contatti, bloccati
`MessaggiScreen` mette in cima fino a 3 richieste (`SchedaRichiesta`), poi le conversazioni
(`RigaConversazione`), con scheletri, errore, banner offline e stato vuoto. `ContattiScreen` ha tre
sezioni nascoste se vuote. `BloccatiScreen` mostra solo l'iniziale: il profilo di un bloccato non si
legge. Per la scelta del motivo di segnalazione non si usa `Radio` (deprecato) ma una riga con
`Semantics(inMutuallyExclusiveGroup)`.

### 5. La conversazione
I widget di `lib/features/chat/widgets/` non conoscono i contatti, così in M5 serviranno alla chat
degli eventi: `BollaMessaggio`, `SeparatoreGiorno`, `BarraScrittura`, `ElencoMessaggi`.
`ElencoMessaggi` è un `ListView` **rovesciato**: le pagine vecchie si aggiungono in cima senza far
saltare la lettura; i messaggi nuovi mentre si legge in alto fanno comparire "Nuovi messaggi ↓" e la
posizione viene compensata. La pressione lunga apre un foglio con Copia e Segnala messaggio (solo per
i ricevuti): così il testo si copia senza `SelectableText`, che entrerebbe in conflitto con il gesto.
`ConversazioneScreen` è un `WidgetsBindingObserver` che chiama `impostaPrimoPiano` dal ciclo di vita.

### 6. Verifica
`test/schermate/contatti_chat_test.dart` (aiuti in `aiuti_messaggi.dart`) pilota l'app intera con i
finti di `test/providers/` e prova ogni stato, il layout a 200% e le etichette semantiche.
```bash
flutter analyze && flutter test
```

## P5.0 — Barra della città con un elenco di comuni incluso nell'app

Obiettivo: il papà sceglie **dove cercare** (Papà vicini, poi Eventi) con una barra in alto:
la sua zona di casa, la posizione di adesso o un comune qualsiasi. La scelta resta **sul
telefono**; la zona di casa del profilo diventa facoltativa e si cambia da una schermata
apposita. Specifica: `docs/specifiche/citta-ricerca.md`.

### 1. Perché un elenco dei comuni dentro l'app
La geocodifica della piattaforma (testo → coordinate) è lenta, cambia da telefono a telefono e
su Android a volte non risponde. I comuni italiani però sono circa 7900: con nome, sigla della
provincia, centro e abitanti stanno in un file JSON di ~620 KB. Averli nell'app dà ricerca
istantanea, funziona offline e non manda a nessun servizio esterno ciò che il papà digita.

Il file si genera **fuori dall'app** con uno script Python (solo libreria standard):
```bash
python3 tool/genera_comuni.py --help   # elenca i file di ingresso attesi
```
Fonti, licenze e scostamenti sono in `assets/comuni/FONTE.md`: leggilo prima di rigenerare.
In `pubspec.yaml` il file è dichiarato tra gli `assets`.

### 2. Caricare e cercare (`lib/services/elenco_comuni.dart`, `repository_comuni.dart`)
- `AssetRepositoryComuni.carica()` legge il file con `rootBundle` e lo trasforma in oggetti
  `Comune` con `compute`, cioè in un isolate separato: 600 KB di JSON sul thread principale
  farebbero "scattare" l'interfaccia.
- `ElencoComuni` prepara per ogni comune le forme **normalizzate**: minuscole, senza accenti,
  apostrofi e trattini come spazi ("Sant'Agata" → "sant agata"), più la forma senza spazi
  ("santagata") e le due metà dei nomi bilingui ("Bolzano/Bozen").
- `cerca(testo)` restituisce al massimo 8 comuni, dalla seconda lettera: prima quelli il cui
  nome **inizia** con il testo, poi quelli con una **parola** che inizia con il testo; a parità
  i più popolosi. Così "rom" dà Roma prima di Romano di Lombardia.
- `piuVicino(punto)` scorre tutti i comuni con la formula dell'emisenoverso (haversine): 7900
  distanze costano meno di un millisecondo.
- `haOmonimi(comune)` serve all'etichetta: "Calliano (TN)" e "Calliano (AT)".

### 3. Il luogo attivo (`lib/models/luogo_attivo.dart`, `lib/providers/citta_provider.dart`)
Una classe `sealed` con tre casi, così il compilatore obbliga a gestirli tutti nello `switch`:
```dart
sealed class LuogoAttivo { Punto get puntoDiPartenza; LuogoSalvato get salvato; }
class LuogoCasa extends LuogoAttivo { ... }      // zona del profilo (geohash 5)
class LuogoPosizione extends LuogoAttivo { ... } // "Vicino a te" (geohash 5 + comune)
class LuogoComune extends LuogoAttivo { ... }    // un comune scelto (suo centro)
```
Il **punto di partenza** delle ricerche è sempre il centro di una cella geohash di 5 caratteri
(~5 km) o il centro di un comune: mai le coordinate lette dal GPS.

Sul telefono si salvano con `shared_preferences` due valori **per uid** (`luogoAttivo_<uid>` e
`comuniRecenti_<uid>`, al massimo 5 codici ISTAT): un altro account sullo stesso telefono non
vede le scelte del primo, e all'uscita (`UscitaNotifier.esci`) i due valori si cancellano. Il
luogo salvato contiene solo tipo, codice ISTAT e geohash 5, mai coordinate:
```json
{"tipo":"posizione","codice":"015146","geohash5":"u0nd9"}
```
Al riavvio `risolviLuogo` lo ritrasforma: se il codice non esiste più (comune soppresso) o il
testo è rovinato si torna alla zona di casa, e senza zona a "nessun luogo".

`LuogoAttivoNotifier` è un `AsyncNotifier`: il primo `build` aspetta il profilo e l'elenco dei
comuni; poi `scegliComune`, `scegliZonaCasa` e `impostaPosizione` cambiano lo stato subito e
salvano dopo. Un contatore di versione fa vincere **l'ultima scelta**: se la lettura della
posizione finisce dopo che il papà ha già scelto Roma, il suo risultato si scarta.

Le preferenze che non si leggono (memoria piena, plugin assente nei test) non bloccano nulla:
la barra funziona per la sessione e l'errore si ignora **esplicitamente** con un commento.

### 4. "Usa la mia posizione" senza geocodifica (`servizio_posizione_barra.dart`)
Si riusa la lettura di M1 (`leggiPosizioneArrotondata`: permesso, servizi attivi, 15 s di
tempo), si calcola il geohash di 5 caratteri e si cerca il comune più vicino **nell'elenco**:
nessuna richiesta a servizi esterni. Se il comune più vicino è a più di 30 km il papà non è in
Italia (`ErroreLuogo.fuoriItalia`). Le coordinate lette vivono solo dentro la funzione.

### 5. Papà vicini dal luogo attivo
`elencoViciniProvider` ora guarda `luogoAttivoProvider`. In `lib/core/geo/vicinanza.dart` le
funzioni `celleEntroRaggioDa(punto, raggio)` e `pianoQueryDa(punto, raggio)` fanno quello che
facevano già le versioni "da una cella", ma partendo da un punto qualsiasi (il centro di Roma):
celle i cui centri distano al massimo raggio + mezza diagonale, divise in gruppi da 24 per le
query `whereIn`. Anche la fascia della scheda ("entro 5 km") si calcola dal luogo attivo con
`fasciaDaPunto`. Senza luogo lo stato ha `senzaLuogo: true` e **nessuna query** parte.

### 6. Zona di casa facoltativa
- `Profilo`: `citta`, `paese`, `geohash` possono essere `null` (tutti e tre insieme);
  `haZona` lo dice; `zonaCambiataIl` è l'ora dell'ultimo cambio della zona.
- Il profilo nasce **senza zona** (onboarding a 4 passi). La zona si imposta o toglie con
  `RepositoryProfili.impostaZona` / `togliZona`: un batch che scrive il profilo e
  `utenti/{uid}.cittaManuale` (che con "togli" si cancella con `FieldValue.delete()`).
- Limite di 24 ore: prima un solo campo (`identitaCambiataIl`) valeva per nome e zona; ora
  `zonaCambiataIl` vale per la zona e `identitaCambiataIl` solo per il nome, così cambiare il
  nome non blocca la zona e viceversa. Togliere la zona non aggiorna `zonaCambiataIl`: rimetterla
  subito dopo resta bloccato (evita il "salto" da una città all'altra passando per il vuoto).
- `ServizioZona.cercaCitta` usa l'elenco e non più la geocodifica; dalla posizione, se la
  geocodifica non risponde, si ripiega sul comune più vicino.

### 7. Le regole (`firestore.rules`)
```
function zonaRispettata() {             // nell'update del profilo
  let d = request.resource.data;
  let prima = resource.data.get('zonaCambiataIl', null);
  let dopo = d.get('zonaCambiataIl', null);
  let cambia = d.diff(resource.data).affectedKeys().hasAny(['citta', 'paese', 'geohash']);
  return !cambia || d.geohash == null
    ? dopo == prima                                    // invariata o tolta
    : (dopo == request.time                            // impostata o cambiata
      && (prima == null || request.time >= prima + duration.value(24, 'h')));
}
```
`zonaValida(d)` accetta i quattro campi della zona tutti `null` oppure città, paese e geohash di
5 caratteri insieme (il quartiere solo se c'è la città). In creazione `zonaCambiataIl` è `null`
senza zona e l'ora del server con la zona (solo i dati di prova la creano così).
La query dei vicini non cambia:
un profilo senza zona non ha `geohash` e quindi non compare in nessuna `whereIn` sulle celle.

### 8. Provare
```bash
export PATH=/opt/flutter/bin:$PATH
flutter analyze
flutter test test/core test/flussi test/models test/providers test/schermate test/services
env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY firebase emulators:exec \
  --project demo-popi --only auth,firestore,storage "flutter test test/regole"
# dati di prova: tre papà romani e un profilo senza zona
dart run tool/dati_prova_vicini.dart --senza-zona
```
Nei test i finti `RepositoryComuniFinto` (15 comuni) e `PreferenzeLocaliFinte` (in memoria)
sono già inclusi in `FintiM3M4().override`: nessun test legge l'asset vero tramite plugin.
