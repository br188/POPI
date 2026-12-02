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
| Profilo (M1) | Onboarding in 5 passi, Il mio profilo (con "Come crescere"), Modifica profilo | realizzate |
| Papà vicini (M2) | Elenco con raggio 5/10/25 km, filtri, scheda di un papà, elenco vuoto | anteprima, da realizzare |
| Eventi (M5) | Elenco eventi | anteprima futura |

Cosa si può provare: errori dei moduli, conto alla rovescia della verifica email, dialoghi "Esci" e "Esci senza salvare", interruttore di visibilità del profilo (la Home mostra il banner), cambio del raggio (con scheletri di caricamento), filtri per età dei figli e interessi, stato "nessun risultato".

## Note

- Nomi, zone di Milano e interessi sono d'esempio. I testi delle schermate realizzate sono presi da `lib/core/testi/`; quelli di Papà vicini da `docs/specifiche/papa-vicini.md`.
- Privacy: mai distanze esatte né mappa dei papà, solo fasce ("meno di 5 km").
- Le foto sono avatar geometrici disegnati in SVG.
- Gli screenshot in `screenshot/` sono @2x, fatti con Chromium.
