import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/models/stato_accesso.dart';
import 'package:popi/providers/ricontrollo_verifica_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('alla ripresa in S2 ricarica una sola volta', () async {
    var chiamate = 0;
    final o = OsservatoreRicontrolloVerifica(
      faseCorrente: () => FaseAccesso.daVerificare,
      ricarica: () async => chiamate++,
    );
    o.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await Future<void>.delayed(Duration.zero);
    expect(chiamate, 1);
  });

  test(
    'non ricarica in altre fasi o per altri stati del ciclo di vita',
    () async {
      var chiamate = 0;
      var fase = FaseAccesso.attivo;
      final o = OsservatoreRicontrolloVerifica(
        faseCorrente: () => fase,
        ricarica: () async => chiamate++,
      );
      o.didChangeAppLifecycleState(AppLifecycleState.resumed);
      fase = FaseAccesso.daVerificare;
      o.didChangeAppLifecycleState(AppLifecycleState.paused);
      await Future<void>.delayed(Duration.zero);
      expect(chiamate, 0);
    },
  );

  test('nessuna seconda chiamata se la prima è in corso', () async {
    var chiamate = 0;
    final attesa = Completer<void>();
    final o = OsservatoreRicontrolloVerifica(
      faseCorrente: () => FaseAccesso.daVerificare,
      ricarica: () {
        chiamate++;
        return attesa.future;
      },
    );
    o.didChangeAppLifecycleState(AppLifecycleState.resumed);
    o.didChangeAppLifecycleState(AppLifecycleState.resumed);
    expect(chiamate, 1);
    attesa.complete();
    await Future<void>.delayed(Duration.zero);
    await o.ricontrolla();
    expect(chiamate, 2);
  });

  test('errore di rete ignorato in silenzio', () async {
    final o = OsservatoreRicontrolloVerifica(
      faseCorrente: () => FaseAccesso.daVerificare,
      ricarica: () async => throw Exception('rete'),
    );
    await o.ricontrolla();
    await o.ricontrolla(); // si può riprovare dopo l'errore
  });
}
