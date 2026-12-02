> **Nota per Bruno (project-manager, 2026-12-02)**
>
> M1 è completata in `integrazione/M1`, in attesa del tuo merge. `integrazione/M1` contiene già
> tutti i branch del giro, nell'ordine consigliato per il merge:
>
> 1. `feature/m0-scheletro-accesso`
> 2. `design/P0.3-direzioni-visive`
> 3. `feature/P0.15-O3-ricontrollo-verifica`
> 4. `docs/P1.1-specifica-profilo`
> 5. `docs/affidabilita`
> 6. `feature/P1.2-profilo-backend`
> 7. `test/P1.3-profilo-regole`
> 8. `design/P1.4-profilo-schermate`
>
> Basta unire la PR di `integrazione/M1` dopo o al posto della prima PR; le PR dei singoli
> branch, se aperte, non vanno unite. Restano per te: il progetto `popi-dev` (P0.4), la prova su
> dispositivo, le tre conferme minori di `profilo.md` §10. Le decisioni prese in tua vece sono in
> `docs/DECISIONI.md`, marcate "In vece di Bruno".

# Consegne — M1 Profilo e posizione

Specifica: [profilo.md](../specifiche/profilo.md) · Modello dati: [modello-dati.md](../specifiche/modello-dati.md)

## Consegna — sviluppatore

**Passo:** P1.2 · **Branch:** `feature/P1.2-profilo-backend` (da `docs/P1.1-specifica-profilo`)
· nessun push né PR.

