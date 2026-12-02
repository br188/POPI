# Consegne — M2 Papà vicini

Specifica: [papa-vicini.md](../specifiche/papa-vicini.md) · Affidabilità:
[affidabilita.md](../specifiche/affidabilita.md) · Manuale: capitolo "P2.1 — Papà vicini: backend"

## Consegna — sviluppatore

Passo **P2.1**, branch `feature/P2.1-vicini-backend` (da `docs/P1.7-specifica-papa-vicini` +
`main`). Nessun push né PR: li apre chi coordina.

### File creati o modificati
- **Funzioni pure:** `lib/core/geo/vicinanza.dart` (fasce, distanza tra centri, celle per
  raggio, piano delle query), `lib/models/affidabilita.dart` (`livelloAffidabilita`).
- **Costanti:** `lib/models/costanti_vicini.dart` (`CostantiVicini`, `CostantiAffidabilita`).
- **Modelli:** `lib/models/papa_vicino.dart`, `lib/models/filtri_vicini.dart`;
  `lib/models/documento_utente.dart` (+ `raggioKm`); `lib/models/versioni_consensi.dart`
  (informativa `2026-12-vicini-provvisoria`).
- **Servizi:** `lib/services/repository_vicini.dart` (interfaccia),
  `lib/services/firestore_repository_vicini.dart`.
- **Provider:** `lib/providers/vicini_provider.dart`; `repositoryViciniProvider` in
  `lib/providers/servizi_provider.dart`.
- **Router:** `lib/core/router/percorsi.dart`: solo le costanti `papa`, `papaDi(uid)`,
  `affidabilita` (le GoRoute sono del designer).
- **Regole:** `firestore.rules` (RV1–RV15, RP23 aggiornata). `firestore.indexes.json` invariato
  (nessun indice composto necessario, da confermare sul progetto reale: CV31).
- **Strumenti:** `tool/dati_prova_vicini.dart` (nuovo); `tool/prova_regole_profilo.py` rimosso
  (P1.3-R1).
- **Scheda del designer toccata (dichiarato):** `lib/features/profilo/widgets/scheda_come_crescere.dart`,
  solo le chiamate: `giorniDiProfilo`, `haPresentazione`, `haFigliIndicati`,
  `elementiCompletezza`, `livelloAffidabilita`. Nessuna soglia nel widget. Effetto visibile: i
  figli contano anche se sono indicate solo le fasce d'età (come da affidabilita.md §3.1).
- **Test miei:** `test/core/vicinanza_test.dart`, `test/models/vicini_modelli_test.dart`,
  `test/providers/vicini_provider_test.dart`, finto `test/providers/finti_vicini.dart`.
