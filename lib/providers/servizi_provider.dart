import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/firebase_repository_profili.dart';
import '../services/firebase_servizio_accesso.dart';
import '../services/firestore_repository_chat.dart';
import '../services/firestore_repository_contatti.dart';
import '../services/firestore_repository_eventi.dart';
import '../services/firestore_repository_sicurezza.dart';
import '../services/firestore_repository_utenti.dart';
import '../services/firestore_repository_vicini.dart';
import '../services/geolocator_servizio_posizione.dart';
import '../services/elenco_comuni.dart';
import '../services/piattaforma_servizio_geocodifica.dart';
import '../services/piattaforma_servizio_luogo.dart';
import '../services/preferenze_locali.dart';
import '../services/repository_comuni.dart';
import '../services/repository_chat.dart';
import '../services/repository_contatti.dart';
import '../services/repository_eventi.dart';
import '../services/repository_profili.dart';
import '../services/repository_sicurezza.dart';
import '../services/repository_utenti.dart';
import '../services/repository_vicini.dart';
import '../services/servizio_accesso.dart';
import '../services/servizio_foto.dart';
import '../services/servizio_geocodifica.dart';
import '../services/servizio_luogo.dart';
import '../services/servizio_posizione.dart';
import '../services/servizio_posizione_barra.dart';
import '../services/servizio_zona.dart';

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

// ---------- M1: profilo ----------

/// Repository del profilo pubblico `profili/{uid}` e della foto in Storage.
/// Nei test: `repositoryProfiliProvider.overrideWithValue(finto)`.
final repositoryProfiliProvider = Provider<RepositoryProfili>(
  (ref) => creaRepositoryProfiliFirebase(),
);

/// Posizione del telefono (geolocator). Nei test: override con un finto.
final servizioPosizioneProvider = Provider<ServizioPosizione>(
  (ref) => const GeolocatorServizioPosizione(),
);

/// Geocoder del sistema operativo. Nei test: override con un finto.
final servizioGeocodificaProvider = Provider<ServizioGeocodifica>(
  (ref) => PiattaformaServizioGeocodifica(),
);

/// Selettore di immagini (image_picker). Nei test: override con un finto.
final selettoreImmaginiProvider = Provider<SelettoreImmagini>(
  (ref) => ImagePickerSelettore(),
);

/// Logica della zona di casa (arrotondamento, geocodifica, ripiego sul
/// comune più vicino, ricerca nell'elenco dei comuni).
final servizioZonaProvider = Provider<ServizioZona>(
  (ref) => ServizioZona(
    ref.watch(servizioPosizioneProvider),
    ref.watch(servizioGeocodificaProvider),
    elenco: () => ref.read(elencoComuniProvider.future),
  ),
);

/// Scelta ed elaborazione della foto (512 px, JPEG, senza EXIF).
final servizioFotoProvider = Provider<ServizioFoto>(
  (ref) => ServizioFoto(ref.watch(selettoreImmaginiProvider)),
);

// ---------- M2: papà vicini ----------

/// Query dei papà vicini, scheda di un papà e salvataggio del raggio.
/// Nei test: `repositoryViciniProvider.overrideWithValue(finto)`.
final repositoryViciniProvider = Provider<RepositoryVicini>(
  (ref) => creaRepositoryViciniFirestore(),
);

/// Ora corrente. Nei test si sostituisce per provare i limiti di 10 s e 24 ore:
/// `orologioProvider.overrideWithValue(() => DateTime(2026, 12, 2, 10))`.
final orologioProvider = Provider<DateTime Function()>((ref) => DateTime.now);

// ---------- M3: contatti e sicurezza ----------

/// Richieste e contatti (`contatti/{idCoppia}`), con la preparazione della
/// chat all'accettazione. Nei test:
/// `repositoryContattiProvider.overrideWithValue(RepositoryContattiFinto())`.
final repositoryContattiProvider = Provider<RepositoryContatti>(
  (ref) => creaRepositoryContattiFirestore(),
);

/// Blocchi e segnalazioni. Nei test:
/// `repositorySicurezzaProvider.overrideWithValue(RepositorySicurezzaFinto())`.
final repositorySicurezzaProvider = Provider<RepositorySicurezza>(
  (ref) => creaRepositorySicurezzaFirestore(),
);

// ---------- M4: chat ----------

/// Motore della chat (conversazioni, messaggi, riepiloghi). Nei test:
/// `repositoryChatProvider.overrideWithValue(RepositoryChatFinto())`.
final repositoryChatProvider = Provider<RepositoryChat>(
  (ref) => creaRepositoryChatFirestore(),
);

// ---------- P5.0: barra della città ----------

/// Fonte dell'elenco dei comuni (asset). Nei test:
/// `repositoryComuniProvider.overrideWithValue(RepositoryComuniFinto())`.
final repositoryComuniProvider = Provider<RepositoryComuni>(
  (ref) => const AssetRepositoryComuni(),
);

/// Elenco dei comuni in memoria: si carica una volta (~620 KB, in un
/// isolate) e resta per tutta la vita dell'app. Errore = file rotto.
final elencoComuniProvider = FutureProvider<ElencoComuni>(
  (ref) => ref.watch(repositoryComuniProvider).carica(),
);

/// Preferenze salvate solo sul telefono (luogo attivo, recenti). Nei test:
/// `preferenzeLocaliProvider.overrideWithValue(PreferenzeLocaliFinte())`.
final preferenzeLocaliProvider = Provider<PreferenzeLocali>(
  (ref) => SharedPreferenzeLocali(),
);

/// "Usa la mia posizione" della barra: cella + comune più vicino, senza
/// geocodifica (citta-ricerca.md §4.2).
final servizioPosizioneBarraProvider = Provider<ServizioPosizioneBarra>(
  (ref) => ServizioPosizioneBarra(
    ref.watch(servizioPosizioneProvider),
    elenco: () => ref.read(elencoComuniProvider.future),
  ),
);

// ---------- P5.2: eventi ----------

/// Eventi (elenco, dettaglio, T1–T5, T8, segnalazione). Nei test:
/// `repositoryEventiProvider.overrideWithValue(RepositoryEventiFinto())`.
final repositoryEventiProvider = Provider<RepositoryEventi>(
  (ref) => creaRepositoryEventiFirestore(),
);

/// Ricerca del luogo pubblico nella creazione. Nei test:
/// `servizioLuogoProvider.overrideWithValue(ServizioLuogoFinto())`.
final servizioLuogoProvider = Provider<ServizioLuogo>(
  (ref) => PiattaformaServizioLuogo(),
);
