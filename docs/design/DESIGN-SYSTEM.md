# POPI — Design system

Direzione visiva **A "Focolare"** (scelta di Bruno, P0.6): terracotta e crema, calore di casa
e di panchina. Definitivo (P0.10). Cambiare l'aspetto significa cambiare solo i file di
`lib/core/theme/` e `lib/core/testi/`: le schermate non contengono colori o misure fisse.
Anteprima: `docs/design/screenshot-tema-a.png` (Benvenuto, Accedi, Registrati, chiaro e scuro).

## Principi
- Tono per papà adulti: diretto, amichevole, mai infantile; frasi brevi.
- Accessibilità prima dell'estetica: contrasto AA, aree toccabili grandi, testi scalabili.
- Material 3, chiaro e scuro (segue il sistema). Nessuna figura di bambini.

## Colori (`colori_app.dart`)
| Ruolo | Chiaro | Scuro |
|---|---|---|
| Primario (pulsanti, link, focus) | #A8421F | #F0A07C |
| Testo sul primario | #FFFFFF | #3A1405 |
| Secondario / testo secondario | #6B5A4F | #C9B8A8 |
| Sfondo | #FBF5EC | #1C1613 |
| Superficie (campi, dialoghi) | #FFFFFF | #2A211C |
| Testo principale | #2A1F1A | #F5EBDD |
| Bordo campi | #8C7B6E | #A3917F |
| Errore | #B3261E | #FFB4AB |
| Successo | #1E6B3A | #8FD3A5 |
| Accento ocra (solo decorazioni) | #E0A458 | #E0A458 |

Contrasti sullo sfondo (AA: testo 4,5:1, bordi 3:1):
| Tema | Testo | Testo 2 | Testo su primario | Primario | Bordo | Errore |
|---|---|---|---|---|---|---|
| chiaro | 14,8 | 6,1 | 6,1 | 5,6 | 3,7 | 6,0 |
| scuro | 15,2 | 9,3 | 7,8 | 8,5 | 5,9 | 10,5 |

L'ocra non è mai usato per il testo. Il colore non è mai l'unico segnale: gli errori hanno icona e testo.

## Tipografia (`tipografia_app.dart`)
- **Fraunces** (titoli: headlineMedium, titleLarge, titleMedium; pesi 600-700) e **Inter** (testi e pulsanti).
- Font inclusi come asset in `assets/fonts/` (`Fraunces.ttf`, `Inter.ttf`, variabili) con licenza OFL
  (`OFL-Fraunces.txt`, `OFL-Inter.txt`), dichiarati in `pubspec.yaml`. Nessun download a runtime
  (privacy e uso offline): non usare il pacchetto `google_fonts`.
- Corpo con altezza di riga 1,45; pulsanti 16 sp semi-grassetto. Tutto scala con il sistema (provato a 130% e 200%).

## Spaziature e forme (`spaziature_app.dart`)
Scala a multipli di 4 dp: xs 4, s 8, m 16, l 24, xl 32, xxl 48. Margine laterale 24 dp,
larghezza massima 480 dp. Raggio **14 dp** per campi, pulsanti, dialoghi. Pulsanti alti 52 dp;
area toccabile minima 48x48 dp. Schede (future): ombra leggera.

## Logo (`LogoPopi`)
Una P il cui occhiello è un tetto: disegnata con `CustomPaint` (nessuna immagine), bianca su
terracotta (chiaro) o marrone su salmone (scuro), con un puntino ocra come finestra. Sotto, "POPI" in Fraunces.

## Componenti (`lib/features/auth/widgets/`)
- `SchermataAuth`: area sicura, scorrimento, larghezza massima, barra con "indietro" opzionale.
- `LogoPopi`, `CampoEmail`, `CampoPassword` (mostra/nascondi), `CaselleConsensi`,
  `PulsanteConIndicatore` (pieno o contornato), `MessaggioAuth` (icona + testo, annunciato dai lettori di schermo).

## Barra della città (`lib/features/vicini/widgets/`)
- `BarraCitta`: riga larga quanto lo schermo, altezza minima 56 dp, angoli `raggio`, bordo `outline`
  al 40%, icona segnaposto in `primary`, nome in grassetto, freccia. Riusabile in Papà vicini ed Eventi.
- `foglio_dove_cerchi.dart`: foglio al 92% con campo di ricerca, voci da 48 dp, "Recenti" con "x".
- `InvitoZonaCasa`: riquadro compatto come `BannerInfo`; `SchedaDoveVuoiCercare`: stato vuoto con
  icona, titolo e contenuto del foglio in linea.

## Stati
- **Caricamento:** indicatore nei pulsanti e nell'Avvio (con etichetta per i lettori di schermo).
- **Errore:** sotto il campo per la validazione; riquadro sopra il pulsante per gli altri casi.
- **Assenza di rete:** "Nessuna connessione. Controlla la rete e riprova."; in Avvio con "Riprova".
- **Vuoto / permesso posizione:** non presenti nelle schermate di accesso.

## Accessibilità
Titoli con `Semantics(header)`, messaggi con `liveRegion`, tooltip su mostra/nascondi password,
schermate scorrevoli (nessun overflow a 360x640 dp, testo al 130% e 200%).