- **Test del tester adattati a cambi concordati nella specifica:** `test/regole/regole_profilo.dart`
  (le query hanno `limit: 20`; nel caso RP23 `raggioKm: 5` → `raggioKm: 7`, ancora negato),
  `test/models/documento_utente_test.dart` e `test/flussi/controlli_codice_profilo_test.dart`
  (CP33: nuova versione dell'informativa).

### Struttura dati
- `profili/{uid}`: **nessun campo nuovo** (RV15).
- `utenti/{uid}.raggioKm`: int facoltativo, solo `5`, `10`, `25`; scritto con
  `aggiornatoIl == request.time`. Assente o non ammesso → 10.
- Query vicini: `completo == true`, `visibile == true`, `sospeso == false`,
  `geohash in [≤ 24 celle della stessa fascia]`, `orderBy __name__`, `limit 20`, `startAfter`.

### Contratti per il designer (P2.3)
Tutti in `lib/providers/vicini_provider.dart`, tipi in `lib/models/` e `lib/core/geo/vicinanza.dart`.

| Provider | Tipo | Uso |
|---|---|---|
| `elencoViciniProvider` | `NotifierProvider<ElencoViciniNotifier, StatoElencoVicini>` | Home |
| `raggioViciniProvider` | `NotifierProvider<RaggioViciniNotifier, int>` | selettore 5/10/25 |
| `filtriViciniProvider` | `NotifierProvider<FiltriViciniNotifier, FiltriVicini>` | foglio filtri e chip |
| `uidEsclusiProvider` | `Provider<Set<String>>` | (interno; aggancio M3) |
| `schedaPapaProvider(uid)` | `FutureProvider.autoDispose.family<PapaVicino?, String>` | `/papa/:uid` |

Metodi:
- `ElencoViciniNotifier`: `Future<void> caricaAltri()`, `Future<void> riprova()`,
  `void ricomincia()` (trascinamento), `void rimuovi(String uid)`.
- `RaggioViciniNotifier`: `Future<void> imposta(int km)` (solo 5, 10, 25; altrimenti `ArgumentError`).
- `FiltriViciniNotifier`: `invertiFascia(codice)`, `invertiInteresse(codice)`,
  `impostaFasce(codici)`, `impostaInteressi(codici)`, `selezionaMieiInteressi()`, `azzera()`.

`StatoElencoVicini` → stati di §9:

| Stato di §9 | Condizione |
|---|---|
| Scheletri (primo caricamento) | `caricamentoIniziale` |
| Indicatore in coda | `caricandoAltri` |
| Sezioni dell'elenco | `sezioni` (`Map<FasciaDistanza, List<PapaVicino>>`, solo non vuote, in ordine) oppure `papa` |
| Carica altri (tetto di 100 letture) | `serveCaricaAltri` → tocco su `caricaAltri()` |
| Caricamento allo scorrimento | a ~5 schede dalla fine, se `!finito && !serveCaricaAltri && !caricandoAltri` → `caricaAltri()` |
| Vuoto senza filtri | `vuotoSenzaFiltri` (+ "Cerca entro 25 km" se `puoAllargare`, con `raggioKm` nel testo) |
| Vuoto con filtri | `vuotoConFiltri` ("Azzera filtri" → `filtriViciniProvider.notifier.azzera()`) |
| Nessuna rete / errore generico a schermo intero | `erroreSchermoIntero` con `errore` = `nessunaRete` o `sconosciuto`; "Riprova" → `riprova()` |
| Errore in coda | `erroreInCoda` → "Riprova" → `riprova()` |
| Banner offline | `daCache` |
| Banner profilo nascosto | `profiloNascosto` |

`PapaVicino`: `uid` (chiave della scheda e del percorso, non mostrarlo), `profilo` (con
`geohash` **vuoto**), `fascia` (`FasciaDistanza?`: mai `null` nell'elenco; nella scheda `null` =
oltre 25 km, non mostrare distanza), `livello(ora)` → `LivelloAffidabilita.nuovo|attivo`
(passare `ref.read(orologioProvider)()`), `interessiInComune(mieiInteressi)`.

`FiltriVicini`: `fasceFigli`, `interessi`, `numeroAttivi` (numero sul pulsante), `attivi`.

`schedaPapaProvider(uid)`: `AsyncData(null)` → "Questo profilo non è più disponibile." (il papà
sparisce anche dall'elenco); `AsyncError(EccezioneProfilo)` → errore con "Riprova" =
`ref.invalidate(schedaPapaProvider(uid))`; il proprio uid va reindirizzato a `/profilo` dal
router **prima** del provider (che per il proprio uid restituisce `null`).

Da fare dal designer: GoRoute `Percorsi.papa` e `Percorsi.affidabilita` (con il reindirizzamento
del proprio uid), testi delle fasce e degli stati, **testo dell'informativa con le frasi di §8.4**
(la versione è già cambiata: finché il testo non c'è, gli utenti riaccettano il testo di M1),
chip con `livelloAffidabilita`. Nessuna schermata deve importare `geolocator` né il geocoder (CV11).

### Indicazioni per il tester (P2.2)
- Finto: `RepositoryViciniFinto` in `test/providers/finti_vicini.dart` (dati §12.1 con
  `aggiungiDatiDiProva()`, registro `query`, `letture`, `raggiSalvati`, errori con
  `prossimoErrore`, `daCache`, `attesa` per le risposte superate).
- Dati nell'emulatore: `dart run tool/dati_prova_vicini.dart [--molti]` con gli emulatori
  accesi; utente `cercatore@prova.it` / `Password1`, profili `prova-P0`…`prova-F4`,
  `prova-M00`…`prova-M44` con `--molti`.
- **RV2 va scritta con 24 celle**, non 30 (vedi sotto). Con 30 celle Firestore risponde HTTP 400
  (`INVALID_ARGUMENT`), non 403: non è un rifiuto delle regole.
- Query REST di esempio: tre `EQUAL`, `geohash IN`, `orderBy __name__`, `limit`; il cursore
  `startAt {values:[{referenceValue: …/profili/<uid>}], before: false}` equivale a `startAfter`.

### Scelte fatte
- **24 celle per query invece di 30** (deviazione dalla specifica §4.3, §4.5, RV2): misurata
  sull'emulatore, vedi il manuale §3. Conseguenze: 7 query minime a 25 km (non 6); CV5 resta
  vero (≤ 30).
- `PapaVicino` toglie il geohash dal profilo: privacy per costruzione (§10.1).
- Il raggio è letto da `utenti/{uid}` e l'elenco aspetta quel documento prima della prima query
  (niente ricerca a 10 km subito superata).
- Offline senza nulla in cache: `get()` di Firestore restituisce una pagina vuota dalla cache
  invece di un errore; se tutta la ricerca viene dalla cache e non ha risultati, lo stato è
  `nessunaRete`.
- `schedaPapaProvider` senza nuovi tentativi automatici di Riverpod (`retry: null`).
- `raggioKm` si salva con un `update` (il documento `utenti` esiste sempre in S5).

### Esito reale dei comandi (2026-12-02)
- `flutter analyze`: nessun problema.
- `flutter test`: 506 superati, 149 saltati (sono i test dell'emulatore, eseguiti a parte).
- `flutter build web --no-web-resources-cdn`: riuscito.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`:
  149 superati (R1–R16, RP/RS con RP6 e RP23 adattati, Auth).
- RV1–RV15 sull'emulatore con uno script REST temporaneo (fuori dal repository, per non
  duplicare i test di P2.2): 37/37 casi come atteso, compresi RV7 sui risultati, i 7 valori di
  RV12, RV15 su create e update, la paginazione con cursore su 45 profili (45 letti, 45 distinti)
  e la query da 30 celle rifiutata con HTTP 400.
- `dart run tool/dati_prova_vicini.dart --molti` due volte di seguito: 60 profili, idempotente.

### Cosa non ho potuto verificare
- Il repository Firestore con l'SDK Flutter (`cloud_firestore`) non gira in `flutter test`: la
  forma della query è provata via REST sull'emulatore e la logica con il finto. Va provato
  nell'app collegata all'emulatore (designer/tester) e sul progetto reale.
- CV31 (indici sul progetto reale) e il limite di 100 filtri sul progetto reale (atteso uguale).

### Richieste
- **project-manager:** aggiornare papa-vicini.md §4.3 (gruppi da 24), §4.5 (7 query a 25 km),
  §8.3 (`celleMassimePerQuery = 24`), RV2 (24 celle) e CV5; registrare la scelta in DECISIONI.
- **designer:** vedi "Da fare dal designer" sopra; nella scheda "Come crescere" ho toccato solo
  le chiamate alle funzioni.
- **tester:** RV1–RV15 in `test/regole/` con RV2 a 24 celle; i tre test adattati sono elencati
  sopra.

## Consegna — tester (P2.2)

Branch `test/P2.2-vicini-regole` da `integrazione/M2`. Nessun push né PR.

### Test aggiunti
- `test/regole/regole_profilo.dart` (+ gruppo in `test/regole/emulatori_test.dart`):
  `definisciRegoleVicini`, 52 casi sull'emulatore. RV1–RV15 con limite reale **24 celle**
  (RV2 con 24 consentito; RV2b con 25 e RV2c con 117 celle rifiutate), query senza uno dei tre
  filtri, non verificato e non autenticato, `limit` 51/1000/assente negati e 1/50 consentiti,
  esclusione di nascosto/sospeso/incompleto sui dati di §12.1 (RV7 e RV7b su tutto il piano a
  25 km: trovati solo P0–P6), paginazione con `startAt` senza duplicati né perdite, risultati
  senza posizione/email/`raggioKm`, `utenti/A` non leggibile da B né elencabile, `raggioKm`
  5/10/25 ok e 2/7/50/0/-5/"10"/10.5/10.0/100 negati, senza `request.time` negato, su
  `utenti/B` negato, `posizione`/`geohash6` su profili negati.
- Funzioni pure (`vicinanza`, `livelloAffidabilita`): già coperte dallo sviluppatore
  (`test/core/vicinanza_test.dart`: 5/17/117 celle, fasce, piano 5-12-24-24-24-24-4;
  `test/models/vicini_modelli_test.dart`); riletti, nessuna aggiunta necessaria.
- Modifiche dello sviluppatore ai miei test (limit 20, RP23 con `raggioKm: 7`, CP33,
  `documento_utente_test.dart`): coerenti con la specifica, tutti verdi.

### Esito
- `flutter analyze`: nessun problema. `flutter test`: 507 superati, 196 saltati (emulatori
  spenti), 0 falliti.
- `firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`:
  197 test, tutti superati.
- Bug aperti: nessuno nuovo (nessun buco di privacy o sicurezza trovato). Nota alla
  specifica: RV2 dice 30 celle, il limite reale è 24 (correzione in corso del PM).
## Consegna — designer

Passo **P2.3**, branch `design/P2.3-vicini-schermate` (da `integrazione/M2`). Nessun push né PR.

### File creati o modificati
- **Testi:** `lib/core/testi/testi_vicini.dart` (nuovo); `lib/core/testi/testi_legali.dart` (informativa con le
  frasi di §8.4, versione `2026-12-vicini-provvisoria`).
- **Schermate:** `lib/features/home/screens/home_screen.dart` (ora l'elenco),
  `lib/features/vicini/screens/scheda_papa_screen.dart`, `affidabilita_screen.dart`.
- **Widget:** `lib/features/vicini/widgets/` (chip livello, etichetta interesse, avatar, scheda, selettore
  raggio, barra e foglio filtri, riga privacy e foglio distanze, stati, intestazione, elenco).
- **Router:** `router_app.dart` (GoRoute `papa` con redirect del proprio uid a `/profilo`, `affidabilita`);
  `reindirizzamento.dart` (`/affidabilita` e `/papa/<uid>` consentiti con profilo completo).
- **Profilo:** `profilo_screen.dart`: aggiunto "Esci" con conferma (stessi tasti `home_esci*` di prima).
- **Docs:** `docs/MANUALE.md` (capitolo P2.3), `docs/design/screenshot-vicini.png`.

### Scelte di design
- Struttura del prototipo approvato; dove la specifica differisce vince la specifica: il chip livello apre la
  **pagina** `/affidabilita` (non un foglio); la zona in intestazione apre Modifica profilo.
- Interessi in comune: colore, spunta e grassetto (non solo colore); "Nuovo" contorno neutro, "Attivo" tinta
  e spunta.
- Il foglio informativo del primo accesso (§3.4, facoltativo) non c'è: basta la riga fissa sulla privacy.
- "Esci" spostato in Il mio profilo (la Home non è più un segnaposto).
- Nessun dato finto nel codice di produzione: tutto collegato ai provider di P2.1.

### Verifica (2026-12-02)
- `flutter analyze`: nessun problema. `flutter build web --no-web-resources-cdn`: riuscito.
- Overflow: provati con un test temporaneo (cancellato) a 360×640, testo 130%, chiaro e scuro: elenco,
  scheletri, vuoto, errore, foglio filtri, scheda (con e senza fasce) e affidabilità, nessuna eccezione.
- `flutter test`: **69 test falliscono**, tutti per lo stesso motivo (test del tester, non modificati):
  arrivando a `/home` l'app legge `repositoryViciniProvider` (Firebase non inizializzato) e, per alcuni, cerca
  `home_esci` in Home.

### Richieste
- **tester:** nei test che arrivano a Home aggiungere
  `repositoryViciniProvider.overrideWithValue(RepositoryViciniFinto())` (provato su `popi_app_test.dart`: verde);
  nei test di uscita (`flussi_accesso_test.dart`, CA14) aprire prima "Il mio profilo" (`home_profilo`) e poi
  toccare `home_esci`.
- **sviluppatore:** `ElencoViciniNotifier._carica` lascia sfuggire un errore non `EccezioneProfilo` (es. repository
  non disponibile): meglio intercettarlo e portarlo in `errore = sconosciuto`.

## Consegna — tester (P2.4)

Branch `integrazione/M2`. Nessun push né PR. Esiti reali: `flutter analyze` pulito; `flutter test`
654 verdi, 0 falliti (199 saltati: sono i test sugli emulatori, che si saltano senza emulatore);
`firebase emulators:exec --project demo-popi --only auth,firestore,storage "flutter test test/regole"`
197 verdi (regole R1–R16, RP/RS, RV1–RV15, Auth). Regressione M0 (CA1–CA28) e M1 (CP1–CP43): verde.

**Sistemati i test rossi (69):** `repositoryViciniProvider` sostituito con il finto negli aiuti comuni
(`aiuti_schermate.dart`, `aiuti_profilo.dart` con `AmbienteProfilo.vicini`, `popi_app_test.dart`);
CA14: prima `home_profilo`, poi `home_esci`; "Annulla" ora resta su Il mio profilo; CP5 non cerca più
il nome in Home (BUG-006). Nessuna modifica al codice dell'app.

**Test aggiunti:** `test/schermate/vicini_test.dart` (31 widget test), `test/schermate/layout_vicini_test.dart`
(108 casi: 18 schermate x 100/130/200% x chiaro/scuro, 360x640), `test/flussi/controlli_codice_vicini_test.dart`
(7 controlli sul codice).

| CV | Esito | Test |
|---|---|---|
| CV1, CV2 | superato | `test/core/vicinanza_test.dart` |
| CV3 (E+W) | superato | `vicini_test.dart` (5/10/25 km), `vicini_provider_test.dart`, emulatore RV7/RV7b |
| CV4 | superato | `vicini_test.dart` (ordine e sezioni non vuote) |
| CV5 | superato | `vicini_provider_test.dart`, `vicinanza_test.dart`, RV2/RV5/RV6 |
| CV6 (E) | superato | emulatore "Paginazione" (RV), `vicini_provider_test.dart` (45 profili) |
| CV7 | superato | `vicini_test.dart`, `vicini_provider_test.dart` |
| CV8 (E) | superato | emulatore, regola sul `raggioKm` (RV) |
| CV9 | superato | `controlli_codice_vicini_test.dart`, `vicini_test.dart` (scansione dei testi) |
| CV10 | superato (parziale) | stessa sezione di fascia per P0 e P1, nessun testo che li distingua (`vicini_test.dart`) |
| CV11 | superato | `controlli_codice_vicini_test.dart` |
| CV12 | superato | `vicini_test.dart` |
| CV13 | superato | `vicini_modelli_test.dart` |
| CV14 | superato | `vicini_test.dart` (numero, chip, Azzera, rimozione chip, "I miei interessi") |
| CV15, CV16 | superato | `vicini_test.dart`, `vicini_provider_test.dart` |
| CV17 | superato | `vicini_test.dart` (nessuna scrittura) |
| CV18 | superato | `vicini_test.dart`, `vicini_provider_test.dart` |
| CV19 (E) | superato | emulatore RV7 |
| CV20 | superato | `vicini_provider_test.dart`, `vicini_modelli_test.dart` |
| CV21 | superato | `vicini_test.dart`, `controlli_codice_vicini_test.dart` (nessun campo privato) |
| CV22 | superato | `vicini_test.dart`, `vicini_provider_test.dart` |
| CV23 | superato | `vicini_test.dart` (proprio uid e uid inesistente) |
| CV24 | superato | `vicini_test.dart` (raggio e filtri dopo Indietro); posizione di scorrimento non provata |
| CV25 | superato | `vicini_modelli_test.dart`, `controlli_codice_vicini_test.dart` |
| CV26 | superato | `vicini_test.dart`: chip informativo nell'elenco (il tocco apre la scheda); nella scheda il tocco apre `/affidabilita` (BUG-005 chiuso, specifica corretta) |
| CV27 | superato | `controlli_codice_vicini_test.dart`, `vicini_test.dart` |
| CV28 | superato | `layout_vicini_test.dart`: tutti gli stati senza overflow a 360x640, testo 100/130/200%, chiaro e scuro (BUG-004 verificato) |
| CV29 | superato | emulatore: RV1–RV15, RP1–RP39, R1–R16 |
| CV30 | superato | `controlli_codice_vicini_test.dart` (un solo log, solo tipo di errore) |
| CV31 | non verificabile qui | serve il progetto Firebase reale |
| CV32 | superato | `controlli_codice_vicini_test.dart` |

**Bug aperti:** nessun Alto né Bloccante; nessun buco di privacy trovato. Bassa: BUG-004 (overflow a 200%
nella scheda non disponibile, designer), BUG-005 (chip dell'elenco non apre `/affidabilita`, designer o
project-manager), BUG-006 (nome non più in Home, designer). Limiti: i test di layout usano il font di prova
dei test; scorrimento infinito reale e posizione di scorrimento (CV24) non provati su dispositivo.

## Chiusura M2 — project-manager

Branch `integrazione/M2` (P2.5). Nessun push né PR.

**Verifica del branch (2026-12-02):** albero di lavoro pulito prima delle modifiche di P2.5;
`flutter analyze` senza problemi; `flutter test` 656 verdi, 0 falliti (197 saltati: sono i test
sugli emulatori); `firebase emulators:exec --project demo-popi --only auth,firestore,storage
"flutter test test/regole"` 197 verdi. Il conteggio 654 della consegna del tester è precedente al
commit 715198b (CV18): ora sono 656.

**Esito CV (tabella del tester, con la correzione di CV26):**
- CV26 da "parziale" a **superato**: la specifica è corretta (papa-vicini.md §3.1, §7, §12.3, §14)
  e il chip dell'elenco è informativo, come deciso in vece di Bruno (DECISIONI).
- **31 CV su 32 superati.** CV31 (indici sul progetto reale) **non verificabile** qui: da provare su
  `popi-dev` (P2.4-R2), dopo P0.4 e P0.14.
- BUG-004 e BUG-006: Verificati (dal tester). BUG-005: corretto nella specifica; lo stato
  "Chiuso (specifica corretta)" in `docs/BUG.md` lo imposta il tester (file suo, P2.4-R1), e il test
  CV26 con `skip` va riattivato dallo stesso tester.
- Nessun bug Alto o Bloccante aperto.

**Passi di M2 in backlog:** P2.1–P2.5 Fatto (integrazione/M2, in attesa di merge).

**Nota per Bruno**
1. Unire la PR di `integrazione/M2` verso `main` (la PR non è ancora aperta: non ho fatto push). Il
   branch contiene già i commit di M2 e le correzioni dei bug; non servono PR per i singoli passi.
2. Decisione presa in vece sua (da rivedere al rientro): chip Nuovo/Attivo non toccabile
   nell'elenco; la spiegazione si apre dalla scheda del papà (DECISIONI, papa-vicini.md §14, punto 11).
3. Restano da fare: la prova su dispositivo di M2 (a 360 dp, con lettore di schermo, scorrimento e
   posizione, P2.5-R1, serve lui per il dispositivo) e CV31 su `popi-dev` (bloccato da P0.4 e P0.14).
4. M1 e M2 non sono ancora su `main`: P2.6 e M3 partono da `integrazione/M2` solo come branch
   impilato autorizzato dal project-manager (PIANO-SVILUPPO §1.3), non prima del merge.

**Prossimi passi**
- **project-manager:** P2.6, specifiche `contatti.md` e `sicurezza.md` per M3 (modello opus), con
  l'esclusione dei bloccati dall'elenco (papa-vicini.md §6.4).
- **tester:** P2.4-R1 (test CV26 riattivato e BUG-005 chiuso in BUG.md, priorità Bassa); P2.5-R1
  (prova su dispositivo, con Bruno); P2.4-R2 (CV31 quando `popi-dev` è pronto).
- **sviluppatore:** nessuna richiesta aperta per M2; in attesa di P2.6 per il backend di M3 (contatti e
  blocchi).
- **designer:** nessuna richiesta aperta per M2; in attesa di P2.6 per le schermate di M3.
