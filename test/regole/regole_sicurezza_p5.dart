// Correzioni del controllo di sicurezza P5 (docs/SICUREZZA.md §8):
// SEC-013 (eventi di chi mi ha bloccato), SEC-014 (query degli eventi solo
// nell'area di ricerca e senza eventi passati), SEC-015 (al massimo 10 cambi
// di `areaRicerca` al giorno). Casi minimi scritti dallo sviluppatore insieme
// alle regole (branch fix/P5-sicurezza); il tester può ampliarli (AT18–AT20).
//
// Consentito = HTTP 200, negato = HTTP 403 (vedi casoRegola).

import 'package:flutter_test/flutter_test.dart';

import 'aiuti_m3_m4.dart';
import 'emulatore.dart';

/// Celle di 4 caratteri: Milano (vicina alla cella `u0nd9` dei profili di
/// prova) e Palermo (lontanissima).
const String _milano = 'u0nd';
const String _palermo = 'sqc8';

/// Documenti `utenti` e profili di A, B, C (zona `u0nd9`, Milano).
Future<void> _base() async {
  for (final u in [uidA, uidB, uidC]) {
    await profiloAdmin(u);
    await utenteAdmin(u);
  }
}

/// Un evento attivo di [org] (accesso amministrativo, salta le regole).
Future<void> _evento(
  String id, {
  String org = uidA,
  String cella = _milano,
  DateTime? inizio,
}) {
  final i = inizio ?? ora().add(const Duration(days: 3));
  return adminScrivi('eventi/$id', {
    'organizzatore': org,
    'titolo': 'Partita al parco',
    'descrizione': 'Giochiamo a pallone con i bimbi nel pomeriggio',
    'conBambini': true,
    'fasceBambini': ['3-5'],
    'inizio': i,
    'fine': i.add(const Duration(hours: 2)),
    'luogoNome': 'Parco Sempione',
    'indirizzo': '',
    'comune': 'Milano',
    'luogo': const Punto(45.4642, 9.1900),
    'geohash4': cella,
    'luogoPubblicoConfermato': true,
    'maxPartecipanti': 10,
    'numeroPartecipanti': 1,
    'gratuito': true,
    'notaCosto': '',
    'stato': 'attivo',
    'motivoAnnullamento': '',
    'annullatoIl': null,
    'cambioImportanteIl': null,
    'creatoIl': fa(giorni: 1),
    'aggiornatoIl': fa(giorni: 1),
  });
}

/// Query degli eventi con i filtri dati (più `stato == attivo`).
Future<int> _query(
  String tok, {
  List<String>? celle = const [_milano],
  DateTime? da,
  bool conData = true,
  String? organizzatore,
  int limit = 20,
}) => interrogaColl(
  'eventi',
  tok,
  filtri: [
    if (celle != null) ('geohash4', 'IN', celle),
    ('stato', 'EQUAL', 'attivo'),
    if (conData) ('inizio', 'GREATER_THAN_OR_EQUAL', da ?? ora()),
    if (organizzatore != null) ('organizzatore', 'EQUAL', organizzatore),
  ],
  limit: limit,
);

/// Cambio di `areaRicerca` di A con il contatore dato.
Future<int> _cambiaArea(
  String cella, {
  Object? giorno,
  Object? numero,
  bool conContatore = true,
}) => commit([
  Scr.aggiorna('utenti/$uidA', {
    'areaRicerca': cella,
    if (conContatore) 'areaGiorno': giorno ?? oggiUtc(),
    if (conContatore) 'areeNelGiorno': ?numero,
    'aggiornatoIl': server,
  }),
], tA);

/// Documento `utenti/A` con area e contatore già presenti.
Future<void> _utenteConArea({
  String area = 'u0nd9',
  DateTime? giorno,
  int numero = 1,
}) async {
  await adminScrivi('utenti/$uidA', {
    'maggiorenne': true,
    'maggiorenneDichiaratoIl': fa(giorni: 2),
    'informativaVersione': '2026-12-provvisoria',
    'informativaAccettataIl': fa(giorni: 2),
    'terminiVersione': '2026-12-provvisori',
    'terminiAccettatiIl': fa(giorni: 2),
    'creatoIl': fa(giorni: 2),
    'aggiornatoIl': fa(giorni: 2),
    'areaRicerca': area,
    'areaGiorno': giorno ?? oggiUtc(),
    'areeNelGiorno': numero,
  });
}

