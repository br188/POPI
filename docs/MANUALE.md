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
firebase emulators:exec --project demo-popi --only auth,firestore,storage \
  "python3 -I tool/prova_regole_profilo.py"     # 124 casi RP/RS
firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"
```
Lo script usa token JWT non firmati (l'emulatore li accetta) e l'amministratore (`Bearer owner`)
per preparare documenti con date nel passato, così si provano i limiti di 10 s e 24 ore.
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
