# POPI — Design system

> **PROVVISORIO — in attesa della direzione visiva (P0.3, P0.6).**
> Tema sobrio e neutro per far partire le schermate di accesso. Cambiare direzione significa
> cambiare solo i file di `lib/core/theme/` (colori, tipografia, spaziature, tema) e
> `lib/core/testi/` (testi): le schermate non contengono colori o misure fisse.

## Principi
- Tono per papà adulti: diretto, amichevole, mai infantile; frasi brevi.
- Accessibilità prima dell'estetica: contrasto, aree toccabili grandi, testi scalabili.
- Material 3, chiaro e scuro (segue il sistema), carattere di sistema (nessun font scaricato).

## Colori (`lib/core/theme/colori_app.dart`)
| Ruolo | Chiaro | Scuro |
|---|---|---|
| Primario (pulsanti, link, focus) | #1F4E79 | #9CC4EB |
| Testo sul primario | #FFFFFF | #0B2740 |
| Secondario | #4A5A6A | #B4C0CC |
| Sfondo | #F7F8FA | #12161B |
| Superficie (campi, dialoghi) | #FFFFFF | #1B2128 |
| Testo principale | #1B1F24 | #E6EAEE |
| Testo secondario | #515C68 | #A9B3BD |
| Bordo campi | #7A8794 | #8995A1 |
| Errore | #B3261E | #FFB4AB |
| Successo | #1E6B3A | #8FD3A5 |

Contrasti (indicativi): testo principale su sfondo oltre 14:1 in entrambi i temi; testo sui
pulsanti primari oltre 7:1; testo secondario oltre 6:1; errore sullo sfondo oltre 5:1.
Il colore non è mai l'unico segnale: gli errori hanno anche icona e testo.

## Tipografia (`tipografia_app.dart`)
Carattere di sistema. Titolo di schermata `headlineMedium` (grassetto), sezioni `titleLarge`/
`titleMedium`, testo `bodyLarge`/`bodyMedium` con altezza di riga 1,45, pulsanti 16 sp semi-grassetto.
Tutti i testi scalano con le impostazioni del sistema (provato al 130%).

## Spaziature e forme (`spaziature_app.dart`)
Scala a multipli di 4 dp: xs 4, s 8, m 16, l 24, xl 32, xxl 48. Margine laterale 24 dp,
larghezza massima del contenuto 480 dp. Angoli 12 dp. Pulsanti alti 52 dp; area toccabile
minima 48x48 dp (anche link e caselle).

## Componenti (`lib/features/auth/widgets/`)
- `SchermataAuth`: area sicura, scorrimento, larghezza massima, barra con "indietro" opzionale.
- `LogoPopi`: icona e nome provvisori.
- `CampoEmail`, `CampoPassword` (mostra/nascondi), con errore sotto il campo.
- `CaselleConsensi`: casella 18+, casella consensi, link ai testi legali.
- `PulsanteConIndicatore`: pieno o contornato; disattivato con indicatore quando "in corso".
- `MessaggioAuth`: riquadro con icona per errori e conferme, annunciato dai lettori di schermo.

## Stati
- **Caricamento:** indicatore nei pulsanti (operazioni) e nell'Avvio (con etichetta per i lettori di schermo).
- **Errore:** sotto il campo per gli errori di validazione e di campo (email già registrata,
  password debole); riquadro sopra il pulsante per gli altri (credenziali, rete, troppi tentativi).
- **Assenza di rete:** "Nessuna connessione. Controlla la rete e riprova." in tutti i moduli;
  in Avvio "Non riusciamo a collegarci. Controlla la rete." con "Riprova".
- **Vuoto:** non presente in queste schermate.
- **Permesso posizione:** non applicabile in M0.

## Accessibilità
Titoli con `Semantics(header)`, messaggi con `liveRegion`, pulsante mostra/nascondi password
con tooltip, tutte le schermate scorrevoli (nessun overflow a 360x640 dp e testo al 130%).
