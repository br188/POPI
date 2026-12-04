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

## P5.0c — Barra della città, zona di casa e onboarding a 4 passi: le schermate

Obiettivo: dare un volto ai provider di P5.0a (`luogoAttivoProvider`, `ricercaComuniProvider`,
`posizioneBarraProvider`, `zonaCasaProvider`). Le schermate non toccano mai Firebase né le
coordinate: leggono solo gli stati dei provider.

### 1. I testi
`lib/core/testi/testi_citta.dart` raccoglie i testi della barra, del foglio, degli errori di
posizione (`TestiCitta.perErrore`), dell'invito, della zona di casa e le frasi della distanza
("Distanze approssimate dal centro di Roma", "a meno di 5 km da te"). Le frasi di citta-ricerca.md §8
sono vincolanti nel contenuto.

### 2. La barra della città (`barra_citta.dart`)
Una riga toccabile alta almeno 56 dp: icona del segnaposto, nome del luogo in grassetto e freccia.
`ref.watch(luogoAttivoProvider)` dà `luogo` (`LuogoCasa`, `LuogoPosizione`, `LuogoComune`, `null`):
`TestiCitta.nomeLuogo` produce "Milano · Brera" (con "La tua zona" sotto), "Vicino a te · Milano",
"Roma" o "Calliano (TN)". Con `AsyncLoading` mostra una barra di avanzamento. L'etichetta per il
lettore di schermo è "Città: Roma. Tocca per cambiare." Il widget non sa nulla di Papà vicini:
per Eventi (P5.4) basta metterlo in cima alla schermata.

### 3. Il foglio "Dove cerchi?" (`foglio_dove_cerchi.dart`)
`mostraFoglioDoveCerchi(context)` apre un foglio al 92% dell'altezza. Il contenuto
(`ContenutoDoveCerchi`) è un widget a parte, così la stessa grafica serve anche in linea:
1. campo "Cerca un comune" collegato a `ricercaComuniProvider.aggiornaTesto` (nessuna attesa, la
   ricerca è sul telefono); sotto, "Per ora puoi cercare solo comuni italiani.";
2. con due o più caratteri: fino a 8 suggerimenti "Nome (Sigla)", oppure "Nessun comune trovato.
   Controlla il nome.", oppure l'errore con "Riprova" (`ref.invalidate(elencoComuniProvider)`);
3. con il campo vuoto: "Usa la mia posizione" (con la frase "Usiamo la posizione solo adesso..."
   sempre visibile e nessun permesso chiesto prima del tocco), "La mia zona di casa · ..." se c'è,
   "Recenti" con la "x" (o tocco lungo) e "Cancella recenti";
4. gli errori di posizione compaiono sotto la voce; con permesso negato per sempre o localizzazione
   spenta c'è "Apri impostazioni" e il campo di ricerca resta usabile (nessun vicolo cieco).

### 4. Papà vicini
- `IntestazioneVicini` mette la barra al posto di "Da Milano · Brera"; la riga di privacy
  (`RigaPrivacyDistanze(luogo:)`) dice da dove sono calcolate le distanze.
- `InvitoZonaCasa` (in `inviti_citta.dart`) compare sotto la barra se `profilo.haZona == false`.
- Con `StatoElencoVicini.senzaLuogo` l'elenco lascia posto a `SchedaDoveVuoiCercare`: lo stesso
  `ContenutoDoveCerchi`, in linea; raggio e filtri si nascondono.
- La scheda di un papà legge il luogo attivo per dire "dal centro di Roma" o "da te".

### 5. Zona di casa (`/zona-casa`)
`ZonaCasaScreen` ha quattro fasi (inizio, lettura, conferma, cerca) e legge `zonaCasaProvider`:
stato attuale ("Milano · Brera, dalla posizione" / "Milano, scelta da te" / "Non indicata"),
"Usa la mia posizione" (con `letturaZonaProvider`, poi `ConfermaZona` con l'interruttore del
quartiere), "Cerca il tuo comune" (`RicercaCitta`, che ora cerca nell'elenco) e "Togli la zona di
casa" con dialogo di conferma. Se `bloccataFinoA` non è `null` i due pulsanti sono disattivati e un
riquadro dice "Potrai cambiare la zona dopo il ...": togliere resta sempre possibile. Dopo il
salvataggio, snackbar "Zona di casa aggiornata." e ritorno. Il percorso è in `router_app.dart` e
fra quelli consentiti in `reindirizzamento.dart`.

### 6. Onboarding, Profilo e Modifica profilo
- L'onboarding passa a 4 passi (nome e foto, interessi, figli, presentazione): `_passi = 4`,
  `TestiProfilo.passoDi` dice "di 4", l'anteprima non mostra la città (`SchedaProfilo.citta` è
  nullable e la riga sparisce se manca).
- Il Profilo ha la riga "Zona di casa" (valore o "Non indicata"); Modifica profilo perde la sezione
  "La tua zona" e ha la stessa riga; il limite di 24 ore di Modifica profilo riguarda solo il nome.

### 7. Test
`test/schermate/barra_citta_test.dart` usa `FintiM3M4` (elenco di 15 comuni, preferenze in
memoria), `ServizioPosizioneFinto` e `RepositoryProfiliFinto`: barra nei tre stati, ricerca, recenti,
posizione e suoi errori, stato senza luogo, invito, zona di casa (imposta da posizione e da
comune, togli, blocco di 24 ore), onboarding a 4 passi e controllo di overflow a 360 dp con testo
al 100% e 200%, chiaro e scuro.

## S1 — Primo controllo di sicurezza: segreti, configurazioni e regole

Questo capitolo spiega come si fa da zero un controllo di sicurezza di un'app Flutter +
Firebase come POPI. Il registro completo (vulnerabilità SEC-NNN e piano degli attacchi) è
in [SICUREZZA.md](SICUREZZA.md).

### 1. Prima di cercare: avere tutta la cronologia

Un segreto committato e poi cancellato **resta** nei commit vecchi. Se il clone è "shallow"
(con pochi commit) la ricerca non li vede:

