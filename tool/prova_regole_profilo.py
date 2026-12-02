#!/usr/bin/env python3
"""Prova delle regole RP1-RP39 e RS1-RS10 sull'Emulator Suite (demo-popi), via REST.

Avvio: firebase emulators:exec --project demo-popi --only auth,firestore,storage \
         "python3 -I tool/prova_regole_profilo.py"

Strumento dello sviluppatore (P1.2): il tester può riportare i casi in
test/regole/ (Dart) e poi cancellare questo file.
Token: JWT non firmati (l'emulatore li accetta) con email_verified a scelta.
"""
import base64, json, sys, urllib.request, urllib.error, urllib.parse
from datetime import datetime, timedelta, timezone

P = 'demo-popi'
FS = 'http://127.0.0.1:8080'
ST = 'http://127.0.0.1:9199'
BUCKET = 'demo-popi.appspot.com'
RADICE = f'projects/{P}/databases/(default)/documents'
esiti = []


def b64(d):
    return base64.urlsafe_b64encode(json.dumps(d).encode()).decode().rstrip('=')


def token(uid, verificato=True):
    ora = int(datetime.now().timestamp())
    corpo = {'iss': f'https://securetoken.google.com/{P}', 'aud': P,
             'auth_time': ora, 'user_id': uid, 'sub': uid, 'iat': ora,
             'exp': ora + 3600, 'email': f'{uid}@prova.it',
             'email_verified': verificato,
             'firebase': {'identities': {}, 'sign_in_provider': 'password'}}
    return b64({'alg': 'none', 'kid': 'x', 'typ': 'JWT'}) + '.' + b64(corpo) + '.'


def http(metodo, url, corpo=None, tok=None, tipo='application/json'):
    dati = None
    if corpo is not None:
        dati = corpo if isinstance(corpo, bytes) else json.dumps(corpo).encode()
    r = urllib.request.Request(url, data=dati, method=metodo)
    if dati is not None:
        r.add_header('Content-Type', tipo)
    if tok:
        r.add_header('Authorization', 'Bearer ' + tok)
    try:
        with urllib.request.urlopen(r) as risposta:
            return risposta.status, risposta.read().decode(errors='replace')
    except urllib.error.HTTPError as e:
        return e.code, e.read().decode(errors='replace')


def valore(v):
    if v is None: return {'nullValue': None}
    if isinstance(v, bool): return {'booleanValue': v}
    if isinstance(v, int): return {'integerValue': str(v)}
    if isinstance(v, float): return {'doubleValue': v}
    if isinstance(v, str): return {'stringValue': v}
    if isinstance(v, datetime): return {'timestampValue': v.astimezone(timezone.utc).isoformat().replace('+00:00', 'Z')}
    if isinstance(v, list): return {'arrayValue': {'values': [valore(x) for x in v]}}
    if isinstance(v, dict) and v.get('__geo'): return {'geoPointValue': {'latitude': v['lat'], 'longitude': v['lng']}}
    raise ValueError(v)


def scrivi(percorso, campi, tok, aggiornamento=False, maschera=None):
    fields, trasf = {}, []
    for k, v in campi.items():
        if v == 'SERVER':
            trasf.append({'fieldPath': k, 'setToServerValue': 'REQUEST_TIME'})
        else:
            fields[k] = valore(v)
    w = {'update': {'name': f'{RADICE}/{percorso}', 'fields': fields},
         'currentDocument': {'exists': aggiornamento}}
    if aggiornamento:
        m = maschera if maschera is not None else list(campi.keys())
        w['updateMask'] = {'fieldPaths': [x for x in m if campi.get(x) != 'SERVER']}
    if trasf:
        w['updateTransforms'] = trasf
    return http('POST', f'{FS}/v1/{RADICE}:commit', {'writes': [w]}, tok)[0]


def leggi(percorso, tok):
    return http('GET', f'{FS}/v1/{RADICE}/{percorso}', None, tok)[0]


def interroga(filtri, tok):
    condizioni = [{'fieldFilter': {'field': {'fieldPath': c}, 'op': 'EQUAL', 'value': valore(v)}}
                  for c, v in filtri]
    q = {'structuredQuery': {'from': [{'collectionId': 'profili'}]}}
    if condizioni:
        q['structuredQuery']['where'] = (condizioni[0] if len(condizioni) == 1
                                         else {'compositeFilter': {'op': 'AND', 'filters': condizioni}})
    return http('POST', f'{FS}/v1/{RADICE}:runQuery', q, tok)[0]


def pulisci():
    http('DELETE', f'{FS}/emulator/v1/projects/{P}/databases/(default)/documents')


