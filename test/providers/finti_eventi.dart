// Finti degli eventi (P5.2) per i test di provider e schermate e per il
// designer: un RepositoryEventi in memoria che imita le transazioni
// T1–T5 e T8 (posti, contatore, stati) e un ServizioLuogo con risultati
// fissi. Uso:
//
//   final eventi = RepositoryEventiFinto(orologio: () => adesso)
//     ..aggiungiDatiDiProva(adesso);
//   ProviderContainer.test(overrides: [
//     repositoryEventiProvider.overrideWithValue(eventi),
//     servizioLuogoProvider.overrideWithValue(ServizioLuogoFinto()),
//   ]);

import 'dart:async';

import 'package:popi/core/geo/geohash.dart';
import 'package:popi/models/costanti_eventi.dart';
import 'package:popi/models/errore_eventi.dart';
import 'package:popi/models/evento.dart';
import 'package:popi/models/riepilogo_chat_evento.dart';
import 'package:popi/models/segnalazione.dart';
import 'package:popi/services/repository_eventi.dart';
import 'package:popi/services/servizio_luogo.dart';

class _CursoreFinto extends CursoreEventi {
  const _CursoreFinto(this.posizione);
  final int posizione;
}

/// Un evento di prova a Milano (Parco Sempione, `u0nd`), modificabile.
Evento eventoDiProva({
  String id = 'ev1',
  String organizzatore = 'ORG',
  DateTime? inizio,
  Duration durata = const Duration(hours: 2),
  int max = 8,
  int numero = 1,
  StatoEvento stato = StatoEvento.attivo,
  bool conBambini = true,
  bool gratuito = true,
  Punto luogo = const Punto(45.4723, 9.1767),
  String titolo = 'Calcetto e merenda al parco',
  DateTime? cambioImportanteIl,
}) {
  final i = inizio ?? DateTime(2026, 12, 14, 10);
  return Evento(
    id: id,
    organizzatore: organizzatore,
    titolo: titolo,
    descrizione: 'Partitella e poi merenda tutti insieme.',
    conBambini: conBambini,
    fasceBambini: conBambini ? const ['3-5', '6-10'] : const [],
    inizio: i,
    fine: i.add(durata),
    luogoNome: 'Parco Sempione, ingresso Arco della Pace',
    indirizzo: 'Piazza Sempione',
    comune: 'Milano',
    luogo: luogo,
    geohash4: codificaGeohash(luogo, 4),
    maxPartecipanti: max,
    numeroPartecipanti: numero,
    gratuito: gratuito,
    notaCosto: gratuito ? '' : 'Ingresso 5 €',
    stato: stato,
    cambioImportanteIl: cambioImportanteIl,
    creatoIl: i.subtract(const Duration(days: 3)),
    aggiornatoIl: i.subtract(const Duration(days: 3)),
  );
}

/// [RepositoryEventi] in memoria.
class RepositoryEventiFinto implements RepositoryEventi {
  RepositoryEventiFinto({DateTime Function()? orologio})
    : _ora = orologio ?? DateTime.now;

  final DateTime Function() _ora;

  final Map<String, Evento> eventi = {};

  /// Partecipanti per evento: uid → iscrittoIl.
  final Map<String, Map<String, DateTime>> partecipanti = {};

  /// Riepiloghi per utente: eventoId → lettoFinoA.
  final Map<String, Map<String, DateTime>> riepiloghi = {};

  /// Eventi non leggibili (blocco, rimosso): `nonDisponibile`.
  final Set<String> illeggibili = {};

  /// Errore forzato per la prossima operazione di scrittura.
  ErroreEventi? erroreScrittura;

  /// Errore forzato per `cerca`.
  ErroreEventi? erroreCerca;

  /// Eventi creati oggi per utente (contatore di §5.3).
  final Map<String, int> creatiOggi = {};

