# POPI — Direzioni visive (P0.3)

Tre proposte per la scelta di Bruno (P0.6). Nessuna è applicata al tema. Anteprime
statiche (HTML autonomo + PNG): Benvenuto e Accedi, chiaro e scuro, in
`docs/design/direzioni/` (`a-focolare`, `b-campo`, `c-quartiere`, estensioni `.html` e `.png`).
I font indicati hanno licenza libera (Google Fonts, OFL); l'anteprima usa font di sistema.
Principi comuni: tono diretto e amichevole, mai infantile; nessuna figura di bambini; di
posizione si mostra solo la fascia di distanza; ogni stato ha icona e testo oltre al colore.

## Contrasti (rapporto sullo sfondo; soglia AA: testo 4,5:1, bordi/componenti 3:1)
| Direzione | Tema | Testo | Testo secondario | Testo su primario | Primario su sfondo | Bordo campi | Errore |
|---|---|---|---|---|---|---|---|
| A | chiaro | 14,8 | 6,1 | 6,1 | 5,6 | 3,7 | 6,0 |
| A | scuro | 15,2 | 9,3 | 7,8 | 8,5 | 5,9 | 10,5 |
| B | chiaro | 15,2 | 6,6 | 8,1 | 7,4 | 3,9 | 6,0 |
| B | scuro | 15,7 | 9,7 | 9,3 | 10,2 | 6,1 | 10,7 |
| C | chiaro | 16,3 | 6,6 | 10,1 | 9,4 | 3,9 | 6,1 |
| C | scuro | 16,1 | 10,0 | 9,0 | 9,9 | 6,1 | 11,0 |

## A — Focolare
Calore di casa e di panchina. Terracotta e crema.
- Palette chiaro: sfondo #FBF5EC, superficie #FFFFFF, testo #2A1F1A, testo 2 #6B5A4F, primario #A8421F (su primario #FFFFFF), accento #E0A458, bordo #8C7B6E, errore #B3261E.
- Palette scuro: sfondo #1C1613, superficie #2A211C, testo #F5EBDD, testo 2 #C9B8A8, primario #F0A07C (su primario #3A1405), accento #E0A458, bordo #A3917F, errore #FFB4AB.
- Tipografia: Fraunces (titoli, con un po' di mestiere) + Inter (testi).
- Forma: raggio 14 px, pulsanti pieni arrotondati, schede con ombra leggera.
- Icone/illustrazioni: linea 2 px morbida; ritagli di carta (panchina, pallone, lampione).
- Logo: P il cui occhiello è un tetto.
- Testi: "Sei nuovo in città? Qui trovi papà a due passi." / "Sabato al parco? Scegli chi viene." / "Hai un'ora libera? C'è sempre qualcuno per un caffè."
- Benvenuto: crema, logo, titolo serif "Papà, non da solo.", due pulsanti. Papà vicini: schede crema con iniziale in cerchio terracotta e fascia "meno di 2 km". Evento: banda ocra con data, luogo come zona, pulsante "Ci vado" terracotta.

## B — Campo
Energia da spogliatoio e parco. Verde bosco e giallo segnale.
- Chiaro: sfondo #F3F5EF, superficie #FFFFFF, testo #16201A, testo 2 #4C5A50, primario #1F5A3A (su primario #FFFFFF), accento #F2C230, bordo #6F7D73, errore #B3261E.
- Scuro: sfondo #101712, superficie #19231C, testo #E9F0E8, testo 2 #B3C1B5, primario #8FD1A3 (su primario #0B2314), accento #F2C230, bordo #8A9A8D, errore #FFB4AB.
- Tipografia: Barlow Semi Condensed (titoli, peso 800) + Source Sans 3.
- Forma: raggio 6 px, spigoli netti, bordi netti al posto delle ombre.
- Icone/illustrazioni: linea 2,5 px, riempimento pieno per gli stati attivi; blocchi geometrici (linee di campo, segnaposto).
- Logo: P ricavata da una linea di campo con un punto giallo-pallone.
- Testi: "Partita giovedì. Ti manca un giocatore? Eccoci." / "Quattro papà vicino a te. Scrivi, si fa." / "Porta i ragazzi, o vieni da solo: va bene lo stesso."
- Benvenuto: titolo condensato "Trova la tua squadra di papà.", pulsanti rettangolari. Papà vicini: righe con etichetta di fascia gialla ("< 2 km"). Evento: testata verde con data in grande, partecipanti come conteggio.

## C — Quartiere
Sobrio e urbano, tono da amico fidato. Blu inchiostro e corallo.
- Chiaro: sfondo #F6F7FB, superficie #FFFFFF, testo #14192B, testo 2 #505872, primario #2B3A8C (su primario #FFFFFF), accento #FF7A5C, bordo #737B96, errore #B3261E.
- Scuro: sfondo #0E1220, superficie #181D31, testo #EBEEF9, testo 2 #B6BDD6, primario #AEB9FF (su primario #10174A), accento #FF8F74, bordo #8A92B0, errore #FFB4AB.
- Tipografia: Plus Jakarta Sans (titoli e testi).
- Forma: raggio 22 px, pulsanti a pillola, molto spazio bianco.
- Icone/illustrazioni: linea 2 px a terminali tondi; pin, fumetti, cerchi sovrapposti.
- Logo: P in un fumetto-pin tondo.
- Testi: "Ciao, ci sei? Dai un'occhiata a chi abita vicino a te." / "Un messaggio, un caffè, due chiacchiere." / "Qui nessuno ti giudica: siamo tutti papà."
- Benvenuto: "Ciao, papà.", molto bianco, pillole. Papà vicini: schede tonde con fascia in corallo. Evento: scheda con pin di zona, avatar sovrapposti dei partecipanti.

## Confronto
| | A Focolare | B Campo | C Quartiere |
|---|---|---|---|
| Sensazione | calda, familiare | sportiva, energica | sobria, moderna |
| Rischio | meno "tech" | può sembrare solo per sportivi | più generica |
| Distanza dai concorrenti (rosa/pastello delle app per mamme) | alta | alta | media |
| Costo implementativo | font serif da includere | font condensato | un solo font |
| Accessibilità | AA ovunque, primario chiaro 5,6 | AA ovunque, margini maggiori | AA ovunque, margini maggiori |

## Raccomandazione
**A — Focolare**, con l'accento giallo di B come eventuale colore per le fasce di distanza.
Parla a tutti e quattro gli utenti tipo (neo-papà, trasferito, separato, attivo) senza
ridurre POPI allo sport, si distingue dalle app per mamme e dall'estetica da template, e
mantiene contrasti AA in entrambi i temi. Seconda scelta: B per un'identità più energica.
Domande per Bruno: quale direzione? Il logo concettuale va bene o preferisci un simbolo diverso?
