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
