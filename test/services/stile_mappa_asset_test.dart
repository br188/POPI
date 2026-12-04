import 'package:flutter_test/flutter_test.dart';
import 'package:popi/services/stile_mappa_asset.dart';

void main() {
  test('accetta solo https su tiles.openfreemap.org', () {
    expect(
      verificaHostStile('https://tiles.openfreemap.org/planet').host,
      'tiles.openfreemap.org',
    );
    expect(
      () => verificaHostStile('https://altro.example/x'),
      throwsA(isA<HostStileNonAmmesso>()),
    );
    expect(
      () => verificaHostStile('http://tiles.openfreemap.org/x'),
      throwsA(isA<HostStileNonAmmesso>()),
    );
  });

  test('uno stile con host estraneo viene rifiutato', () {
    const stile =
        '{"sources":{"s":{"type":"vector","tiles":["https://evil.example/{z}/{x}/{y}.pbf"]}},"layers":[]}';
    expect(costruisciStileDaJson(stile), throwsA(isA<HostStileNonAmmesso>()));
  });

  test('uno stile non valido lancia FormatException', () {
    expect(costruisciStileDaJson('[]'), throwsFormatException);
  });
}