void definisciRegoleSicurezzaP5() {
  setUp(() async {
    if (motivoSalto == null) await pulisci();
  });

  group('SEC-014 query degli eventi nell\'area e senza eventi passati', () {
    casoRegola(
      'SEC-014',
      'celle di Milano, da adesso (query dell\'app)',
      Esito.consentito,
      () async {
        await _base();
        await _evento('e1');
        return _query(tB);
      },
    );
    casoRegola(
      'SEC-014',
      'evento iniziato da 6 ore (dentro le 12 ore di tolleranza)',
      Esito.consentito,
      () async {
        await _base();
        await _evento('e1');
        return _query(tB, da: fa(ore: 6));
      },
    );
    casoRegola('SEC-014', 'senza filtro sulle celle', Esito.negato, () async {
      await _base();
      await _evento('e1');
      return _query(tB, celle: null);
    });
    casoRegola('SEC-014', 'celle di Palermo da Milano', Esito.negato, () async {
      await _base();
      await _evento('e1', cella: _palermo);
      return _query(tB, celle: [_palermo]);
    });
    casoRegola(
      'SEC-014',
      'celle sparse (Milano + Palermo)',
      Esito.negato,
      () async {
        await _base();
        await _evento('e1');
        return _query(tB, celle: [_milano, _palermo]);
      },
    );
    casoRegola('SEC-014', 'senza filtro sulla data', Esito.negato, () async {
      await _base();
      await _evento('e1');
      return _query(tB, conData: false);
    });
    casoRegola(
      'SEC-014',
      'data minima di 2 giorni fa (eventi passati)',
      Esito.negato,
      () async {
        await _base();
        await _evento('e1');
        return _query(tB, da: fa(giorni: 2));
      },
    );
    casoRegola(
      'SEC-014',
      'area di ricerca a Palermo: celle di Palermo consentite',
      Esito.consentito,
      () async {
        await _base();
        await _utenteConArea(area: 'sqc8x');
        await _evento('e1', cella: _palermo);
        return _query(tA, celle: [_palermo]);
      },
    );
    casoRegola(
      'SEC-014',
      'area di ricerca a Palermo: celle di Milano negate',
      Esito.negato,
      () async {
        await _base();
        await _utenteConArea(area: 'sqc8x');
        await _evento('e1');
        return _query(tA);
      },
    );
  });

  // Le regole di una query per area non possono leggere i blocchi evento per
  // evento: le query per organizzatore sono ammesse solo su se stessi.
  group('SEC-013 eventi di chi mi ha bloccato', () {
    casoRegola(
      'SEC-013',
      'B ha bloccato C: C cerca gli eventi con organizzatore == B',
      Esito.negato,
      () async {
        await _base();
        await bloccoAdmin(uidB, uidC);
        await _evento('e1', org: uidB);
        return _query(tC, organizzatore: uidB);
      },
    );
    casoRegola(
      'SEC-013',
      'C ha bloccato B: C cerca gli eventi con organizzatore == B',
      Esito.negato,
      () async {
        await _base();
        await bloccoAdmin(uidC, uidB);
        await _evento('e1', org: uidB);
        return _query(tC, organizzatore: uidB);
      },
    );
    casoRegola(
      'SEC-013',
      'senza blocchi: C cerca gli eventi con organizzatore == B',
      Esito.negato,
      () async {
        await _base();
        await _evento('e1', org: uidB);
        return _query(tC, organizzatore: uidB);
      },
    );
    casoRegola(
      'SEC-013',
      'B ha bloccato C: query per area di C (rischio residuo documentato)',
      Esito.consentito,
      () async {
        await _base();
        await bloccoAdmin(uidB, uidC);
        await _evento('e1', org: uidB);
        return _query(tC);
      },
    );
    casoRegola(
      'SEC-013',
      'B cerca i propri eventi (organizzatore == B)',
      Esito.consentito,
      () async {
        await _base();
        await bloccoAdmin(uidB, uidC);
        await _evento('e1', org: uidB);
        return _query(tB, organizzatore: uidB);
      },
    );
  });

  group('SEC-015 al massimo 10 cambi di area di ricerca al giorno', () {
    casoRegola(
      'SEC-015',
      'primo cambio di oggi con contatore 1',
      Esito.consentito,
      () async {
        await _base();
        return _cambiaArea('sr2yk', numero: 1);
      },
    );
    casoRegola('SEC-015', 'cambio senza contatore', Esito.negato, () async {
      await _base();
      return _cambiaArea('sr2yk', conContatore: false);
    });
    casoRegola(
      'SEC-015',
      'decimo cambio di oggi (contatore da 9 a 10)',
      Esito.consentito,
      () async {
        await _base();
        await _utenteConArea(numero: 9);
        return _cambiaArea('sr2yk', numero: 10);
      },
    );
    casoRegola(
      'SEC-015',
      'undicesimo cambio di oggi (contatore da 10 a 11)',
      Esito.negato,
      () async {
        await _base();
        await _utenteConArea(numero: 10);
        return _cambiaArea('sr2yk', numero: 11);
      },
    );
    casoRegola(
      'SEC-015',
      'contatore azzerato a 1 nello stesso giorno',
      Esito.negato,
      () async {
        await _base();
        await _utenteConArea(numero: 10);
        return _cambiaArea('sr2yk', numero: 1);
      },
    );
    casoRegola(
      'SEC-015',
      'contatore di ieri a 10: oggi si riparte da 1',
      Esito.consentito,
      () async {
        await _base();
        await _utenteConArea(
          numero: 10,
          giorno: oggiUtc().subtract(const Duration(days: 1)),
        );
        return _cambiaArea('sr2yk', numero: 1);
      },
    );
    casoRegola(
      'SEC-015',
      'giorno del contatore nel futuro',
      Esito.negato,
      () async {
        await _base();
        return _cambiaArea(
          'sr2yk',
          numero: 1,
          giorno: oggiUtc().add(const Duration(days: 1)),
        );
      },
    );
    casoRegola(
      'SEC-015',
      'contatore cambiato senza cambiare area',
      Esito.negato,
      () async {
        await _base();
        await _utenteConArea(numero: 10);
        return commit([
          Scr.aggiorna('utenti/$uidA', {
            'areeNelGiorno': 0,
            'aggiornatoIl': server,
          }),
        ], tA);
      },
    );
    casoRegola(
      'SEC-015',
      'area e contatore già alla creazione di utenti',
      Esito.negato,
      () async {
        return commit([
          Scr.crea('utenti/$uidD', {
            'maggiorenne': true,
            'maggiorenneDichiaratoIl': server,
            'informativaVersione': '2026-12-provvisoria',
            'informativaAccettataIl': server,
            'terminiVersione': '2026-12-provvisori',
            'terminiAccettatiIl': server,
            'creatoIl': server,
            'aggiornatoIl': server,
            'areaRicerca': 'u0nd9',
            'areaGiorno': oggiUtc(),
            'areeNelGiorno': 0,
          }),
        ], token(uidD));
      },
    );
  });
}