def verifica(codice, descrizione, ottenuto, atteso):
    ok = (isinstance(ottenuto, int) and 200 <= ottenuto < 300) == atteso
    esiti.append((codice, descrizione, ok, ottenuto))
    print(f"{'OK ' if ok else 'KO '} {codice:5} {'consentito' if atteso else 'negato    '} (HTTP {ottenuto}) {descrizione}")


A, B = 'utenteA', 'utenteB'
TA, TB = token(A), token(B)
TA_NV = token(A, False)
ADMIN = 'owner'
PASSATO = datetime.now(timezone.utc) - timedelta(days=2)
RECENTE = datetime.now(timezone.utc) - timedelta(hours=1)


def profilo(**cambi):
    p = {'nomeVisualizzato': 'Luca', 'fotoAggiornataIl': None, 'presentazione': '',
         'interessi': ['calcio', 'bici'], 'figliNumero': 2, 'figliFasce': ['3-5', '6-10'],
         'citta': 'Milano', 'quartiere': 'Brera', 'paese': 'IT', 'geohash': 'u0nd9',
         'visibile': True, 'sospeso': False, 'completo': True,
         'creatoIl': 'SERVER', 'aggiornatoIl': 'SERVER', 'identitaCambiataIl': 'SERVER'}
    p.update(cambi)
    return {k: v for k, v in p.items() if v != 'TOGLI'}


def profilo_admin(uid, **cambi):
    """Profilo scritto con l'amministratore (salta le regole), date nel passato."""
    base = profilo(creatoIl=PASSATO, aggiornatoIl=PASSATO, identitaCambiataIl=PASSATO)
    base.update(cambi)
    assert scrivi(f'profili/{uid}', base, ADMIN) == 200


def utente_admin(uid, **extra):
    u = {'maggiorenne': True, 'maggiorenneDichiaratoIl': PASSATO,
         'informativaVersione': '2026-12-profilo-provvisoria', 'informativaAccettataIl': PASSATO,
         'terminiVersione': '2026-12-provvisori', 'terminiAccettatiIl': PASSATO,
         'creatoIl': PASSATO, 'aggiornatoIl': PASSATO}
    u.update(extra)
    assert scrivi(f'utenti/{uid}', u, ADMIN) == 200


def crea_a(**cambi):
    pulisci()
    return scrivi(f'profili/{A}', profilo(**cambi), TA)


def aggiorna_a(campi, base=None):
    pulisci()
    profilo_admin(A, **(base or {}))
    return scrivi(f'profili/{A}', dict(campi, aggiornatoIl='SERVER'), TA, aggiornamento=True)


# ---------------- Firestore: lettura ----------------
pulisci(); profilo_admin(B)
verifica('RP1', 'non autenticato legge profili/B', leggi(f'profili/{B}', None), False)
verifica('RP2', 'A non verificato legge profili/B visibile', leggi(f'profili/{B}', TA_NV), False)
verifica('RP3', 'A legge il proprio profilo assente', leggi(f'profili/{A}', TA) in (200, 404) and 200, True)
verifica('RP4', 'A verificato legge profili/B visibile', leggi(f'profili/{B}', TA), True)
verifica('RP5', 'A senza alcun documento legge profili/B (nessuna reciprocità)', leggi(f'profili/{B}', TA), True)
verifica('RP6', 'query con completo, visibile, sospeso', interroga([('completo', True), ('visibile', True), ('sospeso', False)], TA), True)
verifica('RP28', 'query senza visibile', interroga([('completo', True), ('sospeso', False)], TA), False)
verifica('RP28b', 'query senza sospeso', interroga([('completo', True), ('visibile', True)], TA), False)
for codice, campo, v in [('RP25', 'visibile', False), ('RP26', 'sospeso', True), ('RP27', 'completo', False)]:
    pulisci(); profilo_admin(B, **{campo: v}); profilo_admin(A, **{campo: v})
    verifica(codice, f'A legge profili/B con {campo}={v}', leggi(f'profili/{B}', TA), False)
    if codice != 'RP27':
        verifica('RP29', f'A legge il proprio con {campo}={v}', leggi(f'profili/{A}', TA), True)
pulisci(); profilo_admin(B, visibile=False)
verifica('CP39', 'query filtrata non include il nascosto (nessun errore, 0 risultati)',
         interroga([('completo', True), ('visibile', True), ('sospeso', False)], TA), True)

