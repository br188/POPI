# Provare POPI sul proprio PC con un emulatore

Questa guida ti accompagna, passo passo, dall'installazione degli strumenti fino alla
prima registrazione di un utente nell'app. Non serve alcun account Google o Firebase:
useremo gli **emulatori Firebase**, che simulano sul tuo PC Authentication e Firestore.
Il progetto si chiama `demo-popi`: il prefisso `demo-` dice a Firebase che e un progetto
finto, esistente solo in locale, e che non deve mai contattare il cloud.

## 1. Prerequisiti

Ti servono questi strumenti (valgono per Windows, macOS e Linux, salvo dove indicato).

| Strumento | Note |
|---|---|
| Git | https://git-scm.com (su macOS: `xcode-select --install`; su Linux: dal gestore pacchetti) |
| Flutter SDK, canale stabile | Versione usata nello sviluppo: **3.50.1**. Guida: https://docs.flutter.dev/get-started/install |
| Android Studio | Installa anche il plugin Flutter e crea un dispositivo virtuale (AVD): *Device Manager > Create Device*, scegli ad esempio un Pixel con un'immagine di sistema recente |
| Node.js LTS | https://nodejs.org, poi da terminale: `npm i -g firebase-tools` |
| Java JDK 21 | Serve agli emulatori Firebase (ad esempio Temurin: https://adoptium.net) |
| Xcode (solo Mac) | Necessario solo se vuoi il simulatore iOS; non esiste per Windows e Linux |

Per i soli test in Chrome non serve Android Studio, ma e utile averlo comunque.

### Controllare tutto con `flutter doctor`

```bash
flutter doctor
```

Come leggere il risultato:

- `[✓]` tutto a posto;
- `[!]` avviso: lo strumento c'e ma manca qualcosa (spesso le licenze Android);
- `[✗]` errore: lo strumento manca e va installato.

Non devi avere tutto verde: per la via rapida bastano Flutter e Chrome. Per Android
servono "Android toolchain" e un AVD; per iOS "Xcode". Verifica anche le altre
installazioni:

```bash
git --version
node --version
firebase --version
java -version      # deve indicare la versione 21
```

## 2. Scaricare il progetto

```bash
git clone https://github.com/br188/POPI.git
cd POPI
git checkout feature/m0-scheletro-accesso
flutter pub get
```

`flutter pub get` scarica le librerie Dart usate dall'app.

## 3. Terminale 1: avviare gli emulatori Firebase

Nella cartella del progetto:

```bash
firebase emulators:start --project demo-popi --only auth,firestore
```

Al primo avvio possono essere scaricati dei file (e normale, serve un po' di
pazienza). Quando vedi la tabella "All emulators ready" gli emulatori sono attivi:

| Servizio | Indirizzo |
|---|---|
| Authentication | 127.0.0.1:9099 |
| Firestore | 127.0.0.1:8080 |
| Interfaccia web | http://127.0.0.1:4000 |

Lascia questo terminale aperto: se lo chiudi (o premi `Ctrl+C`) gli emulatori si
fermano e **tutti i dati di prova vengono cancellati**. E voluto: ogni volta si riparte
da zero.

## 4. Terminale 2: avviare l'app

Apri un secondo terminale nella cartella del progetto. L'app, per impostazione
predefinita, si collega agli emulatori (`USA_EMULATORI=true`) all'indirizzo `127.0.0.1`
(`HOST_EMULATORI`). Scegli uno dei tre modi.

### (a) Via piu rapida: Chrome

```bash
flutter run -d chrome
```

### (b) Emulatore Android

Avvia prima l'AVD da Android Studio (*Device Manager > Play*), poi:

```bash
flutter devices
flutter run --dart-define=HOST_EMULATORI=10.0.2.2
```

Perche `10.0.2.2`? Dentro l'emulatore Android, `127.0.0.1` indica l'emulatore stesso,
non il tuo PC. `10.0.2.2` e l'indirizzo speciale che punta al PC che lo ospita, dove
girano gli emulatori Firebase.

### (c) Simulatore iOS (solo Mac)

```bash
open -a Simulator
flutter run
```

Il simulatore iOS condivide la rete del Mac, quindi `127.0.0.1` va bene.

Per collegarti invece a un vero progetto Firebase (non per ora) si userebbe
`--dart-define=USA_EMULATORI=false`.

## 5. Percorso di prova guidato

1. **Registrazione.** Nell'app scegli la registrazione, inserisci un'email inventata
   (ad esempio `papa1@esempio.it`) e una password di almeno 6 caratteri.
2. **Link di verifica email.** Nessuna email vera viene spedita. Il link si trova:
   - nell'interfaccia http://127.0.0.1:4000, scheda **Authentication**: nella riga
     dell'utente o tra i dettagli compare il collegamento di verifica; oppure
   - nel **terminale 1**, dove gli emulatori stampano una riga con il link
     (cerca "oobCode" o "verify").
   Copia il link e aprilo in un browser: l'indirizzo e verificato.
3. **Accesso.** Torna nell'app e accedi con le stesse credenziali.
4. **Recupero password.** Esci, scegli "Password dimenticata", inserisci l'email: anche
   questo link compare nel terminale 1 o nella scheda Authentication. Aprilo, imposta
   una nuova password e riprova ad accedere.
5. **Uscita.** Usa il comando di uscita (logout) e verifica di tornare alla schermata
   di accesso.
6. **Il documento dell'utente.** Nell'interfaccia 4000 apri la scheda **Firestore**:
   nella collezione `utenti` trovi il documento `utenti/{uid}`, dove `{uid}` e
   l'identificativo mostrato anche nella scheda Authentication. Controlla i campi
   salvati.

Se un passaggio non funziona come descritto, i nomi esatti dei pulsanti possono
differire: l'obiettivo e provare l'intero ciclo registrazione, verifica, accesso,
recupero, uscita.

## 6. Lanciare i test

Test normali (non richiedono gli emulatori):

```bash
flutter analyze
flutter test
```

Test delle regole di sicurezza Firestore: servono gli emulatori, che
`emulators:exec` avvia da solo, esegue il comando e poi spegne. Chiudi prima il
terminale 1 per evitare conflitti di porte.

```bash
firebase emulators:exec --project demo-popi --only auth,firestore "flutter test test/regole"
```

## 7. Problemi frequenti

- **Porta occupata** (9099, 8080 o 4000): un altro programma, o una vecchia istanza
  degli emulatori, usa la porta. Chiudi l'altra istanza, oppure individua il processo
  (Linux/macOS: `lsof -i :8080`; Windows: `netstat -ano | findstr 8080`) e terminalo.
- **"Java not found" / emulatori che non partono**: installa il JDK 21 e controlla con
  `java -version`; riapri il terminale dopo l'installazione.
- **L'app su Android non raggiunge gli emulatori**: hai dimenticato
  `--dart-define=HOST_EMULATORI=10.0.2.2`; con `127.0.0.1` l'emulatore Android guarda
  se stesso. Sul telefono fisico servirebbe l'indirizzo IP del PC nella rete locale.
- **Errore sul traffico HTTP non cifrato** (cleartext not permitted): gli emulatori
  parlano in HTTP semplice, non HTTPS. Android lo blocca di default dalla versione 9:
  serve `android:usesCleartextTraffic="true"` nel manifest di debug
  (`android/app/src/debug/AndroidManifest.xml`). Su iOS, se compare un errore analogo,
  e la regola ATS da allentare solo in debug. Segnalalo al team, perche e una modifica
  da fare una volta sola nel progetto.
- **Licenze Android non accettate**: `flutter doctor --android-licenses` e rispondi `y`
  a tutte le domande.
- **Primo avvio lento**: la prima compilazione (soprattutto Android) e il download
  dei componenti possono richiedere diversi minuti. Le volte successive e molto piu
  veloce.
- **Dati spariti dopo il riavvio degli emulatori**: e normale, vedi il punto 3.
