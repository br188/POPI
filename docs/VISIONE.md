# POPI — Visione

## Obiettivo

Aiutare i papà a non sentirsi soli: trovare altri papà nella propria città, conoscersi,
organizzare attività insieme (con o senza figli) e scambiarsi consigli.

## Utenti tipo

- **Neo-papà** che cerca confronto e consigli nei primi anni di paternità
- **Papà trasferito** in una nuova città che non conosce nessuno
- **Papà separato** che cerca attività da fare con i figli nei suoi giorni
- **Papà attivo** che vuole organizzare partite, uscite, gite tra famiglie

## Funzionalità

### Principi del perimetro MVP

- **Poche funzioni, complete.** L'MVP serve a verificare una sola cosa: i papà di una
  stessa città si trovano, si scrivono e si incontrano dal vivo.
- **Sicurezza dal primo giorno.** Blocca, segnala, eliminazione account e consenso alla
  posizione fanno parte dell'MVP, non sono "da aggiungere dopo".
- **Privacy prima della comodità.** Nessuna posizione esatta dei papà, nessun tracciamento
  in background, dati sui figli minimi e facoltativi.
- **Solo Italia e solo italiano**, utenti maggiorenni (18+).

### MVP — cosa è dentro

1. **Accesso** — registrazione e login con email e password (con verifica dell'email e
   recupero password) e con Google; accesso con Apple aggiunto prima della pubblicazione
   su App Store. Al primo accesso: conferma di essere maggiorenne, accettazione di
   informativa privacy e termini d'uso.
2. **Profilo** — nome visualizzato, foto (facoltativa), zona (città e quartiere ricavati
   dalla posizione arrotondata), presentazione breve, interessi scelti da una **lista chiusa**,
   figli facoltativi (solo numero e fasce d'età, mai nomi né foto). Modifica del profilo.
3. **Posizione** — richiesta del permesso con spiegazione chiara; la posizione viene letta
   solo quando l'app è aperta e salvata **arrotondata** (circa 1 km). Chi nega il permesso
   può indicare la città a mano.
4. **Papà vicini** — **elenco** dei papà nel raggio scelto (es. 2, 5, 10, 25 km), con
   distanza approssimata per fasce ("meno di 2 km", "circa 5 km") e filtri per fascia
   d'età dei figli e interessi. Tocca un papà per vedere il suo profilo pubblico.
   Nessuna mappa dei papà.
5. **Contatti** — richiesta di contatto con un breve saluto, accetta / rifiuta, elenco dei
   propri contatti. La chat 1:1 si apre **solo tra contatti** accettati.
6. **Chat 1:1** — messaggi di solo testo in tempo reale, elenco conversazioni con
   contatore dei non letti.
7. **Eventi** — creare un evento (titolo, descrizione, data e ora, luogo pubblico scelto
   sulla mappa con un nome, numero massimo di partecipanti, adatto ai bambini sì/no);
   modificarlo o annullarlo (solo l'organizzatore); vedere gli eventi vicini in **elenco e
   su mappa**; partecipare e ritirare la partecipazione; evento pieno non accetta altri.
8. **Chat dell'evento** — una chat di gruppo di solo testo per i partecipanti all'evento.
9. **Notifiche push** — nuovo messaggio (1:1 ed evento), richiesta di contatto ricevuta
   o accettata, evento annullato o modificato.
10. **Sicurezza** — blocca utente (non vi vedete più in nessuna sezione), segnala utente,
    messaggio o evento con un motivo, eliminazione dell'account con cancellazione dei dati,
    consenso esplicito alla posizione. Le segnalazioni nell'MVP vengono esaminate a mano
    da Bruno dalla console Firebase.

### MVP — cosa è esplicitamente fuori

- Mappa dei papà (anche per zone): solo elenco con distanza approssimata
- Gruppi per città o interesse, chat di gruppo libere
- Foto, audio, posizione o allegati nelle chat; conferme di lettura ("visto")
- Foto di copertina degli eventi, eventi privati o su invito, eventi ricorrenti, promemoria
- Ricerca di indirizzi e luoghi per nome (il luogo si sceglie toccando la mappa)
- Login con numero di telefono, Facebook o altri provider
- Verifica del profilo, pannello di moderazione, moderazione automatica dei contenuti
- Bacheca domande e consigli, luoghi consigliati
- Aggiornamento della posizione in background
- Lingue diverse dall'italiano, paesi diversi dall'Italia, versione web o tablet dedicata
- Monetizzazione (abbonamenti, pubblicità)

### Dopo l'MVP (in ordine indicativo)

1. Gruppi per città o interesse (sport, cucina, giochi, papà separati...) con chat di gruppo
2. Eventi ricorrenti e promemoria prima dell'evento
3. Bacheca domande e consigli
4. Foto nelle chat e copertina degli eventi
5. Verifica del profilo e strumenti di moderazione
6. Luoghi consigliati a misura di bambino (parchi, ludoteche)

Il dettaglio per milestone è in [ROADMAP.md](ROADMAP.md); le scelte di perimetro sono
motivate in [DECISIONI.md](DECISIONI.md).

## Riferimenti

Community simili per mamme: MOMI (Italia), Peanut, MamaMeet. POPI ne riprende l'idea
di base (persone vicine + eventi + chat), con identità e linguaggio propri per i papà.
