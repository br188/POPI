import 'documento_utente.dart';
import 'errore_accesso.dart';
import 'profilo.dart';
import 'utente_auth.dart';

/// Le fasi di accesso: S0–S3 di autenticazione.md §2, S4 e S5 di profilo.md §2.
enum FaseAccesso {
  /// S0 — stato non ancora noto: si mostra solo la schermata Avvio.
  caricamento,

  /// S1 — nessun utente autenticato.
  ospite,

  /// S2 — autenticato ma con email non verificata.
  daVerificare,

  /// S3 — email verificata ma consensi assenti o di versione vecchia.
  senzaConsensi,

  /// S4 — email verificata e consensi correnti, ma profilo assente o non
  /// completo (`profili/{uid}.completo != true`): va in Onboarding.
  profiloDaCompletare,

  /// S5 — come S4 e con profilo completo: può usare l'app.
  attivo,
}

/// Stato di accesso completo, letto dal router e dalle schermate.
class StatoAccesso {
  /// Crea uno stato. Di solito si usano i costruttori con nome.
  const StatoAccesso({
    required this.fase,
    this.uid,
    this.email,
    this.errore,
  });

  /// S0, eventualmente con un errore (es. nessuna rete dopo 10 secondi):
  /// la schermata Avvio lo usa per mostrare "Riprova".
  const StatoAccesso.caricamento({this.errore})
      : fase = FaseAccesso.caricamento,
        uid = null,
        email = null;

  /// S1.
  const StatoAccesso.ospite()
      : fase = FaseAccesso.ospite,
        uid = null,
        email = null,
        errore = null;

  /// Fase corrente (S0–S5).
  final FaseAccesso fase;

  /// Uid dell'utente (presente in S2–S5).
  final String? uid;

  /// Email dell'utente (presente in S2–S5): serve, ad esempio,
  /// alla schermata Verifica email per scrivere "Ti abbiamo inviato un link a ...".
  final String? email;

  /// Solo in S0: perché lo stato non è ancora noto (es. [ErroreAccesso.nessunaRete]).
  final ErroreAccesso? errore;

  @override
  bool operator ==(Object other) =>
      other is StatoAccesso &&
      other.fase == fase &&
      other.uid == uid &&
      other.email == email &&
      other.errore == errore;

  @override
  int get hashCode => Object.hash(fase, uid, email, errore);

  @override
  String toString() =>
      'StatoAccesso(${fase.name}, uid: $uid, email: $email, errore: $errore)';
}

/// Calcola la fase di accesso a partire dall'utente autenticato, dal suo
/// documento `utenti/{uid}` e dal suo profilo `profili/{uid}`
/// (autenticazione.md §2 e profilo.md §2).
///
/// - nessun utente → S1 ospite;
/// - email non verificata → S2 (documento e profilo non contano);
/// - verificata ma documento assente o consensi non correnti → S3;
/// - consensi correnti ma [profilo] assente o non completo → S4;
/// - altrimenti → S5.
///
/// Attenzione: [profilo] `null` significa "il profilo NON ESISTE" (letto dal
/// server). Se la lettura non è ancora arrivata o è fallita, chi chiama non
/// deve usare questa funzione (si resta in S0: vedi `flussoStatoAccesso`).
///
/// È una funzione pura: non legge nulla da Firebase, quindi si testa facilmente.
StatoAccesso calcolaStatoAccesso(
  UtenteAuth? utente,
  DocumentoUtente? documento, [
  Profilo? profilo,
]) {
  if (utente == null) return const StatoAccesso.ospite();

  final FaseAccesso fase;
  if (!utente.emailVerificata) {
    fase = FaseAccesso.daVerificare;
  } else if (documento == null || !documento.consensiCorrenti) {
    fase = FaseAccesso.senzaConsensi;
  } else if (profilo == null || !profilo.completo) {
    fase = FaseAccesso.profiloDaCompletare;
  } else {
    fase = FaseAccesso.attivo;
  }
  return StatoAccesso(fase: fase, uid: utente.uid, email: utente.email);
}
