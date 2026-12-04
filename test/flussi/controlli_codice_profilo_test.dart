// Controlli sul codice e sul repository di M1 (criteri di tipo C): CP18, CP19,
// CP24, CP32, CP33, CP43. Leggono i file sorgente: nessun servizio.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/testi/testi_legali.dart';
import 'package:popi/models/versioni_consensi.dart';

List<File> _file(String cartella, {String estensione = '.dart'}) =>
    Directory(cartella)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith(estensione))
        .toList();

void main() {
  test('CP18: il manifest non chiede ACCESS_FINE_LOCATION né ACCESS_BACKGROUND_LOCATION (solo rimossi con tools:node="remove")', () {
    final m = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    for (final riga in m.split('\n')) {
      if (riga.contains('ACCESS_FINE_LOCATION') ||
          riga.contains('ACCESS_BACKGROUND_LOCATION')) {
        expect(riga, contains('tools:node="remove"'), reason: riga);
      }
    }
    expect(m, contains('android.permission.ACCESS_COARSE_LOCATION'));
  });

  test(
    'CP18: Info.plist ha solo WhenInUse, nessuna chiave AlwaysUsageDescription',
    () {
      final p = File('ios/Runner/Info.plist').readAsStringSync();
      expect(p, contains('NSLocationWhenInUseUsageDescription'));
      expect(p, isNot(contains('AlwaysUsageDescription')));
      expect(p, isNot(contains('AlwaysAndWhenInUse')));
    },
  );

  test('CP18: nessun flusso continuo di posizione e nessuna lettura da timer o ciclo di vita', () {
    for (final f in _file('lib')) {
      final c = f
          .readAsLinesSync()
          .where((r) => !r.trimLeft().startsWith('//'))
          .join('\n');
      expect(c, isNot(contains('getPositionStream')), reason: f.path);
      expect(c, isNot(contains('getLastKnownPosition')), reason: f.path);
    }
    // la lettura una tantum è chiamata solo dal servizio zona, su richiesta
    final chiamanti = _file('lib')
        .where((f) => f.readAsStringSync().contains('leggiUnaVolta('))
        .map((f) => f.path.split('/').last)
        .toSet();
    expect(
      chiamanti.difference({
        'servizio_zona.dart',
        'servizio_posizione.dart',
        'geolocator_servizio_posizione.dart',
      }),
      isEmpty,
    );
    expect(
      File('lib/main.dart').readAsStringSync(),
      isNot(contains('Posizione')),
    );
  });

  test('CP19: nessun log contiene coordinate (latitudine/longitudine)', () {
    // Regex lineare: una sola classe di caratteri senza quantificatori annidati
    // (la versione precedente con ([^;]*\n?)*? andava in backtracking catastrofico).
    final modello = RegExp(
      r'(print|debugPrint|developer\.log|log)\s*\([^;]*\);',
    );
    for (final f in _file('lib')) {
      for (final m in modello.allMatches(f.readAsStringSync())) {
        final chiamata = m.group(0)!.toLowerCase();
        expect(chiamata, isNot(contains('latitud')), reason: f.path);
        expect(chiamata, isNot(contains('longitud')), reason: f.path);
        expect(chiamata, isNot(contains('lat,')), reason: f.path);
        expect(chiamata, isNot(contains('lng')), reason: f.path);
        expect(chiamata, isNot(contains('punto')), reason: f.path);
        expect(chiamata, isNot(contains('geohash')), reason: f.path);
      }
    }
  });

  test('CP24: nessun campo di testo né selettore di immagine nel passo e nella sezione figli', () {
    final f = File('lib/features/profilo/widgets/selettori_scelta.dart')
        .readAsStringSync();
    final inizio = f.indexOf('class SelettoreFigli');
    expect(inizio, greaterThan(0));
    final figli = f.substring(inizio);
    expect(figli, isNot(contains('TextField')));
    expect(figli, isNot(contains('TextFormField')));
    expect(figli, isNot(contains('image_picker')));
    expect(figli, isNot(contains('SelettoreFoto')));
  });

  test('CP32: le schermate e i widget del profilo non importano Firebase, geolocator, geocoding né image_picker', () {
    const vietati = [
      'cloud_firestore',
      'firebase_storage',
      'firebase_auth',
      'geolocator',
      'geocoding',
      'image_picker',
      'firebase_core',
    ];
    for (final f in _file('lib/features')) {
      final c = f.readAsStringSync();
      for (final v in vietati) {
        expect(
          c,
          isNot(contains("package:$v/")),
          reason: '${f.path} importa $v',
        );
      }
    }
  });

  test('CP33: l\'informativa ha la versione corrente e le voci di §7.4', () {
    // M2 (papa-vicini.md §8.4, CV32): la versione è passata a quella di M2.
    expect(VersioniConsensi.informativa, '2027-02-eventi-mappe-provvisoria-2');
    final t = TestiLegali.informativa.toLowerCase();
    for (final voce in [
      'profilo',
      'altri papà',
      'google',
      'apple',
      'foto',
      'dati nascosti',
      'figli',
      'mai nomi o foto',
      'nascondere il profilo',
      'segnalat',
      'sospes',
      'cancellazione',
      'mai la posizione esatta',
    ]) {
      expect(t, contains(voce), reason: voce);
    }
  });

  test('CP43: nessun testo del profilo parla di profilo "verificato" o di verifica d\'identità', () {
    final r = RegExp(
      'verificat|verifica d.identit|identità verificata',
      caseSensitive: false,
    );
    for (final f in [
      ..._file('lib/features/profilo'),
      File('lib/core/testi/testi_profilo.dart'),
    ]) {
      expect(r.hasMatch(f.readAsStringSync()), isFalse, reason: f.path);
    }
    final percorsi = File('lib/core/router/percorsi.dart').readAsStringSync();
    expect(percorsi, isNot(contains('verifica-identita')));
  });

  test('Privacy: le schermate del profilo non leggono né mostrano geohash o coordinate', () {
    for (final f in _file('lib/features/profilo')) {
      final c = f.readAsStringSync().toLowerCase();
      expect(c, isNot(contains('geohash')), reason: f.path);
      expect(c, isNot(contains('latitud')), reason: f.path);
      expect(c, isNot(contains('longitud')), reason: f.path);
    }
  });
}
