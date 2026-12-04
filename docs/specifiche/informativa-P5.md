# Informativa privacy: nuovi paragrafi di P5 (città, eventi, mappe)

Stato: testo provvisorio, da far rivedere a un consulente legale prima della pubblicazione.
Autore: project-manager, in vece di Bruno. Destinatario: designer, che copia i testi in
`lib/core/testi/testi_legali.dart`. Fonti: [citta-ricerca.md](citta-ricerca.md) §4.4,
[eventi.md](eventi.md), [sicurezza.md](sicurezza.md), DECISIONI del 2026-12-03.

## 1. Versione da usare

`VersioniConsensi.informativa` passa da `2027-01-eventi-provvisoria` a
**`2027-02-eventi-mappe-provvisoria-2`** (aggiornata il 2026-12-04 per SEC-020: nuovi paragrafi
3.5 su "Apri in Mappe" e durata della cache; la versione precedente della bozza era
`2027-02-eventi-mappe-provvisoria`, già in `testi_legali.dart` e in `VersioniConsensi`).

Motivo: rispetto alla versione precedente (alzata dallo sviluppatore in P5.0a) cambiano due cose
dichiarate: l'area di ricerca salvata sul server (BUG-014) e le mappe fornite da un servizio
esterno. Chi ha già accettato la versione precedente (tester, prove) deve riaccettare. I termini
d'uso restano `2026-12-provvisori`.

## 2. Cosa cambia rispetto alla versione precedente

| Tema | Prima | Ora |
|---|---|---|
| Città che guardi | Solo sul telefono | Sul telefono, più la sola cella approssimata (circa 5 km) sul server, privata |
| Zona di casa | Obbligatoria nell'onboarding | Facoltativa e rimovibile |
| Eventi | Non esistevano | Luogo pubblico, partecipazioni, chat, segnalazioni |
| Ricerca del luogo di un evento | Non esisteva | Servizio di localizzazione del telefono |
| Mappe | Nessuna | Mappa degli eventi da un fornitore esterno (OpenFreeMap), con tessere tenute sul telefono fino a 7 giorni |
| "Apri in Mappe" | Non esisteva | Il luogo dell'evento si può aprire nell'app di mappe del telefono (dati al suo fornitore) |
| Elenco dei comuni | Non dichiarato | Dati ISTAT e GeoNames, con attribuzione |

## 3. Testo dei nuovi paragrafi (da copiare)

Tono: italiano semplice, frasi brevi. Ogni paragrafo ha un titolo e quattro righe fisse:
**Cosa**, **Perché** (finalità e base giuridica), **Chi lo vede**, **Per quanto tempo**.

### 3.1 La città che guardi

**Cosa.** Quando scegli una città per cercare papà o eventi, il nome della città resta sul tuo
telefono. Per far funzionare la ricerca salviamo sui nostri server anche un punto approssimato
dell'area che stai guardando: una cella di circa 5 chilometri, mai la tua posizione esatta e mai
il nome della città.

**Perché.** Serve a far funzionare e a proteggere la ricerca, perché impedisce di scaricare in
una volta sola i profili di zone lontane tra loro. La base giuridica è l'esecuzione del servizio
che hai chiesto (art. 6.1.b GDPR) e il nostro interesse a proteggere gli altri papà (art. 6.1.f).

**Chi lo vede.** Solo tu e il sistema. Nessun altro papà vede mai l'area che stai guardando.

**Per quanto tempo.** Il valore si sostituisce a ogni cambio di area e si cancella quando elimini
l'account. Il nome della città e le città recenti si cancellano dal telefono quando esci
dall'account.

### 3.2 La tua zona di casa (facoltativa)

**Cosa.** Se vuoi, puoi indicare la tua zona di casa: città, quartiere (se scegli di mostrarlo) e
un punto approssimato. Non ti chiediamo mai l'indirizzo e non mostriamo mai la posizione esatta.
Se non la indichi, non compari tra i papà vicini, ma puoi usare tutto il resto.

**Perché.** Serve a farti trovare dai papà della tua zona. Lo facciamo solo se la scegli tu,
con il tuo consenso (art. 6.1.a GDPR), che puoi ritirare in qualsiasi momento togliendo la zona.

**Chi lo vede.** Gli altri papà con un profilo completo e visibile vedono la città, il quartiere
se lo mostri e la distanza a fasce (per esempio "entro 5 km"), mai la distanza precisa.

