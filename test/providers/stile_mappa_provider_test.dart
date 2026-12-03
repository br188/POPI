import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/providers/stile_mappa_provider.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

void main() {
  test('le costanti puntano a OpenFreeMap con attribuzione', () {
    expect(
      CostantiMappa.urlStile,
      'https://tiles.openfreemap.org/styles/liberty',
    );
    expect(
      CostantiMappa.attribuzione,
      'OpenFreeMap © OpenMapTiles Dati © OpenStreetMap contributors',
    );
  });

  test(
    'un errore di rete diventa AsyncError (niente eccezioni silenziose)',
    () async {
      final c = ProviderContainer(
        overrides: [
          caricatoreStileProvider.overrideWithValue(
            () => Future<Style>.error(Exception('rete')),
          ),
        ],
      );
      addTearDown(c.dispose);
      await expectLater(c.read(stileMappaProvider.future), throwsException);
      expect(c.read(stileMappaProvider).hasError, isTrue);
    },
  );
}
