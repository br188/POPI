# Elenco dei comuni italiani — fonte, licenza e rigenerazione

File: `assets/comuni/comuni_it.json` (7894 comuni, ~620 KB), generato il **2026-12-03** con
`tool/genera_comuni.py`. Specifica: [citta-ricerca.md](../../docs/specifiche/citta-ricerca.md) §5.

Formato: una voce per riga `{"c":"015146","n":"Milano","p":"MI","lat":45.4666,"lng":9.1906,"ab":1242123}`
(codice ISTAT, nome ufficiale, sigla della provincia, centro del comune con 4 decimali, abitanti).

## Fonti usate in questa versione

| Dato | Fonte | Licenza dichiarata | Come è stato scaricato |
|---|---|---|---|
| Codice ISTAT, nome ufficiale (anche bilingue), sigla della provincia | Elenco ISTAT dei comuni, nella copia mantenuta da Garda Informatica ("Database comuni italiani"), distribuita nel pacchetto npm `@marlenesco/italian-cap-comuni-province` 1.3.0, file `dist/gi_comuni_cap.json` | Dati ISTAT: CC BY 4.0; raccolta Garda Informatica e pacchetto: MIT (dichiarato nel README del pacchetto) | `curl -s https://registry.npmjs.org/@marlenesco/italian-cap-comuni-province/-/italian-cap-comuni-province-1.3.0.tgz \| tar xz` |
| Centro del comune (7405 comuni) e popolazione di ripiego | **GeoNames**, luoghi abitati (`cities1000`), nella copia del pacchetto PyPI `reverse_geocode` 1.6.6, file `reverse_geocode/geocode.gz` | GeoNames: **CC BY 4.0** | `pip download --no-deps reverse_geocode==1.6.6` ed estrazione del wheel |
| Centro del comune (489 comuni senza corrispondenza in GeoNames, es. "Roma", "Milano", comuni nati da fusioni recenti) | Coordinate dello stesso file Garda Informatica | MIT (vedi sopra); origine delle coordinate **non dichiarata** | come la prima riga |
| Abitanti (solo per ordinare i suggerimenti) | Popolazione ISTAT per codice, pacchetto npm `comuni-json` 1.0.0, file `comuni.json` | Dati ISTAT: CC BY 4.0; pacchetto: MIT | `curl -s https://registry.npmjs.org/comuni-json/-/comuni-json-1.0.0.tgz \| tar xz` |

Abbinamento: un luogo di GeoNames vale come centro del comune se ha lo stesso nome normalizzato
(senza maiuscole, accenti, apostrofi; per i bilingui una delle due forme) ed è a meno di 15 km dal
punto dell'elenco (così gli omonimi di altre province si scartano). 7 comuni nati dopo il 2019
non hanno la popolazione (`ab: 0`): compaiono in fondo a parità di testo.

## Scostamento dalla specifica e licenza da verificare (da leggere)

La specifica (§5.2) chiede nomi e codici dall'elenco ISTAT, il centro come **punto interno** dei
confini generalizzati ISTAT e la popolazione dal bilancio demografico ISTAT, con la licenza
**verificata sulle pagine di download**. Dall'ambiente di sviluppo di questa versione i siti
`istat.it`, `demo.istat.it`, `geonames.org` e `download.geonames.org` **non erano raggiungibili**
(rete limitata ai registri dei pacchetti). Per questo:

- la licenza **non è stata verificata sulle pagine ISTAT né su GeoNames**: è quella dichiarata
  nei pacchetti e quella nota delle due fonti (ISTAT: "salvo diversa indicazione, CC BY 4.0";
  GeoNames: CC BY 4.0). Prima della pubblicazione sugli store va controllata a mano;
- il centro del comune è il **punto del capoluogo comunale di GeoNames** (l'alternativa ammessa
  dalla specifica), non il punto interno del poligono ISTAT;
- per 489 comuni il centro viene dalla raccolta Garda Informatica, la cui origine delle
  coordinate non è dichiarata (potrebbe essere derivata da altre fonti): da sostituire quando si
  rigenera con le fonti ufficiali.

Nessun dato deriva consapevolmente da OpenStreetMap; nessuna API a pagamento.

## Attribuzione da mostrare nell'app (pagina Informazioni/licenze)

"Elenco dei comuni: elaborazione su dati ISTAT (CC BY 4.0) e GeoNames (CC BY 4.0)."

## Come rigenerarlo

1. Scaricare le tre fonti con i comandi della tabella (o versioni più recenti).
2. Lanciare dalla radice del progetto:

   ```
   python3 tool/genera_comuni.py \
     --comuni package/dist/gi_comuni_cap.json \
     --geonames reverse_geocode/geocode.gz \
     --popolazione package/comuni.json \
     --uscita assets/comuni/comuni_it.json
   ```

3. Controllare il riepilogo stampato (comuni totali, quanti centri da GeoNames) e lanciare
   `flutter test test/services/elenco_comuni_test.dart`.
4. Aggiornare data e numeri in questo file.

**Da fare quando la rete lo permette** (punto aperto per Bruno): rigenerare con le fonti
ufficiali ISTAT ("Elenco dei comuni italiani", "Confini delle unità amministrative a fini
statistici" versione generalizzata, bilancio demografico) aggiungendo allo script il calcolo del
punto interno, e confermare qui la licenza letta sulle pagine di download.