```bash
git rev-parse --is-shallow-repository   # true = cronologia incompleta
git fetch --unshallow                   # scarica tutto
```

### 2. Cercare i segreti senza stamparli

Si cercano schemi riconoscibili (chiavi Google `AIza...`, `-----BEGIN PRIVATE KEY`,
`"private_key"` dei service account, token GitHub, URL con `utente:password@`, password di
firma Android...) sia nei file di oggi sia nella cronologia. La regola d'oro: **l'output
mostra dove, mai il valore**, altrimenti il segreto finisce nei log del terminale o in un documento.

```bash
bash tool/sicurezza/cerca_segreti.sh
```

Lo script usa `git grep -nIE` (file tracciati) e `git log -p --all -G` (cronologia) e taglia
ogni riga a `percorso:riga`. Ogni risultato poi si apre a mano: in POPI erano tutte password
finte dei test sull'emulatore. Strumenti più completi come `gitleaks` funzionano allo stesso
modo, in locale; mai caricare il codice su servizi online per "controllarlo".

### 3. Cosa è un segreto e cosa no

- **Segreti:** keystore e password di firma, chiavi private, service account
  (`*-adminsdk-*.json`), chiavi di servizi a pagamento, token. Vanno **fuori dal
  repository** (`.env`, `android/key.properties`, `--dart-define-from-file`, secret della
  CI o Secret Manager), con un file `*.esempio` di soli segnaposto.
- **Non segreti:** la `apiKey` dei client Firebase (`google-services.json`,
  `firebase_options.dart`). Identifica il progetto e finisce comunque dentro l'app. Si
  protegge con le regole di sicurezza, App Check e le restrizioni della chiave nella console.
- Un segreto finito in un commit è **compromesso**: va rigenerato, non basta cancellarlo.

### 4. `.gitignore` come prima difesa

Si prova che i nomi pericolosi siano davvero esclusi, senza crearli:

```bash
git check-ignore -v chiave.p12 firma.pem progetto-adminsdk-abc.json .env.locale
git check-ignore .env.esempio || echo "i file d'esempio restano versionabili"
git ls-files -ci --exclude-standard   # file già tracciati che ora sarebbero ignorati
```

In S1 sono stati aggiunti certificati (`.p12`, `.p8`, `.pem`, `.key`, `.mobileprovision`),
service account, `.env.*`, `dart_define*.json` e i segreti delle Cloud Functions, con
l'eccezione `!*.esempio`.

### 5. Le configurazioni da leggere una per una

- **Android:** permessi minimi (POPI chiede solo la posizione approssimativa e rimuove le
  altre con `tools:node="remove"`), `usesCleartextTraffic` solo nel manifest di debug,
  firma di release con una chiave propria, `allowBackup`.
- **iOS:** testi dei permessi chiari in `Info.plist`, nessuna eccezione ATS.
- **Firebase:** emulatori legati a `127.0.0.1`, progetto `demo-` per lo sviluppo.
- **Dipendenze:** `flutter pub outdated` e sorgenti di `pubspec.lock` (solo `pub.dev` con `sha256`).
- **Claude Code:** `.claude/settings.json` senza permessi larghi; `settings.local.json` mai versionato.

### 6. Leggere le regole come un attaccante

Per ogni `match` ci si chiede: chi può leggere? con quale query? quali campi può scrivere,
e può cambiarne uno "protetto" (`sospeso`, autore, contatori)? Una `get` protetta non basta
se la `list` sulla stessa collezione è più larga: in POPI il `get` di un profilo è negato
tra bloccati, ma la query dei vicini no (SEC-002), e la query non obbliga a filtrare per zona
(SEC-001). Le regole Firestore non possono controllare un documento esterno per ogni
risultato di una `list`: quando serve, si usa una Cloud Function.

### 7. Dal controllo agli attacchi simulati

Ogni debolezza diventa un attacco da provare sull'emulatore (piano AT1–AT17 in
`SICUREZZA.md` §6) e poi un test di regressione del tester. La gravità si decide da cosa
espone: dati di altri o azioni non consentite → almeno Alta.

---

## S1-fix — Correzioni di sicurezza dello sviluppatore (SEC-001, 002, 006, 007, 008, 010)

Questo capitolo spiega come sono state chiuse, **senza Cloud Functions e senza piano Blaze**,
le debolezze del primo controllo di sicurezza (`docs/SICUREZZA.md`) assegnate allo sviluppatore.

### 1. SEC-001: la query dei vicini deve restare nella propria zona

**Problema.** La regola `list` di `profili` chiedeva solo i tre filtri (`completo`, `visibile`,
`sospeso`) e `limit <= 50`: con un client modificato si potevano sfogliare tutti i profili.

**Idea.** Nelle query, Firestore valuta la regola come se `resource.data` fosse un documento
"qualsiasi" che rispetta i filtri. Con `geohash in [24 celle]` la query viene scomposta in
24 rami, uno per cella, e in ognuno `resource.data.geohash` vale **una cella precisa**. Quindi
la regola può fare un calcolo su quel valore: la distanza tra il centro di quella cella e il
centro della cella del **mio** profilo. Se la query non filtra il geohash, il valore è
sconosciuto e la regola fallisce (query negata).

**Passo 1 — decodificare un geohash nelle regole.** Le regole non hanno cicli né operazioni
sui bit, ma hanno mappe e aritmetica. Ogni carattere del geohash vale 5 bit, alternati tra
longitudine e latitudine (si parte dalla longitudine). Una tabella (`bitGeohash()`) dà per ogni
simbolo il valore dei 3 bit nelle posizioni 4-2-0 e dei 2 bit nelle posizioni 3-1; nei caratteri
pari i 3 bit sono di longitudine, nei dispari di latitudine. Mettendoli in fila si ottengono
la colonna (13 bit, 0–8191) e la riga (12 bit, 0–4095) della cella:

```
colonna = a3·1024 + b2·256 + c3·32 + d2·8 + e3
riga    = a2·1024 + b3·128 + c2·32 + d3·4  + e2
```

