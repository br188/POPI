# Prototipo cliccabile di POPI

Una sola pagina, `index.html`, senza librerie né immagini esterne (solo i font Fraunces e Inter da Google Fonts, con fallback). Mostra l'aspetto dell'app (tema A "Focolare", chiaro e scuro) con dati d'esempio. Non è collegato a Firebase e non è il codice dell'app Flutter.

## Come aprirlo

- In locale: doppio clic su `index.html`, oppure trascinalo in un browser. Funziona anche senza rete (i font ripiegano su Georgia e sul carattere di sistema).
- Dal telefono: apri l'indirizzo della pagina pubblicata. Su telefono il prototipo occupa tutto lo schermo; su schermo largo appare un telefono al centro con l'elenco delle schermate accanto.
- Su telefono il pulsante "Schermate" in alto apre il menu per saltare da una schermata all'altra. Ogni schermata ha un indirizzo, ad esempio `index.html#home` o `index.html#papa`.
- Il tema segue il telefono; il menu permette di forzare chiaro o scuro.

## Schermate

| Gruppo | Schermate | Stato |
|---|---|---|
| Accesso (M0) | Benvenuto, Registrati, Verifica email, Accedi, Recupero password | realizzate |
| Profilo (M1) | Onboarding in 4 passi (senza città), Il mio profilo (con "Come crescere"), Modifica profilo, Zona di casa | realizzate |
| Papà vicini (M2) | Elenco con raggio 5/10/25 km, filtri, scheda di un papà, elenco vuoto | anteprima, da realizzare |
| Città (P5.0) | Barra della città in Papà vicini ed Eventi, foglio "Dove cerchi?", "Dove vuoi cercare papà?", invito alla zona di casa | anteprima |
| Eventi (M5) | Elenco con filtri e mappa finta, "Crea evento" in 5 passi, dettaglio (partecipa, non vengo più, completo, annullato, vista organizzatore, modifica, annulla, segnala), chat dell'evento, righe evento in Messaggi | anteprima |

Cosa si può provare: errori dei moduli, conto alla rovescia della verifica email, dialoghi "Esci" e "Esci senza salvare", interruttore di visibilità del profilo (la Home mostra il banner), cambio del raggio (con scheletri di caricamento), filtri per età dei figli e interessi, stato "nessun risultato".

Provare la città e gli eventi: "Entra con l'account di prova" (Marco ha la zona Brera). Nella barra della città scrivi due lettere ("ro", "cal", "monz"): i comuni sono finti ma realistici; "Calliano" mostra i due omonimi con la sigla. Roma, Torino e Bologna hanno papà ed eventi finti, le altre città mostrano lo stato vuoto. Per creare un evento: Eventi, "Crea evento", 5 passi; compare in Eventi (Vicino e I miei), dove puoi aprirlo, modificarlo, annullarlo e scrivere nella sua chat. Partecipa a un evento esistente (ad esempio "Giochi e merenda al parco Sempione") per leggere la sua chat. Il percorso "Accedi" porta all'onboarding a 4 passi, dopo il quale Papà vicini chiede dove cercare.

## Note

- Nomi, zone di Milano e interessi sono d'esempio. I testi delle schermate realizzate sono presi da `lib/core/testi/`; quelli di Papà vicini da `docs/specifiche/papa-vicini.md`.
- Privacy: mai distanze esatte né mappa dei papà, solo fasce ("meno di 5 km").
- Le foto sono avatar geometrici disegnati in SVG.
- Gli screenshot in `screenshot/` sono @2x, fatti con Chromium.
