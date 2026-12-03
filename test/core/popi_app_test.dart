// Prova dell'app intera (PopiApp) con servizi finti: router + stato reale.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popi/core/app/popi_app.dart';
import 'package:popi/features/auth/screens/benvenuto_screen.dart';
import 'package:popi/features/home/screens/home_screen.dart';
import 'package:popi/models/utente_auth.dart';
import 'package:popi/providers/servizi_provider.dart';

import '../providers/finti_m3_m4.dart';
import '../providers/finti_vicini.dart';

import '../providers/finti_accesso.dart';
import '../providers/finti_profilo.dart';

void main() {
  Future<void> avvia(
    WidgetTester tester,
    ServizioAccessoFinto servizio,
    RepositoryUtentiFinto repository,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servizioAccessoProvider.overrideWithValue(servizio),
          repositoryUtentiProvider.overrideWithValue(repository),
          // M1: profilo completo per tutti, così chi ha i consensi arriva a Home.
          repositoryViciniProvider.overrideWithValue(RepositoryViciniFinto()),
          repositoryProfiliProvider.overrideWithValue(
            RepositoryProfiliFinto(profiloPerChiunque: true),
          ),
          // M3-M4 (adattamento dello sviluppatore, P3.2): finti vuoti.
          ...overrideFintiM3M4(),
        ],
        child: const PopiApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('ospite: l\'app si apre su Benvenuto', (tester) async {
    await avvia(tester, ServizioAccessoFinto(), RepositoryUtentiFinto());
    expect(find.byType(BenvenutoScreen), findsOneWidget);
  });

  testWidgets('utente già dentro con consensi: Home, poi uscita -> Benvenuto', (
    tester,
  ) async {
    const utente = UtenteAuth(uid: 'u', email: 'a@b.it', emailVerificata: true);
    final servizio = ServizioAccessoFinto(utenteIniziale: utente);
    final repository = RepositoryUtentiFinto()
      ..imposta('u', documentoCorrente());
    await avvia(tester, servizio, repository);
    expect(find.byType(HomeScreen), findsOneWidget);

    await servizio.esci();
    await tester.pumpAndSettle();
    expect(find.byType(BenvenutoScreen), findsOneWidget);
  });
}