(`a`…`e` sono i 5 caratteri; `3` = valore dei 3 bit, `2` = valore dei 2 bit.) Ogni cella misura
180/4096 gradi sia in latitudine sia in longitudine.

**Passo 2 — la distanza.** Le regole non hanno `cos`: si usa la serie di Taylor fino a `x^10`
(errore sotto un milionesimo fino a 90°). La distanza tra i centri è quella "equirettangolare"
alla latitudine media: a 25 km differisce dalla formula haversine del telefono per meno di un
metro. La differenza di colonna si "avvolge" sull'antimeridiano (oltre 4096 colonne si prende
`8192 − differenza`).

**Passo 3 — la soglia.** Si ammette una cella se il suo centro è entro **26 km** dal centro
della mia: il raggio massimo dell'app (25 km) più 1 km di margine per gli arrotondamenti. Così
tutte le celle che `celleEntroRaggio` del telefono può chiedere passano, e nessuna oltre.

```
allow list: if verificato()
  && profiloVisibile(resource.data)
  && request.query.limit <= 50
  && cellaVicinaAllaMia(resource.data.geohash);
```

`cellaVicinaAllaMia` legge con `get()` il proprio `profili/{uid}`: chi cerca **deve avere un
profilo** con il geohash (nell'app è sempre vero: i vicini si cercano dopo l'onboarding).

**Passo 4 — provarlo.** In `test/regole/regole_profilo.dart`, gruppo "Zona della query
(SEC-001)": query senza geohash, con una cella a Roma, con una cella a 6 righe (~29 km), con
5 celle vicine più una lontana, senza profilo o con il profilo a Roma → negate; cella a 5 righe
(~24 km) → consentita; e, per Oslo, Rovaniemi, Quito, Figi (antimeridiano) e Auckland, **tutti**
i gruppi di `pianoQuery(cella, 25)` consentiti e la cella a 29 km negata. I vecchi test RP6,
CP39, RV6 e la semina dei vicini creano ora anche il profilo di chi cerca.

**Limiti rimasti.** Un client modificato può ancora cambiare zona (al massimo una volta ogni
24 ore, regola RP35) e raccogliere i profili entro 25 km da lì: molto meno di "tutta Italia".
App Check (SEC-004) ridurrà anche questo. Da verificare sul progetto reale (P0.14): che la
regola resti sotto il limite di espressioni valutate per richiesta con 24 celle (l'emulatore
la accetta).

### 2. SEC-002: blocchi e ricerca dei vicini

Le regole di una `list` non possono leggere un documento di `blocchi` **per ogni risultato**:
non conoscono l'uid del documento restituito. Con le sole regole si è fatto quello che si può:

- il `get` della scheda è già negato tra bloccati in entrambe le direzioni (RB8), anche per i
  profili nascosti con una relazione;
- la foto è negata tra bloccati (RB9) e ora segue la visibilità del profilo (SEC-008);
- la query dei vicini è confinata alla zona (SEC-001): chi è stato bloccato vede la persona
  solo se è già vicino, e solo i campi della scheda (mai posizione, email, coordinate).

**Rischio residuo:** con un client modificato, il bloccato nella stessa zona continua a trovare
nella query il profilo di chi lo ha bloccato. La soluzione completa è una Cloud Function di
ricerca che applica i blocchi lato server (piano Blaze): decisione del PM con Bruno.

### 3. SEC-006: firmare la release con una chiave propria

`android/app/build.gradle.kts` legge `android/key.properties` (escluso da Git) e crea
`signingConfigs.release`. Passo passo per Bruno:

1. Generare il keystore **fuori** dal repository:
   ```bash
   keytool -genkey -v -keystore ~/chiavi/popi-release.jks -keyalg RSA \
     -keysize 2048 -validity 10000 -alias popi
   ```
2. Copiare `android/key.properties.esempio` in `android/key.properties` e mettere password,
   alias e percorso **assoluto** del keystore (mai committare questo file: `git status` non
   deve mostrarlo).
3. Fare un backup sicuro del keystore e delle password (gestore di password).
4. Build per gli store: `flutter build appbundle --release -PrichiediChiaveRelease=true`
   (con quel parametro, se manca la chiave la build si ferma invece di usare quella di debug).
5. Su Google Play attivare **Play App Signing**: il keystore diventa la chiave di caricamento.

Senza `key.properties` la release viene firmata con la chiave di debug **solo per le prove in
locale** e Gradle stampa un avviso "ATTENZIONE (SEC-006)".

### 4. SEC-007: mai emulatori in release

`lib/services/inizializzazione_firebase.dart` ha una funzione pura:

```dart
bool emulatoriDaUsare({required bool richiesti, required bool release}) =>
    richiesti && !release;
```

`inizializzaFirebase` la chiama con `kReleaseMode`: in una build di release gli emulatori sono
ignorati anche con `--dart-define=USA_EMULATORI=true` (e lo si annota nel log). In sviluppo il
predefinito resta `true`. Test: `test/services/inizializzazione_firebase_test.dart`.

### 5. SEC-008: la foto segue la visibilità del profilo

In `storage.rules` la lettura di `profili/{uid}/foto.jpg` ora richiede, oltre all'assenza di
blocchi, che il profilo sia leggibile come in `firestore.rules`: completo e non sospeso, e
visibile **oppure** con una richiesta in attesa o un contatto accettato tra i due. Le regole di
Storage leggono Firestore con `firestore.get()`/`firestore.exists()` (sul progetto reale serve
il permesso concesso al primo deploy, già previsto per RB9). Il proprietario legge sempre la
propria foto. Test "Foto e visibilità del profilo (SEC-008)" in `test/regole/regole_sicurezza.dart`.

### 6. SEC-010: niente backup Android