  final List<Segnalazione> segnalazioni = [];
  final List<(String, String)> letture = [];
  int ricerche = 0;
  int _prossimoId = 1;

  final _cambi = StreamController<void>.broadcast();

  void _notifica() => _cambi.add(null);

  Stream<T> _osserva<T>(T Function() leggi) async* {
    yield leggi();
    await for (final _ in _cambi.stream) {
      yield leggi();
    }
  }

  /// Aggiunge [e] con l'organizzatore come partecipante e i suoi [altri].
  void aggiungi(Evento e, {List<String> altri = const []}) {
    eventi[e.id] = e.copia(numeroPartecipanti: 1 + altri.length);
    final iscritto = e.creatoIl ?? _ora();
    partecipanti[e.id] = {
      e.organizzatore: iscritto,
      for (final u in altri) u: iscritto,
    };
    for (final u in [e.organizzatore, ...altri]) {
      (riepiloghi[u] ??= {})[e.id] = iscritto;
    }
    _notifica();
  }

  /// Tre eventi a Milano dopo [adesso] (uno pieno, uno di solo papà a
  /// pagamento) e uno a Roma (fuori raggio).
  void aggiungiDatiDiProva(DateTime adesso) {
    aggiungi(
      eventoDiProva(id: 'e1', inizio: adesso.add(const Duration(days: 1))),
    );
    aggiungi(
      eventoDiProva(
        id: 'e2',
        organizzatore: 'ORG2',
        inizio: adesso.add(const Duration(days: 2)),
        max: 2,
      ),
      altri: ['P1'],
    );
    aggiungi(
      eventoDiProva(
        id: 'e3',
        inizio: adesso.add(const Duration(days: 3)),
        conBambini: false,
        gratuito: false,
        titolo: 'Birra e chiacchiere',
      ),
    );
    aggiungi(
      eventoDiProva(
        id: 'roma',
        inizio: adesso.add(const Duration(days: 1)),
        luogo: const Punto(41.9028, 12.4964),
      ),
    );
  }

  Never _fallisci(ErroreEventi e) => throw EccezioneEventi(e);

  void _controllaErrore() {
    final e = erroreScrittura;
    if (e != null) {
      erroreScrittura = null;
      _fallisci(e);
    }
  }

  @override
  Future<PaginaEventi> cerca({
    required List<String> celle,
    required DateTime da,
    required DateTime a,
    bool soloGratuiti = false,
    bool? conBambini,
    CursoreEventi? dopo,
  }) async {
    ricerche++;
    final errore = erroreCerca;
    if (errore != null) _fallisci(errore);
    final tutti =
        eventi.values
            .where(
              (e) =>
                  celle.contains(e.geohash4) &&
                  e.stato == StatoEvento.attivo &&
                  !e.inizio.isBefore(da) &&
                  e.inizio.isBefore(a) &&
                  (!soloGratuiti || e.gratuito) &&
                  (conBambini == null || e.conBambini == conBambini),
            )
            .toList()
          ..sort((x, y) {
            final c = x.inizio.compareTo(y.inizio);
            return c != 0 ? c : x.id.compareTo(y.id);
          });
    final da0 = dopo is _CursoreFinto ? dopo.posizione : 0;
    final pagina = tutti.skip(da0).take(CostantiEventi.paginaEventi).toList();
    return PaginaEventi(
      eventi: pagina,
      cursore: pagina.isEmpty ? null : _CursoreFinto(da0 + pagina.length),
      daCache: false,
      piena: pagina.length >= CostantiEventi.paginaEventi,
    );
  }

  @override
  Stream<Evento?> ascoltaEvento(String id) {
    if (illeggibili.contains(id)) {
      return Stream.error(const EccezioneEventi(ErroreEventi.nonDisponibile));
    }
    return _osserva(() => eventi[id]);
  }

  @override
  Future<Evento?> leggiEvento(String id) async =>
      illeggibili.contains(id) ? null : eventi[id];

