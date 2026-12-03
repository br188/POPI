// Finti (fake) per il profilo: repository, posizione, geocoder, selettore immagini.
//
// Uso:
//   ProviderScope(overrides: [
//     repositoryProfiliProvider.overrideWithValue(RepositoryProfiliFinto()),
//     servizioPosizioneProvider.overrideWithValue(ServizioPosizioneFinto()),
//     servizioGeocodificaProvider.overrideWithValue(ServizioGeocodificaFinto()),
//     selettoreImmaginiProvider.overrideWithValue(SelettoreImmaginiFinto()),
//   ])
// Anche il tester e il designer possono importarli da `test/providers/finti_profilo.dart`.

import 'dart:async';
import 'dart:typed_data';

import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/bozza_profilo.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/zona.dart';
import 'package:popi/services/firebase_repository_profili.dart';
import 'package:popi/services/repository_profili.dart';
import 'package:popi/services/servizio_foto.dart';
import 'package:popi/services/servizio_geocodifica.dart';
import 'package:popi/services/servizio_posizione.dart';

/// Profilo completo e valido, comodo nei test.
Profilo profiloCompleto({
  String nome = 'Luca',
  DateTime? adesso,
  DateTime? identitaCambiataIl,
  DateTime? aggiornatoIl,
  DateTime? fotoAggiornataIl,
  String? quartiere = 'Brera',
  bool visibile = true,
  bool completo = true,
  bool senzaZona = false,
  DateTime? zonaCambiataIl,
}) {
  final data = adesso ?? DateTime.utc(2026, 12, 1, 10);
  return Profilo(
    nomeVisualizzato: nome,
    fotoAggiornataIl: fotoAggiornataIl,
    presentazione: '',
    interessi: const ['calcio', 'bici'],
    figliNumero: 2,
    figliFasce: const ['3-5', '6-10'],
    citta: senzaZona ? null : 'Milano',
    quartiere: senzaZona ? null : quartiere,
    paese: senzaZona ? null : 'IT',
    geohash: senzaZona ? null : 'u0nd9',
    visibile: visibile,
    sospeso: false,
    completo: completo,
    creatoIl: data,
    aggiornatoIl: aggiornatoIl ?? data,
    identitaCambiataIl: identitaCambiataIl ?? data,
    zonaCambiataIl: zonaCambiataIl,
  );
}

/// Repository profili finto, in memoria.
///
/// Con [profiloPerChiunque] restituisce un profilo completo per ogni uid
/// senza profilo impostato: utile ai test di M0 che si aspettano Home.
class RepositoryProfiliFinto implements RepositoryProfili {
  RepositoryProfiliFinto({this.profiloPerChiunque = false});

  final bool profiloPerChiunque;
  final Map<String, Profilo> profili = {};
  final Map<String, bool> cittaManuale = {};
  final Map<String, Uint8List> foto = {};
  final StreamController<String> _modifiche =
      StreamController<String>.broadcast();

  /// Errore della prossima operazione con quel nome (es. 'caricaFoto').
  final Map<String, ErroreProfilo> prossimiErrori = {};

  /// Se impostato, le scritture attendono questo completer.
  Completer<void>? attesa;

  /// Nomi delle operazioni chiamate, in ordine.
  final List<String> chiamate = [];

  /// Ultime mappe "come le scriverebbe Firestore" (con 'ORA' al posto
  /// dell'ora del server).
  Map<String, Object?>? ultimaCreazione;
  Map<String, Object?>? ultimoAggiornamento;
  bool? ultimaCittaManuale;

  /// Imposta direttamente un profilo (o lo cancella con `null`).
  void imposta(String uid, Profilo? profilo) {
    if (profilo == null) {
      profili.remove(uid);
    } else {
      profili[uid] = profilo;
    }
    _modifiche.add(uid);
  }

  Profilo? _leggi(String uid) =>
      profili[uid] ?? (profiloPerChiunque ? profiloCompleto() : null);

  Future<void> _prima(String nome) async {
    chiamate.add(nome);
    if (attesa != null) await attesa!.future;
    final errore = prossimiErrori.remove(nome);
    if (errore != null) throw EccezioneProfilo(errore);
  }

  @override
  Stream<Profilo?> osservaProfilo(String uid) async* {
    yield _leggi(uid);
    yield* _modifiche.stream.where((u) => u == uid).map(_leggi);
  }

  @override
  Future<void> caricaFoto(String uid, Uint8List jpeg) async {
    await _prima('caricaFoto');
    foto[uid] = jpeg;
  }

  @override
  Future<void> eliminaFoto(String uid) async {
    await _prima('eliminaFoto');
    foto.remove(uid);
  }

  @override
  Future<String?> urlFoto(String uid) async {
    await _prima('urlFoto');
    return foto.containsKey(uid) ? 'https://finto/$uid/foto.jpg' : null;
  }

  @override
  Future<void> creaProfilo(
    String uid,
    DatiProfilo dati, {
    required bool conFoto,
  }) async {
    await _prima('creaProfilo');
    final adesso = DateTime.now();
    ultimaCreazione = datiCreazioneProfilo(dati, 'ORA', conFoto: conFoto);
    imposta(
      uid,
      Profilo.fromMap(
        ultimaCreazione!.map((k, v) => MapEntry(k, v == 'ORA' ? adesso : v)),
      ),
    );
  }

