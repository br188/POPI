import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firebase_servizio_accesso.dart';
import '../services/firestore_repository_utenti.dart';
import '../services/repository_utenti.dart';
import '../services/servizio_accesso.dart';

/// Servizio di accesso usato da tutta l'app.
///
/// Nei test si sostituisce con un finto:
/// `ProviderScope(overrides: [servizioAccessoProvider.overrideWithValue(finto)])`.
final servizioAccessoProvider = Provider<ServizioAccesso>(
  (ref) => creaServizioAccessoFirebase(),
);

/// Repository del documento privato `utenti/{uid}`.
///
/// Nei test: `repositoryUtentiProvider.overrideWithValue(finto)`.
final repositoryUtentiProvider = Provider<RepositoryUtenti>(
  (ref) => creaRepositoryUtentiFirestore(),
);
