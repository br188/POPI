// Dati del profilo dell'utente corrente, esposti alle schermate (profilo.md §3.6–3.8).

import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/documento_utente.dart';
import '../models/errore_profilo.dart';
import '../models/profilo.dart';
import 'servizi_provider.dart';
import 'stato_accesso_provider.dart';

/// Profilo `profili/{uid}` dell'utente corrente, in tempo reale.
/// `null` se il profilo non esiste o se nessuno è autenticato.
///
/// Uso: `ref.watch(profiloUtenteProvider)` → `AsyncValue<Profilo?>`
/// (es. il saluto in Home con `profilo.nomeVisualizzato`, Il mio profilo).
final profiloUtenteProvider = StreamProvider<Profilo?>((ref) {
  final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(repositoryProfiliProvider).osservaProfilo(uid);
});

/// Documento privato `utenti/{uid}` dell'utente corrente (serve per
/// `cittaManuale`: "dalla posizione" / "inserita a mano" in Modifica).
/// Non mostrarne il contenuto come parte del profilo pubblico.
final documentoUtenteProvider = StreamProvider<DocumentoUtente?>((ref) {
  final uid = ref.watch(statoAccessoProvider.select((s) => s.uid));
  if (uid == null) return Stream.value(null);
  return ref.watch(repositoryUtentiProvider).osservaDocumento(uid);
});

/// Chiave della foto: `uid` + `fotoAggiornataIl` (§5.2). Quando la foto
/// cambia cambia la data, quindi cambia la chiave e l'URL viene riletto.
typedef ChiaveFoto = ({String uid, DateTime? fotoAggiornataIl});

/// URL di download della foto di un profilo, oppure `null` se non c'è foto.
///
/// Uso: `ref.watch(urlFotoProfiloProvider((uid: uid, fotoAggiornataIl: p.fotoAggiornataIl)))`.
/// Per la cache dell'immagine usare come chiave `'$uid-${fotoAggiornataIl}'`.
/// In caso di errore il valore è `AsyncError` con [EccezioneProfilo]: mostrare
/// l'iniziale del nome.
final urlFotoProfiloProvider =
    FutureProvider.autoDispose.family<String?, ChiaveFoto>((ref, chiave) async {
  if (chiave.fotoAggiornataIl == null) return null;
  try {
    return await ref.watch(repositoryProfiliProvider).urlFoto(chiave.uid);
  } on EccezioneProfilo catch (e) {
    developer.log('urlFoto: ${e.errore.name}', name: 'popi.profilo');
    rethrow;
  }
});