  @override
  Stream<Partecipazione?> ascoltaMiaPartecipazione(String me, String id) =>
      _osserva(() {
        final iscritto = partecipanti[id]?[me];
        return iscritto == null
            ? null
            : Partecipazione(uid: me, iscrittoIl: iscritto);
      });

  @override
  Stream<List<Partecipazione>> ascoltaPartecipanti(String id) => _osserva(
    () => [
      for (final e in (partecipanti[id] ?? const {}).entries)
        Partecipazione(uid: e.key, iscrittoIl: e.value),
    ],
  );

  @override
  Stream<List<RiepilogoChatEvento>> ascoltaMieiRiepiloghi(String me) =>
      _osserva(
        () => [
          for (final e in (riepiloghi[me] ?? const {}).entries)
            RiepilogoChatEvento(
              chatId: idChatEvento(e.key),
              eventoId: e.key,
              lettoFinoA: e.value,
              creataIl: e.value,
            ),
        ],
      );

  @override
  Future<String> crea(String me, DatiEvento dati) async {
    _controllaErrore();
    final fatti = creatiOggi[me] ?? 0;
    if (fatti >= CostantiEventi.eventiMassimiAlGiorno) {
      _fallisci(ErroreEventi.limiteGiornaliero);
    }
    creatiOggi[me] = fatti + 1;
    final id = 'nuovo${_prossimoId++}';
    final ora = _ora();
    aggiungi(
      Evento(
        id: id,
        organizzatore: me,
        titolo: dati.titolo,
        descrizione: dati.descrizione,
        conBambini: dati.conBambini,
        fasceBambini: dati.fasceBambini,
        inizio: dati.inizio,
        fine: dati.fine,
        luogoNome: dati.luogoNome,
        indirizzo: dati.indirizzo,
        comune: dati.comune,
        luogo: dati.luogo,
        geohash4: dati.geohash4,
        maxPartecipanti: dati.maxPartecipanti,
        numeroPartecipanti: 1,
        gratuito: dati.gratuito,
        notaCosto: dati.notaCosto,
        stato: StatoEvento.attivo,
        creatoIl: ora,
        aggiornatoIl: ora,
      ),
    );
    return id;
  }

  Evento _evento(String id) {
    final e = eventi[id];
    if (e == null || illeggibili.contains(id)) {
      _fallisci(ErroreEventi.nonDisponibile);
    }
    return e;
  }

  @override
  Future<void> partecipa(String me, String id) async {
    _controllaErrore();
    final e = _evento(id);
    if (partecipanti[id]?.containsKey(me) ?? false) return;
    if (e.stato != StatoEvento.attivo || e.iniziato(_ora())) {
      _fallisci(ErroreEventi.nonPiuPossibile);
    }
    if (e.completo) _fallisci(ErroreEventi.completo);
    (partecipanti[id] ??= {})[me] = _ora();
    eventi[id] = e.copia(numeroPartecipanti: e.numeroPartecipanti + 1);
    (riepiloghi[me] ??= {})[id] = _ora();
    _notifica();
  }

  @override
  Future<void> ritirati(String me, String id) async {
    _controllaErrore();
    final e = _evento(id);
    if (e.organizzatore == me) _fallisci(ErroreEventi.nonPermesso);
    if (!(partecipanti[id]?.containsKey(me) ?? false)) {
      riepiloghi[me]?.remove(id);
      _notifica();
      return;
    }
    if (e.iniziato(_ora())) _fallisci(ErroreEventi.nonPiuPossibile);
    partecipanti[id]!.remove(me);
    eventi[id] = e.copia(numeroPartecipanti: e.numeroPartecipanti - 1);
    riepiloghi[me]?.remove(id);
    _notifica();
  }