**Per quanto tempo.** Finché non la togli o non elimini l'account.

### 3.3 Gli eventi

**Cosa.** Quando crei un evento salviamo titolo, descrizione, data e ora, numero massimo di
partecipanti e il luogo, con il suo indirizzo. Quando partecipi a un evento salviamo che
partecipi. Chi scrive nella chat dell'evento lascia i suoi messaggi. Se segnali un evento, un
luogo o un messaggio, salviamo la segnalazione, il motivo, la tua nota e una copia del testo
segnalato.

**Perché.** Servono a organizzare gli incontri, a farli partecipare e a mantenere sicura la
community. La base giuridica è l'esecuzione del servizio (art. 6.1.b); per le segnalazioni è il
nostro interesse a tutelare gli utenti e i bambini (art. 6.1.f).

**Chi lo vede.**
- Il luogo di un evento è **pubblico** e ha un indirizzo: scegli sempre un posto aperto a tutti
  (un parco, un campo, un bar). **Non indicare mai casa tua né un luogo privato.** Lo vedono tutti
  i papà con un profilo completo, nel raggio di 25 km dal luogo che guardano.
- Il tuo nome e la tua partecipazione li vedono **solo i partecipanti** di quell'evento e
  l'organizzatore. Chi non partecipa vede soltanto quanti sono.
- La chat dell'evento la leggono e vi scrivono solo i partecipanti.
- Le segnalazioni le legge solo chi gestisce POPI. Chi viene segnalato non sa chi ha segnalato.
- Se hai bloccato un papà o ti ha bloccato, non vi vedete negli eventi.
- Non ci sono foto negli eventi. Non scrivere nomi o dati dei bambini nei testi e nella chat.

**Per quanto tempo.** Gli eventi, le partecipazioni e la chat restano finché l'evento è
visibile e per un periodo dopo la fine; li puoi cancellare eliminando l'account o l'evento che
hai creato. Il trattamento dei tuoi dati negli eventi all'eliminazione dell'account (partecipazioni, messaggi) sarà definito con la pulizia di M6; fino ad allora il testo resta provvisorio. Le segnalazioni si conservano al
massimo 12 mesi dalla decisione.

### 3.4 Cercare il luogo di un evento

**Cosa.** Quando scrivi un indirizzo o un luogo e tocchi "Cerca", il testo scritto è inviato al
servizio di localizzazione del tuo telefono (Google su Android, Apple su iPhone) per trovare il
punto sulla mappa. POPI non riceve altro che il risultato che scegli.

**Perché.** Per aiutarti a indicare dove si svolge l'evento (art. 6.1.b). Il servizio del
telefono segue le regole del tuo sistema operativo, che non controlliamo.

**Chi lo vede.** Il testo cercato lo riceve il servizio del telefono; non lo salviamo e non lo
vede nessun altro papà. Il luogo che confermi diventa il luogo pubblico dell'evento (3.3).

**Per quanto tempo.** Il testo cercato non è conservato da POPI.

### 3.5 Le mappe

**Cosa.** Le mappe sono fornite da **OpenFreeMap**, un servizio esterno gratuito. Per mostrarti la
mappa, la tua app chiede al servizio le "tessere" dell'area visibile: il servizio riceve quindi
l'indirizzo IP del tuo telefono e l'area che stai guardando. Non gli inviamo il tuo nome, il tuo
account né la tua posizione. Sulla mappa non compare mai la tua posizione né quella di altri papà.

**Perché.** Per mostrarti dove sono gli eventi (art. 6.1.b). Il servizio non richiede alcun
account e non usa cookie di tracciamento.

**Chi lo vede.** Il fornitore della mappa, nei limiti di cui sopra. Gli altri papà non vedono
nulla.

