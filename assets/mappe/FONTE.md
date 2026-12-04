# Stile mappa (OpenFreeMap "liberty")

Il file `stile_liberty.json` e' lo stile "liberty" di OpenFreeMap (dati OpenStreetMap,
OpenMapTiles). Va scaricato a mano (la rete di sviluppo automatico non raggiunge il sito):

    curl -fsSL https://tiles.openfreemap.org/styles/liberty -o assets/mappe/stile_liberty.json

Se il file manca o e' vuoto l'app ripiega sul download dalla rete (comportamento precedente).
Il caricatore accetta solo indirizzi del dominio `tiles.openfreemap.org` (SEC-018).
