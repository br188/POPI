#!/usr/bin/env python3
"""Genera assets/comuni/comuni_it.json, l'elenco dei comuni italiani incluso
nell'app (citta-ricerca.md §5).

Solo libreria standard di Python 3: nessuna dipendenza da installare.
Lo script NON fa parte dell'app: si lancia a mano quando ISTAT aggiorna
l'elenco dei comuni (circa una volta l'anno). Fonti, licenze e comandi per
scaricarle sono in assets/comuni/FONTE.md.

Ingressi (file già scaricati, vedi FONTE.md):
  --comuni       gi_comuni_cap.json (elenco dei comuni ISTAT: codice, nome,
                 sigla della provincia; le sue coordinate servono solo come
                 ripiego e per distinguere gli omonimi)
  --geonames     geocode.gz (luoghi abitati di GeoNames, CC BY 4.0: centro
                 del paese e popolazione di ripiego)
  --popolazione  comuni.json (popolazione ISTAT per codice)
Uscita:
  --uscita       assets/comuni/comuni_it.json

Formato di ogni voce (§5.3): c codice ISTAT (6 cifre, testo), n nome
ufficiale ("Bolzano/Bozen" per i bilingui), p sigla della provincia,
lat e lng con 4 decimali (~10 m), ab abitanti (solo per ordinare).

Esempio:
  python3 tool/genera_comuni.py --comuni gi_comuni_cap.json \\
      --geonames geocode.gz --popolazione comuni.json \\
      --uscita assets/comuni/comuni_it.json
"""

import argparse
import gzip
import json
import math
import re
import sys
import unicodedata

# Distanza massima (km) tra il punto dell'elenco e il luogo di GeoNames con
# lo stesso nome perché li consideriamo lo stesso comune. Oltre, è un omonimo
# in un'altra provincia (es. due "San Giorgio") e si scarta.
DISTANZA_MASSIMA_ABBINAMENTO_KM = 15.0


def normalizza(testo):
    """Minuscole, senza accenti, apostrofi e segni: "Forlì" -> "forli"."""
    t = unicodedata.normalize('NFD', testo.lower())
    t = ''.join(c for c in t if unicodedata.category(c) != 'Mn')
    return re.sub(r'[^a-z0-9]+', ' ', t).strip()


def haversine_km(lat1, lon1, lat2, lon2):
    """Distanza in km sulla sfera (raggio 6371 km), come nell'app."""
    r = math.radians
    h = (math.sin(r(lat2 - lat1) / 2) ** 2
         + math.cos(r(lat1)) * math.cos(r(lat2))
         * math.sin(r(lon2 - lon1) / 2) ** 2)
    return 2 * 6371.0 * math.asin(min(1.0, math.sqrt(h)))


def leggi_comuni(percorso):
    """Una voce per codice ISTAT (il file ha una riga per CAP)."""
    with open(percorso, encoding='utf-8') as f:
        dati = json.load(f)
    colonne = dati['columns']
    comuni = {}
    for riga in dati['rows']:
        d = dict(zip(colonne, riga))
        codice = d['codice_istat']
        if not re.fullmatch(r'\d{6}', codice):
            raise ValueError(f'codice ISTAT non valido: {codice!r}')
        comuni.setdefault(codice, d)
    return comuni


def leggi_geonames(percorso):
    """Luoghi italiani di GeoNames indicizzati per nome normalizzato."""
    with gzip.open(percorso, 'rb') as f:
        luoghi = json.loads(f.read())
    indice = {}
    for g in luoghi:
        if g.get('country_code') != 'IT':
            continue
        indice.setdefault(normalizza(g['city']), []).append(g)
    return indice


def leggi_popolazione(percorso):
    with open(percorso, encoding='utf-8') as f:
        return {c['codice']: c.get('popolazione') or 0 for c in json.load(f)}


def genera(comuni, geonames, popolazione):
    voci = []
    conteggi = {'geonames': 0, 'ripiego': 0}
    for codice in sorted(comuni):
        d = comuni[codice]
        nome = d['denominazione_ita_altra'].strip()
        lat = float(d['lat'])
        lng = float(d['lon'])
        # Tutte le forme del nome: italiana, straniera e quella unita.
        nomi = {d['denominazione_ita'], d['denominazione_altra'] or '', nome}
        nomi.update(nome.split('/'))
        candidati = [g for n in nomi if n
                     for g in geonames.get(normalizza(n), [])]
        migliore = None
        if candidati:
            migliore = min(candidati, key=lambda g: haversine_km(
                lat, lng, g['latitude'], g['longitude']))
            distanza = haversine_km(lat, lng, migliore['latitude'],
                                    migliore['longitude'])
            if distanza > DISTANZA_MASSIMA_ABBINAMENTO_KM:
                migliore = None
        if migliore is not None:
            lat, lng = migliore['latitude'], migliore['longitude']
            abitanti = popolazione.get(codice) or migliore.get('population') or 0
            conteggi['geonames'] += 1
        else:
            abitanti = popolazione.get(codice) or 0
            conteggi['ripiego'] += 1
        if not (35.0 <= lat <= 48.0 and 6.0 <= lng <= 19.0):
            raise ValueError(f"{codice} fuori dall'Italia: {lat}, {lng}")
        voci.append({
            'c': codice,
            'n': nome,
            'p': d['sigla_provincia'],
            'lat': round(lat, 4),
            'lng': round(lng, 4),
            'ab': int(abitanti),
        })
    return voci, conteggi


def main():
    parser = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    parser.add_argument('--comuni', required=True)
    parser.add_argument('--geonames', required=True)
    parser.add_argument('--popolazione', required=True)
    parser.add_argument('--uscita', required=True)
    a = parser.parse_args()

    voci, conteggi = genera(
        leggi_comuni(a.comuni),
        leggi_geonames(a.geonames),
        leggi_popolazione(a.popolazione),
    )
    with open(a.uscita, 'w', encoding='utf-8') as f:
        # Una voce per riga: differenze leggibili quando l'elenco si aggiorna.
        f.write('[\n')
        f.write(',\n'.join(
            json.dumps(v, ensure_ascii=False, separators=(',', ':'))
            for v in voci))
        f.write('\n]\n')
    print(f'{len(voci)} comuni scritti in {a.uscita} '
          f'(centro da GeoNames: {conteggi["geonames"]}, '
          f'dall\'elenco: {conteggi["ripiego"]})', file=sys.stderr)


if __name__ == '__main__':
    main()