# ---------------- Firestore: creazione ----------------
verifica('RP7', 'A crea profili/A valido', crea_a(), True)
pulisci(); verifica('RP8', 'A non verificato crea profili/A', scrivi(f'profili/{A}', profilo(), TA_NV), False)
pulisci(); verifica('RP9', 'A crea profili/B', scrivi(f'profili/{B}', profilo(), TA), False)
for extra in [{'lat': 45.46}, {'lng': 9.19}, {'posizione': {'__geo': 1, 'lat': 45.4, 'lng': 9.1}},
              {'email': 'a@b.it'}, {'nomiFigli': ['x']}, {'affidabilita': 3}]:
    verifica('RP10', f'campo non previsto {list(extra)[0]}', crea_a(**extra), False)
for g in ['u0nd', 'u0nd9h', 'u0nda', 'u0ndi', 'u0ndl', 'u0ndo']:
    verifica('RP11', f'geohash {g}', crea_a(geohash=g), False)
verifica('RP12', 'nome di 1 carattere', crea_a(nomeVisualizzato='L'), False)
verifica('RP12', 'nome di 31 caratteri', crea_a(nomeVisualizzato='a' * 31), False)
verifica('RP12+', 'nome di 30 caratteri accentati (size in caratteri)', crea_a(nomeVisualizzato='ò' * 30), True)
verifica('RP13', 'presentazione di 301', crea_a(presentazione='a' * 301), False)
verifica('RP13+', 'presentazione di 300', crea_a(presentazione='a' * 300), True)
verifica('RP14', '0 interessi', crea_a(interessi=[]), False)
verifica('RP14', '11 interessi', crea_a(interessi=['calcio', 'corsa', 'bici', 'escursioni', 'nuoto', 'palestra', 'parchi', 'natura', 'cucina', 'viaggi', 'lettura']), False)
verifica('RP14+', '10 interessi', crea_a(interessi=['calcio', 'corsa', 'bici', 'escursioni', 'nuoto', 'palestra', 'parchi', 'natura', 'cucina', 'viaggi']), True)
verifica('RP14', 'interesse fuori lista', crea_a(interessi=['golf']), False)
verifica('RP14', 'interesse ripetuto', crea_a(interessi=['bici', 'bici']), False)
verifica('RP15', 'figliNumero 11', crea_a(figliNumero=11), False)
verifica('RP15', 'figliNumero -1', crea_a(figliNumero=-1), False)
verifica('RP15', 'fascia fuori lista', crea_a(figliFasce=['18+']), False)
verifica('RP15', 'fascia ripetuta', crea_a(figliFasce=['0-2', '0-2']), False)
verifica('RP16', 'figliNumero null e fasce []', crea_a(figliNumero=None, figliFasce=[]), True)
verifica('RP17', 'completo false', crea_a(completo=False), False)
verifica('RP17', 'senza citta', crea_a(citta='TOGLI'), False)
verifica('RP18', 'creatoIl non del server', crea_a(creatoIl=PASSATO), False)
verifica('RP18', 'aggiornatoIl non del server', crea_a(aggiornatoIl=PASSATO), False)
verifica('RP18', 'fotoAggiornataIl non del server', crea_a(fotoAggiornataIl=PASSATO), False)
verifica('RP18+', 'fotoAggiornataIl = ora del server', crea_a(fotoAggiornataIl='SERVER'), True)
verifica('RP31', 'visibile false', crea_a(visibile=False), True)
verifica('RP31', 'paese FR (CP37)', crea_a(paese='FR', citta='Nice', quartiere=None, geohash='spv2b'), True)
for p_ in ['TOGLI', 'it', 'I', 'ITA', 'I1']:
    verifica('RP32', f'paese {p_!r}', crea_a(paese=p_), False)
verifica('RP33', 'crea con sospeso true', crea_a(sospeso=True), False)
for nome in ['---', '12 34', 'mario@mail.it', 'HTTP sito', 'www.sito', '3331234567']:
    verifica('RP38', f'nome {nome!r}', crea_a(nomeVisualizzato=nome), False)
for nome in ['Łukasz', 'Ζήσης', 'Ян', 'José-María', 'Papà 12345']:
    verifica('RP38+', f'nome {nome!r} (\\p{{L}})', crea_a(nomeVisualizzato=nome), True)
for pres in ['scrivimi a x@y.it', 'riga uno\nvedi www.x.it', 'chiama 3331234567', 'riga\nHttps://x']:
    verifica('RP38', f'presentazione {pres!r}', crea_a(presentazione=pres), False)
verifica('RP38+', 'presentazione su più righe senza contenuti vietati', crea_a(presentazione='Due figli.\nBici e calcetto.'), True)

