// CM6 (tester, P4.5): chiusura del contatto mentre la conversazione è aperta.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/profilo.dart';
import 'package:popi/models/relazione_contatto.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/chat_provider.dart';
import 'package:popi/providers/profilo_provider.dart';
import 'package:popi/providers/servizi_provider.dart';
import 'package:popi/providers/stato_accesso_provider.dart';

import 'finti_m3_m4.dart';
import 'finti_vicini.dart';

void main() {
  late FintiM3M4 finti;
  late RepositoryViciniFinto vicini;
  late StreamController<Profilo?> mioProfilo;
  final ora = DateTime.utc(2026, 12, 2, 10);

  ProviderContainer crea(String me) => ProviderContainer.test(
    overrides: [
      statoAccessoProvider.overrideWithValue(
        StatoAccesso(fase: FaseAccesso.attivo, uid: me),
      ),
      profiloUtenteProvider.overrideWith((ref) => mioProfilo.stream),
      repositoryViciniProvider.overrideWithValue(vicini),
      orologioProvider.overrideWithValue(() => ora),
      ...finti.override,
    ],
  );

  Future<void> attendi() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  void contattoAccettato(String a, String b) => finti.contatti.aggiungi(
    documentoContatto(
      mittente: a,
      destinatario: b,
      stato: StatoContatto.accettata,
    ),
  );

  setUp(() {
    finti = FintiM3M4();
    finti.contatti.ora = () => ora;
    finti.chat.ora = () => ora;
    vicini = RepositoryViciniFinto();
    for (final (uid, nome) in [('A', 'Marco'), ('B', 'Luca')]) {
      vicini.profili[uid] = profiloVicino(nome: nome);
    }
    mioProfilo = StreamController<Profilo?>.broadcast();
    addTearDown(mioProfilo.close);
  });

  test(
    'CM6: B rimuove A con la conversazione aperta da A: la barra lascia il posto '
    'a "non siete più in contatto" e la cronologia resta',
    () async {
      contattoAccettato('A', 'B');
      finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 3);
      final a = crea('A');
      a.listen(conversazioneProvider('A_B'), (_, _) {});
      await attendi();
      expect(a.read(conversazioneProvider('A_B')).puoScrivere, isTrue);

      await finti.contatti.rimuovi('B', 'A');
      await attendi();
      final s = a.read(conversazioneProvider('A_B'));
      expect(s.puoScrivere, isFalse);
      expect(s.motivoSolaLettura, MotivoSolaLettura.contattoChiuso);
      expect(s.messaggi, hasLength(3));
    },
  );

  test('CM6: dopo la chiusura la barra di scrittura non è disponibile', () async {
    contattoAccettato('A', 'B');
    finti.chat.aggiungiDiretta('A', 'B', messaggiDiProva: 1);
    final a = crea('A');
    a.listen(conversazioneProvider('A_B'), (_, _) {});
    await attendi();
    await finti.contatti.rimuovi('B', 'A');
    await attendi();
    final s = a.read(conversazioneProvider('A_B'));
    expect(s.puoScrivere, isFalse);
  });
}