  @override
  Future<void> aggiornaProfilo(
    String uid, {
    required Profilo originale,
    required DatiProfilo nuovi,
    CambioFoto foto = CambioFoto.invariata,
  }) async {
    await _prima('aggiornaProfilo');
    final adesso = DateTime.now();
    ultimoAggiornamento = datiAggiornamentoProfilo(
      originale,
      nuovi,
      'ORA',
      foto: foto,
    );
    final mappa = originale.toMap()
      ..addAll(
        ultimoAggiornamento!.map(
          (k, v) => MapEntry(k, v == 'ORA' ? adesso : v),
        ),
      );
    imposta(uid, Profilo.fromMap(mappa));
  }

  /// P5.0: imposta la zona di casa (stessa mappa del repository vero).
  @override
  Future<void> impostaZona(
    String uid,
    Zona zona, {
    required bool mostraQuartiere,
  }) async {
    await _prima('impostaZona');
    final adesso = DateTime.now();
    ultimoAggiornamento = datiImpostaZona(
      zona,
      'ORA',
      mostraQuartiere: mostraQuartiere,
    );
    ultimaCittaManuale = zona.manuale;
    cittaManuale[uid] = zona.manuale;
    _applica(uid, adesso);
  }

  /// P5.0: toglie la zona di casa e cancella `cittaManuale`.
  @override
  Future<void> togliZona(String uid) async {
    await _prima('togliZona');
    final adesso = DateTime.now();
    ultimoAggiornamento = datiTogliZona('ORA');
    ultimaCittaManuale = null;
    cittaManuale.remove(uid);
    _applica(uid, adesso);
  }

  void _applica(String uid, DateTime adesso) {
    final attuale = _leggi(uid);
    if (attuale == null)
      throw const EccezioneProfilo(ErroreProfilo.sconosciuto);
    final mappa = attuale.toMap()
      ..addAll(
        ultimoAggiornamento!.map(
          (k, v) => MapEntry(k, v == 'ORA' ? adesso : v),
        ),
      );
    imposta(uid, Profilo.fromMap(mappa));
  }
}

/// Posizione finta: registra le chiamate e restituisce [punto].
class ServizioPosizioneFinto implements ServizioPosizione {
  ServizioPosizioneFinto({
    this.punto = const Punto(45.4642035, 9.189982),
    this.attivi = true,
    this.permesso = PermessoPosizione.concesso,
    this.dopoRichiesta = PermessoPosizione.concesso,
    this.scadeIlTempo = false,
  });

  Punto punto;
  bool attivi;
  PermessoPosizione permesso;

  /// Esito della richiesta del permesso del sistema.
  PermessoPosizione dopoRichiesta;

  /// Se `true`, la lettura lancia `TimeoutException`.
  bool scadeIlTempo;

  int richiestePermesso = 0;
  int letture = 0;
  int impostazioniApp = 0;
  int impostazioniPosizione = 0;

  @override
  Future<bool> serviziAttivi() async => attivi;

  @override
  Future<PermessoPosizione> statoPermesso() async => permesso;

  @override
  Future<PermessoPosizione> richiediPermesso() async {
    richiestePermesso++;
    permesso = dopoRichiesta;
    return permesso;
  }

  @override
  Future<Punto> leggiUnaVolta({required Duration attesa}) async {
    letture++;
    if (scadeIlTempo) throw TimeoutException('finto', attesa);
    return punto;
  }

  @override
  Future<bool> apriImpostazioniApp() async {
    impostazioniApp++;
    return true;
  }

  @override
  Future<bool> apriImpostazioniPosizione() async {
    impostazioniPosizione++;
    return true;
  }
}

/// Geocoder finto: registra i punti ricevuti.
class ServizioGeocodificaFinto implements ServizioGeocodifica {
  ServizioGeocodificaFinto({
    this.luogoInverso = const LuogoGeocodificato(
      citta: 'Milano',
      quartiere: 'Brera',
      provincia: 'MI',
      paese: 'IT',
    ),
    List<LuogoGeocodificato>? risultatiDiretti,
  }) : risultatiDiretti =
           risultatiDiretti ??
           const [
             LuogoGeocodificato(
               citta: 'Milano',
               provincia: 'MI',
               paese: 'IT',
               punto: Punto(45.4642, 9.19),
             ),
           ];

  LuogoGeocodificato? luogoInverso;
  List<LuogoGeocodificato> risultatiDiretti;

  /// Se impostato, la prossima chiamata fallisce con questo errore.
  ErroreProfilo? prossimoErrore;

  final List<Punto> puntiRicevuti = [];
  final List<String> testiCercati = [];

  void _forseErrore() {
    final e = prossimoErrore;
    if (e != null) {
      prossimoErrore = null;
      throw EccezioneProfilo(e);
    }
  }

  @override
  Future<LuogoGeocodificato?> inversa(Punto centroCella) async {
    puntiRicevuti.add(centroCella);
    _forseErrore();
    return luogoInverso;
  }

  @override
  Future<List<LuogoGeocodificato>> diretta(String testo) async {
    testiCercati.add(testo);
    _forseErrore();
    return risultatiDiretti;
  }
}

/// Selettore immagini finto: restituisce [byte] (o `null` = annullato).
class SelettoreImmaginiFinto implements SelettoreImmagini {
  SelettoreImmaginiFinto({this.byte, this.errore});

  Uint8List? byte;
  ErroreProfilo? errore;
  final List<SorgenteFoto> sorgenti = [];

  @override
  Future<Uint8List?> scegli(SorgenteFoto sorgente) async {
    sorgenti.add(sorgente);
    final e = errore;
    if (e != null) throw EccezioneProfilo(e);
    return byte;
  }
}