  @override
  Future<void> modifica(String me, String id, DatiEvento dati) async {
    _controllaErrore();
    final e = _evento(id);
    if (e.organizzatore != me) _fallisci(ErroreEventi.nonPermesso);
    if (e.stato != StatoEvento.attivo || e.iniziato(_ora())) {
      _fallisci(ErroreEventi.nonPiuPossibile);
    }
    if (dati.maxPartecipanti < e.numeroPartecipanti) {
      _fallisci(ErroreEventi.massimoSottoPartecipanti);
    }
    final ora = _ora();
    eventi[id] = Evento(
      id: id,
      organizzatore: me,
      titolo: dati.titolo,
      descrizione: dati.descrizione,
      conBambini: dati.conBambini,
      fasceBambini: dati.fasceBambini,
      inizio: dati.inizio,
      fine: dati.fine,
      luogoNome: dati.luogoNome,
      indirizzo: dati.indirizzo,
      comune: dati.comune,
      luogo: dati.luogo,
      geohash4: dati.geohash4,
      maxPartecipanti: dati.maxPartecipanti,
      numeroPartecipanti: e.numeroPartecipanti,
      gratuito: dati.gratuito,
      notaCosto: dati.notaCosto,
      stato: e.stato,
      cambioImportanteIl: dati.cambioImportanteRispetto(e.dati)
          ? ora
          : e.cambioImportanteIl,
      creatoIl: e.creatoIl,
      aggiornatoIl: ora,
    );
    _notifica();
  }

  @override
  Future<void> annulla(String me, String id, String motivo) async {
    _controllaErrore();
    final e = _evento(id);
    if (e.organizzatore != me) _fallisci(ErroreEventi.nonPermesso);
    if (e.stato == StatoEvento.annullato) return;
    if (e.finito(_ora())) _fallisci(ErroreEventi.nonPiuPossibile);
    eventi[id] = e.copia(
      stato: StatoEvento.annullato,
      motivoAnnullamento: motivo,
    );
    _notifica();
  }

  @override
  Future<void> segnaLetto(String me, String eventoId) async {
    letture.add((me, eventoId));
    final mie = riepiloghi[me];
    if (mie != null && mie.containsKey(eventoId)) {
      mie[eventoId] = _ora();
      _notifica();
    }
  }

  @override
  Future<void> togliRiepilogo(String me, String eventoId) async {
    if (riepiloghi[me]?.remove(eventoId) != null) _notifica();
  }

  @override
  Future<void> segnala(
    String me,
    Evento evento,
    MotivoSegnalazione motivo,
    String nota,
  ) async {
    _controllaErrore();
    segnalazioni.add(
      Segnalazione.evento(
        autore: me,
        organizzatore: evento.organizzatore,
        motivo: motivo,
        nota: nota,
        eventoId: evento.id,
      ),
    );
  }
}

/// [ServizioLuogo] con risultati fissi (nessuna rete).
class ServizioLuogoFinto implements ServizioLuogo {
  /// Risultati di `cerca` (predefinito: Parco Sempione).
  List<LuogoTrovato> risultati = const [
    LuogoTrovato(
      punto: Punto(45.4723, 9.1767),
      paese: 'IT',
      nome: 'Parco Sempione',
      indirizzo: 'Piazza Sempione',
      comune: 'Milano',
    ),
  ];

  /// Risposta di `indirizzoDi` (null = nessun risultato).
  LuogoTrovato? inversa = const LuogoTrovato(
    punto: Punto(45.4723, 9.1767),
    paese: 'IT',
    indirizzo: 'Piazza Sempione 1',
    comune: 'Milano',
  );

  ErroreEventi? errore;
  final List<String> cercati = [];

  @override
  Future<List<LuogoTrovato>> cerca(String testo) async {
    cercati.add(testo);
    final e = errore;
    if (e != null) throw EccezioneEventi(e);
    return risultati;
  }

  @override
  Future<LuogoTrovato?> indirizzoDi(Punto punto) async {
    final e = errore;
    if (e != null) throw EccezioneEventi(e);
    return inversa;
  }
}