Nel manifest: `android:allowBackup="false"` e `android:fullBackupContent="false"` (Android 11
e precedenti) e `android:dataExtractionRules="@xml/regole_estrazione_dati"` (Android 12 e
successivi), che esclude tutti i domini sia dal backup su cloud sia dal trasferimento a un
nuovo telefono. Così il token di sessione e la cache di Firestore non lasciano il telefono:
dopo un ripristino si rifà l'accesso. Test sul testo: `test/services/configurazione_android_test.dart`.

### 7. Verifica

```bash
export PATH=/opt/flutter/bin:$PATH
flutter analyze
flutter test
env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
  firebase emulators:exec --project demo-popi --only auth,firestore,storage \
  "flutter test test/regole"
```

Le modifiche Android (firma e backup) non sono state compilate in questo ambiente (manca
l'Android SDK): vanno provate con `flutter build apk --release` su un computer con Android Studio.

## S1-fix-2 — Correzioni di BUG-008, BUG-009 e BUG-010

Gli attacchi simulati del tester (`test/regole/attacchi_s1.dart`) hanno trovato tre problemi.
Qui si spiega come sono stati corretti e perché proprio così.

### 1. BUG-008: un +1 del contatore deve valere UNA sola richiesta

**Il problema.** Il limite di 20 richieste al giorno (RC16) si basava su questa idea: chi crea
`contatti/{idCoppia}` deve, nella stessa scrittura atomica, aumentare di 1 il contatore
`richiesteNelGiorno` in `utenti/{me}`. La regola della richiesta confrontava il documento
utente *dopo* la scrittura (`getAfter`) con quello *prima* (`get`). Ma in un batch con quattro
richieste e un solo +1, **ognuna** delle quattro regole vedeva lo stesso "dopo" con +1 e diceva
di sì. Le regole valutano ogni documento per conto suo: non sanno contare quante richieste ci
sono nel batch.

**L'idea.** Un campo di un documento può avere un solo valore. Se il +1 deve dire *quale*
richiesta sta contando, due richieste diverse non possono usare lo stesso +1. Nel documento
utente si aggiunge `ultimaRichiesta` = id della coppia della richiesta contata.

**Le regole** (`firestore.rules`):

1. `campiUtenteAmmessi()` accetta `ultimaRichiesta`; `documentoUtenteValido` chiede che sia una
   stringa di 3–300 caratteri; alla creazione di `utenti/{uid}` è vietato (come il contatore).
2. `contatoreAumentato(me, id)` ora controlla anche
   `getAfter(utenti/me).data.ultimaRichiesta == id`.

Con due richieste nel batch, almeno una ha un id diverso da `ultimaRichiesta`: il batch intero
viene rifiutato. Cambiare `ultimaRichiesta` senza creare richieste non dà vantaggi (il +1 serve
comunque per ogni richiesta).

**Il client.** `datiContatore(...)` in `lib/services/dati_contatti_firestore.dart` ha il nuovo
parametro obbligatorio `idRichiesta`; il repository passa `riferimento.id` (l'id della coppia).

**Test.** In AT6 il test "due richieste in un solo batch" non è più `skip` e verifica il 403;
un secondo test prova batch da 2 a 30 richieste (tutti negati); altri tre provano
`ultimaRichiesta` sbagliato, assente e scritto alla creazione dell'utente.

### 2. BUG-009: Storage non può guardare dentro il file

**Il problema.** Le regole di Storage vedono solo i *metadati* del file (nome, dimensione, tipo
dichiarato...), mai i byte. Un HTML caricato dichiarando `image/jpeg` passa.

**Cosa si può fare con le sole regole** (`storage.rules`, funzione `fotoAmmessa()`):

- nome fisso `profili/{uid}/foto.jpg` (c'era già);
- `contentType` esattamente `image/jpeg` (`image/jpeg; charset=utf-8` è negato);
- dimensione tra 1 byte e 1 MB escluso;
- `contentEncoding` assente o `identity` (con `gzip` si potrebbero servire byte diversi);
- `contentDisposition` assente o `inline`;
- nessun metadato personalizzato (solo `firebaseStorageDownloadTokens`, che mette Firebase).

Trucco utile: sull'emulatore una proprietà mai impostata può essere *non definita* (non `null`):
`contentLanguage` dava "Property contentLanguage is undefined" e negava tutto, per questo non
si controlla. `contentEncoding` e `contentDisposition` invece si possono confrontare con `null`.

**Il client garantisce il contenuto.** `elaboraFoto` già ricodificava ogni foto (JPEG
512 × 512, senza EXIF, SEC-009). Ora c'è anche `fotoPronta(byte)` in
`lib/services/servizio_foto.dart`, chiamata da `caricaFoto` prima di ogni caricamento: controlla
i *magic byte* (`FF D8 FF` all'inizio, `FF D9` alla fine), che ci sia l'inizio dei dati
dell'immagine (`FF DA`) e che prima non ci siano segmenti APP1 (EXIF/GPS/XMP) o APP13 (IPTC).

**Rischio residuo.** Chi salta l'app e usa direttamente l'API può ancora caricare byte non
JPEG (max 1 MB, solo sulla propria foto). L'app li decodifica come immagine e fallisce, nessuna
esecuzione; un browser riceve `image/jpeg` e non esegue HTML. La soluzione completa è una Cloud
Function `onObjectFinalized` che legge i byte, controlla i magic byte, ricodifica e cancella i
file non validi: richiede il piano Blaze.

**Test.** AT14: il test `skip` di BUG-009 resta saltato con il motivo del rischio residuo;
nuovi test negano metadati personalizzati, `gzip`, disposizione personalizzata, tipo con
parametri, file vuoto. Unitari: `test/services/foto_pronta_test.dart`.

### 3. BUG-010: testi con caratteri invisibili, bidi e contatti camuffati

**Il validatore condiviso** è `lib/core/validazione/testo_sicuro.dart` (Dart puro):

- `togliCaratteriVietati` / `contieneCaratteriVietati`: controllo (tranne l'a capo), direzione
  del testo (RLO, LRO, RLI, LRM...) e invisibili (U+200B, BOM...). ZWJ e ZWNJ restano: servono
  alle emoji composte e ad alcune lingue;
- `contieneContattoOCamuffato`: `@` e varianti, "chiocciola", "(at)", "h t t p", "ｈｔｔｐ",
  "w w w", "punto com"/"dot it", 6 cifre anche separate da spazi, trattini, punti o parentesi,
  a larghezza piena o scritte a parole;
- `contieneTagHtml`: `<` seguito da lettera, `/`, `!` o `?` ("<3" resta ammesso);
- `haContenutoVisibile`: almeno un carattere che si vede (per i messaggi).

**Pulire o rifiutare?** I caratteri invisibili si *tolgono* in silenzio (`pulisciNome`,
`pulisciPresentazione`, `pulisciSaluto`, `pulisciTestoMessaggio`, `pulisciNotaSegnalazione` e
la zona del geocoder): spesso arrivano da un copia-incolla e il papà non li vede. Contatti
camuffati e HTML si *rifiutano* con il messaggio d'errore già esistente: cambiarli di nascosto
cambierebbe il senso del testo. Nei messaggi link e HTML restano ammessi (Flutter li mostra
come testo).

**Le stesse regole in `firestore.rules`:** `caratteriVietati`, `contenutoVietato` (estesa),
`tagHtml`, `haContenutoVisibile` e `testoPulito(valore, min, max)`, usate per nome (anche niente
`<`, `>` e a capo), presentazione, città, quartiere, saluto, nota di segnalazione e testo dei
messaggi. Nelle regole le espressioni sono RE2: i caratteri si scrivono `\\x{202E}` (doppia
barra perché la stringa delle regole consuma la prima).

**Tenere Dart e regole allineati.** `test/core/testo_sicuro_test.dart` legge `firestore.rules`,
trasforma le espressioni RE2 in RegExp di Dart e confronta: per `caratteriVietati` tutti i
65 536 caratteri del piano base, per `contenutoVietato` un elenco di esempi vietati e ammessi.
Se qualcuno cambia una lista da una parte sola, il test fallisce.

**Attenzione agli editor.** Scrivere nel sorgente un RLO "vero" invece di `\u202E` fa apparire
il codice diverso da com'è (`flutter analyze` lo segnala con
`text_direction_code_point_in_literal`): usare sempre la forma `\uXXXX`.

### 4. Verifica

```bash
export PATH=/opt/flutter/bin:$PATH
flutter analyze
env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
  firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test"
```

## M5 — Eventi con transazioni e chat di gruppo senza Cloud Functions (P5.2)

Obiettivo: un papà con il profilo visibile crea un evento in un luogo pubblico, gli altri lo
trovano entro 25 km dalla città scelta, partecipano fino al numero massimo e chattano tra
partecipanti. Tutto con il piano gratuito (Spark): nessuna Cloud Function, quindi la coerenza dei
dati la garantiscono **batch, transazioni e regole Firestore**.

### Passo 1 — I dati (eventi.md §5)
- `eventi/{id}`: 23 campi esatti (`Evento.campi` in `lib/models/evento.dart`). Il luogo è un
  `GeoPoint` del luogo PUBBLICO, arrotondato a 5 decimali; `geohash4` è la sua cella di 4
  caratteri (circa 20 × 28 km). Nessuna foto (privacy dei bambini).
- `eventi/{id}/partecipanti/{uid}`: solo `uid` e `iscrittoIl`. L'organizzatore c'è sempre.
- `chat/evento_{id}`: `tipo: 'evento'`, `evento`, `ultimoMessaggio`, `creataIl`.
- `utenti/{uid}/conversazioni/evento_{id}`: il MIO riepilogo con `lettoFinoA`. È l'indice di
  "I miei" e serve al pallino "nuovi messaggi".
- `utenti/{uid}`: contatore `eventiGiorno`, `eventiNelGiorno`, `ultimoEvento` (3 al giorno).

### Passo 2 — Modelli e validatori (funzioni pure, si provano senza Firebase)
`BozzaEvento` tiene il modulo in 5 passi; `errori(passo, adesso)` restituisce gli errori in
linea, `dati(adesso)` i dati ripuliti (testi con `pulisciNome`/`pulisciPresentazione`, che
tolgono i caratteri invisibili di BUG-010). I testi rifiutano email, link, 6 cifre e HTML con le
stesse funzioni del profilo (`testo_sicuro.dart`). `intervalloEventi` calcola le date dei filtri
"Questa settimana" e "Weekend" nel fuso del telefono.

### Passo 3 — Ricerca per vicinanza con una sola query
`celleEventiEntroRaggio(centro, 25)` (in `lib/core/geo/celle_eventi.dart`) prende le celle di 4
caratteri il cui RETTANGOLO dista al più 25 km dal centro del luogo attivo: per Milano sono 8.
Poi una query: `geohash4 in [celle]`, `stato == 'attivo'`, `inizio` nell'intervallo, `orderBy
inizio, __name__`, `limit 20`. Il telefono scarta gli eventi oltre 25 km (haversine), quelli di
papà bloccati e quelli già iniziati. Servono 4 indici composti (`firestore.indexes.json`).

### Passo 4 — Creare un evento (T1) con un'unica scrittura atomica
`FirestoreRepositoryEventi.crea` apre una transazione: legge il mio profilo (deve essere
visibile) e il contatore, poi scrive INSIEME evento, mia partecipazione, chat, mio riepilogo e
contatore. Le regole controllano il tutto con `existsAfter`/`getAfter`: un evento senza
partecipazione o senza chat è rifiutato, e il contatore deve contare proprio questo evento
(`ultimoEvento == id`, la stessa idea della correzione BUG-008).

### Passo 5 — Partecipare senza superare il massimo (T2, T3)
La transazione legge l'evento, controlla stato, orario e posti, poi scrive la mia
partecipazione, `numeroPartecipanti + 1` (valore esplicito, non `increment`) e il mio riepilogo.
Se due papà prendono l'ultimo posto insieme, Firestore ripete la transazione del secondo, che ora
vede l'evento pieno: "l'ultimo posto è appena stato preso". Anche le regole lo impediscono: il +1
deve essere esatto e non superare il massimo, e la partecipazione deve nascere nella stessa
scrittura. Il ritiro (T3) fa il contrario; l'organizzatore non può ritirarsi, solo annullare.

### Passo 6 — Modifica e annullamento (T4, T5)
Solo l'organizzatore, prima dell'inizio (modifica) o della fine (annullamento). Se cambiano data,
ora, durata o luogo, `cambioImportanteIl` diventa l'ora del server: chi era già iscritto vede
"Cambiato". Un evento annullato non torna attivo; `rimosso` si scrive solo da console.

### Passo 7 — La chat dell'evento riusa il motore di M4
Il motore (`RepositoryChat`) è generico su `chatId`; cambia solo la **strategia di riepilogo**:
`RiepilogoEvento` aggiorna nello stesso batch del messaggio `ultimoMessaggio` della chat (primi
100 caratteri). Ognuno ha solo il proprio `lettoFinoA`: il pallino è "ultimo messaggio di un
altro più recente di quando ho letto". Così un messaggio costa 2 scritture invece di N+1 e
nessuno scrive nei documenti degli altri. Le regole: legge chi partecipa, scrive chi partecipa
finché l'evento è attivo e finito da meno di 7 giorni.

### Passo 8 — Blocchi (T6)
Bloccando un papà, nella stessa transazione del blocco mi ritiro dai suoi eventi futuri e lo tolgo
dai miei. Le regole permettono all'organizzatore di togliere un altro partecipante solo se nella
stessa scrittura esiste il blocco. Un batch ha al massimo 20 letture nelle regole: per questo si
sistemano 3 eventi per volta.

### Passo 9 — Il limite di 1000 espressioni delle regole
Le regole del profilo controllano i testi con espressioni regolari lunghe. Controllando cinque
testi dell'evento uno per uno si superava il limite di 1000 espressioni per richiesta (errore
"maximum of 1000 expressions"). Soluzione: un solo controllo sui testi uniti da `|` (un carattere
che non è un separatore dei contatti camuffati).

### Passo 10 — Provare
```
export PATH=/opt/flutter/bin:$PATH
flutter analyze
flutter test test/models/eventi_modelli_test.dart test/providers/eventi_provider_test.dart
env -u HTTPS_PROXY -u https_proxy -u GLOBAL_AGENT_HTTPS_PROXY \
  firebase emulators:exec --project demo-popi --only auth,firestore,storage \
  "flutter test --concurrency=1 test/regole/emulatori_test.dart"
# dati di prova (emulatori accesi): 4 eventi a Milano e 1 a Roma
dart run tool/dati_prova_eventi.dart
```

### Correzione BUG-014 — cercare i vicini in un'altra città
La regola SEC-001 ammetteva la ricerca dei vicini solo intorno alla cella del MIO profilo: chi non
ha zona di casa, o guarda un'altra città con la barra, non trovava nessuno. In una query
`geohash in [...]` le regole controllano ogni cella da sola e non possono confrontarle tra loro;
serve quindi un centro dichiarato. Il telefono scrive in `utenti/{me}.areaRicerca` la cella di 5
caratteri del centro del luogo attivo prima di cercare; le regole ammettono solo celle entro 29 km
da quel centro (25 km di raggio + mezza cella + tolleranza), a chi ha il profilo completo.

## M5 — Eventi: le schermate (P5.4)

Capitolo del designer. Presuppone i provider di P5.2: qui si vede come trasformarli in schermate.

### 1. Dipendenze e mappa
Aggiungi `flutter_map`, `latlong2` e `url_launcher` con `flutter pub add`. La mappa sta in un solo
widget, `MappaEventi` (`features/eventi/widgets/mappa_eventi.dart`): tile di OpenStreetMap,
attribuzione sempre visibile, segnaposto solo per i luoghi pubblici degli eventi (mai un papà), e
"Mappa non disponibile" se le tile non si caricano. Il fornitore delle tile è un provider
(`fornitoreTileEventiProvider`) così i test usano tile finte e non toccano la rete. Nota: i server
pubblici di OpenStreetMap non sono pensati per un uso intenso in produzione; prima del rilascio
serve un fornitore di tile adatto (decisione del project manager).

### 2. La voce Eventi e il router
`GuscioApp` ha ora quattro voci (Papà vicini, Eventi, Messaggi, Profilo). `/eventi` sta nello
`ShellRoute`; `/eventi/nuovo`, `/evento/:id` e `/evento/:id/modifica` sono a tutto schermo sopra il
guscio. In `reindirizzamento.dart` si ammettono questi percorsi solo con il profilo completo. La
rotta `/chat/:chatId` sceglie la schermata dal prefisso `evento_`.

### 3. Schermata Eventi
Un unico `ListView` (titolo, `BarraCitta` riusata, schede Vicino/I miei, filtri, Elenco/Mappa e le
card) con il pulsante esteso "Crea evento" come `floatingActionButton`: resta visibile scorrendo.
Gli stati escono dai provider (`senzaLuogo`, scheletri, errore, vuoto, offline) in
`contenuto_vicino.dart` e `contenuto_miei.dart`. I filtri sono `FilterChip` con etichetta "filtro
attivo / non attivo" per il lettore di schermo.

### 4. Crea evento in 5 passi
`ModuloEventoScreen` legge `moduloEventoProvider(id)` e mostra un passo alla volta
(`passo_cosa`, `passo_quando`, `passo_dove`, `passo_partecipanti`, `passo_riepilogo`). "Avanti" si
attiva con `puoAvanzare`; la X chiede conferma se la bozza ha dati. I campi usano
`CampoTestoEvento`, che tiene il controller allineato alla bozza (la ricerca del luogo può
riempire nome e indirizzo). Nel passo Dove la mappa parte dal luogo attivo e non chiede mai il
permesso di posizione; senza la spunta "è un luogo pubblico" e senza nome non si va avanti.

### 5. Dettaglio, azioni, chat
`DettaglioEventoScreen` mostra lo stato di `dettaglioEventoProvider`; l'azione in basso dipende da
`AzioneEvento`. Partecipa, ritirati e annulla passano da fogli di conferma e mostrano il testo di
§9 per ogni `ErroreEventi`. La chat dell'evento riusa `ElencoMessaggi` e `BarraScrittura`, con
`nomiSopraLeBolle: true` per il nome dell'autore. In Messaggi le chat degli eventi si fondono con le
conversazioni per data, con un pallino al posto del numero.

### 6. Prova
`test/schermate/eventi_test.dart` usa l'app intera con `FintiM3M4(eventi: ...)`: ricorda di dare al
finto degli eventi lo stesso orologio dell'app, altrimenti Partecipa risponde "già iniziato".

## P5.3-fix — Blocco, contatore e testi degli eventi (BUG-015, 016, 017)

Quattro correzioni nelle regole (`firestore.rules`) e una nei provider, tutte provate
sull'emulatore con `test/regole/regole_eventi.dart`.

1. **Il blocco vale subito anche negli eventi (BUG-016).** Quando A blocca B, il telefono
   toglie B dagli eventi di A a gruppi di 3 (T6): se l'app si chiude a metà, B restava in
   alcuni eventi e poteva leggere e scrivere nella loro chat. Ora `puoLeggereEvento` (usata
   anche da `puoScrivereEvento`, dalla lettura di `chat/evento_{id}` e dai messaggi) e la
   lettura di `partecipanti` controllano `bloccoTra(me, organizzatore)`. La regola diventa
   vera nell'istante in cui nasce `blocchi/{A}_{B}`: la pulizia dei partecipanti serve
   solo a liberare il posto. Il limite di 3 eventi per batch resta: sull'emulatore 8 eventi
   passano e 12 no, e sul progetto reale (20 letture) non è provato.
2. **Il contatore non si abbassa a vuoto (BUG-015).** Le regole non possono "cercare" quale
   partecipante è sparito. Trucco: l'organizzatore scrive nello stesso aggiornamento
   `ultimoRimosso: uidTolto`. `postoTolto` controlla che quella partecipazione esistesse
   prima (`exists`) e non dopo (`existsAfter`); la regola di cancellazione dei partecipanti
   vuole lo stesso uid. Un documento ha un solo valore per campo, quindi un -1 = una
   cancellazione. `ultimoRimosso` è facoltativo (`campiEventoFacoltativi`), vietato alla
   creazione. Il massimo sotto il numero attuale era già negato da `eventoValido`.
3. **Motivo dell'annullamento (BUG-017).** `annullamentoValido` aggiunge
   `!contenutoVietato(d.motivoAnnullamento)`: niente email, link o numeri, anche camuffati.
4. **Chat dell'evento senza email e telefoni.** Ci scrivono papà che non sono contatti:
   la funzione `emailOTelefono` è la parte di `contenutoVietato` senza i link (che restano
   ammessi come nella chat 1:1). Sul telefono c'è la stessa espressione,
   `contieneEmailOTelefono` (`lib/core/validazione/testo_sicuro.dart`), esposta come
   `testoVietatoNellaChatEvento`.
5. **L'organizzatore vede il proprio evento.** `uidEsclusiProvider` contiene anche il mio
   uid (negli elenchi dei papà non compaio): usato negli eventi rendeva "non disponibile"
   il mio evento. Nuovo `uidBloccatiProvider` (solo i blocchi, senza me) per eventi,
   partecipanti e chat degli eventi; il mio profilo arriva da `profiloUtenteProvider`.

## Mappe vettoriali con OpenFreeMap (P5)

1. **Dipendenze.** `flutter pub add vector_map_tiles vector_tile_renderer`: sono il plugin
   di `flutter_map` che disegna le tile vettoriali. Nessuna chiave API né account.
2. **Provider.** `lib/providers/stile_mappa_provider.dart` contiene `CostantiMappa`
   (indirizzo dello stile `liberty`, testo di attribuzione obbligatoria) e
   `stileMappaProvider`, un `FutureProvider<Style>` che scarica lo stile con `StyleReader`,
   con timeout di 15 secondi. Se la rete manca l'`AsyncValue` va in errore e la schermata
   mostra un ripiego; `ref.invalidate(stileMappaProvider)` riprova.
3. **Test.** Il caricamento passa da `caricatoreStileProvider`, che nei test si sostituisce
   con una funzione finta (nessuna rete).
4. **Consensi.** `VersioniConsensi.informativa` diventa `2027-02-eventi-mappe-provvisoria`:
   chi aveva accettato la precedente deve riaccettare.

## Mappe vettoriali, informativa P5 e avviso nella chat dell'evento

Capitolo breve su tre ritocchi di P5.

1. **Informativa.** I paragrafi di `docs/specifiche/informativa-P5.md` (città che guardi con cella di 5 km, zona di casa, eventi, ricerca del luogo, mappe, fonti) sono copiati in `lib/core/testi/testi_legali.dart`. La versione `2027-02-eventi-mappe-provvisoria` vive in `VersioniConsensi`: chi ha la versione precedente torna ai Consensi.
2. **Mappa.** `MappaEventi` non usa più le immagini di OpenStreetMap. Legge lo stile con `ref.watch(stileMappaProvider)` e disegna `VectorTileLayer` (pacchetto `vector_map_tiles`) dentro la `FlutterMap`. Tre stati: caricamento (indicatore), dati (mappa), errore (riquadro "Mappa non disponibile", indirizzo testuale e "Riprova" che fa `ref.invalidate(stileMappaProvider)`). L'attribuzione `CostantiMappa.attribuzione` è un riquadro in basso a destra, sempre visibile, anche in caricamento e in errore. Nei test si sostituiscono `caricatoreStileProvider` (stile finto) e `costruttoreTessereProvider` (livello vuoto, perché il disegno vettoriale lascia timer attivi).
3. **Chat dell'evento.** `BarraScrittura` accetta `avviso` (riga fissa "Non condividere telefono o indirizzo.") e `testoVietato` (qui `testoVietatoNellaChatEvento`): se il testo contiene telefono o email il messaggio non parte e compare l'errore in rosso, che sparisce appena si modifica il testo.

## Sicurezza P5 — Perché un filtro sul telefono non è una protezione (controllo P5-R8)

Il controllo di sicurezza degli eventi (registro in `docs/SICUREZZA.md` §8) insegna una regola
che vale per tutta l'app: **ciò che il telefono nasconde, un client modificato lo vede comunque**.

1. **Il `get` e la `list` sono due porte diverse.** In `firestore.rules` la lettura di un
   evento singolo (`allow get`) controlla il blocco con l'organizzatore; la query (`allow list`)
   no, perché le regole di una query non possono leggere un altro documento per ogni risultato.
   Chi è bloccato non apre l'evento per id, ma lo trova con una query
   `organizzatore == <uid>`: verificato sull'emulatore (SEC-013).
2. **Ogni `list` deve restringere il perimetro.** Come per i profili (`cellaNellAreaDiRicerca`),
   una query sugli eventi dovrebbe essere ammessa solo su celle vicine all'area di ricerca e solo
   su eventi non ancora passati (SEC-014). Senza, con `startAfter` si scarica tutta la collezione.
3. **Un limite che si aggira cambiando un campo non è un limite.** Se il centro della ricerca
   (`areaRicerca`) si riscrive senza freni, il limite di area si aggira area per area: serve un
   contatore nelle regole, come quello degli eventi creati (SEC-015).
4. **Le dipendenze parlano con l'esterno.** Una mappa vettoriale scarica stile, tessere e font
   da host decisi dallo stile stesso e li tiene in cache: ogni host va dichiarato
   nell'informativa, la versione beta va fissata esatta (SEC-017, SEC-018, SEC-020).

Come provarlo da soli: con gli emulatori accesi (`firebase emulators:exec --project demo-popi
--only auth,firestore "..."`) si creano due utenti con l'API REST dell'emulatore di Auth, si
semina un evento e un blocco con il token speciale `owner` (che salta le regole: solo
sull'emulatore) e si confronta l'esito di `GET eventi/{id}` con quello di `:runQuery`.

## Sicurezza P5 — Le correzioni: eventi nell'area, limite all'area di ricerca (SEC-013…018)

Seguito del capitolo precedente: come si chiudono, senza Cloud Functions, le porte trovate nel
controllo P5-R8. Branch `fix/P5-sicurezza`.

1. **La query degli eventi resta nella propria zona (SEC-014).** In `firestore.rules`,
   `allow list` di `eventi/{id}` chiede ora anche:
   - `cellaEventoNellAreaDiRicerca(resource.data.geohash4)`: una cella di 4 caratteri (circa
     20 × 28 km) è ammessa se la cella di 5 caratteri più vicina al centro dell'area, dentro
     di lei, ha il centro entro 33 km da `utenti/{me}.areaRicerca` (25 km di raggio + due mezze
     diagonali di cella + tolleranza). Il trucco: una cella di 4 caratteri è un blocco di 8 × 4
     celle di 5, quindi basta "schiacciare" gli indici del centro dentro quel blocco e riusare
     `distanzaQuadra` dei profili. `test/services/regole_celle_eventi_test.dart` riscrive la
     formula in Dart e controlla, su 2000 punti di partenza in Italia, che ogni cella chiesta dal
     telefono (`celleEventiEntroRaggio`) sia ammessa;
   - `resource.data.inizio >= request.time - 12 h`: la query deve avere un `inizio >=` recente
     (12 ore = durata massima di un evento), quindi lo storico non si scarica più.
   Nel telefono `elencoEventiProvider` dichiara l'area prima della query, con lo stesso
   `dichiaratoreAreaRicercaProvider` dei papà vicini (stessa cella: una sola scrittura).
2. **Quello che le regole di una query vedono (SEC-013).** In una `list`, `resource.data`
   contiene solo i campi vincolati dalla query. Se la regola usa `resource.data.organizzatore`
   e la query non filtra quel campo, l'emulatore risponde "Property organizzatore is undefined":
   per questo non si possono leggere i blocchi per ogni evento di una ricerca per area. Si usa
   allora `resource.data.get('organizzatore', request.auth.uid) == request.auth.uid`: senza
   filtro vale il predefinito (vero), con il filtro deve essere il mio uid. "Tutti gli eventi
   di B" non si può più chiedere. Rischio residuo (in `docs/DECISIONI.md`): chi è bloccato e
   conosce la zona di B vede gli eventi futuri di B nella ricerca per area.
3. **Un contatore per l'area di ricerca (SEC-015).** Stesso schema del contatore delle
   richieste: `contatoreAreaValido()` vuole che, se `areaRicerca` cambia, `areaGiorno` sia
   `request.time.date()` e `areeNelGiorno` aumenti esattamente di 1, al massimo 10; se l'area
   non cambia il contatore resta com'è. Sul telefono `impostaAreaRicerca` legge documento e
   contatore in una transazione, calcola il prossimo valore con `contatoreDopoCambioArea`
   (`lib/models/area_ricerca.dart`) e, oltre il limite, lancia `EccezioneLimiteAreaRicerca`.
   Attenzione a un dettaglio: l'eccezione si lancia *fuori* da `eseguiProtettoProfilo`, che
   altrimenti la trasformerebbe in un generico "sconosciuto". Gli elenchi la mostrano con il
   campo `limiteAreaRicerca` dello stato (nessuna query fatta).
4. **Versioni esatte (SEC-018).** In `pubspec.yaml` `vector_map_tiles: 9.0.0-beta.13` e
   `vector_tile_renderer: 6.1.0`, senza `^`: un aggiornamento si fa solo a mano, dopo averlo letto.
5. **Prove.** Casi nuovi in `test/regole/regole_sicurezza_p5.dart` (celle lontane, celle sparse,
   senza data, data vecchia, query per organizzatore, undicesimo cambio di area, contatore
   azzerato...) ed esecuzione completa:
   `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole --concurrency=1"`.