### File creati o modificati
- **Progetto:** `pubspec.yaml`/`pubspec.lock` (`firebase_storage`, `geolocator`, `geocoding`,
  `image_picker`, `image`), `firebase.json` (emulatore Storage 9199),
  `lib/services/inizializzazione_firebase.dart` (Storage sull'emulatore),
  `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`, `docs/DECISIONI.md` (6 righe).
- **Modelli:** `lib/models/costanti_profilo.dart`, `profilo.dart`, `zona.dart`,
  `bozza_profilo.dart` (`BozzaProfilo`, `DatiProfilo`), `errore_profilo.dart`
  (`ErroreProfilo`, `EccezioneProfilo`, `StatoOperazioneProfilo`), `errore_campo_profilo.dart`;
  modificati `stato_accesso.dart` (S4/S5), `documento_utente.dart` (`cittaManuale`),
  `versioni_consensi.dart` (`2026-12-profilo-provvisoria`).
- **Core:** `lib/core/geo/geohash.dart`, `lib/core/validazione/validatori_profilo.dart`,
  router (`percorsi.dart`, `reindirizzamento.dart`, `router_app.dart`).
- **Servizi:** `servizio_posizione.dart` + `geolocator_servizio_posizione.dart`,
  `servizio_geocodifica.dart` + `piattaforma_servizio_geocodifica.dart`, `servizio_zona.dart`,
  `servizio_foto.dart`, `repository_profili.dart` + `firebase_repository_profili.dart`.
- **Provider:** `servizi_provider.dart` (nuovi servizi, `orologioProvider`),
  `flusso_stato_accesso.dart`, `stato_accesso_provider.dart`, `profilo_provider.dart`,
  `operazione_profilo.dart`, `onboarding_provider.dart`, `zona_provider.dart`,
  `foto_provider.dart`, `modifica_profilo_provider.dart`.
- **Regole:** `firestore.rules`, `storage.rules`; script di prova `tool/prova_regole_profilo.py`.
- **Test (miei):** `test/core/geohash_test.dart`, `validatori_profilo_test.dart`,
  `reindirizzamento_profilo_test.dart`, `test/models/profilo_test.dart`,
  `test/services/servizio_zona_test.dart` (CP11, CP12, CP14, CP36), `servizio_foto_test.dart`
  (CP20), `firebase_repository_profili_test.dart`, `test/providers/profilo_provider_test.dart`,
  finti riutilizzabili `test/providers/finti_profilo.dart`.
- **Test adattati al nuovo stato S4** (interfaccia concordata dalla specifica §2):
  `test/models/stato_accesso_test.dart`, `test/models/documento_utente_test.dart`,
  `test/providers/flusso_stato_accesso_test.dart`, `test/providers/azioni_accesso_provider_test.dart`
  (attese su `profiloDaCompletare`, attese a tempo sostituite da `attendiFase`),
  `test/core/popi_app_test.dart` e **`test/schermate/aiuti_schermate.dart` (del tester)**: solo
  l'override `repositoryProfiliProvider` con `RepositoryProfiliFinto(profiloPerChiunque: true)`,
  così i flussi di M0 che arrivano a Home restano validi.
- **Segnaposto per il designer** (`// SEGNAPOSTO: da riscrivere dal designer (P1.4)`):
  `lib/features/profilo/screens/onboarding_screen.dart` (`OnboardingScreen`),
  `profilo_screen.dart` (`ProfiloScreen`), `modifica_profilo_screen.dart` (`ModificaProfiloScreen`).
- **Manuale:** capitolo "P1.2 — Profilo: backend" in `docs/MANUALE.md`.

### Struttura dati
- `profili/{uid}`: i 16 campi di profilo.md §5.5, nient'altro. Creato con un **batch** insieme a
  `utenti/{uid}.cittaManuale` (+ `aggiornatoIl`); date con `serverTimestamp()`;
  `identitaCambiataIl = creatoIl` alla creazione. Modifica: solo i campi cambiati + `aggiornatoIl`
  (+ `identitaCambiataIl` se cambiano nome, città, paese o geohash; + `utenti.cittaManuale` nello
  stesso batch se cambia la zona o la sua origine).
- Storage: `profili/{uid}/foto.jpg`, `image/jpeg`, 512 × 512, senza EXIF.
- Posizione: la lettura diventa subito geohash 6 (in memoria) → geohash 5 (salvato) e centro
  della cella 6 (solo verso il geocoder). Nessuna coordinata salvata o registrata.

### Contratti per il designer
Percorsi (`lib/core/router/percorsi.dart`): `Percorsi.onboarding` (S4), `Percorsi.profilo` e
`Percorsi.profiloModifica` (S5, rotta figlia: `context.push(Percorsi.profiloModifica)` torna a
Il mio profilo con indietro). Dopo "Completa il profilo" **non navigare**: il router porta a Home.
Dopo "Salva" la navigazione verso Il mio profilo è della schermata.

Provider (import `package:popi/providers/...`). Le azioni non lanciano mai eccezioni; un
secondo tocco durante l'operazione è ignorato (restituisce `false`/`null`):

| Provider | Tipo | Uso |
|---|---|---|
| `profiloUtenteProvider` | `StreamProvider<Profilo?>` | saluto in Home (`nomeVisualizzato`), Il mio profilo; `visibile == false` → banner "Il tuo profilo è nascosto" |
| `urlFotoProfiloProvider` | `FutureProvider.autoDispose.family<String?, ChiaveFoto>` | `ref.watch(urlFotoProfiloProvider((uid: uid, fotoAggiornataIl: p.fotoAggiornataIl)))`; `null` o errore → iniziale del nome; chiave cache `'$uid-$fotoAggiornataIl'` |
| `bozzaOnboardingProvider` | `NotifierProvider.autoDispose<BozzaOnboardingNotifier, BozzaProfilo>` | lettura: `erroreNome`, `erroreZona`, `erroreInteressi`, `erroreFigli`, `errorePresentazione` (`null` = passo valido), `quartiereDisponibile`, `quartiereDaSalvare`; metodi: `impostaNome`, `impostaFoto(Uint8List)`, `rimuoviFoto()`, `impostaZona(Zona)`, `impostaMostraQuartiere(bool)`, `alternaInteresse(codice) → bool` (`false` = undicesimo: "Puoi scegliere al massimo 10 interessi."), `impostaFigliNumero(int?)`, `alternaFascia(codice)`, `saltaFigli()`, `impostaPresentazione`, `svuota()` |
| `completamentoProfiloProvider` | `NotifierProvider.autoDispose<..., StatoOperazioneProfilo>` | `completa({bool senzaFoto = false}) → Future<bool>`; errore `caricamentoFotoFallito` → "Riprova" (`completa()`) e "Continua senza foto" (`completa(senzaFoto: true)`) |
| `letturaZonaProvider` | idem | `leggi() → Future<Zona?>` SOLO al tocco su "Usa la mia posizione"/"Aggiorna dalla posizione", dopo la spiegazione; `statoPermesso() → Future<PermessoPosizione>` (in Modifica: spiegazione se non `concesso`); `apriImpostazioniApp()` (negato per sempre e foto negate), `apriImpostazioniPosizione()` (localizzazione spenta) |
| `ricercaCittaProvider` | `NotifierProvider.autoDispose<RicercaCittaNotifier, StatoRicercaCitta>` | `aggiornaTesto(testo)` a ogni carattere (pausa 500 ms e minimo 2 caratteri interni); stato: `inCorso`, `risultati` (`List<Zona>`, mostrare `"${z.citta} (${z.provincia})"`), `errore`, `nessunRisultato`; `riprova()` |
| `sceltaFotoProvider` | idem `StatoOperazioneProfilo` | `scegli(SorgenteFoto.fotocamera / .galleria) → Future<Uint8List?>` (già 512 px senza EXIF: anteprima con `Image.memory`); `null` senza errore = annullato |
| `modificaProfiloProvider` | `NotifierProvider.autoDispose<ModificaProfiloNotifier, StatoModificaProfilo>` | stato: `caricato`, `originale`, `bozza`, `cittaManualeOriginale` ("dalla posizione"/"inserita a mano"), `identitaModificabile`, `identitaBloccataFinoA` ("Potrai cambiare nome e zona dopo il ..."), `cambiato` ("Vuoi uscire senza salvare?"), `puoSalvare`, `operazione`; stessi metodi della bozza + `impostaVisibile(bool)`, `salva() → Future<bool>`, `reimpostaErrore()` |

Codici di errore da tradurre nei testi di §6 (`lib/core/testi/`):
- `ErroreProfilo`: `permessoPosizioneNegato`, `permessoPosizioneNegatoPerSempre`,
  `localizzazioneSpenta`, `posizioneNonTrovata`, `cittaNonRiconosciuta`, `permessoFotoNegato`,
  `immagineNonValida`, `caricamentoFotoFallito`, `limiteCambioIdentita`, `scrittureRavvicinate`,
  `nessunaRete`, `sconosciuto`. Con i primi quattro: passare alla città a mano.
- `ErroreCampoProfilo`: `nomeTroppoCorto`, `nomeTroppoLungo`, `nomeNonAmmesso`,
  `presentazioneTroppoLunga`, `presentazioneNonAmmessa`, `interessiNessuno`, `interessiTroppi`,
  `interessiNonValidi`, `figliNonValidi`, `fasceNonValide`, `zonaNonValida`.
- Codici (non etichette): `CostantiProfilo.interessi` (20), `CostantiProfilo.fasceFigli` (6),
  limiti `nomeMassimo` (30), `presentazioneMassimo` (300), `interessiMassimo` (10).
- Validatori puri: `pulisciNome`, `validaNome`, `validaPresentazione`, `validaInteressi`,
  `validaFigliNumero`, `validaFasce`, `validaZona`, `lunghezza` (caratteri Unicode).
- `VersioniConsensi.informativa` è ora `2026-12-profilo-provvisoria`: il **testo**
  dell'informativa (§7.4) va aggiornato dal designer in `lib/core/testi/testi_legali.dart`.

### Indicazioni per il tester
- Finti: `test/providers/finti_profilo.dart` (`RepositoryProfiliFinto` con `prossimiErrori`,
  `attesa`, `chiamate`, `ultimaCreazione`, `ultimoAggiornamento`, `ultimaCittaManuale`;
  `ServizioPosizioneFinto` con `richiestePermesso`/`letture`; `ServizioGeocodificaFinto` con
  `puntiRicevuti`; `SelettoreImmaginiFinto`; `profiloCompleto(...)`). Per i test con l'app intera
  aggiungere `repositoryProfiliProvider.overrideWithValue(...)`: senza override il provider usa
  Firebase. Per i limiti di 10 s/24 ore: `orologioProvider.overrideWithValue(() => ...)`.
- Regole: `tool/prova_regole_profilo.py` copre RP1–RP39 (tranne RP24 = R1–R16, già in
  `test/regole/`), RS1–RS10, CP13, CP37, CP39 e la richiesta del PM su `affidabilita`. Da
  riportare in Dart in `test/regole/` (P1.3); `emulatore.dart` va esteso con `nullValue`,
  `arrayValue`, `geoPointValue`, la porta Storage 9199 e `--only auth,firestore,storage`.
  Trucco: token JWT non firmati con `email_verified` a scelta; amministratore `Bearer owner` per
  preparare profili con `aggiornatoIl`/`identitaCambiataIl` nel passato.
- Il bucket dell'emulatore Storage è `demo-popi.appspot.com`.
- CP18 da controllare sul manifest **finale** (con SDK Android: `build/app/intermediates/merged_manifests`).

### Richiesta del project-manager (affidabilità)
Rispettata: `profili.creatoIl` immutabile (`update` richiede `creatoIl` invariato, provato:
RP20); nessuna regola per `affidabilita/*` né per `utenti/{uid}/affidabilita/*` (negati,
provati via REST); su `profili` resta `hasOnly` + `hasAll` sui 16 campi (un campo
`affidabilita` è rifiutato, provato come caso RP10).

### Scelte fatte
- Filtro "solo Italia" in `ServizioZona` sopra l'interfaccia del geocoder (costante unica).
- Il "profilo assente" letto solo dalla cache non viene emesso; S4 solo dopo la risposta del server.
- Controlli preventivi dei limiti di 10 s e 24 ore in `ModificaProfiloNotifier` (messaggi
  giusti); le regole restano l'unica garanzia.
- "Rimuovi foto" e "Cambia foto" in Modifica si applicano con "Salva" (una sola scrittura).
- "Continua senza foto" dopo un caricamento riuscito prova a cancellare il file rimasto.
- Geocodifica diretta: il geocoder del sistema non è un completamento automatico; per ogni
  posizione trovata si fa una geocodifica inversa per avere comune, provincia e paese.

### Esito reale dei comandi (2026-12-02)
- `flutter analyze`: nessun problema.
- `flutter test`: 287 superati, 26 saltati (quelli di `test/regole` senza emulatori), 0 falliti.
- `flutter build web --no-web-resources-cdn`: riuscito.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "python3 -I tool/prova_regole_profilo.py"`:
  124 casi, 124 come atteso. `\p{L}` funziona nelle regole (nessun ripiego).
- `firebase emulators:exec ... "flutter test test/regole"`: 26 superati (R1–R16 e Auth invariati).

### Cosa non ho potuto verificare
- Permessi reali, geolocator e geocoder su Android/iOS (nessun SDK nel container): il formato
  di `subAdministrativeArea` (provincia) e i codici d'errore del geocoder sono da provare su
  dispositivo; anche HEIC → JPEG da `image_picker` su iOS.
- Manifest Android finale (CP18): i `tools:node="remove"` non sono stati compilati.
- Sul web `geocoding` non ha implementazione: la zona fallisce con `sconosciuto` (solo build).

### Richieste
- **Designer (P1.4):** riscrivere i tre segnaposto, saluto con nome e accesso a Il mio profilo
  in Home, testi di §6 per `ErroreProfilo`/`ErroreCampoProfilo`, etichette di interessi e fasce,
  testo dell'informativa `2026-12-profilo-provvisoria`.
- **Tester (P1.3):** test Dart delle regole RP/RS dallo script; controllare
  l'adattamento minimo fatto in `test/schermate/aiuti_schermate.dart`.
- **Bruno:** nessuna configurazione in console per ora (tutto su `demo-popi`); con `popi-dev`
  serviranno le regole Storage pubblicate e il bucket di Storage attivo.

## Consegna — tester (P1.3)

### Cosa è stato fatto
- `test/regole/regole_profilo.dart` (nuovo): porting in Dart dei casi di
  `tool/prova_regole_profilo.py` (RP1–RP39, RS1–RS10, CP5, CP13, CP22, CP37, CP39 e richiesta
  del PM su `affidabilita`), 123 test su Firestore e Storage via REST con token JWT non firmati
  e amministratore `owner` per la preparazione. Ogni test prepara i propri dati (indipendenti).
- `test/regole/emulatori_test.dart`: resta l'unico file d'ingresso (aggiunto il gruppo del profilo
  e `storage` nel comando). I test sono saltati se gli emulatori sono spenti (Storage: salto
  separato se la porta 9199 non risponde). `firebase.json` già aveva Storage: non toccato.
- `test/schermate/aiuti_schermate.dart`: controllato l'override
  `repositoryProfiliProvider -> RepositoryProfiliFinto(profiloPerChiunque: true)`: minimo e
  corretto, i flussi di M0 arrivano a Home senza toccare Firebase. Nessuna modifica necessaria.
- Servizi: già coperti con finti da `test/services/` e `test/providers/profilo_provider_test.dart`
  (P1.2); non ho aggiunto altri test dove le regole non arrivano.
- `tool/prova_regole_profilo.py` non cancellato (lo decide il PM); ora ridondante.

### Esito reale dei comandi
- `flutter analyze`: nessun problema.
- `flutter test` (senza emulatori): 302 superati, 149 saltati, 0 falliti.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`:
  149 superati, 0 falliti (R1–R16, Auth, RP/RS).

### Criteri
RP1–RP39 e RS1–RS10 verificabili sull'emulatore: tutti superati. Nessun buco di sicurezza o
privacy trovato; nessun nuovo bug in `docs/BUG.md`.
Non verificati qui: CP18 (manifest finale), permessi/geocoder su dispositivo (vedi sezione sviluppatore).
## Consegna — designer

**Passo:** P1.4 · **Branch:** `design/P1.4-profilo-schermate` (da `integrazione/M1`) · nessun push né PR.

### File creati o modificati
- `lib/core/testi/testi_profilo.dart` (testi, etichette interessi/fasce, `perCampo`, `perErrore`);
  `testi_legali.dart` (informativa aggiornata, provvisoria, §7.4).
- Schermate riscritte: `onboarding_screen.dart`, `profilo_screen.dart`, `modifica_profilo_screen.dart`.
- Widget (`lib/features/profilo/widgets/`): `avatar_profilo`, `scheda_profilo`, `selettore_foto`,
  `campi_testo_profilo`, `selettori_scelta`, `ricerca_citta`, `passo_zona`.
- Home: saluto con nome e pulsante "Il mio profilo".
- `docs/MANUALE.md` (capitolo P1.4), `docs/design/screenshot-profilo.png` (chiaro, 360 px @2x).

### Scelte di design
- Stessi componenti di M0 (`PulsanteConIndicatore`, `MessaggioAuth`): coerenza con il tema Focolare.
- Interessi e fasce come chip selezionabili; numero figli come chip 0–10.
- Foto facoltativa: cerchio con iniziale; foglio dal basso con fotocamera/galleria.
- Zona: solo città e quartiere, mai coordinate. In Modifica la zona si cambia in una pagina dedicata.
- "Come crescere" (affidabilità) **non realizzata**: `docs/specifiche/affidabilita.md` non esiste in `integrazione/M1`.

### Dati finti
Nessuno nel codice. Gli screenshot usavano provider finti in un entry point temporaneo (cancellato).

### Richieste
- Tester: chiavi dei widget (`onboarding_avanti`, `zona_usa_posizione`, `modifica_salva`, `modifica_visibile`, `home_profilo`, ...).
- Da provare su dispositivo: permessi reali, foto da fotocamera/galleria, `Image.network` della foto salvata.

### Esito (2026-12-02)
analyze pulito; test tutti superati; build web riuscita; nessun overflow a 360x640 con testo 130%, chiaro e scuro (test temporaneo, rimosso).

### Aggiunta: scheda "Come crescere" (affidabilita.md §6.3, M1)
- `lib/features/profilo/widgets/scheda_come_crescere.dart`, inserita in "Il mio profilo"; testi in `TestiCrescere` (`testi_profilo.dart`).
- Solo presentazione: giorni da `creatoIl` e completezza (foto, presentazione, figli; ne bastano 2) dal `Profilo` esistente. Nessun livello mostrato agli altri.
- Test: `test/schermate/scheda_come_crescere_test.dart`. Tester: provare profilo di 14+ giorni con 2 elementi (livello "Nuovo" sparisce), tema scuro, testo 130%.
- Richiesta allo sviluppatore (M2): funzione pura del livello, così la scheda smette di duplicare le soglie.

## Consegna — tester (P1.5)

Branch `integrazione/M1`. Metodo: W = widget/flusso con servizi finti, E = emulatori Auth/Firestore/Storage, C = controllo del codice.

### Test aggiunti
- `test/flussi/flussi_profilo_test.dart` (35): onboarding completo (posizione, città a mano, foto, figli), errori di rete, doppio tocco, timeout di 10 s, Il mio profilo, Modifica (interruttore visibilità, limite 24 h, zona, foto), scheda "Come crescere" (20 giorni con 2 elementi; chiaro, scuro, 130%).
- `test/schermate/layout_profilo_test.dart` (90, di cui 12 saltati per BUG-002): 15 schermate/stati x 100/130/200% x chiaro/scuro a 360x640.
- `test/flussi/controlli_codice_profilo_test.dart` (9): CP18, CP19, CP24, CP32, CP33, CP43 e privacy.
- `test/schermate/aiuti_profilo.dart`: ambiente di prova e passi comuni.

### Tabella dei criteri
| CP | Esito | Test |
|---|---|---|
| 1 | superato | flussi_profilo (CP1) + reindirizzamento_profilo_test |
| 2 | superato | flussi_profilo (CP2, CP5) + validatori_profilo_test |
| 3 | superato | flussi_profilo (CP3) |
| 4 | superato | flussi_profilo (CP5/CP4: figli e presentazione saltati) |
| 5 | superato | flussi_profilo (W); regole_profilo (E) |
| 6 | superato | flussi_profilo (CP6) |
| 7 | superato | flussi_profilo (CP7) |
| 8 | superato | flussi_profilo (CP8) + flusso_stato_accesso_test |
| 9 | superato | flussi_profilo (CP9, due test) |
| 10 | superato | flussi_profilo (CP5/CP10) + profilo_provider_test |
| 11 | superato | servizio_zona_test, geohash_test |
| 12 | superato | servizio_zona_test |
| 13 | superato | regole_profilo (E); flussi_profilo (nessun double né chiavi di posizione) |
| 14 | superato | flussi_profilo (negato per sempre, servizi spenti, tempo scaduto, negato) + servizio_zona_test |
| 15 | superato | flussi_profilo (CP15) + regole_profilo |
| 16 | superato | flussi_profilo (CP16) |
| 17 | superato | flussi_profilo (CP5 e CP17) |
| 18 | superato sul sorgente; manifest finale non verificabile qui (SDK Android assente) | controlli_codice_profilo |
| 19 | superato | controlli_codice_profilo (+ revisione dei `developer.log`) |
| 20 | superato | servizio_foto_test |
| 21 | superato | regole_profilo (E, Storage); flussi_profilo (W: file caricato e data) |
| 22 | superato | flussi_profilo (CP22) + regole_profilo |
| 23 | superato | flussi_profilo (foto fallita -> senza foto) |
| 24 | superato | flussi_profilo (CP5) + controlli_codice_profilo |
| 25 | superato | flussi_profilo (CP25) + firebase_repository_profili_test |
| 26 | superato | flussi_profilo (CP26) |
| 27 | superato | flussi_profilo (CP27) + regole_profilo |
| 28 | superato | flussi_profilo (CP28) |
| 29 | superato | flussi_profilo (due test) |
| 30 | superato | regole_profilo (RP1-RP39) |
| 31 | superato | regole_profilo (RS1-RS10) |
| 32 | superato | controlli_codice_profilo |
| 33 | superato | controlli_codice_profilo |
| 34 | superato | analyze, test e `flutter build web` riusciti |
| 35 | superato (BUG-002 verificato dopo la correzione del designer) | layout_profilo_test (90/90) |
| 36 | superato | flussi_profilo (CP15/CP36) + servizio_zona_test |
| 37 | superato | regole_profilo (E) |
| 38 | superato | flussi_profilo (CP38) + regole_profilo |
| 39 | superato | regole_profilo (E) |
| 40 | superato | regole_profilo (E) |
| 41 | superato | flussi_profilo (nome e presentazione) + validatori_profilo_test |
| 42 | superato | flussi_profilo (due test) + regole_profilo |
| 43 | superato | flussi_profilo + controlli_codice_profilo |

Conteggio: 42 superati, 0 falliti (CP35 aggiornato dopo BUG-002), 1 parziale non verificabile qui (CP18, solo il manifest finale).
Scheda "Come crescere": logica corretta (20 giorni con 2 elementi = nessun livello "Nuovo"; con 1 elemento o 3 giorni resta "Nuovo"), solo per il proprietario; il solo difetto è l'overflow di BUG-002.

### Regressione M0 e sicurezza
CA1-CA28 e R1-R16 restano verdi (suite completa). Nessun buco di sicurezza o privacy trovato: nessuna coordinata nei dati scritti, nessuna schermata che mostri geohash, regole RP/RS tutte superate.

### Bug
BUG-002 (Media, designer): overflow nella scheda "Come crescere". BUG-003 (Bassa, designer): la snackbar copre "Modifica profilo".

### Esito reale dei comandi
- `flutter analyze`: nessun problema.
- `flutter test`: 425 superati, 161 saltati (12 per BUG-002, il resto sono i test delle regole senza emulatori), 0 falliti.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`: 149 superati, 0 falliti.
- `flutter build web --no-web-resources-cdn`: riuscito.

### Non verificabile qui
Permessi reali, geocoder e foto su dispositivo; manifest Android finale (CP18); font reale (i test usano il font di prova, più largo).

## Chiusura M1 — project-manager

**Passo:** P1.6 (2026-12-02), su `integrazione/M1`, nessun push né PR.

### Esito
- **Stato:** M1 completata in integrazione, in attesa di merge da parte di Bruno. Passi P1.1–P1.5 fatti.
- **Criteri di `profilo.md` e della roadmap M1:** il tester riporta CP1–CP43 con 42 superati e 1
  non verificabile qui (CP18, manifest Android finale); 0 falliti. BUG-001, BUG-002 e BUG-003
  sono Verificati; non risultano bug aperti. Nessun bug Bloccante o Alto aperto.
- **Verifica del project-manager:** il branch è pulito; tutti gli otto branch del giro sono
  contenuti in `integrazione/M1`; non ci sono segreti (solo il progetto demo dell'emulatore).
  Nel mio ambiente l'SDK Flutter non è installato: non ho rieseguito `flutter test`, quindi
  l'esito dei test è quello riportato dal tester (sezione "Consegna — tester (P1.5)").
- **Non verificato:** CP18 (manifest finale); permessi di posizione, geocoder e foto su
  dispositivo; font reale (i test usano il font di prova, più largo). Sono dichiarati in
  `docs/ROADMAP.md`, M1 "Stato", e restano aperti.
- **Eccezione al prerequisito:** P1.6 è fatta in integrazione con P0.16 ancora aperto (il piano
  lo richiederebbe). La scelta è registrata in `docs/DECISIONI.md` (in vece di Bruno).

### Prossimi passi
- **project-manager:** P1.7, specifica `docs/specifiche/papa-vicini.md` (M2), con i criteri M2
  della roadmap. Prerequisito P1.1 soddisfatto.
- **sviluppatore:** P1.3-R1 (rimuovere `tool/prova_regole_profilo.py`, ridondante dopo
  `test/regole/regole_profilo.dart`; aggiornare i riferimenti in `docs/MANUALE.md`). In M2:
  P1.4-R1 (funzione pura del livello di affidabilità, richiesta dal designer) e AFF.2.
- **designer:** nessuna richiesta aperta per M1. In M2, AFF.3 dopo AFF.2.
- **tester:** P0.15-R1 e la prova su dispositivo di M1 appena è disponibile un dispositivo;
  CP18 sul manifest finale.
- **Bruno:** unire la PR di `integrazione/M1`; P0.4 (`popi-dev`); conferma del tema A dopo il
  merge; le tre conferme minori di `profilo.md` §10 (foto facoltativa, limite 24 ore, profilo
  nascosto e contatti).