**Per quanto tempo.** La conservazione dei dati tecnici dipende dal fornitore e dalle sue regole
([openfreemap.org](https://openfreemap.org)).

**Sul tuo telefono.** Le parti di mappa già viste sono tenute in una memoria temporanea
dell'app per **al massimo 7 giorni**, per non scaricarle di nuovo, e poi cancellate. Chi ha il
tuo telefono sbloccato, o una copia dei suoi dati, potrebbe quindi ricostruire quali zone hai
guardato in quel periodo. Cancellando i dati dell'app (o disinstallandola) la memoria si svuota
subito. Il testo dice "al massimo 7 giorni": il valore deve coincidere con `fileCacheTtl`
(SEC-017).

### 3.5 bis. "Apri in Mappe" (app di mappe esterna)

**Cosa.** Nel dettaglio di un evento il pulsante "Apri in Mappe" apre l'app di mappe del tuo
telefono (per esempio Google Maps o Apple Mappe) con le coordinate del luogo dell'evento. Lo fai
solo tu, toccando il pulsante: POPI non lo apre mai da sola.

**Perché.** Per aiutarti a raggiungere il luogo dell'evento (art. 6.1.b).

**Chi lo vede.** Da quel momento i dati sono trattati dal fornitore dell'app di mappe che hai
scelto, secondo le sue regole e non le nostre: può ricevere le coordinate del luogo (che è
pubblico, vedi 3.3) e, se lo permetti nella sua app, la tua posizione per il percorso. POPI non
riceve nulla di ritorno e non sa se hai toccato il pulsante.

**Per quanto tempo.** POPI non conserva nulla. La conservazione presso il fornitore dipende
dalle sue regole.

### 3.6 Fonti dei dati geografici

**Testo da mostrare nella pagina "Licenze" e in fondo all'informativa.**
"Mappe: OpenFreeMap, © OpenMapTiles, dati © OpenStreetMap contributors (licenza ODbL). Elenco dei
comuni italiani: dati ISTAT (licenza CC BY 4.0) e GeoNames (licenza CC BY 4.0, geonames.org),
elaborati da POPI."

La stessa attribuzione abbreviata ("OpenFreeMap © OpenMapTiles Dati © OpenStreetMap") deve
comparire sempre in un angolo della mappa (vedi DECISIONI, 2026-12-03, mappe). Il testo esatto
delle licenze ISTAT e GeoNames è da verificare a mano (assets/comuni/FONTE.md).

## 4. Aggiornamenti alle voci esistenti

- **Dove sono i tuoi dati / Chi li tratta:** aggiungere OpenFreeMap come destinatario esterno
  (solo IP e area visibile della mappa) e, solo se tocchi "Apri in Mappe", il fornitore
  dell'app di mappe scelta (coordinate del luogo pubblico dell'evento).
- **I tuoi diritti:** invariati; aggiungere che togliere la zona di casa ritira il consenso.
- **Posizione:** ribadire che la posizione esatta non è mai mostrata né salvata; "Usa la mia
  posizione" calcola il comune sul telefono e salva solo la cella approssimata di 3.1.

## 5. Attività per chi implementa

- **Designer:** copiare i testi in `lib/core/testi/testi_legali.dart`, compresi 3.5 (cache fino
  a 7 giorni) e 3.5 bis; aggiungere l'attribuzione alla mappa degli eventi e alla pagina
  Licenze; impostare `fileCacheTtl` a 7 giorni in `mappa_eventi.dart` (SEC-017).
- **Sviluppatore:** aggiornare la costante in `lib/models/versioni_consensi.dart` a
  `2027-02-eventi-mappe-provvisoria-2` (**cambia la versione: va applicata**, vedi BACKLOG
  P5-S1) e i test che citano la stringa precedente.
- **Tester:** verificare che chi ha accettato `2027-01-eventi-provvisoria` torni alla schermata
  Consensi (stato S3) e che l'attribuzione sia visibile sulla mappa.

## 6. Criteri di accettazione

1. `VersioniConsensi.informativa` vale `2027-02-eventi-mappe-provvisoria-2` e un utente con la
   versione precedente è riportato alla schermata Consensi.
2. L'informativa contiene i paragrafi 3.1 e 3.5 e nomina la cella di circa 5 km e OpenFreeMap.
3. Nessun testo dell'app dice più che la città che guardi "resta solo sul telefono" senza la
   precisazione di 3.1.
4. La mappa mostra sempre l'attribuzione di 3.6; la pagina Licenze cita OpenStreetMap, ISTAT e
   GeoNames.
5. L'informativa dice che il luogo di un evento è pubblico e invita a non indicare casa propria.
6. L'informativa contiene 3.5 bis ("Apri in Mappe") e dice che le tessere restano sul telefono al
   massimo 7 giorni; `fileCacheTtl` della mappa vale 7 giorni (SEC-017, SEC-020).
