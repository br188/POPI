// Controlli sul testo della configurazione Android (SEC-006, SEC-010 di
// docs/SICUREZZA.md). Non sostituiscono una build: verificano che le
// protezioni restino al loro posto se qualcuno modifica i file.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String _leggi(String percorso) => File(percorso).readAsStringSync();

void main() {
  group('SEC-010: niente backup Android dei dati dell\'app', () {
    final manifest = _leggi('android/app/src/main/AndroidManifest.xml');

    test('allowBackup e fullBackupContent sono false', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:fullBackupContent="false"'));
    });

    test('dataExtractionRules esclude tutto da cloud e trasferimento', () {
      expect(
        manifest,
        contains('android:dataExtractionRules="@xml/regole_estrazione_dati"'),
      );
      final regole = _leggi(
        'android/app/src/main/res/xml/regole_estrazione_dati.xml',
      );
      for (final sezione in ['cloud-backup', 'device-transfer']) {
        final inizio = regole.indexOf('<$sezione>');
        final fine = regole.indexOf('</$sezione>');
        expect(inizio, greaterThanOrEqualTo(0), reason: sezione);
        final corpo = regole.substring(inizio, fine);
        expect(corpo, isNot(contains('<include')), reason: sezione);
        for (final dominio in [
          'root',
          'file',
          'database',
          'sharedpref',
          'external',
        ]) {
          expect(
            corpo,
            contains('<exclude domain="$dominio" path="." />'),
            reason: '$sezione: $dominio',
          );
        }
      }
    });
  });

  group('SEC-006: firma della release', () {
    final gradle = _leggi('android/app/build.gradle.kts');

    test('la chiave si legge da android/key.properties', () {
      expect(gradle, contains('rootProject.file("key.properties")'));
      expect(gradle, contains('create("release")'));
      expect(gradle, contains('signingConfigs.getByName("release")'));
    });

    test('senza chiave: avviso, oppure errore se richiesta', () {
      expect(gradle, contains('logger.warn('));
      expect(gradle, contains('richiediChiaveRelease'));
    });

    test('il modello key.properties.esempio ha solo segnaposto', () {
      final esempio = _leggi('android/key.properties.esempio');
      for (final campo in [
        'storePassword',
        'keyPassword',
        'keyAlias',
        'storeFile',
      ]) {
        expect(esempio, contains('$campo=<'), reason: 'segnaposto $campo');
      }
    });

    test('key.properties è escluso dal repository', () {
      final regole = _leggi('android/.gitignore');
      expect(
        regole.split('\n').map((r) => r.trim()),
        contains('key.properties'),
      );
    });
  });
}