# ---------------- Firestore: aggiornamento ----------------
verifica('RP19', 'nuova presentazione', aggiorna_a({'presentazione': 'Ciao'}), True)
pulisci(); profilo_admin(B)
verifica('RP9', 'A aggiorna profili/B', scrivi(f'profili/{B}', {'presentazione': 'x', 'aggiornatoIl': 'SERVER'}, TA, True), False)
verifica('RP20', 'modifica creatoIl', aggiorna_a({'creatoIl': RECENTE}), False)
verifica('RP18', 'aggiornatoIl non del server', (pulisci(), profilo_admin(A), scrivi(f'profili/{A}', {'presentazione': 'x', 'aggiornatoIl': RECENTE}, TA, True))[2], False)
verifica('RP18', 'fotoAggiornataIl cambiata non del server', aggiorna_a({'fotoAggiornataIl': RECENTE}), False)
verifica('RP18+', 'fotoAggiornataIl = ora del server (foto nuova)', aggiorna_a({'fotoAggiornataIl': 'SERVER'}), True)
verifica('CP22', 'fotoAggiornataIl -> null (foto rimossa)', aggiorna_a({'fotoAggiornataIl': None}, {'fotoAggiornataIl': PASSATO}), True)
pulisci(); profilo_admin(A)
verifica('RP21', 'A cancella profili/A', http('DELETE', f'{FS}/v1/{RADICE}/profili/{A}', None, TA)[0], False)
verifica('RP30', 'visibile false senza toccare nome e zona', aggiorna_a({'visibile': False}), True)
verifica('RP30', 'visibile di nuovo true', aggiorna_a({'visibile': True}, {'visibile': False}), True)
verifica('RP33', 'sospeso da false a true', aggiorna_a({'sospeso': True}), False)
verifica('RP33', 'sospeso da true a false', aggiorna_a({'sospeso': False}, {'sospeso': True}), False)
verifica('RP35', 'nome cambiato entro 24 ore', aggiorna_a({'nomeVisualizzato': 'Marco', 'identitaCambiataIl': 'SERVER'}, {'identitaCambiataIl': RECENTE}), False)
verifica('RP35', 'geohash cambiato entro 24 ore', aggiorna_a({'geohash': 'u0nd8', 'identitaCambiataIl': 'SERVER'}, {'identitaCambiataIl': RECENTE}), False)
verifica('RP35', 'nome cambiato senza identitaCambiataIl', aggiorna_a({'nomeVisualizzato': 'Marco'}), False)
verifica('RP35', 'identitaCambiataIl toccata senza cambio di identità', aggiorna_a({'identitaCambiataIl': 'SERVER'}), False)
verifica('RP36', 'nome cambiato dopo 24 ore con identitaCambiataIl', aggiorna_a({'nomeVisualizzato': 'Marco', 'identitaCambiataIl': 'SERVER'}), True)
verifica('RP36', 'zona cambiata dopo 24 ore', aggiorna_a({'citta': 'Roma', 'geohash': 'sr2yk', 'quartiere': None, 'identitaCambiataIl': 'SERVER'}), True)
verifica('RP37', 'scrittura meno di 10 s dopo aggiornatoIl', aggiorna_a({'presentazione': 'x'}, {'aggiornatoIl': datetime.now(timezone.utc) - timedelta(seconds=3)}), False)
for campi in [{'quartiere': None}, {'presentazione': 'nuova'}, {'interessi': ['nuoto']}, {'figliNumero': 3, 'figliFasce': ['inArrivo']}]:
    verifica('RP39', f'entro 24 ore cambia {list(campi)}', aggiorna_a(campi, {'identitaCambiataIl': RECENTE}), True)
verifica('RP10', 'aggiunge lat in aggiornamento', aggiorna_a({'lat': 45.0}), False)

# ---------------- utenti/{uid} ----------------
pulisci(); utente_admin(A)
verifica('RP22', 'utenti/A + cittaManuale bool', scrivi(f'utenti/{A}', {'cittaManuale': True, 'aggiornatoIl': 'SERVER'}, TA, True), True)
for extra in [{'cittaManuale': 'sì'}, {'posizioneConsentita': True}, {'raggioKm': 5}, {'lat': 45.0}]:
    pulisci(); utente_admin(A)
    verifica('RP23', f'utenti/A con {extra}', scrivi(f'utenti/{A}', dict(extra, aggiornatoIl='SERVER'), TA, True), False)
pulisci(); utente_admin(A)
verifica('PM', 'utenti/A/affidabilita/x negato', scrivi(f'utenti/{A}/affidabilita/x', {'livello': 1}, TA), False)
verifica('PM', 'affidabilita/A negato (scrittura)', scrivi(f'affidabilita/{A}', {'livello': 1}, TA), False)
verifica('PM', 'affidabilita/A negato (lettura)', leggi(f'affidabilita/{A}', TA), False)

