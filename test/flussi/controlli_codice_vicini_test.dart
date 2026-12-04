// Controlli sul codice di M2 (criteri di tipo C): CV9, CV11, CV27, CV30, CV32 e
// privacy dell'elenco. Leggono i sorgenti: nessun servizio.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/testi/testi_legali.dart';
import 'package:popi/models/versioni_consensi.dart';

List<File> _file(String cartella) =>
    Directory(cartella)
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

String _senzaCommenti(File f) =>
    f.readAsLinesSync().where((r) => !r.trimLeft().startsWith('//')).join('\n');

void main() {
  final cartelleVicini = [
    ..._file('lib/features/vicini'),
    File('lib/providers/vicini_provider.dart'),
    File('lib/services/firestore_repository_vicini.dart'),
    File('lib/services/repository_vicini.dart'),
    File('lib/core/geo/vicinanza.dart'),
  ];

  test('CV11: elenco, scheda e provider non usano geolocator, geocoder né il servizio di posizione', () {
    final r = RegExp(
      r'geolocator|geocoding|servizioPosizione|servizioGeocodifica|ServizioPosizione|ServizioGeocodifica',
    );
    for (final f in cartelleVicini) {
      expect(r.hasMatch(_senzaCommenti(f)), isFalse, reason: f.path);
    }
  });

  test('CV9: nessuna stringa dell\'interfaccia ha una distanza diversa da 5, 10, 25 km', () {
    final testi = _senzaCommenti(File('lib/core/testi/testi_vicini.dart'));
    for (final m in RegExp(r'(\d+[,.]?\d*)\s*km').allMatches(testi)) {
      expect(['5', '10', '25'], contains(m.group(1)), reason: m.group(0));
    }
  });

  test('CV9, CV21, privacy: i widget dell\'elenco e della scheda non leggono geohash né distanze numeriche', () {
    final r = RegExp(r'geohash|distanzaKm|\.distanza\b|latitud|longitud');
    for (final f in _file('lib/features/vicini')) {
      expect(r.hasMatch(_senzaCommenti(f)), isFalse, reason: f.path);
    }
    // La scheda di un altro papà non usa dati privati (CV21).
    final privati = RegExp(
      r'cittaManuale|raggioKm|\.email\b|creatoIl|aggiornatoIl',
    );
    for (final f in [
      'lib/features/vicini/screens/scheda_papa_screen.dart',
      'lib/features/vicini/widgets/scheda_papa_vicino.dart',
    ]) {
      expect(privati.hasMatch(_senzaCommenti(File(f))), isFalse, reason: f);
    }
  });

  test('CV27: nessun numero, stella o percentuale di affidabilità e nessun ordinamento per livello', () {
    final testi = File('lib/core/testi/testi_vicini.dart').readAsStringSync();
    final affidabilita = File(
      'lib/features/vicini/screens/affidabilita_screen.dart',
    ).readAsStringSync();
    for (final c in [testi, affidabilita]) {
      expect(c.contains('Icons.star'), isFalse);
      expect(RegExp(r'\d+\s*%').hasMatch(c), isFalse);
    }
    final provider = _senzaCommenti(File('lib/providers/vicini_provider.dart'));
    expect(
      provider.contains('livello('),
      isFalse,
      reason: 'il provider non deve ordinare o filtrare per livello',
    );
  });

  test('CV30: nei log di elenco e scheda non compaiono geohash, uid altrui né filtri', () {
    final r = RegExp(r'\bprint\(|debugPrint\(|developer\.log\(|\blog\(');
    final lecito = RegExp(
      r"developer\.log\('\$operazione fallita: \$tipo', name: 'popi\.vicini'\)",
    );
    for (final f in cartelleVicini) {
      final c = _senzaCommenti(f);
      for (final riga in c.split('\n').where(r.hasMatch)) {
        expect(lecito.hasMatch(riga), isTrue, reason: '${f.path}: $riga');
      }
    }
    final tipo = File('lib/providers/vicini_provider.dart').readAsStringSync();
    expect(tipo, contains("developer.log('\$operazione fallita: \$tipo'"));
  });

  test('CV32: l\'informativa ha la versione di M2 e le frasi di §8.4', () {
    expect(VersioniConsensi.informativa, '2027-02-eventi-mappe-provvisoria-2');
    final t = TestiLegali.informativa.toLowerCase().replaceAll('\n', ' ');
    for (final frase in [
      'gli altri papà vedono il tuo profilo solo se rientri nel loro raggio di ricerca',
      'livello di affidabilità',
      'non è una verifica d\'identità',
      'preferenza privata',
    ]) {
      expect(t, contains(frase), reason: frase);
    }
  });

  test('CV25: la scheda "Come crescere" non duplica soglie (usa livelloAffidabilita)', () {
    final c = _senzaCommenti(
      File('lib/features/profilo/widgets/scheda_come_crescere.dart'),
    );
    expect(c, contains('livelloAffidabilita'));
    expect(RegExp(r'\b14\b').hasMatch(c), isFalse);
  });
}
