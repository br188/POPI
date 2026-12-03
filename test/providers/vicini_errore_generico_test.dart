// Errori non previsti nel caricamento dell'elenco dei papà vicini: qualsiasi
// eccezione diversa da EccezioneProfilo deve portare lo stato a
// `ErroreProfilo.sconosciuto`, senza sfuggire e senza bloccare i caricamenti
// successivi (papa-vicini.md §9).

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/errore_profilo.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';
import 'package:popi/providers/vicini_provider.dart';
import 'package:popi/services/repository_vicini.dart';

import 'finti_accesso.dart' show documentoCorrente;
import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

const _io = 'IO';

/// Repository finto che lancia un'eccezione generica (non EccezioneProfilo)
/// finché [guasto] è `true`; poi funziona come il finto normale.
class RepositoryGuastoFinto extends RepositoryViciniFinto {
  bool guasto = true;

  @override
  Future<PaginaVicini> cercaPagina({
    required List<String> celle,
    required int limite,
    String? dopoUid,
  }) async {
    if (guasto) throw StateError('errore inatteso di prova');
    return super.cercaPagina(celle: celle, limite: limite, dopoUid: dopoUid);
  }
}

void main() {
  late RepositoryGuastoFinto repo;
  late StreamController<Profilo?> mioProfilo;

  setUp(() {
    repo = RepositoryGuastoFinto()..aggiungiDatiDiProva();
    repo.profili.removeWhere((k, _) => k.startsWith('F'));
    repo.profili[_io] = profiloVicino(nome: 'Io', interessi: ['calcio']);
    mioProfilo = StreamController<Profilo?>();
    mioProfilo.add(repo.profili[_io]);
  });

  tearDown(() => mioProfilo.close());

  ProviderContainer crea({bool repositoryNonCreabile = false}) {
    final container = ProviderContainer.test(
      overrides: [
        statoAccessoProvider.overrideWithValue(
          const StatoAccesso(fase: FaseAccesso.attivo, uid: _io),
        ),
        profiloUtenteProvider.overrideWith((ref) => mioProfilo.stream),
        documentoUtenteProvider.overrideWith(
          (ref) => Stream.value(documentoCorrente()),
        ),
        if (repositoryNonCreabile)
          repositoryViciniProvider.overrideWith(
            (ref) => throw StateError('repository non disponibile'),
          )
        else
          repositoryViciniProvider.overrideWithValue(repo),
        // M3 (adattamento dello sviluppatore, P3.2): blocchi dal finto.
        ...overrideFintiM3M4(),
      ],
    );
    container.listen(elencoViciniProvider, (_, _) {});
    return container;
  }

  /// Aspetta che l'elenco non stia più caricando.
  Future<StatoElencoVicini> fine(ProviderContainer c) async {
    for (var i = 0; i < 200; i++) {
      await Future<void>.delayed(Duration.zero);
      final s = c.read(elencoViciniProvider);
      if (!s.caricamentoIniziale && !s.caricandoAltri) return s;
    }
    fail('l\'elenco non ha finito di caricare');
  }

  test('eccezione generica nel repository: stato sconosciuto, nessun '
      'dettaglio esposto', () async {
    final c = crea();
    final s = await fine(c);
    expect(s.errore, ErroreProfilo.sconosciuto);
    expect(s.caricamentoIniziale, isFalse);
    expect(s.caricandoAltri, isFalse);
    expect(s.papa, isEmpty);
    expect(s.erroreSchermoIntero, isTrue);
    // Il messaggio tecnico non compare nello stato mostrato alla UI.
    expect(s.toString(), isNot(contains('errore inatteso di prova')));
  });

  test(
    'dopo l\'errore generico, "Riprova" carica di nuovo l\'elenco',
    () async {
      final c = crea();
      var s = await fine(c);
      expect(s.errore, ErroreProfilo.sconosciuto);

      repo.guasto = false;
      await c.read(elencoViciniProvider.notifier).riprova();
      s = await fine(c);
      expect(s.errore, isNull);
      expect(s.papa.map((p) => p.uid), contains('P0'));
    },
  );

  test('eccezione generica prima della lettura (repository non creabile): '
      'stato sconosciuto, nessuna eccezione non gestita', () async {
    final c = crea(repositoryNonCreabile: true);
    final s = await fine(c);
    expect(s.errore, ErroreProfilo.sconosciuto);
    expect(s.caricamentoIniziale, isFalse);
    expect(s.papa, isEmpty);
  });
}