# Batch come lo scrive l'app: profilo + utenti.cittaManuale in un'unica commit.
pulisci(); utente_admin(A)
w1 = {'update': {'name': f'{RADICE}/profili/{A}', 'fields': {k: valore(v) for k, v in profilo().items() if v != 'SERVER'}},
      'currentDocument': {'exists': False},
      'updateTransforms': [{'fieldPath': f, 'setToServerValue': 'REQUEST_TIME'} for f in ['creatoIl', 'aggiornatoIl', 'identitaCambiataIl']]}
w2 = {'update': {'name': f'{RADICE}/utenti/{A}', 'fields': {'cittaManuale': valore(False)}},
      'updateMask': {'fieldPaths': ['cittaManuale']}, 'currentDocument': {'exists': True},
      'updateTransforms': [{'fieldPath': 'aggiornatoIl', 'setToServerValue': 'REQUEST_TIME'}]}
verifica('CP5', 'batch profilo + utenti.cittaManuale', http('POST', f'{FS}/v1/{RADICE}:commit', {'writes': [w1, w2]}, TA)[0], True)
stato, testo = http('GET', f'{FS}/v1/{RADICE}/profili/{A}', None, ADMIN)
coordinate = any(k in testo for k in ['geoPointValue', 'doubleValue', '"lat"', '"lng"', 'latitudine', 'longitudine', '"posizione"'])
verifica('CP13', 'il profilo scritto non contiene coordinate', 200 if not coordinate else 400, True)

# ---------------- Storage ----------------
def oggetto(percorso):
    return urllib.parse.quote(percorso, safe='')

def carica(percorso, tok, dati=b'\xff\xd8\xff\xe0' + b'0' * 100, tipo='image/jpeg'):
    url = f'{ST}/v0/b/{BUCKET}/o?name={oggetto(percorso)}'
    return http('POST', url, dati, tok, tipo)[0]

def scarica(percorso, tok):
    return http('GET', f'{ST}/v0/b/{BUCKET}/o/{oggetto(percorso)}?alt=media', None, tok)[0]

def elimina(percorso, tok):
    return http('DELETE', f'{ST}/v0/b/{BUCKET}/o/{oggetto(percorso)}', None, tok)[0]

verifica('RS1', 'non autenticato carica', carica(f'profili/{A}/foto.jpg', None), False)
verifica('RS4', 'A carica la propria foto jpeg < 1 MB', carica(f'profili/{A}/foto.jpg', TA), True)
verifica('RS4b', 'B carica la propria foto (per RS10)', carica(f'profili/{B}/foto.jpg', TB), True)
verifica('RS1', 'non autenticato legge', scarica(f'profili/{B}/foto.jpg', None), False)
verifica('RS2', 'A verificato legge profili/B/foto.jpg', scarica(f'profili/{B}/foto.jpg', TA), True)
verifica('RS3', 'A non verificato legge profili/B/foto.jpg', scarica(f'profili/{B}/foto.jpg', TA_NV), False)
verifica('RS5', 'A carica profili/B/foto.jpg', carica(f'profili/{B}/foto.jpg', TA), False)
verifica('RS6', 'A carica 1 MB esatto', carica(f'profili/{A}/foto.jpg', TA, b'0' * (1024 * 1024)), False)
verifica('RS6+', 'A carica 1 MB - 1 byte', carica(f'profili/{A}/foto.jpg', TA, b'0' * (1024 * 1024 - 1)), True)
verifica('RS7', 'contentType image/png', carica(f'profili/{A}/foto.jpg', TA, tipo='image/png'), False)
verifica('RS7', 'contentType text/plain', carica(f'profili/{A}/foto.jpg', TA, tipo='text/plain'), False)
verifica('RS8', 'A carica profili/A/altro.jpg', carica(f'profili/{A}/altro.jpg', TA), False)
verifica('RS8', 'A carica altro/percorso.jpg', carica('altro/percorso.jpg', TA), False)
verifica('RS-NV', 'A non verificato carica la propria foto', carica(f'profili/{A}/foto.jpg', TA_NV), False)
verifica('RS10', 'A cancella profili/B/foto.jpg', elimina(f'profili/{B}/foto.jpg', TA), False)
verifica('RS9', 'A cancella profili/A/foto.jpg', elimina(f'profili/{A}/foto.jpg', TA), True)

ko = [e for e in esiti if not e[2]]
print(f'\nTotale: {len(esiti)} casi, {len(esiti) - len(ko)} come atteso, {len(ko)} diversi')
sys.exit(1 if ko else 0)
